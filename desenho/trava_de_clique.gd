extends Node
## Quando a tela abre, ignora o mouse por um instante: um clique que sobrou da tela anterior
## nao marca nada nesta, nem muda o anel de lugar. Basta por como filho da tela.

const S := 0.3

var aberta_ha := 0.0
## Segura tambem o Enter, para o segundo de dois rapidos nao abrir outra coisa.
var segura_enter := false


func _process(delta: float) -> void:
	# Num quadro travado, os cliques dele so chegam depois.
	aberta_ha += minf(delta, 0.05)


func _input(evento: InputEvent) -> void:
	if aberta_ha < S and (evento is InputEventMouse or segura_enter and evento.is_action("ui_accept")):
		get_viewport().set_input_as_handled()
