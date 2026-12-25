extends RefCounted
## Quanto tempo a tela ja mandou apertar sem a corda andar de verdade. Existe porque a conta do
## "Parou" zera quando o som salta: com o arco passeando entre duas cordas, a ordem de apertar
## nunca acabaria, e a corda da cravelha errada arrebenta.
##
## cents aqui e a distancia ate o tom certo: negativo quando falta apertar.

const Margens := preload("res://ajustes/margens.gd")

const TETO_S := Margens.AFINADOR_APERTA_NO_MAXIMO_S
## Andar de verdade: o mesmo som sobe isto. O som de uma corda parada balanca, por isso conta o
## valor do meio de MEIO_S, com som em pelo menos metade dele, e o avanco precisa ficar. A 1
## semitom do tom ou menos, no microafinador, basta andar menos.
const AVANCO_CENTS := 15.0
const AVANCO_PERTO_CENTS := 10.0
const AVANCO_FICA_S := 0.4
const MEIO_S := 1.0
const CONFERE_S := 0.1
## De uma leitura para a outra, mais que isto e outro som.
const SALTO_CENTS := 50.0
## Desceu isto: a cravelha escorregou, e o avanco passa a contar dali.
const ESCORREGOU_CENTS := 30.0
## Depois deste silencio a pessoa pode ter girado sem tocar.
const SILENCIO_S := 0.8
const NO_TOM_S := 0.5

var ha := 0.0
var _antes := INF
var _ouviu_em := -INF
var _ultimas: Array[Vector3] = []  # (tempo, cents, quanto vale)
var _de := INF
var _acima_desde := INF
var _conferiu_em := -INF
var _comecou_em := 0.0
## O mais perto do tom que ja chegou, e quanto era isso quando o tempo zerou.
var _mais_perto := -INF
var _marco := -INF
var _no_tom_desde := -1.0
var _voltou_do_silencio := false
## O som que o arco deixou: onde estava e de onde vinha. Voltando para perto dele, o avanco segue.
var _deixado := Vector2(INF, INF)


func acabou() -> bool:
	return ha >= TETO_S


func recomecar() -> void:
	ha = 0.0
	_mais_perto = -INF
	_marco = -INF
	_soltar()
	_deixado = Vector2(INF, INF)


## O proximo som pode ser de outra corda.
func _soltar() -> void:
	if _de != INF:
		_deixado = Vector2(_antes, _de)
	_antes = INF
	_ultimas.clear()
	_de = INF
	_acima_desde = INF


## A tela mandou girar por este tempo, com som. Afrouxar devolve o tempo.
func mandou(quanto: float, apertar: bool) -> void:
	ha = maxf(0.0, ha + (quanto if apertar else -quanto))


## Um som que vale para a conta: a tela manda girar, ou ja disse "Parou" por ela.
func ouvir(tempo: float, cents: float, vale: float) -> void:
	if tempo - _ouviu_em >= SILENCIO_S:
		_soltar()
		_voltou_do_silencio = true
	_ouviu_em = tempo
	if _antes != INF and absf(cents - _antes) > SALTO_CENTS:
		_soltar()
		_voltou_do_silencio = false
	if _antes == INF and absf(cents - _deixado.x) <= SALTO_CENTS:
		_de = _deixado.y
	if _antes != INF and _antes < 0.0 and cents >= 0.0:
		recomecar()
	_antes = cents
	if _ultimas.is_empty():
		_comecou_em = tempo
	_ultimas.append(Vector3(tempo, cents, vale))
	if tempo - _conferiu_em < CONFERE_S:
		return
	_conferiu_em = tempo
	while _ultimas[0].x < tempo - MEIO_S:
		_ultimas.pop_front()
	var som: float = _ultimas.reduce(func(soma, v): return soma + v.z, 0.0)
	if tempo - _comecou_em < 0.9 * MEIO_S or som < 0.5 * MEIO_S:
		return
	var ordem := _ultimas.map(func(v): return v.y)
	ordem.sort()
	var agora: float = ordem[ordem.size() / 2]
	var avanco := AVANCO_PERTO_CENTS if absf(agora) <= Margens.AFINADOR_PERTO_CENTS else AVANCO_CENTS
	if _voltou_do_silencio:
		_voltou_do_silencio = false
		# Em arcadas curtas cada uma anda pouco: vale a soma, se nunca esteve tao perto.
		if _marco != -INF and -absf(agora) >= maxf(_mais_perto, _marco + avanco):
			ha = 0.0
			_marco = -absf(agora)
	_mais_perto = maxf(_mais_perto, -absf(agora))
	if _marco == -INF:
		_marco = _mais_perto
	if _de == INF:
		_de = agora
	_de = minf(_de, agora + ESCORREGOU_CENTS)
	if agora < _de + avanco:
		_acima_desde = INF
	else:
		_acima_desde = minf(_acima_desde, tempo)
		if tempo - _acima_desde >= AVANCO_FICA_S:
			ha = 0.0
			_marco = _mais_perto
			_de = agora
			_acima_desde = INF


## A tela diz outra coisa. O som de agora nao conta como avanco. no_tom: ela diz "Afinada".
func outro_aviso(tempo: float, no_tom: bool) -> void:
	if not no_tom:
		_no_tom_desde = -1.0
		_soltar()
	elif _no_tom_desde < 0.0:
		_no_tom_desde = tempo
	elif tempo - _no_tom_desde >= NO_TOM_S:
		recomecar()
