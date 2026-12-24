extends RefCounted
## O menu abre com as pecas do design e responde a mouse e teclado.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Menu := preload("res://menu/menu.gd")


func teste_pecas_do_menu_existem(c: Conferidor) -> void:
	var dados := Pecas.dados("res://menu/desenho")
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("res://menu/desenho/%s.png" % camada.imagem), "falta a imagem %s" % camada.imagem)
	for b in Menu.BOTOES:
		c.certo(dados.has("botao_" + b.nome) and dados.has(b.anel), "falta peca do botao " + b.nome)


func teste_movimento_vai_e_volta(c: Conferidor) -> void:
	var a := {"dura": 1.0, "espera": 0.0, "curva": "ease-in-out", "vai_e_volta": true, "sempre": true}
	c.perto(Pecas._ponto(a, 0.25), 0.25, 1e-6, "indo")
	c.perto(Pecas._ponto(a, 1.25), 0.75, 1e-6, "voltando")
	c.perto(Pecas._curva("ease-in-out", 0.5), 0.5, 1e-3, "meio da curva")
	c.perto(Pecas._curva("ease-in-out", 0.25), 0.129, 2e-3, "um quarto da curva")
	var m := Pecas._forma([[0.0, [["rotate", -5.0]]], [1.0, [["rotate", 5.0]]]], "linear", 1.0)
	c.perto(rad_to_deg(m.get_rotation()), 5.0, 1e-3, "giro no fim")


## Precisa da arvore de cenas, entao roda na linha principal.
func na_arvore_setas_enter_e_mouse(c: Conferidor, raiz: Window) -> void:
	var menu: Menu = load("res://menu/menu.tscn").instantiate()
	raiz.add_child(menu)
	var escolhidos := []
	menu.escolheu.connect(func(q): escolhidos.append(q))
	c.igual(_anel(menu), 0, "botao escolhido ao abrir")
	_tecla(raiz, KEY_DOWN)
	c.igual(_anel(menu), 1, "depois da seta para baixo")
	_tecla(raiz, KEY_ENTER)
	_tecla(raiz, KEY_DOWN)
	_tecla(raiz, KEY_DOWN)
	c.igual(_anel(menu), 2, "a seta para no ultimo")
	_tecla(raiz, KEY_ENTER)
	c.igual(escolhidos, ["afinador", "opcoes"], "botoes abertos com Enter")
	menu._areas[0].mouse_entered.emit()
	c.igual(_anel(menu), 0, "ao passar o mouse no Jogar")
	menu.free()


func _anel(menu: Menu) -> int:
	for i in menu._aneis.size():
		if menu._aneis[i].visible:
			return i
	return -1


func _tecla(raiz: Window, qual: Key) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = qual
		e.physical_keycode = qual
		e.pressed = apertada
		raiz.push_input(e)
