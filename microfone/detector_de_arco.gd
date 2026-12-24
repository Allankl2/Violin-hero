extends RefCounted
## Percebe quando o arco troca de lado ou recomeca na MESMA nota.
##
## A altura nao muda e o som quase nunca chega a silenciar. O que muda e a onda: por
## alguns milesimos de segundo ela se desmancha, e o volume cai um pouco.
##
## So isso nao basta com musica junto: cada batida dela tambem desmancha a onda. Por
## isso o detector separa os harmonicos da nota e olha o do meio. O arco mexe em todos
## ao mesmo tempo. A musica mexe em um ou dois.

const Margens := preload("res://ajustes/margens.gd")

const CICLOS := 3.0
## Diferenca minima que conta, para nao reagir a uma onda quase perfeita.
const PISO := 0.004
const MEMORIA_DA_ONDA := 86
const MEMORIA_DO_VOLUME := 40
## Antes disso ainda nao se sabe o normal da nota.
const MEMORIA_MINIMA := 10

const HARMONICOS := 6
## Harmonico mais fraco que isto, perto do mais forte, e so chiado.
const FRACO := 0.05
## Compara cada harmonico com ele mesmo estes passos antes (uns 23 ms).
const PASSOS_ATRAS := 4
const MEMORIA_DOS_HARMONICOS := 34
## A altura lida tem um pequeno erro. Procura o giro que melhor explica todos juntos.
const GIRO_MAXIMO := 1.2
const GIRO_PASSO := 0.2

## O som ja vem sem agudos, entao nao precisa de todas as amostras.
var _pula: int
var _taxa: float

## Pontos da ultima leitura. Passou de Margens.ARCO_NOVO_PONTOS, e arco novo.
var pontos := 0.0
## Quanto os harmonicos da nota mudaram, sozinho. 0 = continuam iguais.
var mexeu := 0.0

var _ondas := PackedFloat32Array()
var _volumes := PackedFloat32Array()
var _antes: Array[Dictionary] = []  # ultimas leituras dos harmonicos
var _niveis: Array[PackedFloat32Array] = []  # um por harmonico, em dB


func _init(taxa: float) -> void:
	_taxa = taxa
	_pula = maxi(1, int(taxa / 14700.0))
	zerar()


## Esquece a nota anterior.
func zerar() -> void:
	pontos = 0.0
	mexeu = 0.0
	_ondas.clear()
	_volumes.clear()
	_antes.clear()
	_niveis.clear()
	for h in HARMONICOS:
		_niveis.append(PackedFloat32Array())


## Olha o fim de x. periodo e o tamanho de um ciclo da nota, em amostras; passo e
## quantas amostras chegaram desde a ultima vez.
## Devolve verdadeiro enquanto a onda estiver desmanchada.
func olhar(x: PackedFloat32Array, periodo: float, volume_db: float, passo: int) -> bool:
	var diferenca := medir_diferenca(x, periodo, _pula)
	_guardar(_ondas, diferenca, MEMORIA_DA_ONDA)
	_guardar(_volumes, volume_db, MEMORIA_DO_VOLUME)
	mexeu = _olhar_harmonicos(x, periodo, passo)
	pontos = 0.0
	if _ondas.size() < MEMORIA_MINIMA:
		return false
	var normal := maxf(_meio(_ondas), PISO)
	var queda := maxf(0.0, _meio(_volumes) - volume_db)
	var onda := log(maxf(diferenca, PISO) / normal) / log(2.0) + Margens.ARCO_NOVO_PESO_DO_VOLUME * queda
	pontos = mexeu + Margens.ARCO_NOVO_PESO_DA_ONDA * clampf(onda, 0.0, 5.0)
	return pontos > Margens.ARCO_NOVO_PONTOS


## Atraso entre o que aconteceu e o fim do trecho olhado, em amostras.
func atraso(periodo: float) -> float:
	return periodo * (CICLOS + 1.0) / 2.0


func _olhar_harmonicos(x: PackedFloat32Array, periodo: float, passo: int) -> float:
	var agora := _medir_harmonicos(x, periodo)
	var forca: PackedFloat32Array = agora.forca
	var forte := 0.0
	for f in forca:
		forte = maxf(forte, f)
	var quedas := PackedFloat32Array()
	for h in forca.size():
		var nivel := 20.0 * log(forca[h] + 1e-6) / log(10.0)
		if _niveis[h].size() >= MEMORIA_MINIMA:
			var normal := _meio(_niveis[h])
			if normal > 20.0 * log(forte + 1e-6) / log(10.0) - 26.0:
				quedas.append(normal - nivel)
		_guardar(_niveis[h], nivel, MEMORIA_DOS_HARMONICOS)
	var queda := maxf(0.0, _meio(quedas)) if not quedas.is_empty() else 0.0
	_antes.append(agora)
	if _antes.size() <= PASSOS_ATRAS:
		return 0.0
	var velha: Dictionary = _antes.pop_front()
	return _quanto_mudou(velha, agora, passo * PASSOS_ATRAS) + Margens.ARCO_NOVO_PESO_DA_QUEDA * queda


