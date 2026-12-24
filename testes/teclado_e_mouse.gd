extends RefCounted
## Tecla e mouse de mentira, para testar as telas.


static func tecla(raiz: Window, qual: Key) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = qual
		e.physical_keycode = qual
		e.pressed = apertada
		raiz.push_input(e)


static func mouse(raiz: Window, onde: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = onde
	e.global_position = onde
	raiz.push_input(e, true)


static func clique(raiz: Window, onde: Vector2) -> void:
	mouse(raiz, onde)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = onde
		e.global_position = onde
		raiz.push_input(e, true)
