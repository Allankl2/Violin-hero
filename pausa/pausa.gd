extends "res://pausa/aviso.gd"
## A pausa: Continuar, Comecar de novo e Menu. A musica fica como estava, atras de um escuro.

signal continuou
signal de_novo
signal saiu

const Escolhas := preload("res://desenho/escolhas.gd")
const PASTA_DAS_TECLAS := "res://opcoes/desenho"
const DICAS_Y := 932.7
## Teclas de baixo: onde fica cada uma, e a palavra ao lado.
const DICAS := [["cima", 480.7], ["baixo", 539.8, 612.6, "escolher"], ["enter", 830.1, 987.1, "abrir"], ["esc", 1145.2, 1261.2, "continuar"]]

var _escolhas := Escolhas.new()


func _init(musica: String) -> void:
	super()
	_escurecer(0.78)
	_peca("pausa")
	_escrever("Pausa", 960.0, 213.8, 168.3, FORTE)
	_escrever(musica, 960.0, 300.3, 61.4, APAGADA)
	_escrever("Continuar", 1014.6, 492.1, 109.2, Color("121212"))
	_escrever("Começar de novo", 960.0, 687.0, 81.9)
	_escrever("Menu", 960.0, 855.4, 81.9)
	for d in DICAS:
		var tecla := Pecas.criar(PASTA_DAS_TECLAS, "tecla_" + d[0])
		tecla.position = Vector2(d[1], DICAS_Y)
		add_child(tecla)
		if d.size() > 2:
			var dica := _escrever(d[3], d[2], 971.4, 43.2, CLARA, ESQUERDA)
			dica.contorno = 9.1
			dica.cor_do_contorno = Color("101010")
	add_child(_escolhas)
	_escolhas.por("Continuar", Rect2(459.5, 359.4, 1001.0, 186.6), Pecas.criar(PASTA, "anel_continuar"))
	_escolhas.por("Começar de novo", Rect2(459.5, 591.5, 1001.0, 132.0), Pecas.criar(PASTA, "anel_baixo"))
	var de_baixo := Pecas.criar(PASTA, "anel_baixo")
	de_baixo.position.y = 759.8 - 591.5
	_escolhas.por("Menu", Rect2(459.5, 759.8, 1001.0, 132.0), de_baixo)
	_escolhas.apertou.connect(func(qual: int): [continuou, de_novo, saiu][qual].emit())


func abrir() -> void:
	show()
	_escolhas.escolher(0)
