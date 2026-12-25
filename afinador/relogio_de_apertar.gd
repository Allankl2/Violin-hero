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
const ESCORREGA_ATE_CENTS := Margens.AFINADOR_CONFIRMA_CENTS
## Depois deste silencio a pessoa pode ter girado sem tocar.
const SILENCIO_S := 0.8
const NO_TOM_S := 0.5
## Um toque curto, beliscado ou de arco, tambem tem um valor: o do meio deste comeco dele, que ja vem
## de um quarto de segundo de som. Um toque se compara com os de antes.
const TOQUE_S := 0.15
## Silencio que separa um toque do outro.
const ENTRE_TOQUES_S := 0.4
## Um toque volta a menos disto do valor de outro, depois de GIROU_S mandando girar, com um terceiro no
## meio em outro lugar: sao duas cordas, e a que ficou parada pode ser a escolhida.
const MESMO_LUGAR_CENTS := 10.0
const OUTRO_LUGAR_CENTS := 20.0
const GIROU_S := 1.0
## Quem gira devagar anda bem mais que PARADA_CENTS_POR_S, contando so o tempo com som, depois de um
## instante para ver a tela.
const PARADA_S := 0.7
const PARADA_CENTS_POR_S := 5.0
const REAGE_S := 0.3
const SOBE_SEGUIDOS := 4
const SOBE_CENTS := 5.0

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
## O comeco do toque depois de um silencio, e se ja foi comparado.
var _toque: Array[float] = []
var _toque_ha := 0.0
var _tocou_em := -INF
var _comparou := true
var _valores: Array[Vector2] = []  # (cents, _mandou_ha) dos ultimos toques
var _mandou_ha := 0.0
var _duas_cordas := false
var _valor_antes := INF
var _toque_antes := INF
## Bate com outra corda solta: pode ser so o arco encostando nela.
var _toque_solto := false
## O som que o arco deixou: onde estava e de onde vinha. Voltando para perto dele, o avanco segue.
var _deixado := Vector2(INF, INF)


func acabou() -> bool:
	return ha >= TETO_S


func recomecar() -> void:
	ha = 0.0
	_mais_perto = -INF
	_marco = -INF
	_valores.clear()
	_duas_cordas = false
	_valor_antes = INF
	_toque_antes = INF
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
	_mandou_ha += quanto
	if not apertar:
		# A propria corda desce, e pode voltar a um valor de antes.
		_valores.clear()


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
	_comparar_o_toque()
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
	var avanco := _avanco(agora)
	if _voltou_do_silencio:
		_voltou_do_silencio = false
		_comparar(agora)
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


## Todo som, antes de a tela decidir o que diz. O toque so conta em ouvir(), se for desta corda.
## Verdadeiro uma vez, quando a cravelha escorregou.
func tocou(tempo: float, cents: float, vale: float, solta: bool) -> bool:
	if tempo - _tocou_em >= ENTRE_TOQUES_S:
		if not _comparou and not _toque_solto and _toque_ha >= TOQUE_S:
			# A tela dizia outra coisa. Nao conta como avanco, mas mostra que sao duas cordas.
			_valor_antes = _valor_do_toque()
			_ver_se_sao_duas(_valor_antes)
		_toque.clear()
		_toque_ha = 0.0
		_comparou = false
	elif not _toque.is_empty() and absf(cents - _toque[-1]) > SALTO_CENTS:
		_comparou = true
	_tocou_em = tempo
	_toque_solto = solta
	if _toque_ha >= TOQUE_S:
		return false
	_toque.append(cents)
	_toque_ha += vale
	return _toque_ha >= TOQUE_S and not solta and _escorregou(_valor_do_toque())


func _comparar_o_toque() -> void:
	if not _comparou and _toque_ha >= TOQUE_S:
		_comparou = true
		var valor := _valor_do_toque()
		if not _toque_solto:
			_ver_se_sao_duas(valor)
		# Dois toques seguidos: um so pode ser a corda do lado, que alguem girou.
		if not _duas_cordas and -absf(_valor_antes) >= _marco + _avanco(valor):
			_comparar(valor)
		_valor_antes = valor
		_mais_perto = maxf(_mais_perto, -absf(valor))
		if _marco == -INF:
			_marco = _mais_perto


