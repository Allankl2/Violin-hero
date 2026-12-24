extends RefCounted
## Regras do afinador das quatro cordas. Recebe as leituras do microfone e diz o que a
## corda escolhida precisa. Nao desenha nada.
##
## Corda apertada demais arrebenta. So PERTO e LONGE mandam girar: na duvida se o som e da
## corda escolhida, ou se ela e que esta girando, o afinador pergunta.

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")

enum Estado {
	SILENCIO,
	DUAS,  ## duas cordas soando juntas
	OUTRA,  ## o som bate com outra corda solta
	CONFIRMA,  ## longe demais: pode ser outra corda
	CERTO,
	PERTO,  ## gira o microafinador
	LONGE,  ## gira a cravelha
	PAROU,  ## mandou girar e o numero nao mudou
	TUDO,  ## certa, e as outras tres tambem
}
## O que a pessoa faz. SUBIR estica a corda e DESCER afrouxa.
enum Girar { NADA, SUBIR, DESCER }

## "vizinha" e a corda que a pessoa toca para saber se esta na certa.
const CORDAS: Array[Dictionary] = [
	{"nome": "Sol", "nota": 55, "vizinha": 1},
	{"nome": "Ré", "nota": 62, "vizinha": 2},
	{"nome": "Lá", "nota": 69, "vizinha": 1},
	{"nome": "Mi", "nota": 76, "vizinha": 2},
]
const PERTO_CENTS := Margens.AFINADOR_PERTO_CENTS
## A leitura pode errar isto. Na beirada, a duvida ganha: nao manda girar.
const ERRO_CENTS := 2.0
const OUTRA_CENTS := Margens.AFINADOR_OUTRA_CENTS + ERRO_CENTS
const CONFIRMA_CENTS := Margens.AFINADOR_CONFIRMA_CENTS - ERRO_CENTS
## Para voltar atras de um limite, o som passa isto dele. Senao a tela treme na beirada.
const FOLGA_CENTS := 10.0
## Pulo de uma hora para outra: outra corda, e nao esta girando.
const PULO_CENTS := 100.0
## Enquanto a pessoa toca a vizinha para confirmar, a tela nao diz que parece a vizinha.
const VIZINHA_S := 3.0
## Pulo de uma oitava sem parar o som e erro de leitura. Se ficar assim, passa a valer.
const OITAVA_FOLGA_CENTS := 40.0
const OITAVA_S := 1.0
## Girando a corda certa, o numero muda pelo menos isto neste tempo.
const PAROU_S := 6.0
const PAROU_CENTS := 5.0

## O afinador olha as leituras deste tempo para decidir se ouve uma corda.
const JANELA_S := 0.5
## O numero mostra o valor do meio das leituras mais novas.
const SUAVIZA_S := 0.35
## Uma corda fica parada na mesma altura. Voz e musica passeiam: por isso so conta como
## corda o som que fica junto, dentro desta faixa, em boa parte do que foi ouvido.
const JUNTAS_CENTS := 30.0
const JUNTAS_S := 0.25
const PARTE_PARA_COMECAR := 0.5
## Depois de comecar, aceita mais som misturado, para nao largar a corda a toa.
const PARTE_PARA_SEGUIR := 0.4
const JUNTAS_SEGUINDO_CENTS := 45.0
## Quem gira a cravelha tocando muda a altura depressa: vale se o som so anda isto na janela.
const GIRANDO_CENTS := 250.0
## De uma leitura para a seguinte, quem gira anda menos que isto.
const DEGRAU_CENTS := 40.0
## Leituras ate esta distancia das que estao juntas entram no valor do meio.
const VIZINHAS_CENTS := 50.0
## So manda girar depois deste tempo de som, que da para perceber duas cordas juntas.
const GIRA_DEPOIS_S := 0.45
## Depois deste silencio, volta a esperar.
const ESQUECE_S := 0.5
## A tela so muda de novo depois disto, seja qual for a mudanca. Nada no jogo pode
## mudar mais de 3 vezes por segundo.
const TROCA_S := 0.34

