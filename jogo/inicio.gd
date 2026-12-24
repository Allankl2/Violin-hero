extends Control
## Troca entre as telas do jogo.

const Menu := preload("res://menu/menu.tscn")

var _tela: Control


func _ready() -> void:
	abrir_menu("jogar")


func abrir_menu(escolhido: String) -> void:
	var menu := Menu.instantiate()
	_trocar(menu)
	menu.escolher(escolhido)


func _trocar(nova: Control) -> void:
	if _tela:
		_tela.queue_free()
	_tela = nova
	add_child(nova)