## Dois toques seguidos bem abaixo de onde a corda ja esteve: a cravelha escorregou, e o avanco conta
## dali. Mais abaixo que ESCORREGA_ATE_CENTS pode ser a corda do lado.
func _escorregou(valor: float) -> bool:
	var antes := _toque_antes
	_toque_antes = valor
	var caiu := minf(valor, antes)
	if _duas_cordas or maxf(valor, antes) > _mais_perto - ESCORREGOU_CENTS or caiu < -ESCORREGA_ATE_CENTS or _estava_parada():
		return false
	_mais_perto = caiu
	_marco = caiu
	# Subindo de novo, ela passa pelos mesmos valores.
	_valores.clear()
	return true


## Antes de cair, dois toques no mesmo lugar com a tela mandando girar entre eles: nao e a corda da
## cravelha na mao, e o som mais baixo e o da outra.
func _estava_parada() -> bool:
	for i in _valores.size() - 1:
		for j in range(i + 1, _valores.size() - 1):
			var mandou_ha := _valores[j].y - _valores[i].y
			if mandou_ha >= PARADA_S and absf(_valores[i].x - _valores[j].x) <= minf(MESMO_LUGAR_CENTS, PARADA_CENTS_POR_S * (mandou_ha - REAGE_S)):
				return true
	return false


func _valor_do_toque() -> float:
	var ordem := _toque.duplicate()
	ordem.sort()
	return ordem[ordem.size() / 2]


func _ver_se_sao_duas(valor: float) -> void:
	var saiu := false
	for i in range(_valores.size() - 1, -1, -1):
		if absf(_valores[i].x - valor) > OUTRO_LUGAR_CENTS:
			saiu = true
		elif saiu and absf(_valores[i].x - valor) <= MESMO_LUGAR_CENTS and _mandou_ha - _valores[i].y >= GIROU_S:
			_duas_cordas = true
	if _valores and _mandou_ha - _valores[-1].y < REAGE_S and absf(_valores[-1].x - valor) <= MESMO_LUGAR_CENTS:
		return  # quase nada mandou girar desde o de antes: nao diz nada novo
	_valores.append(Vector2(valor, _mandou_ha))
	if _so_sobe():
		_duas_cordas = false
	if _valores.size() > 12:
		_valores.pop_front()


## Os ultimos SOBE_SEGUIDOS toques, cada um um pouco acima do de antes: quem parecia parada anda.
func _so_sobe() -> bool:
	if _valores.size() < SOBE_SEGUIDOS:
		return false
	for i in range(_valores.size() - SOBE_SEGUIDOS + 1, _valores.size()):
		var subiu := _valores[i].x - _valores[i - 1].x
		if subiu < SOBE_CENTS or subiu > SALTO_CENTS:
			return false
	return true


static func _avanco(cents: float) -> float:
	return AVANCO_PERTO_CENTS if absf(cents) <= Margens.AFINADOR_PERTO_CENTS else AVANCO_CENTS


## Em toques curtos cada um anda pouco: vale a soma, se nunca esteve tao perto. Um som de outra corda
## so passa aqui uma vez.
func _comparar(cents: float) -> void:
	if _marco != -INF and -absf(cents) >= maxf(_mais_perto, _marco + _avanco(cents)):
		ha = 0.0
		_marco = -absf(cents)


## A tela diz outra coisa. O som de agora nao conta como avanco. no_tom: ela diz "Afinada".
func outro_aviso(tempo: float, no_tom: bool) -> void:
	if not no_tom:
		_no_tom_desde = -1.0
		_soltar()
	elif _no_tom_desde < 0.0:
		_no_tom_desde = tempo
	elif tempo - _no_tom_desde >= NO_TOM_S:
		recomecar()
