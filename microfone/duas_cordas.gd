extends RefCounted
## Diz se soam duas cordas ao mesmo tempo. Quem acha a altura ouve ali uma nota so, as vezes
## uma que ninguem tocou, e o afinador mandaria girar pelo numero errado.
##
## Separa o som nas frequencias que ele tem. Uma corda so tem multiplos de uma mesma altura.

const TAMANHO := 2048
const A_CADA_S := 0.12
const DE_HZ := 90.0
const ATE_HZ := 3400.0
## Entram os picos ate esta parte da energia do maior.
const PICO_MINIMO := 0.0006
const QUANTOS_PICOS := 14
## O quanto um pico pode sair do multiplo, em Hz e em parte da frequencia dele.
const FOLGA_HZ := 7.0
const FOLGA_PARTE := 0.012
## Energia que uma corda so precisa explicar, e as duas juntas.
const UMA_EXPLICA := 0.93
const DUAS_EXPLICAM := 0.9
## Duas cordas em quinta parecem uma so bem mais grave, a que faltam os multiplos que nao
## dividem por 2 nem por 3. Desafinadas, outros pares.
const JUNTAS := [[2, 3], [3, 4], [3, 5], [4, 5], [4, 7], [5, 7], [5, 8]]
## Abaixo desta parte da energia, faltam.
const FALTAM := 0.02
## A mais grave das duas nunca passa disto: seria o Mi, que e a ultima corda.
const GRAVE_ATE_HZ := 700.0
## Entre uma corda e a do lado, mesmo desafinadas.
const DISTANCIA_DE := 1.12
const DISTANCIA_ATE := 2.3

## Falso ate ter ouvido som bastante.
var duas := false

var _taxa: float
var _pula: int
var _fase := 0
var _x := PackedFloat32Array()
var _novas := 0
var _janela := PackedFloat32Array()
var _cos := PackedFloat32Array()
var _sen := PackedFloat32Array()
var _ordem := PackedInt32Array()
var _votos := 0


## O som precisa vir do filtro, que tira o agudo.
func _init(taxa: float) -> void:
	_pula = maxi(1, roundi(taxa / 11025.0))
	_taxa = taxa / _pula
	var bits := roundi(log(TAMANHO) / log(2.0))
	for i in TAMANHO:
		_janela.append(0.5 - 0.5 * cos(TAU * i / TAMANHO))
		var r := 0
		for b in bits:
			r |= ((i >> b) & 1) << (bits - 1 - b)
		_ordem.append(r)
	for i in TAMANHO / 2:
		_cos.append(cos(TAU * i / TAMANHO))
		_sen.append(-sin(TAU * i / TAMANHO))


## tem_som falso esvazia tudo: o silencio nao guarda o que valia antes.
func ouvir(bloco: PackedFloat32Array, tem_som: bool) -> void:
	if not tem_som:
		_x.clear()
		_votos = 0
		duas = false
		return
	var i := _fase
	while i < bloco.size():
		_x.append(bloco[i])
		_novas += 1
		i += _pula
	_fase = i - bloco.size()
	if _x.size() >= TAMANHO and _novas >= A_CADA_S * _taxa:
		_novas = 0
		_x = _x.slice(_x.size() - TAMANHO)
		# Uma medida solta, como na virada do arco, nao decide.
		_votos = clampi(_votos + (1 if parecem_duas(_picos()) else -1), 0, 3)
		duas = _votos >= 2 if not duas else _votos >= 1