## Forca e giro de cada harmonico nos ultimos ciclos, contados do meio do trecho.
func _medir_harmonicos(x: PackedFloat32Array, periodo: float) -> Dictionary:
	var n := int(periodo * CICLOS / _pula)
	var o := x.size() - n * _pula
	var trecho := PackedFloat32Array()
	trecho.resize(n)
	var soma := 0.0
	# janela suave: 0,5 - 0,5 cos, com o cosseno andando por giro
	var gc := cos(TAU / n)
	var gs := sin(TAU / n)
	var c := cos(PI / n)
	var s := sin(PI / n)
	for i in n:
		var janela := 0.5 - 0.5 * c
		trecho[i] = x[o + i * _pula] * janela
		soma += janela
		var t := c * gc - s * gs
		s = s * gc + c * gs
		c = t
	var forca := PackedFloat32Array()
	var real := PackedFloat32Array()
	var imaginario := PackedFloat32Array()
	for h in range(1, HARMONICOS + 1):
		if h * _taxa / periodo > 3400.0:
			break
		var passo := TAU * h * _pula / periodo
		gc = cos(passo)
		gs = sin(passo)
		c = cos(passo * (n - 1) / 2.0)
		s = -sin(passo * (n - 1) / 2.0)
		var a := 0.0
		var b := 0.0
		for v in trecho:
			a += v * c
			b -= v * s
			var t := c * gc - s * gs
			s = s * gc + c * gs
			c = t
		a *= 2.0 / soma
		b *= 2.0 / soma
		real.append(a)
		imaginario.append(b)
		forca.append(sqrt(a * a + b * b))
	return {"forca": forca, "real": real, "imaginario": imaginario, "periodo": periodo}


## Se a nota seguiu, cada harmonico so girou o esperado. Devolve a mudanca do que esta
## no meio: 0 = nada mudou, perto de 1 ou mais = a nota recomecou.
func _quanto_mudou(velha: Dictionary, nova: Dictionary, amostras: int) -> float:
	var giro: float = TAU * amostras * 2.0 / (velha.periodo + nova.periodo)
	var quantos: int = mini(velha.forca.size(), nova.forca.size())
	var forte := 0.0
	for h in quantos:
		forte = maxf(forte, maxf(velha.forca[h], nova.forca[h]))
	if forte <= 0.0:
		return 0.0
	var melhor := INF
	var de := -GIRO_MAXIMO
	while de <= GIRO_MAXIMO + 0.01:
		var mudancas := PackedFloat32Array()
		for h in quantos:
			var f: float = maxf(velha.forca[h], nova.forca[h])
			if f <= forte * FRACO:
				continue
			var c := cos((giro + de) * (h + 1))
			var s := sin((giro + de) * (h + 1))
			var a: float = nova.real[h] * c + nova.imaginario[h] * s - velha.real[h]
			var b: float = nova.imaginario[h] * c - nova.real[h] * s - velha.imaginario[h]
			mudancas.append(sqrt(a * a + b * b) / f)
		melhor = minf(melhor, _meio(mudancas))
		de += GIRO_PASSO
	return melhor


## 0 = os ultimos ciclos sao iguais. 1 = nao tem nada a ver um com o outro.
static func medir_diferenca(x: PackedFloat32Array, periodo: float, pula := 3) -> float:
	var n := int(periodo * CICLOS)
	var de := maxi(1, int(periodo * 0.97) - 1)
	var ate := int(periodo * 1.03) + 2
	var o := x.size() - n
	if o - ate < 0:
		return 0.0
	var fim := x.size()
	var aa := 0.0
	for i in range(o, fim, pula):
		aa += x[i] * x[i]
	if aa <= 0.0:
		return 1.0
	var q := PackedFloat64Array()
	var m := 0
	for salto in range(de, ate + 1):
		var ab := 0.0
		var bb := 0.0
		for i in range(o, fim, pula):
			var b := x[i - salto]
			ab += x[i] * b
			bb += b * b
		q.append(ab / sqrt(aa * bb + 1e-18))
		if q[-1] > q[m]:
			m = q.size() - 1
	var alto := q[m]
	if m > 0 and m < q.size() - 1:
		var k := q[m - 1] + q[m + 1] - 2.0 * alto
		if k < 0.0:
			var desvio := (q[m - 1] - q[m + 1]) / (2.0 * k)
			alto -= k * desvio * desvio / 2.0
	return clampf(1.0 - alto, 0.0, 1.0)


static func _guardar(lista: PackedFloat32Array, valor: float, limite: int) -> void:
	lista.append(valor)
	if lista.size() > limite:
		lista.remove_at(0)


static func _meio(lista: PackedFloat32Array) -> float:
	var ordenada := lista.duplicate()
	ordenada.sort()
	return ordenada[(ordenada.size() - 1) / 2]