var estado := Estado.SILENCIO
var girar := Girar.NADA
## O lado que a tela mostra em PERTO e LONGE. Muda no maximo tres vezes por segundo.
var mandou := Girar.NADA
## Corda escolhida, de 0 (Sol) a 3 (Mi). -1 antes de escolher.
var corda := -1
## Distancia ate a altura certa, do som mostrado.
var cents := 0.0
## O som mostrado. Fica depois do silencio. Zero se nunca ouviu nada.
var hz := 0.0
## Esta soando agora. Falso: hz e o ultimo som.
var soando := false
## Em OUTRA, a corda que parece estar soando, ou -1.
var parece_a_corda := -1
var prontas: Array[bool] = [false, false, false, false]

var _leituras: Array[Vector3] = []  # (tempo, nota, quanto tempo ela vale)
var _antes := -1.0
var _ouviu_em := -10.0
var _som_desde := -1.0
var _certo_desde := -1.0
var _mudou_em := -10.0
var _oitava_desde := -1.0
var _nota := -1.0  # do som mostrado, em meios-tons
var _confirmadas: Array[bool] = [false, false, false, false]
var _apertou_enter: Array[bool] = [false, false, false, false]
## Distancia em que a corda escolhida soou por ultimo, para reconhecer que ainda e ela.
var _da_corda := 0.0
var _perguntou := false
var _vizinha_ate := -10.0
var _girar_desde := -1.0
var _girar_de := 0.0


func nome_da_corda() -> String:
	return CORDAS[corda].nome


func nome_da_vizinha() -> String:
	return CORDAS[CORDAS[corda].vizinha].nome


func hz_certo() -> float:
	return Notas.nota_para_hz(CORDAS[corda].nota)


## A pessoa ja sabe que o som e desta corda: nao pergunta de novo.
func confirmada() -> bool:
	return _confirmadas[corda]


func escolher_corda(qual: int) -> void:
	corda = clampi(qual, 0, 3)
	_leituras.clear()
	estado = Estado.SILENCIO
	girar = Girar.NADA
	mandou = Girar.NADA
	parece_a_corda = -1
	soando = false
	cents = _cents(_nota) if _nota >= 0.0 else 0.0
	_som_desde = -1.0
	_certo_desde = -1.0
	_oitava_desde = -1.0
	_perguntou = false
	_vizinha_ate = -10.0
	_girar_desde = -1.0


## Enter: a pessoa diz que o som e da corda escolhida.
func confirmar() -> void:
	if not estado in [Estado.CONFIRMA, Estado.LONGE]:
		return
	_confirmadas[corda] = true
	_apertou_enter[corda] = true
	if _antes >= _vizinha_ate:
		_da_corda = cents
	_vizinha_ate = -10.0


func recomecar() -> void:
	prontas = [false, false, false, false]
	_confirmadas = [false, false, false, false]
	_apertou_enter = [false, false, false, false]
	_nota = -1.0
	hz = 0.0
	escolher_corda(0)
	corda = -1


## Uma leitura do microfone. hz_ouvido = 0 quando nao ha nota. tempo em segundos.
func ler(tempo: float, hz_ouvido: float, duas := false) -> void:
	var vale := clampf(tempo - _antes, 0.0, 0.06) if _antes >= 0.0 else 0.0
	_antes = tempo
	if duas:
		_leituras.clear()
		_ouviu_em = tempo
		soando = false
		_oitava_desde = -1.0
		if corda >= 0:
			_ir(Estado.DUAS, tempo)
		return
	if hz_ouvido > 0.0:
		_leituras.append(Vector3(tempo, Notas.hz_para_nota(hz_ouvido), vale))
	while not _leituras.is_empty() and _leituras[0].x < tempo - JANELA_S:
		_leituras.pop_front()
	var nota := _nota_que_soa(tempo)
	if nota >= 0.0:
		_ouviu_em = tempo
		_com_som(tempo, nota)
	elif tempo - _ouviu_em >= ESQUECE_S:
		# Silencio curto, como na troca de arco: a tela espera.
		soando = false
		_som_desde = -1.0
		_certo_desde = -1.0
		if corda >= 0 and estado != Estado.TUDO:
			_ir(Estado.SILENCIO, tempo)


