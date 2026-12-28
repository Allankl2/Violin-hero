extends RefCounted
## De 9 a 13 semitons abaixo do tom, tres coisas dao o mesmo numero: a corda quase solta, o arco em
## duas cordas, e a corda ja afinada lida uma oitava abaixo. O jogo nao separa as tres pelo som, e
## apertar corda ja afinada arrebenta. Aqui a tela pede para beliscar. Se o numero continua igual,
## quem decide e o dedo, em passos, e so um deles manda girar.
##
## O jogo nao sabe qual cravelha esta na mao. Por isso o SUBA acaba, com ou sem som, se o numero nao
## sobe. Quem nao subiu testa a cravelha afrouxando um pouco: se o numero desta corda anda, e ela. Um
## teste so. Ha um destes para cada corda: ir a outra e voltar nao zera a conta.
##
## Beliscada e um som novo depois de um silencio. O arco tambem conta.

const Margens := preload("res://ajustes/margens.gd")

enum Passo {
	FORA,
	MUITO_GRAVE,  ## pede para beliscar
	SINTA,  ## 1: a corda esta mole?
	PEGUE,  ## 2: a mao na cravelha acesa
	SUBA,  ## 3: gira
	NAO_SUBIU,  ## 4: confere a cravelha
	TESTE,  ## 5: afrouxa um tiquinho, para ver se o numero anda
	CERTA,  ## 6: andou. Gira de novo
	PARE_AQUI,  ## 7: nao andou, ou nao subiu nem assim
}

const FAIXA_DE := -1300.0
const FAIXA_ATE := -900.0
## Tantas em MUITO_GRAVE levam ao passo 1.
const BELISCADAS := 3
const SUBA_S := Margens.AFINADOR_SUBA_S
## Destes, nem outra corda nem outro som tiram: senao, ir e voltar daria tempo de subir outra vez.
const FICAM := [Passo.NAO_SUBIU, Passo.PARE_AQUI]
## Subir isto recomeca o tempo do SUBA e do CERTA.
const AVANCO_CENTS := 10.0
## O numero subiu isto: a pessoa pode testar de novo. Em PARE_AQUI, traz o convite de volta.
const SUBIU_CENTS := 40.0
## No teste a corda desce: vale o som desta faixa, a ate PULO_CENTS da beliscada anterior. O resto e outra
## corda, e nao conta. Um som comprido so conta outra vez depois de TESTE_DE_NOVO_S.
const TESTE_DE := -1500.0
const TESTE_ATE := -850.0
const PULO_CENTS := 150.0
const TESTE_DE_NOVO_S := 3.0
## De uma leitura para a outra, mais que isto e outro som, mesmo sem silencio no meio.
const SALTO_CENTS := 50.0
## A cravelha escorregou: em PARE_AQUI, a subida passa a contar dali.
const DESCEU_CENTS := 50.0
## Uma beliscada mal lida nao prova que o numero andou: vale o meio das ultimas OUVE. Um som comprido
## conta outra vez a cada DE_NOVO_S. Se so uma subiu, o SUBA espera a seguinte por mais ESPERA_S.
const OUVE := 3
const DE_NOVO_S := 1.0
const ESPERA_S := 3.0
## A beliscada comeca mais aguda. O som dela so vale depois disto.
const COMECO_S := 0.1
## E o valor dela, depois de soar isto.
const VALOR_S := 0.3

var passo := Passo.FORA

## Onde retoma, se o som sai da faixa so porque a pessoa tocou outra corda.
var _volta_em := Passo.FORA
var _beliscadas := 0
var _soou_ha := 0.0
var _valor := 0.0
var _ouvidas: Array[float] = []
## Ja gastou o teste.
var _testou := false
var _testando_ha := 0.0
## Onde o numero estava quando o teste abriu. INF: apagado, e vale a primeira beliscada.
var _partida := INF
## As beliscadas do teste, com a de partida.
var _do_teste: Array[float] = []
var _leu := INF
var _e_ela := false  # o som de agora vale no teste
## Ha quanto tempo a tela manda subir, somando as vezes, sem o numero passar de _marca.
var _subindo_ha := 0.0
var _marca := INF
var _comecou_em := INF  # onde o numero estava no comeco da tentativa


## Escolheu esta corda, agora ou de novo.
func abrir() -> void:
	if passo == Passo.TESTE:
		_parar_de_vez()
	if passo == Passo.FORA:
		passo = _volta_em
	if _testou:
		passo = Passo.PARE_AQUI
	elif not passo in FICAM:
		passo = Passo.FORA
	_volta_em = passo


## O som saiu da faixa. de_outra: e o de outra corda, e esta segue como estava. Senao, pode ser esta
## mesma, firme, que era lida uma oitava abaixo: o caminho recomeca.
func sair(de_outra: bool) -> void:
	if passo != Passo.FORA:
		_volta_em = passo
		passo = Passo.FORA
	if not _volta_em in FICAM and (not de_outra or _volta_em == Passo.MUITO_GRAVE):
		_volta_em = Passo.FORA


## Enter ou clique. aceso: o numero da corda ainda esta na tela.
func responder(aceso: bool) -> void:
	match passo:
		Passo.SINTA:
			passo = Passo.PEGUE
		Passo.PEGUE:
			_comecar_a_subir()
		Passo.NAO_SUBIU:
			passo = Passo.TESTE
			_testou = true
			_testando_ha = 0.0
			_partida = _ouvidas[-1] if aceso else INF
			_do_teste.assign([_partida] if aceso else [])
			_leu = _ouvidas[-1]
			_e_ela = aceso


