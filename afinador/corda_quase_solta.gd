extends RefCounted
## De 9 a 13 semitons abaixo do tom, tres coisas dao o mesmo numero: a corda quase solta, o arco em
## duas cordas, e a corda ja afinada lida uma oitava abaixo. O jogo nao separa as tres pelo som, e
## apertar corda ja afinada arrebenta. Aqui a tela pede para beliscar. Se o numero continua igual,
## quem decide e o dedo: a corda mole pode subir, a firme nao.
##
## Beliscada e um som novo depois de um silencio. O arco tambem conta.

const Margens := preload("res://ajustes/margens.gd")

enum Passo { FORA, MUITO_GRAVE, NA_DUVIDA }

const FAIXA_DE := -1300.0
const FAIXA_ATE := -900.0
## Tantas em "Muito grave" levam a "Na duvida".
const BELISCADAS := 3
const AVANCO_CENTS := 10.0
## A beliscada comeca mais aguda. O som dela so vale depois disto.
const COMECO_S := 0.1
## E o valor dela, depois de soar isto.
const VALOR_S := 0.3

var passo := Passo.FORA

var _beliscadas := 0
var _soou_ha := 0.0
var _soma := 0.0
## De onde o numero precisa avancar.
var _de := -INF


func sair() -> void:
	passo = Passo.FORA


## O som esta na faixa. novo: veio depois de um silencio. vale: quanto tempo a leitura vale.
func ouvir(cents: float, novo: bool, vale: float) -> void:
	if passo == Passo.FORA:
		_comecar(Passo.MUITO_GRAVE, cents)
		_beliscadas = 1
	elif novo:
		_beliscadas += 1
		_soou_ha = 0.0
		_soma = 0.0
	_soou_ha += vale
	_soma += cents * vale
	if _soou_ha < VALOR_S:
		return
	var valor := _soma / _soou_ha
	if passo == Passo.NA_DUVIDA and valor >= _de + AVANCO_CENTS:
		_de = valor
		_beliscadas = 0
	elif passo == Passo.NA_DUVIDA and valor < _de - AVANCO_CENTS:
		# Uma beliscada lida aguda demais nao vira a marca que a corda teria de passar.
		_de = valor
	elif passo == Passo.MUITO_GRAVE and _beliscadas >= BELISCADAS:
		_comecar(Passo.NA_DUVIDA, valor)
	elif passo == Passo.NA_DUVIDA and _beliscadas >= Margens.AFINADOR_NA_DUVIDA_BELISCADAS:
		_comecar(Passo.MUITO_GRAVE, valor)


func _comecar(qual: Passo, cents: float) -> void:
	passo = qual
	_beliscadas = 0
	_soou_ha = 0.0
	_soma = 0.0
	_de = cents
