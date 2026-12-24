extends Control
## Troca entre as telas do jogo.
##
## As telas sao desenhadas em 1920 x 1080. Em outra proporcao, a cena fica inteira e no
## centro: numa tela mais larga o cenario passa para os lados, e numa mais alta sobra a
## cor do fundo em cima e embaixo.

const Menu := preload("res://menu/menu.tscn")
const TelaDoAfinador := preload("res://afinador/tela_do_afinador.tscn")
const TelaDeTocar := preload("res://tocar/tela_de_tocar.tscn")

const QUADRO := Vector2(1920, 1080)

var _tela: Control


func _ready() -> void:
	get_viewport().size_changed.connect(_centralizar)
	abrir_menu("jogar")


func abrir_menu(escolhido: String) -> void:
	var menu := Menu.instantiate()
	_trocar(menu)
	menu.escolher(escolhido)
	menu.escolheu.connect(_abrir)


## Jogar abre a Estrelinha enquanto a escolha da musica nao existe. Opcoes espera a tela
## dela. No fim da musica volta ao menu, ate a tela de musica completa existir.
func _abrir(qual: String) -> void:
	if qual == "afinador":
		var tela := TelaDoAfinador.instantiate()
		_trocar(tela)
		tela.saiu.connect(abrir_menu.bind("afinador"))
		tela.terminou.connect(abrir_menu.bind("jogar"))
	elif qual == "jogar":
		var tela := TelaDeTocar.instantiate()
		_trocar(tela)
		tela.saiu.connect(abrir_menu.bind("jogar"))
		tela.acabou.connect(func(_porcentagem: int): abrir_menu("jogar"))
		tela.comecar()


func _trocar(nova: Control) -> void:
	if _tela:
		_tela.queue_free()
	_tela = nova
	add_child(nova)
	_centralizar()


func _centralizar() -> void:
	_tela.set_anchors_preset(PRESET_TOP_LEFT)
	_tela.size = QUADRO
	_tela.position = (get_viewport_rect().size - QUADRO) / 2.0
