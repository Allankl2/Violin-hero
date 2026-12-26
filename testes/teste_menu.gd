extends RefCounted
## O menu abre com as pecas do design e responde a mouse e teclado.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Menu := preload("res://menu/menu.gd")


func teste_pecas_do_menu_existem(c: Conferidor) -> void:
	var dados := Pecas.dados("res://menu/desenho")
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("res://menu/desenho/%s.png" % camada.imagem), "falta a imagem %s" % camada.imagem)
	for b in Menu.BOTOES:
		c.certo(dados.has("botao_" + b.nome) and dados.has(b.anel), "falta peca do botao " + b.nome)


## Medir uma frase nao pode deixar na memoria as letras no tamanho enorme da medida.
func na_arvore_medir_a_letra_nao_ocupa_memoria(c: Conferidor, _raiz: Window) -> void:
	var antes := Letra.largura("Menu", 100.0)
	c.perto(antes, 214.4, 1.0, "largura de Menu")
	Letra._limpar()
	c.igual(Letra.FONTE.get_size_cache_list(0).has(Vector2i(Letra.MEDIDA, 0)), false, "imagens guardadas")
	c.perto(Letra.largura("Menu", 100.0), antes, 1e-6, "a mesma largura depois")
	c.igual(Letra.FONTE.get_size_cache_list(0).has(Vector2i(Letra.MEDIDA, 0)), false, "medir de novo nao desenha de novo")


func na_arvore_placar_nao_mede_na_musica(c: Conferidor, _raiz: Window) -> void:
	Letra.decorar_os_numeros()
	Letra._limpar()
	Letra.largura("12345678900", 100.0)
	c.igual(Letra.FONTE.get_size_cache_list(0).has(Vector2i(Letra.MEDIDA, 0)), false, "numero novo nao desenha nada")


## Medida pelos pares de letras, a frase da a mesma largura que medida inteira.
func na_arvore_largura_igual_a_da_frase_inteira(c: Conferidor, _raiz: Window) -> void:
	for frase in ["", "M", "Antes da primeira música", "AVATAR Ty Wo LT", "ffi fl", "5.550 pontos", "Câmera João - Áudio"]:
		var inteira: float = Letra.FONTE.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, Letra.MEDIDA).x
		c.perto(Letra.largura(frase, Letra.MEDIDA), inteira, 0.01, "largura de '%s'" % frase)
	Letra._limpar()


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
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(_anel(menu), 1, "depois da seta para baixo")
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(_anel(menu), 2, "a seta para no ultimo")
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(escolhidos, ["afinador", "opcoes"], "botoes abertos com Enter")
	Teclado.mouse(raiz, Vector2(1400, 250))
	c.igual(_anel(menu), 0, "ao passar o mouse no Jogar")
	menu.free()


## O clique segue tocando depois de a tela dele fechar, e o tocador some no fim.
func na_arvore_clique_sobrevive_a_tela(c: Conferidor, raiz: Window) -> void:
	var menu: Menu = load("res://menu/menu.tscn").instantiate()
	raiz.add_child(menu)
	menu.escolheu.connect(func(_q): menu.queue_free())
	# Podem sobrar cliques de outro teste, ainda soando.
	var de_antes := raiz.get_children()
	Teclado.tecla(raiz, KEY_ENTER)
	var cliques := raiz.get_children().filter(func(no): return no is AudioStreamPlayer and not no in de_antes)
	c.igual(cliques.size(), 1, "um clique, fora da tela")
	cliques[0].finished.emit()
	c.certo(cliques[0].is_queued_for_deletion(), "some no fim")
	# Na fila, so sairia no fim do quadro: ate la, o Tab dos outros testes acharia os botoes dele.
	menu.free()


func _anel(menu: Menu) -> int:
	return menu._escolhas.escolhido()
