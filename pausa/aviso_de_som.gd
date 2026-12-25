extends "res://pausa/aviso.gd"
## A musica parou porque o microfone ouve ela alta demais, ou porque nao ouviu o violino. Volta
## sozinha, sem tecla.

signal saiu

const Escolhas := preload("res://desenho/escolhas.gd")
const BarraDeSom := preload("res://opcoes/barra_de_som.gd")
const TEXTO_X := 627.9
const MENU := Rect2(687, 910, 546, 132)
const BARRA_APAGADA := Color("494948")

enum Qual { CADE_O_FONE, BAIXE_A_CAIXA, NAO_OUVI }

const DIZ := {
	Qual.CADE_O_FONE: ["cade_o_fone", "Cadê o fone?", "O microfone ouve a música.", "Ponha o fone ou baixe o volume"],
	Qual.BAIXE_A_CAIXA: ["baixe_a_caixa", "Baixe a caixa", "O microfone ouve mais a caixa", "do que o teu violino"],
	Qual.NAO_OUVI: ["nao_ouvi", "Não ouço o violino", "Chegue mais perto do microfone", "e toque uma corda"],
}

var qual := Qual.CADE_O_FONE

var _cartoes := {}  # Qual: a peca
var _titulo: Letra
var _linhas: Array[Letra] = []
var _barra := BarraDeSom.criar(7, 273.0, 38.67, 25.0, 732.5, Vector2(31.8, 91.0))


func _init() -> void:
	super()
	_escurecer(0.66)
	for q in DIZ:
		_cartoes[q] = _peca(DIZ[q][0])
	_barra.cor_apagada = BARRA_APAGADA
	add_child(_barra)
	_titulo = _escrever("", TEXTO_X, 373.1, 136.5, FORTE, ESQUERDA)
	for y in [500.5, 596.0]:
		_linhas.append(_escrever("", TEXTO_X, y, 77.3, CLARA, ESQUERDA))
	_escrever("A música espera. Nada conta como erro.", TEXTO_X, 741.6, 61.4, APAGADA, ESQUERDA)
	_peca("menu")
	_escrever("Menu", 907.7, 996.4, 63.7, CLARA, ESQUERDA)
	var botao := Escolhas.botao("Menu", MENU)
	botao.focus_mode = Control.FOCUS_NONE
	botao.pressed.connect(saiu.emit)
	add_child(botao)


func mostrar(qual_: Qual) -> void:
	qual = qual_
	for q in _cartoes:
		_cartoes[q].visible = q == qual
	_titulo.texto = DIZ[qual][1]
	for i in 2:
		_linhas[i].texto = DIZ[qual][2 + i]
	_barra.visible = qual == Qual.NAO_OUVI
	_barra.zerar()
	show()


## nivel vai de 0 a 1. Veja nivel() em microfone.gd.
func ouvindo(nivel: float, delta: float) -> void:
	_barra.mostrar(nivel, delta)
