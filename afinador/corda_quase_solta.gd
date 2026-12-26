extends RefCounted
## De 9 a 13 semitons abaixo do tom, tres coisas dao o mesmo numero: a corda quase solta, o arco em
## duas cordas, e a corda ja afinada lida uma oitava abaixo. O jogo nao separa as tres pelo som, e
## apertar corda ja afinada arrebenta. Aqui a tela pede para beliscar. Se o numero continua igual,
## quem decide e o dedo, em passos, e so um deles manda girar.
##
## O jogo nao sabe qual cravelha esta na mao. Por isso o SUBA acaba, com ou sem som, se o numero nao
## sobe. Ha um destes para cada corda: ir a outra e voltar nao zera a conta.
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
	PARE_AQUI,  ## 5: segunda vez sem subir
}

const FAIXA_DE := -1300.0
const FAIXA_ATE := -900.0
## Tantas em MUITO_GRAVE levam ao passo 1.
const BELISCADAS := 3
const SUBA_S := Margens.AFINADOR_SUBA_S
## Subir isto recomeca o tempo do SUBA.
const AVANCO_CENTS := 10.0
## A tentativa em que o numero subiu isto nao conta como falha. Em PARE_AQUI, traz o convite de volta.
const SUBIU_CENTS := 40.0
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
var _falhas := 0
## Ha quanto tempo a tela manda subir, somando as vezes, sem o numero passar de _marca.
var _subindo_ha := 0.0
var _marca := INF
var _comecou_em := INF  # onde o numero estava no comeco da tentativa


## Escolheu esta corda, agora ou de novo.
func abrir() -> void:
	passo = Passo.PARE_AQUI if _volta_em == Passo.PARE_AQUI or passo == Passo.PARE_AQUI else Passo.FORA
	_volta_em = passo


## O som saiu da faixa. de_outra: e o de outra corda, e esta segue como estava. Senao, pode ser esta
## mesma, firme, que era lida uma oitava abaixo: o caminho recomeca.
func sair(de_outra: bool) -> void:
	if passo != Passo.FORA:
		_volta_em = passo
		passo = Passo.FORA
	if _volta_em != Passo.PARE_AQUI and (not de_outra or _volta_em == Passo.MUITO_GRAVE):
		_volta_em = Passo.FORA


## Enter ou clique. So o NAO_SUBIU volta atras.
func responder() -> void:
	match passo:
		Passo.SINTA:
			passo = Passo.PEGUE
		Passo.PEGUE:
			_comecar_a_subir()
		Passo.NAO_SUBIU:
			passo = Passo.SINTA


## A tela mandou subir por este tempo, com ou sem som: a pessoa pode estar girando so pelo dedo.
func mandou(quanto: float) -> void:
	if passo != Passo.SUBA:
		return
	_subindo_ha += quanto
	if _subindo_ha < SUBA_S[_falhas] + (ESPERA_S if _ouvidas.max() >= _marca + AVANCO_CENTS else 0.0):
		return
	_falhas = 0 if _marca - _comecou_em >= SUBIU_CENTS else _falhas + 1
	_subindo_ha = 0.0
	_comecou_em = INF
	passo = Passo.PARE_AQUI if _falhas >= SUBA_S.size() else Passo.NAO_SUBIU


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
		_ouvidas.append(_valor)
		if _ouvidas.size() > OUVE:
			_ouvidas.pop_front()
	_ouvidas[-1] = _valor
	match passo:
		Passo.MUITO_GRAVE:
			if _beliscadas >= BELISCADAS:
				passo = Passo.SINTA
		Passo.SUBA:
			var subiu := _onde() - _marca
			if absf(subiu) >= AVANCO_CENTS:
				_marcar()
				if subiu > 0.0:
					_subindo_ha = 0.0
		Passo.PARE_AQUI:
			var subiu := _onde() - _marca
			if subiu >= SUBIU_CENTS:
				_falhas = 0
				passo = Passo.SINTA
			if subiu >= SUBIU_CENTS or subiu <= -DESCEU_CENTS:
				_marcar()


## Quantas vezes este som ja conta.
func _vezes() -> int:
	return 0 if _soou_ha < VALOR_S else 1 + int((_soou_ha - VALOR_S) / DE_NOVO_S)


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
