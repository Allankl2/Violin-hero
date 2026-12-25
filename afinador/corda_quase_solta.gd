extends RefCounted
## De 9 a 13 semitons abaixo do tom, tres coisas dao o mesmo numero: a corda quase solta, o arco em
## duas cordas, e a corda ja afinada lida uma oitava abaixo. O jogo nao separa as tres pelo som, e
## apertar corda ja afinada arrebenta. Aqui a tela pede para beliscar. Se o numero continua igual,
## quem decide e o dedo: a corda mole pode subir, a firme nao.
##
## O jogo nao sabe qual cravelha esta na mao. Por isso o convite para subir acaba, com ou sem som, se o
## numero nao anda, e nao volta enquanto ele estiver no mesmo lugar.
##
## Beliscada e um som novo depois de um silencio. O arco tambem conta.

const Margens := preload("res://ajustes/margens.gd")

enum Passo { FORA, MUITO_GRAVE, NA_DUVIDA }

const FAIXA_DE := -1300.0
const FAIXA_ATE := -900.0
## Tantas em "Muito grave" levam a "Na duvida".
const BELISCADAS := 3
const AVANCO_CENTS := 10.0
## Depois do "Nao gire" a pessoa ja parou, e quem gira devagar andou pouco. Se o numero desceu, a corda
## escorregou.
const SUBIU_CENTS := 5.0
const DESCEU_CENTS := 50.0
## Uma beliscada mal lida nao prova que o numero andou: ele precisa ficar la na seguinte, ou por
## FICA_S do mesmo som. O convite espera a seguinte por mais ESPERA_S.
const FICA_S := 2.0
const ESPERA_S := 3.0
## A beliscada comeca mais aguda. O som dela so vale depois disto.
const COMECO_S := 0.1
## E o valor dela, depois de soar isto.
const VALOR_S := 0.3
## A ultima do convite espera mais: quem gira tocando ainda esta subindo o numero.
const ULTIMA_S := 0.8

var passo := Passo.FORA

var _beliscadas := 0
var _qual := 0  # conta todas, para saber se e outra
var _soou_ha := 0.0
var _valor := 0.0
## As ultimas beliscadas em "Muito grave". O valor do meio delas nao e o de uma mal lida.
var _ouvidas: Array[float] = []
## De onde o numero precisa andar, e ha quanto tempo a tela convida sem ele andar.
var _de := INF
var _convida_ha := 0.0
var _acabou := false
## A beliscada em que o numero apareceu longe, ou -1.
var _mudou_na := -1
var _mudou_ha := 0.0


## Escolheu a corda, ou recomecou.
func recomecar() -> void:
	passo = Passo.FORA
	_de = INF
	_convida_ha = 0.0
	_acabou = false
	_mudou_na = -1


## Convidou, o numero nao andou, e a tela voltou ao "Nao gire".
func acabou() -> bool:
	return passo == Passo.MUITO_GRAVE and _acabou


## O som saiu da faixa. O convite que acabou continua acabado: a pessoa pode ter tocado a do lado.
func sair() -> void:
	passo = Passo.FORA


## O tempo passa tambem sem som: a pessoa pode estar girando so pelo dedo.
func passar(quanto: float) -> void:
	if passo != Passo.NA_DUVIDA:
		return
	_convida_ha += quanto
	if _convida_ha >= Margens.AFINADOR_APERTA_NO_MAXIMO_S + (ESPERA_S if _mudou_na >= 0 else 0.0):
		_parar_de_convidar()


## O som esta na faixa. novo: veio depois de um silencio. vale: quanto tempo a leitura vale.
func ouvir(cents: float, novo: bool, vale: float) -> void:
	if passo == Passo.FORA:
		passo = Passo.MUITO_GRAVE
		_beliscadas = 0
		_ouvidas.clear()
	if novo or _beliscadas == 0 and passo == Passo.MUITO_GRAVE and not _acabou:
		_beliscadas += 1
		_qual += 1
		_soou_ha = 0.0
		_mudou_ha = 0.0
	_valor = cents if _soou_ha == 0.0 else lerpf(_valor, cents, minf(1.0, vale / VALOR_S))
	_soou_ha += vale
	if _soou_ha < VALOR_S:
		return
	if passo == Passo.MUITO_GRAVE and not _acabou:
		if _ouvidas.size() < _beliscadas:
			_ouvidas.append(_valor)
		if _beliscadas >= BELISCADAS:
			_ouvidas.sort()
			_convidar(_ouvidas[_ouvidas.size() / 2])
	elif _mudou(vale):
		if _valor > _de or _acabou and _valor <= _de - DESCEU_CENTS:
			_convidar(_valor)
		_de = _valor
	elif _mudou_na < 0 and passo == Passo.NA_DUVIDA and _beliscadas >= Margens.AFINADOR_NA_DUVIDA_BELISCADAS and _soou_ha >= ULTIMA_S:
		_parar_de_convidar()


## O numero saiu de onde estava, para cima ou para baixo, e ficou la.
func _mudou(vale: float) -> bool:
	if _valor < _de + (SUBIU_CENTS if _acabou else AVANCO_CENTS) and _valor > _de - AVANCO_CENTS:
		_mudou_na = -1
		_mudou_ha = 0.0
		return false
	if _mudou_na < 0:
		_mudou_na = _qual
	_mudou_ha += vale
	return _qual != _mudou_na or _mudou_ha >= FICA_S


## O tempo do convite de antes conta, se o numero e o mesmo.
func _convidar(onde: float) -> void:
	if _de == INF or _acabou or absf(onde - _de) >= AVANCO_CENTS:
		_de = onde
		_convida_ha = 0.0
	passo = Passo.NA_DUVIDA
	_beliscadas = 0
	_acabou = false
	_mudou_na = -1


func _parar_de_convidar() -> void:
	passo = Passo.MUITO_GRAVE
	_acabou = true
	_mudou_na = -1