func _com_som(tempo: float, nota: float) -> void:
	if _som_desde < 0.0:
		_som_desde = tempo - JUNTAS_S
	if soando and absf(absf(nota - _nota) * 100.0 - 1200.0) < OITAVA_FOLGA_CENTS:
		if _oitava_desde < 0.0:
			_oitava_desde = tempo
		if tempo - _oitava_desde < OITAVA_S:
			return
	_oitava_desde = -1.0
	var girando := soando and _deslizou()
	_nota = nota
	hz = Notas.nota_para_hz(nota)
	soando = true
	if corda < 0:
		return
	cents = _cents(nota)
	if _perguntou and not _confirmadas[corda] and not girando and absf(cents - _da_corda) > PULO_CENTS:
		# O numero mudou de uma hora para outra: a pessoa tocou a vizinha.
		_confirmadas[corda] = true
		_vizinha_ate = tempo + VIZINHA_S
	_ir(_qual(tempo), tempo)
	if estado == Estado.CERTO and not prontas[corda] and tempo - _certo_desde >= Margens.AFINADO_SEGURA_S:
		prontas[corda] = true
		if not false in prontas:
			_ir(Estado.TUDO, tempo)


## O que o som pede. A ordem importa: primeiro o que proibe girar.
func _qual(tempo: float) -> Estado:
	var a := absf(cents)
	parece_a_corda = -1
	if tempo < _vizinha_ate:
		# A vizinha nunca soa tao perto: esta e a corda escolhida.
		if a > PERTO_CENTS and absf(cents - _da_corda) > PULO_CENTS:
			return Estado.CONFIRMA
		_vizinha_ate = -10.0
	for i in CORDAS.size():
		if i != corda and absf(_nota - CORDAS[i].nota) * 100.0 <= _ate(OUTRA_CENTS, Estado.OUTRA):
			parece_a_corda = i
			return Estado.OUTRA
	if a > CONFIRMA_CENTS - (FOLGA_CENTS if estado == Estado.CONFIRMA else 0.0) and not _sabe_que_e_ela():
		return Estado.CONFIRMA
	var margem := Margens.DEIXA_DE_ESTAR_AFINADO_CENTS if estado in [Estado.CERTO, Estado.TUDO] else Margens.AFINADO_CENTS
	if a <= margem:
		return Estado.CERTO if false in prontas else Estado.TUDO
	if a <= PERTO_CENTS:
		_confirmadas[corda] = true
	if tempo - _som_desde < GIRA_DEPOIS_S:
		return Estado.SILENCIO if estado == Estado.DUAS else estado
	if _parou(tempo):
		return Estado.PAROU
	return Estado.PERTO if a <= _ate(PERTO_CENTS, Estado.PERTO) else Estado.LONGE


func _ate(limite: float, dentro: Estado) -> float:
	return limite + (FOLGA_CENTS if estado == dentro else 0.0)


## A mais de 6 meios-tons, so gira se a pessoa confirmou e o som ainda e o que ela confirmou.
func _sabe_que_e_ela() -> bool:
	var andou := absf(cents - _da_corda)
	if _apertou_enter[corda]:
		# Uma oitava de diferenca e o ouvido do jogo que errou.
		return absf(andou - 1200.0) > PULO_CENTS
	return _confirmadas[corda] and andou <= PULO_CENTS


func _parou(tempo: float) -> bool:
	if _girar_desde < 0.0 or absf(cents - _girar_de) >= PAROU_CENTS:
		_girar_desde = tempo
		_girar_de = cents
	return tempo - _girar_desde >= PAROU_S


