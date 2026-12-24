extends Control
## Troca entre as telas do jogo.

const Menu := preload("res://menu/menu.tscn")
const TelaDoAfinador := preload("res://afinador/tela_do_afinador.tscn")

var _tela: Control


func _ready() -> void:
	abrir_menu("jogar")


func abrir_menu(escolhido: String) -> void:
	var menu := Menu.instantiate()
	_trocar(menu)
	menu.escolher(escolhido)
	menu.escolheu.connect(_abrir)


## Jogar e Opcoes esperam as telas delas.
func _abrir(qual: String) -> void:
	if qual == "afinador":
		var tela := TelaDoAfinador.instantiate()
		_trocar(tela)
		tela.saiu.connect(abrir_menu.bind("afinador"))
		tela.terminou.connect(abrir_menu.bind("jogar"))


func _trocar(nova: Control) -> void:
	if _tela:
		_tela.queue_free()
	_tela = nova
	add_child(nova)
