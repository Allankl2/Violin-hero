extends "res://pausa/aviso.gd"
## A musica parou porque o jogo nao tem microfone. Volta sozinha quando ele voltar.

signal saiu

const Escolhas := preload("res://desenho/escolhas.gd")
const Microfone := preload("res://microfone/microfone.gd")
const MENU := Rect2(687, 910, 546, 132)
const LINHAS_Y := [500.5, 596.0]
## O que fazer. Um motivo com frase propria entra aqui, pela Causa. Os outros usam a geral.
const O_QUE_FAZER := ["Ligue o microfone ou tire do mudo", "e o jogo volta sozinho"]
const POR_MOTIVO := {}

var _linhas: Array[Letra] = []


func _init() -> void:
	super()
	_escurecer(0.66)
	_peca("sem_microfone")
	_escrever("Sem microfone", 627.9, 373.1, 136.5, FORTE, ESQUERDA)
	for y in LINHAS_Y:
		_linhas.append(_escrever("", 627.9, y, 77.3, CLARA, ESQUERDA))
	_escrever("A música espera. Nada conta como erro.", 627.9, 741.6, 61.4, APAGADA, ESQUERDA)
	_peca("menu")
	_escrever("Menu", 907.7, 996.4, 63.7, CLARA, ESQUERDA)
	var menu := Escolhas.botao("Menu", MENU)
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(saiu.emit)
	add_child(menu)


func mostrar(motivo: Microfone.Entrada.Causa) -> void:
	var frases: Array = POR_MOTIVO.get(motivo, O_QUE_FAZER)
	for i in _linhas.size():
		_linhas[i].texto = frases[i]
	show()
