extends RefCounted
## O caminho do jogo: menu, escolha da musica, tocar e musica completa.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Escolha := preload("res://escolha_da_musica/escolha_da_musica.gd")
const Completa := preload("res://musica_completa/musica_completa.gd")
const Tocar := preload("res://tocar/tela_de_tocar.gd")
const Menu := preload("res://menu/menu.gd")
const Trava := preload("res://desenho/trava_de_clique.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const ARQUIVO := "user://teste_escolha.cfg"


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
	var jogo := _abrir_o_jogo(raiz)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(jogo._tela is Escolha, "Jogar abre a escolha da musica")
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ENTER)
	var tocar: Tocar = jogo._tela
	c.igual(tocar.pasta_da_musica, "res://musicas/ode_a_alegria", "toca a escolhida")
	c.certo(tocar._comecou or tocar._espera_abrir, "comeca, ou espera o microfone")
	c.certo(not tocar.com_nome and tocar.placar.susto == Opcoes.Susto.COMPLETO, "como nas Opcoes")
	# O que se guarda em Opcoes ja vale, e nenhuma musica desfaz.
	jogo._opcoes.guardar_nota(Opcoes.Nota.NOME)
	jogo._opcoes.guardar_susto(Opcoes.Susto.LEVE)
	tocar.acabou.emit(87)
	var completa: Completa = jogo._tela
	c.igual(completa.porcentagem, 87, "a porcentagem da musica")
	Teclado.tecla(raiz, KEY_ENTER)
	tocar = jogo._tela
	c.igual(tocar.pasta_da_musica, "res://musicas/ode_a_alegria", "Tocar de novo abre a mesma musica")
	c.certo(tocar.com_nome and tocar.placar.susto == Opcoes.Susto.LEVE, "ja com o que foi guardado")
	var guardadas := Opcoes.new(ARQUIVO)
	c.igual([guardadas.nota(), guardadas.susto(), guardadas.ultima_musica()], [Opcoes.Nota.NOME, Opcoes.Susto.LEVE, "ode_a_alegria"], "tudo segue no arquivo")
	jogo.free()


func na_arvore_clique_duplo_em_jogar_para_na_escolha(c: Conferidor, raiz: Window) -> void:
	var jogo := _abrir_o_jogo(raiz)
	# Em cima do Jogar, e depois em cima do cartaz do Frere Jacques.
	var onde: Vector2 = jogo._tela.position + Vector2(1400, 250)
	Teclado.clique(raiz, onde)
	Teclado.clique(raiz, onde, true)
	c.certo(jogo._tela is Escolha, "o segundo clique nao abre o cartaz")
	c.igual(jogo._tela._escolhas.escolhido(), 0, "nem marca: Enter abre a ultima musica tocada")
	Teclado.clique(raiz, onde)
	c.certo(jogo._tela is Tocar, "outro clique abre")
	jogo.free()


## Esc pausa, e Menu e o ultimo botao da pausa.
func _sair_da_musica(raiz: Window) -> void:
	for qual in [KEY_ESCAPE, KEY_DOWN, KEY_DOWN, KEY_ENTER]:
		Teclado.tecla(raiz, qual)


## Tudo dentro de um quadro, como quando o jogo trava por um instante.
func na_arvore_a_tela_velha_sai_na_hora(c: Conferidor, raiz: Window) -> void:
	var jogo := _abrir_o_jogo(raiz)
	Teclado.tecla(raiz, KEY_ENTER)
	var escolha: Escolha = jogo._tela
	var abertas := [0]
	escolha.escolheu.connect(func(_pasta: String): abertas[0] += 1)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(abertas[0], 1, "o segundo Enter nao abre a musica de novo")
	var tocar: Tocar = jogo._tela
	c.certo(not escolha.is_inside_tree() and tocar.is_inside_tree(), "so uma tela na arvore")
	_sair_da_musica(raiz)
	c.certo(not tocar.is_inside_tree(), "depois de sair a musica nao chega a acabar")
	c.certo(jogo._tela is Menu, "e volta ao menu")
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(jogo._tela is Menu, "outro Enter logo em seguida nao abre a escolha")
	_soltar_o_enter(jogo)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(jogo._tela is Escolha, "depois de um instante, abre")
	jogo.free()


func _soltar_o_enter(jogo: Node) -> void:
	for filho in jogo._tela.get_children():
		if filho is Trava:
			filho.aberta_ha = Trava.S


func na_arvore_a_escolha_abre_na_ultima_tocada(c: Conferidor, raiz: Window) -> void:
	var jogo := _abrir_o_jogo(raiz)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(jogo._tela._escolhas.escolhido(), 0, "na primeira vez, a Estrelinha")
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ESCAPE)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(jogo._tela._escolhas.escolhido(), 0, "so passar pelo cartaz nao conta")
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ENTER)
	_sair_da_musica(raiz)
	_soltar_o_enter(jogo)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(jogo._tela._escolhas.escolhido(), 1, "a que foi tocada")
	jogo.free()
	# Fechou e abriu o jogo de novo.
	jogo = _abrir_o_jogo(raiz, false)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(jogo._tela._escolhas.escolhido(), 1, "guardada para a proxima abertura")
	jogo.free()
	# Uma musica que nao existe mais.
	Opcoes.new(ARQUIVO).guardar_ultima_musica("saiu_do_jogo")
	jogo = _abrir_o_jogo(raiz, false)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(jogo._tela._escolhas.escolhido(), 0, "musica que nao existe mais")
	jogo.free()


## Com um arquivo de opcoes so do teste.
func _abrir_o_jogo(raiz: Window, do_zero := true) -> Control:
	if do_zero:
		DirAccess.remove_absolute(ARQUIVO)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	if do_zero:
		# Sem a pergunta de antes da primeira musica. Veja teste_antes_da_musica.gd.
		jogo._opcoes.guardar_nota(Opcoes.Nota.NUMERO)
		jogo._opcoes.guardar_susto(Opcoes.Susto.COMPLETO)
	raiz.add_child(jogo)
	return jogo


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
