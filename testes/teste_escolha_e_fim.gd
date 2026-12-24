extends RefCounted
## O caminho do jogo: menu, escolha da musica, tocar e musica completa.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Escolha := preload("res://escolha_da_musica/escolha_da_musica.gd")
const Completa := preload("res://musica_completa/musica_completa.gd")
const Tocar := preload("res://tocar/tela_de_tocar.gd")
const Menu := preload("res://menu/menu.gd")


func teste_pecas_das_duas_telas_existem(c: Conferidor) -> void:
	for pasta in [Escolha.PASTA, Completa.PASTA]:
		var dados := Pecas.dados(pasta)
		for peca in dados:
			for camada in dados[peca]:
				c.certo(ResourceLoader.exists("%s/%s.png" % [pasta, camada.imagem]), "falta a imagem %s" % camada.imagem)


func teste_cada_cartaz_tem_a_sua_musica(c: Conferidor) -> void:
	for m in Escolha.MUSICAS:
		c.certo(ResourceLoader.exists("res://musicas/%s/%s.json" % [m.pasta, m.pasta]), "falta a musica " + m.pasta)


func na_arvore_escolher_com_setas_enter_e_mouse(c: Conferidor, raiz: Window) -> void:
	var tela: Escolha = load("res://escolha_da_musica/escolha_da_musica.tscn").instantiate()
	raiz.add_child(tela)
	var escolhidas := []
	var saidas := [0]
	tela.escolheu.connect(func(pasta: String): escolhidas.append(pasta.get_file()))
	tela.saiu.connect(func(): saidas[0] += 1)
	c.igual(tela._escolhas.escolhido(), 0, "abre com a primeira")
	Teclado.tecla(raiz, KEY_LEFT)
	c.igual(tela._escolhas.escolhido(), 0, "a seta para na primeira")
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(tela._escolhas.escolhido(), 1, "so as setas para os lados escolhem")
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.mouse(raiz, Vector2(960, 500))
	c.igual(tela._escolhas.escolhido(), 1, "o anel segue o mouse")
	Teclado.clique(raiz, Vector2(200, 900))
	c.igual(escolhidas, ["ode_a_alegria", "frere_jacques", "estrelinha"], "musicas abertas")
	Teclado.tecla(raiz, KEY_ESCAPE)
	Teclado.clique(raiz, Vector2(200, 110))
	c.igual(saidas[0], 2, "Esc e o botao Menu voltam")
	tela.free()


func na_arvore_do_menu_ate_o_fim_da_musica(c: Conferidor, raiz: Window) -> void:
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	raiz.add_child(jogo)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(jogo._tela is Escolha, "Jogar abre a escolha da musica")
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ENTER)
	var tocar: Tocar = jogo._tela
	c.igual(tocar.pasta_da_musica, "res://musicas/ode_a_alegria", "toca a escolhida")
	c.certo(tocar._comecou, "ja com a introducao")
	tocar.acabou.emit(87)
	var completa: Completa = jogo._tela
	c.igual(completa.porcentagem, 87, "a porcentagem da musica")
	Teclado.tecla(raiz, KEY_ENTER)
	tocar = jogo._tela
	c.igual(tocar.pasta_da_musica, "res://musicas/ode_a_alegria", "Tocar de novo abre a mesma musica")
	# Sem a tela de perder, quem perdeu volta ao menu.
	tocar.ja_perdeu = true
	tocar.acabou.emit(10)
	c.certo(jogo._tela is Menu, "quem perdeu nao ve Musica completa")
	jogo.free()


func na_arvore_musica_completa_com_teclado_e_mouse(c: Conferidor, raiz: Window) -> void:
	var tela: Completa = load("res://musica_completa/musica_completa.tscn").instantiate()
	raiz.add_child(tela)
	var pedidos := []
	tela.de_novo.connect(func(): pedidos.append("de novo"))
	tela.saiu.connect(func(): pedidos.append("menu"))
	c.igual(tela._escolhas.escolhido(), 0, "abre com Tocar de novo")
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.clique(raiz, Vector2(1300, 700))
	Teclado.clique(raiz, Vector2(1300, 900))
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual(pedidos, ["de novo", "menu", "de novo", "menu", "menu"], "o que cada um pede")
	tela.free()