## Cada pico: x a frequencia, y a energia. Do mais forte para o mais fraco.
func _picos() -> Array[Vector2]:
	var e := _energias()
	var de := maxi(2, ceili(DE_HZ * TAMANHO / _taxa))
	var ate := mini(e.size() - 2, floori(minf(ATE_HZ, _taxa * 0.45) * TAMANHO / _taxa))
	var maior := 0.0
	for i in range(de, ate):
		maior = maxf(maior, e[i])
	var picos: Array[Vector2] = []
	for i in range(de, ate):
		if e[i] > maior * PICO_MINIMO and e[i] >= e[i - 1] and e[i] > e[i + 1]:
			var a := log(e[i - 1] + 1e-20)
			var b := log(e[i] + 1e-20)
			var c := log(e[i + 1] + 1e-20)
			var curva := a - 2.0 * b + c
			var desvio := 0.5 * (a - c) / curva if curva < 0.0 else 0.0
			picos.append(Vector2((i + desvio) * _taxa / TAMANHO, e[i]))
	picos.sort_custom(func(p: Vector2, q: Vector2): return p.y > q.y)
	return picos.slice(0, QUANTOS_PICOS)


static func parecem_duas(picos: Array[Vector2]) -> bool:
	if picos.size() < 2:
		return false
	var tudo := 0.0
	for p: Vector2 in picos:
		tudo += p.y
	var melhor := 0.0
	var altura := 0.0
	for p: Vector2 in picos.slice(0, 4):
		for k in range(1, 7):
			var f := p.x / k
			if f < DE_HZ:
				break
			var explica := _explicado(picos, f) / tudo
			# Na duvida, a mais aguda: a mais grave explica tudo que ela explica.
			if explica > melhor + 0.02:
				melhor = explica
				altura = f
	if melhor >= UMA_EXPLICA:
		return JUNTAS.any(func(par): return _so_multiplos(picos, altura, par[0], par[1], tudo))
	for p: Vector2 in picos.slice(0, 6):
		for q: Vector2 in picos.slice(0, 6):
			if p.x < GRAVE_ATE_HZ and q.x > p.x * DISTANCIA_DE and q.x < p.x * DISTANCIA_ATE and _explicado(picos, p.x, q.x) >= tudo * DUAS_EXPLICAM:
				return true
	return false


## A altura achada nao soa: so os multiplos de a e os de b, que sao duas cordas.
static func _so_multiplos(picos: Array[Vector2], altura: float, a: int, b: int, tudo: float) -> bool:
	if altura * a > GRAVE_ATE_HZ:
		return false
	var de_a := 0.0
	var de_b := 0.0
	var de_nenhuma := 0.0
	for p: Vector2 in picos:
		var n := roundi(p.x / altura)
		if n % a != 0 and n % b != 0:
			de_nenhuma += p.y
		elif n % b != 0:
			de_a += p.y
		elif n % a != 0:
			de_b += p.y
	return de_nenhuma < tudo * FALTAM and minf(de_a, de_b) > tudo * FALTAM * 2.0


## Energia dos picos que sao multiplos de uma altura, ou de uma das duas.
static func _explicado(picos: Array[Vector2], f: float, outra := 0.0) -> float:
	var soma := 0.0
	for p: Vector2 in picos:
		if _multiplo(p.x, f) or (outra > 0.0 and _multiplo(p.x, outra)):
			soma += p.y
	return soma


static func _multiplo(hz: float, f: float) -> bool:
	var n := roundi(hz / f)
	return n > 0 and absf(hz - n * f) < minf(FOLGA_HZ + hz * FOLGA_PARTE, f * 0.12)


## Transformada rapida de Fourier. A que vem no Godot so ouve a saida de som.
func _energias() -> PackedFloat32Array:
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(TAMANHO)
	im.resize(TAMANHO)
	for i in TAMANHO:
		re[_ordem[i]] = _x[i] * _janela[i]
	var largo := 2
	while largo <= TAMANHO:
		var meio := largo / 2
		var passo := TAMANHO / largo
		for k in meio:
			var c := _cos[k * passo]
			var s := _sen[k * passo]
			var i := k
			while i < TAMANHO:
				var j := i + meio
				var r := re[j] * c - im[j] * s
				var m := re[j] * s + im[j] * c
				re[j] = re[i] - r
				im[j] = im[i] - m
				re[i] += r
				im[i] += m
				i += largo
		largo *= 2
	var e := PackedFloat32Array()
	e.resize(TAMANHO / 2)
	for i in TAMANHO / 2:
		e[i] = re[i] * re[i] + im[i] * im[i]
	return e