## A tela mandou girar por este tempo, com ou sem som: a pessoa pode estar girando so pelo dedo.
func mandou(quanto: float) -> void:
	match passo:
		Passo.SUBA:
			_subindo_ha += quanto
			if _subindo_ha >= SUBA_S + (ESPERA_S if _ouvidas.max() >= _marca + AVANCO_CENTS else 0.0):
				_nao_subiu()
		Passo.CERTA:
			_subindo_ha += quanto
			if _subindo_ha >= Margens.AFINADOR_CERTA_S:
				_nao_subiu()
		Passo.TESTE:
			_testando_ha += quanto
			if _testando_ha >= Margens.AFINADOR_TESTE_S:
				_parar_de_vez()


func _nao_subiu() -> void:
	_subindo_ha = 0.0
	_comecou_em = INF
	passo = Passo.PARE_AQUI if _testou else Passo.NAO_SUBIU


func _parar_de_vez() -> void:
	_marcar()
	passo = Passo.PARE_AQUI


## Ate onde a tela pede para baixar.
func baixe_ate() -> float:
	return (_ouvidas[-1] if _partida == INF else _partida) - Margens.AFINADOR_TESTE_CENTS


## Depois do teste a corda pode estar abaixo da faixa, ou no tom de outra: ainda e ela, se nao pulou.
func segue_a_certa(cents: float) -> bool:
	return passo == Passo.CERTA and cents >= TESTE_DE and absf(cents - _ouvidas[-1]) <= PULO_CENTS


## O som durante o teste, na faixa ou fora dela.
func testar(cents: float, novo: bool, vale: float) -> void:
	if novo or absf(cents - _leu) > SALTO_CENTS:
		_soou_ha = 0.0
		_e_ela = absf(cents - _ouvidas[-1]) <= PULO_CENTS
	_leu = cents
	if not _e_ela or cents < TESTE_DE or cents > TESTE_ATE:
		return
	_valor = cents if _soou_ha == 0.0 else lerpf(_valor, cents, minf(1.0, vale / VALOR_S))
	var ouviu := _vezes()
	_soou_ha += vale
	if _vezes() == 0:
		return
	if _vezes() > ouviu or _do_teste.is_empty():
		_do_teste.append(_valor)
		_outra_vez()
	_do_teste[-1] = _valor
	_ouvidas[-1] = _valor
	if _partida == INF:
		_partida = _valor
	var andaram := _do_teste.slice(-Margens.AFINADOR_TESTE_BELISCADAS).map(func(v: float) -> float: return v - _partida)
	if andaram.size() < Margens.AFINADOR_TESTE_BELISCADAS or andaram.min() < Margens.AFINADOR_TESTE_CENTS and andaram.max() > -Margens.AFINADOR_TESTE_CENTS:
		return
	# So as que provaram dizem de onde ela sobe.
	_ouvidas = _ouvidas.slice(-Margens.AFINADOR_TESTE_BELISCADAS)
	_comecou_em = INF
	_marcar()
	_comecou_em = _marca
	_subindo_ha = 0.0
	passo = Passo.CERTA


## O som esta na faixa. novo: veio depois de um silencio. vale: quanto tempo a leitura vale.
func ouvir(cents: float, novo: bool, vale: float) -> void:
	if passo == Passo.FORA:
		novo = true
		passo = _volta_em if _volta_em != Passo.FORA else Passo.MUITO_GRAVE
		if passo == Passo.MUITO_GRAVE:
			_beliscadas = 0
			_ouvidas.clear()
	if novo:
		_beliscadas += 1
		_soou_ha = 0.0
	_valor = cents if _soou_ha == 0.0 else lerpf(_valor, cents, minf(1.0, vale / VALOR_S))
	var ouviu := _vezes()
	_soou_ha += vale
	if _vezes() == 0:
		return
	if _vezes() > ouviu:
		_outra_vez()
	_ouvidas[-1] = _valor
	match passo:
		Passo.MUITO_GRAVE:
			if _beliscadas >= BELISCADAS:
				passo = Passo.SINTA
		Passo.SUBA, Passo.CERTA:
			var subiu := _onde() - _marca
			if absf(subiu) >= AVANCO_CENTS:
				_marcar()
				if subiu > 0.0:
					_subindo_ha = 0.0
				if _marca - _comecou_em >= SUBIU_CENTS:
					_testou = false
		Passo.PARE_AQUI:
			var subiu := _onde() - _marca
			if subiu >= SUBIU_CENTS:
				_testou = false
				passo = Passo.SINTA
			if subiu >= SUBIU_CENTS or subiu <= -DESCEU_CENTS:
				_marcar()


func _outra_vez() -> void:
	_ouvidas.append(_valor)
	if _ouvidas.size() > OUVE:
		_ouvidas.pop_front()


## Quantas vezes este som ja conta.
func _vezes() -> int:
	return 0 if _soou_ha < VALOR_S else 1 + int((_soou_ha - VALOR_S) / (TESTE_DE_NOVO_S if passo == Passo.TESTE else DE_NOVO_S))


## O meio das ultimas beliscadas.
func _onde() -> float:
	var ordem := _ouvidas.duplicate()
	ordem.sort()
	return ordem[ordem.size() / 2]


## O tempo de antes conta, se o numero e o mesmo.
func _comecar_a_subir() -> void:
	if _onde() >= _marca + AVANCO_CENTS:
		_subindo_ha = 0.0
	if _marca == INF or absf(_onde() - _marca) >= AVANCO_CENTS:
		_marcar()
	_comecou_em = minf(_comecou_em, _marca)
	passo = Passo.SUBA


func _marcar() -> void:
	_marca = _onde()
	if _comecou_em != INF:
		_comecou_em = minf(_comecou_em, _marca)
