extends Control
## Botoes de uma tela: mouse, setas e Enter. Um anel branco marca o escolhido.

signal apertou(qual: int)

const CLIQUE := preload("res://desenho/som/clique.wav")

## Botoes lado a lado: escolhe com as setas para os lados, e nao para cima e para baixo.
var deitado := false
var areas: Array[Button] = []
var aneis: Array[Node2D] = []

## O que a tela deixou escolhido, e se alguem ja clicou nela.
var _de_inicio := -1
var _clicada := false


## Area em que o mouse conta, em pontos de 1920 x 1080, e o anel de quando esta escolhido.
func por(nome: String, onde: Rect2, anel: Node2D) -> void:
	var qual := areas.size()
	var area := botao(nome, onde)
	area.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	area.focus_entered.connect(_mostrar_anel.bind(qual))
	# So o mouse andando escolhe. Se a tela abre embaixo dele parado, vale o primeiro.
	area.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion:
			area.grab_focus()
		elif e is InputEventMouseButton and e.pressed:
			# O primeiro clique do clique duplo foi na tela de antes: o anel fica onde estava.
			if e.double_click and not _clicada and _de_inicio >= 0:
				escolher(_de_inicio)
			_clicada = true)
	area.pressed.connect(apertou.emit.bind(qual))
	anel.hide()
	add_child(anel)
	add_child(area)
	areas.append(area)
	aneis.append(anel)
	for i in areas.size():
		var eu := NodePath(".")
		var antes := areas[i].get_path_to(areas[maxi(0, i - 1)])
		var depois := areas[i].get_path_to(areas[mini(qual, i + 1)])
		areas[i].focus_neighbor_left = antes if deitado else eu
		areas[i].focus_neighbor_right = depois if deitado else eu
		areas[i].focus_neighbor_top = eu if deitado else antes
		areas[i].focus_neighbor_bottom = eu if deitado else depois


## Para onde as setas levam a partir deste botao, quando nao e so uma fila.
func vizinhos(qual: int, cima: int, baixo: int, esquerda: int, direita: int) -> void:
	var eu := areas[qual]
	eu.focus_neighbor_top = eu.get_path_to(areas[cima])
	eu.focus_neighbor_bottom = eu.get_path_to(areas[baixo])
	eu.focus_neighbor_left = eu.get_path_to(areas[esquerda])
	eu.focus_neighbor_right = eu.get_path_to(areas[direita])


func escolher(qual: int) -> void:
	_de_inicio = qual
	areas[qual].grab_focus()


func escolhido() -> int:
	for i in aneis.size():
		if aneis[i].visible:
			return i
	return -1


## Botao invisivel, por cima do desenho. Num que troca de tela, o segundo clique do clique
## duplo nao conta: ele cairia no que veio parar embaixo do mouse.
static func botao(nome: String, onde: Rect2, troca_de_tela := true) -> Button:
	var b := Button.new()
	b.flat = true
	b.position = onde.position
	b.size = onde.size
	b.accessibility_name = nome
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_clicar.bind(b))
	if troca_de_tela:
		b.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.double_click:
				b.accept_event())
	return b


## Fora da tela, porque o botao pode fechar a dele.
static func _clicar(b: Button) -> void:
	var som := AudioStreamPlayer.new()
	som.stream = CLIQUE
	som.finished.connect(som.queue_free)
	b.get_tree().root.add_child(som)
	som.play()


func _mostrar_anel(qual: int) -> void:
	for i in aneis.size():
		aneis[i].visible = i == qual
