extends RefCounted
## Regras do afinador das quatro cordas. Recebe as leituras do microfone e diz se o som
## esta grave, agudo ou certo, e o que girar. Nao desenha nada.

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")

enum Estado { OUVINDO, GRAVE, AGUDO, CERTO, LONGE, TUDO_AFINADO }
## O que a pessoa faz. SUBIR estica a corda e DESCER afrouxa.
enum Girar { NADA, SUBIR, DESCER }

const CORDAS: Array[Dictionary] = [
	{"nome": "Sol", "nota": 55},
	{"nome": "Ré", "nota": 62},
	{"nome": "Lá", "nota": 69},
	{"nome": "Mi", "nota": 76},
]
## O ponteiro mostra o valor do meio das leituras deste tempo.
const SUAVIZA_S := 0.35
const MINIMO_DE_LEITURAS := 5
## Depois deste silencio, volta a ouvir.
const ESQUECE_S := 0.5
## Ao trocar de corda, a anterior ainda soa um pouco. Isso nao e engano da pessoa.
const CORDA_ANTERIOR_S := 1.5
## Entre grave, agudo e certo, a tela so muda de novo depois disto. Nada no jogo pode
## mudar mais de 3 vezes por segundo.
const TROCA_S := 0.34

var estado := Estado.OUVINDO
var girar := Girar.NADA
## Corda pedida, de 0 (Sol) a 3 (Mi).
var corda := 0
var cents := 0.0
var hz := 0.0
## Em LONGE, a corda que parece estar soando, ou -1.
var parece_a_corda := -1
var prontas: Array[bool] = [false, false, false, false]

var _leituras: Array[Vector2] = []  # (tempo, cents)
var _certo_desde := -1.0
var _trocou_em := -10.0
var _mudou_em := -10.0


func nome_da_corda() -> String:
	return CORDAS[corda].nome


func hz_certo() -> float:
	return Notas.nota_para_hz(CORDAS[corda].nota)


## Vai para uma corda, pela pessoa ou pelo botao de pular.
func escolher_corda(qual: int) -> void:
	corda = clampi(qual, 0, 3)
	_ouvir_de_novo()


func pular() -> void:
	escolher_corda((corda + 1) % 4)


func recomecar() -> void:
	prontas = [false, false, false, false]
	escolher_corda(0)


## Uma leitura do microfone. hz_ouvido = 0 quando nao ha nota. tempo em segundos.
func ler(tempo: float, hz_ouvido: float) -> void:
	if estado == Estado.TUDO_AFINADO:
		return
	if hz_ouvido > 0.0:
		_leituras.append(Vector2(tempo, Notas.cents(hz_ouvido, hz_certo())))
	while not _leituras.is_empty() and _leituras[0].x < tempo - SUAVIZA_S:
		if hz_ouvido <= 0.0 and tempo - _leituras[-1].x < ESQUECE_S:
			break
		_leituras.pop_front()
	if _leituras.is_empty():
		_ouvir_de_novo()
		return
	if hz_ouvido <= 0.0 or _leituras.size() < MINIMO_DE_LEITURAS:
		return
	_decidir(tempo)


func _decidir(tempo: float) -> void:
	var valores := PackedFloat32Array()
	for l in _leituras:
		valores.append(l.y)
	valores.sort()
	cents = valores[valores.size() / 2]
	hz = hz_certo() * pow(2.0, cents / 1200.0)
	parece_a_corda = -1
	girar = Girar.NADA
	if absf(cents) > Margens.AFINADOR_LONGE_CENTS:
		if tempo - _trocou_em < CORDA_ANTERIOR_S:
			estado = Estado.OUVINDO
			return
		estado = Estado.LONGE
		_certo_desde = -1.0
		for i in CORDAS.size():
			if i != corda and absf(Notas.cents(hz, Notas.nota_para_hz(CORDAS[i].nota))) < 100.0:
				parece_a_corda = i
		return
	var margem := Margens.DEIXA_DE_ESTAR_AFINADO_CENTS if estado == Estado.CERTO else Margens.AFINADO_CENTS
	var novo := Estado.CERTO
	if absf(cents) > margem:
		novo = Estado.GRAVE if cents < 0.0 else Estado.AGUDO
	if novo != estado:
		if estado in [Estado.GRAVE, Estado.AGUDO, Estado.CERTO] and tempo - _mudou_em < TROCA_S:
			novo = estado
		else:
			_mudou_em = tempo
			_certo_desde = tempo
	estado = novo
	if estado == Estado.CERTO:
		if absf(cents) <= margem and tempo - _certo_desde >= Margens.AFINADO_SEGURA_S:
			_corda_pronta()
			_trocou_em = tempo
		return
	girar = Girar.SUBIR if estado == Estado.GRAVE else Girar.DESCER


## Corda que vem depois desta, ou -1 se esta for a ultima que falta.
func proxima() -> int:
	for passo in range(1, 4):
		var i := (corda + passo) % 4
		if not prontas[i]:
			return i
	return -1


func _corda_pronta() -> void:
	prontas[corda] = true
	var i := proxima()
	if i >= 0:
		escolher_corda(i)
		return
	_leituras.clear()
	estado = Estado.TUDO_AFINADO
	girar = Girar.NADA


func _ouvir_de_novo() -> void:
	_leituras.clear()
	estado = Estado.OUVINDO
	girar = Girar.NADA
	parece_a_corda = -1
	_certo_desde = -1.0
	cents = 0.0
	hz = 0.0