func _ir(novo: Estado, tempo: float) -> void:
	var manda := Girar.NADA
	if novo in [Estado.PERTO, Estado.LONGE]:
		manda = Girar.SUBIR if cents < 0.0 else Girar.DESCER
	if tempo - _mudou_em < TROCA_S and (novo != estado or (manda != mandou and mandou != Girar.NADA)):
		# So manda girar pelo som de agora: enquanto a tela espera para trocar, nao manda.
		girar = Girar.NADA
		return
	if novo != estado or manda != mandou:
		if novo in [Estado.CERTO, Estado.TUDO] and not estado in [Estado.CERTO, Estado.TUDO]:
			_certo_desde = tempo
		estado = novo
		mandou = manda
		_mudou_em = tempo
	girar = manda
	if tempo >= _vizinha_ate:
		if estado in [Estado.PERTO, Estado.LONGE]:
			_da_corda = cents
			_perguntou = estado == Estado.LONGE
		elif estado == Estado.CONFIRMA and not _apertou_enter[corda]:
			_da_corda = cents
			_perguntou = true
			_confirmadas[corda] = false
	if not estado in [Estado.PERTO, Estado.LONGE, Estado.PAROU, Estado.SILENCIO]:
		_girar_desde = -1.0


func _cents(nota: float) -> float:
	return (nota - CORDAS[corda].nota) * 100.0


## A nota que fica parada nas ultimas leituras, em meios-tons, ou -1.
func _nota_que_soa(tempo: float) -> float:
	var ouvido := 0.0
	for l in _leituras:
		ouvido += l.z
	if ouvido < JUNTAS_S:
		return -1.0
	var juntas := _juntas(JUNTAS_SEGUINDO_CENTS if soando else JUNTAS_CENTS)
	if juntas.y >= maxf(JUNTAS_S, ouvido * PARTE_PARA_COMECAR) or (soando and juntas.y >= ouvido * PARTE_PARA_SEGUIR):
		return juntas.x
	if soando and tempo - _ouviu_em < ESQUECE_S:
		var notas := _leituras.map(func(l): return l.y)
		if (notas.max() - notas.min()) * 100.0 <= GIRANDO_CENTS:
			return _leituras[-1].y
	return -1.0


## O som foi de uma altura a outra passando pelo meio, como quem gira a cravelha tocando.
func _deslizou() -> bool:
	var notas := _leituras.map(func(l): return l.y)
	if _nota < notas.min() or _nota > notas.max():
		return false
	for i in range(1, _leituras.size()):
		if absf(_leituras[i].y - _leituras[i - 1].y) * 100.0 > DEGRAU_CENTS:
			return false
	return true


## Acha as leituras que ficam juntas. Devolve (nota do meio; por quanto tempo soaram).
func _juntas(faixa: float) -> Vector2:
	var l := _leituras.duplicate()
	l.sort_custom(func(a, b): return a.y < b.y)
	var melhor := Vector2i.ZERO
	var tempo_melhor := -1.0
	var de := 0
	var soma := 0.0
	for ate in l.size():
		soma += l[ate].z
		while (l[ate].y - l[de].y) * 100.0 > faixa:
			soma -= l[de].z
			de += 1
		if soma > tempo_melhor:
			tempo_melhor = soma
			melhor = Vector2i(de, ate)
	var meio: float = l[(melhor.x + melhor.y) / 2].y
	var vizinhas := l.filter(func(v): return absf(v.y - meio) * 100.0 <= VIZINHAS_CENTS)
	var novas := vizinhas.filter(func(v): return v.x > _antes - SUAVIZA_S)
	if novas.size() * 3 >= vizinhas.size():
		vizinhas = novas
	return Vector2(vizinhas[vizinhas.size() / 2].y, maxf(tempo_melhor, 0.0))
