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
## O afinador olha as leituras deste tempo para decidir se ouve a corda.
const JANELA_S := 0.5
## O ponteiro mostra o valor do meio das leituras mais novas.
const SUAVIZA_S := 0.35
## Uma corda fica parada na mesma altura. Voz e musica passeiam: por isso so conta como
## corda o som que fica junto, dentro desta faixa, em boa parte do que foi ouvido.
const JUNTAS_CENTS := 30.0
const JUNTAS_S := 0.25
const PARTE_PARA_COMECAR := 0.5
## Depois de comecar, aceita mais som misturado, para nao largar a corda a toa.
const PARTE_PARA_SEGUIR := 0.4
const JUNTAS_SEGUINDO_CENTS := 45.0  # folga para quem gira a cravelha tocando
## Leituras ate esta distancia das que estao juntas entram no valor do meio.
const VIZINHAS_CENTS := 50.0
## Depois deste silencio, volta a ouvir.
const ESQUECE_S := 0.5
## Ao trocar de corda, a anterior ainda soa um pouco. Isso nao e engano da pessoa.
const CORDA_ANTERIOR_S := 1.5
## A tela so muda de novo depois disto, seja qual for a mudanca. Nada no jogo pode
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

var _leituras: Array[Vector3] = []  # (tempo, cents, quanto tempo ela vale)
var _antes := -1.0
var _ouviu_a_corda_em := -10.0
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
	var vale := clampf(tempo - _antes, 0.0, 0.06) if _antes >= 0.0 else 0.0
	_antes = tempo
	if hz_ouvido > 0.0:
		_leituras.append(Vector3(tempo, Notas.cents(hz_ouvido, hz_certo()), vale))
	while not _leituras.is_empty() and _leituras[0].x < tempo - JANELA_S:
		_leituras.pop_front()
	_decidir(tempo)


func _decidir(tempo: float) -> void:
	var ouvido := 0.0
	for l in _leituras:
		ouvido += l.z
	var seguindo := estado in [Estado.GRAVE, Estado.AGUDO, Estado.CERTO]
	var perto := _juntas(true, JUNTAS_SEGUINDO_CENTS if seguindo else JUNTAS_CENTS)
	var parte := PARTE_PARA_SEGUIR if seguindo else PARTE_PARA_COMECAR
	if seguindo and ouvido < JUNTAS_S:
		# Silencio curto, como na troca de arco: a tela espera.
		if tempo - _ouviu_a_corda_em >= ESQUECE_S:
			_fora_da_corda(tempo, ouvido)
	elif perto.y >= ouvido * parte and (seguindo or perto.y >= JUNTAS_S):
		_ouviu_a_corda_em = tempo
		_na_corda(tempo, perto.x)
	elif not seguindo or tempo - _mudou_em >= TROCA_S:
		_fora_da_corda(tempo, ouvido)


## A corda pedida esta soando, a esta distancia da altura certa.
func _na_corda(tempo: float, distancia: float) -> void:
	var margem := Margens.DEIXA_DE_ESTAR_AFINADO_CENTS if estado == Estado.CERTO else Margens.AFINADO_CENTS
	var novo := Estado.CERTO
	if absf(distancia) > margem:
		novo = Estado.GRAVE if distancia < 0.0 else Estado.AGUDO
	if novo != estado:
		if tempo - _mudou_em >= TROCA_S:
			estado = novo
			_mudou_em = tempo
			_certo_desde = tempo
		elif estado == Estado.OUVINDO or estado == Estado.LONGE:
			return
	cents = distancia
	hz = hz_certo() * pow(2.0, cents / 1200.0)
	parece_a_corda = -1
	girar = Girar.NADA
	if estado == Estado.GRAVE:
		girar = Girar.SUBIR
	elif estado == Estado.AGUDO:
		girar = Girar.DESCER
	elif absf(cents) <= margem and tempo - _certo_desde >= Margens.AFINADO_SEGURA_S:
		_trocou_em = tempo
		_mudou_em = tempo
		_corda_pronta()


## Nada, som misturado ou outra corda: a tela volta a ouvir e nao manda girar.
func _fora_da_corda(tempo: float, ouvido: float) -> void:
	if estado != Estado.OUVINDO and estado != Estado.LONGE:
		_mudou_em = tempo
	estado = Estado.OUVINDO
	girar = Girar.NADA
	parece_a_corda = -1
	_certo_desde = -1.0
	cents = 0.0
	hz = 0.0
	var outra := _juntas(false, JUNTAS_CENTS)
	if outra.y < maxf(JUNTAS_S, ouvido * PARTE_PARA_COMECAR) or tempo - _trocou_em < CORDA_ANTERIOR_S:
		return
	estado = Estado.LONGE
	cents = outra.x
	hz = hz_certo() * pow(2.0, cents / 1200.0)
	for i in CORDAS.size():
		if i != corda and absf(Notas.cents(hz, Notas.nota_para_hz(CORDAS[i].nota))) < 100.0:
			parece_a_corda = i


## Acha as leituras que ficam juntas, perto da corda pedida ou longe dela.
## Devolve (valor do meio, em cents; por quanto tempo soaram).
func _juntas(perto: bool, faixa: float) -> Vector2:
	var l := _leituras.filter(func(v): return (absf(v.y) <= Margens.AFINADOR_LONGE_CENTS) == perto)
	if l.is_empty():
		return Vector2.ZERO
	l.sort_custom(func(a, b): return a.y < b.y)
	var melhor := Vector2i.ZERO
	var tempo_melhor := -1.0
	var de := 0
	var soma := 0.0
	for ate in l.size():
		soma += l[ate].z
		while l[ate].y - l[de].y > faixa:
			soma -= l[de].z
			de += 1
		if soma > tempo_melhor:
			tempo_melhor = soma
			melhor = Vector2i(de, ate)
	var meio: float = l[(melhor.x + melhor.y) / 2].y
	var vizinhas := l.filter(func(v): return absf(v.y - meio) <= VIZINHAS_CENTS)
	var novas := vizinhas.filter(func(v): return v.x > _antes - SUAVIZA_S)
	if novas.size() * 3 >= vizinhas.size():
		vizinhas = novas
	return Vector2(vizinhas[vizinhas.size() / 2].y, maxf(tempo_melhor, 0.0))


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
