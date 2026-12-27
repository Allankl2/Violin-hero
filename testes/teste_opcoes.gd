extends RefCounted
## Opcoes e a escolha do microfone, com teclado, mouse e microfone falso.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Barra := preload("res://opcoes/barra_de_som.gd")
const TelaDeOpcoes := preload("res://opcoes/tela_de_opcoes.gd")
const TelaDoMicrofone := preload("res://opcoes/tela_do_microfone.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const OpcoesDoSom := preload("res://microfone/opcoes_do_som.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Menu := preload("res://menu/menu.gd")
const Entrada := preload("res://microfone/entrada_do_computador.gd")
const Botao := TelaDeOpcoes.Botao
const Painel := TelaDoMicrofone.Painel
const Estado := Microfone.Estado
const ARQUIVO := "user://teste_tela_de_opcoes.cfg"
const DO_SOM := "user://teste_tela_do_microfone.cfg"
const REALTEK := "Microfone (Realtek(R) Audio)"
const USB := "Microfone (USB PnP Sound Device)"
const WEBCAM := "Microfone (HD Webcam C270)"


func teste_pecas_das_opcoes_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(TelaDeOpcoes.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [TelaDeOpcoes.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


func teste_barra_acende_e_desce(c: Conferidor) -> void:
	var b := Barra.criar(10, 0.0, 10.0, 8.0, 100.0, Vector2(10, 50))
	# De -60 a -6 decibeis, uma barra a cada 6.
	for caso in [[-70.0, 0], [-59.0, 1], [-53.0, 2], [-30.0, 6], [-7.0, 9], [-6.0, 10], [0.0, 10]]:
		b.zerar()
		b.mostrar(clampf(inverse_lerp(-60.0, -6.0, caso[0]), 0.0, 1.0), 0.016)
		c.igual(b.acesas, caso[1], "%d dB" % caso[0])
	# O som para: segura um instante e desce em 0,2 s.
	b.mostrar(1.0, 0.016)
	b.mostrar(0.0, 0.3)
	c.igual(b.acesas, 10, "segura")
	var passou := 0.3
	while b.acesas > 0 and passou < 2.0:
		b.mostrar(0.0, 0.01)
		passou += 0.01
	c.perto(passou, Barra.SEGURA_S + 0.2, 0.05, "tempo ate apagar tudo")
	# Som que treme depressa nao faz nenhuma barra piscar mais de 3 vezes por segundo.
	b.zerar()
	var acendeu := 0
	for i in 300:
		var antes: int = b.acesas
		b.mostrar(1.0 if i % 12 < 6 else 0.3, 0.01)
		acendeu += 1 if b.acesas == 10 and antes < 10 else 0
	c.certo(acendeu <= 9, "em 3 s a ultima acendeu %d vezes" % acendeu)
	b.free()


func teste_nome_que_nao_cabe(c: Conferidor) -> void:
	c.igual(Letra.caber("Realtek(R) Audio", 63.7, 800.0), "Realtek(R) Audio", "cabe")
	var cortado := Letra.caber("Fifine K669B USB Condenser Microphone", 63.7, 800.0)
	c.certo(cortado.ends_with("...") and Letra.largura(cortado, 63.7) <= 800.0, "corta: " + cortado)
	var linhas := TelaDoMicrofone._em_linhas("Microfone (Fifine K669B USB Condenser Microphone)", 45.5, 690.0)
	c.igual(linhas, PackedStringArray(["Microfone (Fifine K669B USB", "Condenser Microphone)"]), "nome inteiro em duas linhas")
	c.igual(TelaDoMicrofone._em_linhas("muito comprido ".repeat(20), 45.5, 690.0).size(), 2, "nunca passa de duas")


## Cada parte do jogo le o arquivo na hora em que abre. Uma nao pode apagar o que a outra
## guardou depois disso.
func teste_uma_copia_nao_apaga_a_outra(c: Conferidor) -> void:
	for arquivo in [ARQUIVO, DO_SOM]:
		DirAccess.remove_absolute(arquivo)
	var do_jogo := Opcoes.new(ARQUIVO)
	Opcoes.new(ARQUIVO).guardar_susto(Opcoes.Susto.SEM)
	do_jogo.guardar_ultima_musica("frere_jacques")
	var lidas := Opcoes.new(ARQUIVO)
	c.igual([lidas.susto(), lidas.ultima_musica()], [Opcoes.Susto.SEM, "frere_jacques"], "o susto fica")
	var na_musica := OpcoesDoSom.new(DO_SOM)
	OpcoesDoSom.new(DO_SOM).guardar_microfone(USB)
	na_musica.guardar_atraso("fone", 0.09)
	var do_som := OpcoesDoSom.new(DO_SOM)
	c.igual([do_som.microfone(), do_som.atraso("fone")], [USB, 0.09], "o microfone fica")
	for arquivo in [ARQUIVO, DO_SOM]:
		DirAccess.remove_absolute(arquivo)


func na_arvore_opcoes_com_teclado_e_mouse(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var tela := _abrir_opcoes(raiz, _microfone([REALTEK]))
	var pedidos := []
	tela.saiu.connect(func(): pedidos.append("menu"))
	tela.abriu_o_microfone.connect(func(): pedidos.append("microfone"))
	tela.abriu_o_atraso.connect(func(): pedidos.append("atraso"))
	c.igual(tela._escolhas.escolhido(), Botao.NUMERO, "comeca na primeira linha")
	c.igual(_marcados(tela), [Botao.NUMERO, Botao.COMPLETO], "antes de escolher")
	Teclado.tecla(raiz, KEY_RIGHT)
	c.igual(_marcados(tela), [Botao.NUMERO, Botao.COMPLETO], "andar nao marca")
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(tela._escolhas.escolhido(), Botao.COMPLETO, "cai no susto marcado")
	for t in [KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_ENTER]:
		Teclado.tecla(raiz, t)
	c.igual(_marcados(tela), [Botao.NOME, Botao.SEM_SUSTO], "marcados com Enter")
	Teclado.tecla(raiz, KEY_UP)
	c.igual(tela._escolhas.escolhido(), Botao.NOME, "volta para a nota marcada")
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(tela._escolhas.escolhido(), Botao.SEM_SUSTO, "e para o susto marcado")
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_RIGHT)
	c.igual(tela._escolhas.escolhido(), Botao.ATRASO, "ao lado do microfone")
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(pedidos, ["microfone", "atraso"], "Medir o atraso")
	Teclado.clique(raiz, Vector2(1100, 600))
	c.igual(_marcados(tela), [Botao.NOME, Botao.LEVE], "marcado com o mouse")
	Teclado.clique(raiz, Vector2(200, 110))
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual(pedidos, ["microfone", "atraso", "menu", "menu"], "o botao Menu e Esc voltam")
	_fechar(tela)
	var guardadas := Opcoes.new(ARQUIVO)
	c.igual([guardadas.nota(), guardadas.susto()], [Opcoes.Nota.NOME, Opcoes.Susto.LEVE], "guardadas")
	DirAccess.remove_absolute(ARQUIVO)


func na_arvore_opcoes_diz_o_microfone_e_o_atraso(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK, USB])
	var tela := _abrir_opcoes(raiz, m)
	c.igual([tela._nome_do_microfone.texto, tela._atraso.texto], ["", ""], "antes do primeiro quadro")
	tela._process(0.016)
	c.igual([tela._nome_do_microfone.texto, tela._atraso.texto], ["Automático", "ainda não medido"], "sem escolha nem medida")
	m.opcoes.guardar_microfone(USB)
	m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.0846)
	m.estado = Estado.OUVINDO
	_som(m, -30.0)
	tela._process(0.016)
	c.igual([tela._nome_do_microfone.texto, tela._atraso.texto], ["USB PnP Sound Device", "fone, 85 ms"], "escolhido e medido")
	c.igual([tela._com_fone.visible, tela._com_caixa.visible], [true, false], "com o icone do fone")
	m.opcoes.guardar_usa_caixa(true)
	tela._process(0.016)
	c.igual([tela._atraso.texto, tela._com_fone.visible, tela._com_caixa.visible], ["caixa, 85 ms", false, true], "e o da caixa")
	c.igual(tela._barra.acesas, 5, "a barrinha mexe")
	# Desligou o escolhido: quem mexe a barrinha e o automatico.
	for caso in [[[REALTEK], "Automático"], [[REALTEK, USB], "USB PnP Sound Device"]]:
		m.entrada.nomes = PackedStringArray([Microfone.PADRAO] + caso[0])
		m.conferir_lista()
		tela._process(0.016)
		c.igual([tela._nome_do_microfone.texto, m.escolhido()], [caso[1], USB], "o nome e de quem ouve, e a escolha fica guardada")
	_fechar(tela)


## Com o anel no som e o atraso medido, a linha de baixo pergunta se trocou de fone ou caixa.
func na_arvore_trocou_de_fone_ou_caixa(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK])
	var tela := _abrir_opcoes(raiz, m)
	for medido in [false, true]:
		if medido:
			m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.08)
		for botao in [Botao.NUMERO, Botao.LEVE, Botao.MICROFONE, Botao.ATRASO]:
			tela._escolhas.escolher(botao)
			tela._process(0.016)
			var sim: bool = medido and botao >= Botao.MICROFONE
			c.igual([tela._embaixo_do_trocou.visible, tela._embaixo.visible], [sim, not sim], "medido: %s, botao %d" % [medido, botao])
	_fechar(tela)


func na_arvore_setas_testam_e_enter_usa(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK, USB, WEBCAM])
	var tela := _abrir_microfone(raiz, m)
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	c.igual(tela._testando, Microfone.PADRAO, "comeca no que esta em uso")
	Teclado.tecla(raiz, KEY_UP)
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual([tela._testando, m._experimentado, m.escolhido()], [USB, USB, Microfone.PADRAO], "a seta testa sem guardar")
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual([m._experimentado, m.escolhido(), saidas[0]], ["", Microfone.PADRAO, 1], "Esc volta sem trocar")
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual([m.escolhido(), saidas[0]], [USB, 2], "Enter usa")
	c.igual(OpcoesDoSom.new(DO_SOM).microfone(), USB, "guardado")
	# O primeiro clique testa, e o segundo usa.
	Teclado.clique(raiz, Vector2(500, 730))
	c.igual([tela._testando, m.escolhido(), saidas[0]], [WEBCAM, USB, 2], "o clique testa")
	Teclado.clique(raiz, Vector2(500, 730))
	c.igual([m.escolhido(), saidas[0]], [WEBCAM, 3], "outro clique usa")
	Teclado.clique(raiz, Vector2(200, 110))
	c.igual(saidas[0], 4, "o botao Opcoes volta")
	_fechar(tela)


## Numa lista comprida o primeiro clique faz a lista andar, e outro microfone fica embaixo do
## mouse. O clique duplo vale para o que foi clicado.
func na_arvore_clique_duplo_usa_o_microfone(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var nomes := range(10).map(func(i): return "Microfone (Aparelho %d)" % i)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(jogo)
	jogo._abrir_opcoes(Botao.MICROFONE)
	jogo._abrir_microfone()
	var m := _microfone(nomes)
	jogo._tela.microfone = m
	jogo._tela._no_computador = m.entrada.nomes
	jogo._tela._testando = Microfone.PADRAO
	jogo._tela._por_a_lista()
	jogo._tela._painel = jogo._tela._qual_painel()
	jogo._tela._mostrar()
	# O primeiro clique foi na tela de antes.
	var onde: Vector2 = jogo._tela.position + Vector2(500, 870)
	Teclado.clique(raiz, onde, true)
	c.certo(jogo._tela is TelaDoMicrofone and m._experimentado.is_empty(), "o que sobrou da outra tela nao escolhe")
	jogo._tela._trava.aberta_ha = 1.0
	Teclado.clique(raiz, onde)
	c.igual([m._experimentado, jogo._tela._itens[jogo._tela._primeiro() + 4]], [nomes[3], nomes[5]], "testa, e a lista anda")
	Teclado.clique(raiz, onde, true)
	c.igual(m.escolhido(), nomes[3], "usa o que foi clicado")
	c.certo(jogo._tela is TelaDeOpcoes, "e volta para Opcoes")
	c.igual([jogo._tela._escolhas.escolhido(), _marcados(jogo._tela), Opcoes.new(ARQUIVO).escolheu_o_susto()], [Botao.MICROFONE, [Botao.NUMERO, Botao.COMPLETO], false], "sem apertar nada em Opcoes")
	m.desligar()
	m.free()
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO)
	DirAccess.remove_absolute(DO_SOM)


func na_arvore_clique_duplo_em_opcoes_no_menu(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(jogo)
	var area: Button = jogo._tela._escolhas.areas[2]
	var onde := area.get_global_rect().get_center()
	Teclado.clique(raiz, onde)
	Teclado.clique(raiz, onde, true)
	c.certo(jogo._tela is TelaDeOpcoes, "abre")
	c.igual([jogo._tela._escolhas.escolhido(), _marcados(jogo._tela)], [Botao.NUMERO, [Botao.NUMERO, Botao.COMPLETO]], "o anel fica na primeira linha")
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO)


## Tres cliques no mesmo microfone: o terceiro ja cai em Opcoes, em cima de um susto. Quatro no
## botao Microfone: o terceiro ja cai na lista.
func na_arvore_clique_que_sobrou_nao_marca(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var opcoes := _abrir_opcoes(raiz, _microfone([REALTEK]))
	opcoes.opcoes.guardar_susto(Opcoes.Susto.SEM)
	opcoes._marcar()
	_so_depois(c, raiz, opcoes, Vector2(600, 600), func(): return _marcados(opcoes), [[Botao.NUMERO, Botao.SEM_SUSTO], [Botao.NUMERO, Botao.COMPLETO]])
	_fechar(opcoes)
	var lista := _abrir_microfone(raiz, _microfone([REALTEK, USB]))
	_so_depois(c, raiz, lista, Vector2(550, 570), func(): return lista._testando, [Microfone.PADRAO, USB])
	_fechar(lista)
	DirAccess.remove_absolute(ARQUIVO)


func _so_depois(c: Conferidor, raiz: Window, tela: Control, onde: Vector2, como_esta: Callable, esperado: Array) -> void:
	tela._trava.aberta_ha = 0.0
	Teclado.clique(raiz, onde, true)
	# Um quadro que travou nao gasta o tempo.
	tela._trava._process(2.0)
	Teclado.clique(raiz, onde)
	c.igual(como_esta.call(), esperado[0], "nada mudou")
	for i in 20:
		tela._trava._process(1.0 / 60.0)
	Teclado.clique(raiz, onde)
	c.igual(como_esta.call(), esperado[1], "depois de 0,3 s, vale")


## O nome inteiro nao encosta em nenhuma linha do painel.
func na_arvore_nome_comprido_nao_encosta(c: Conferidor, raiz: Window) -> void:
	var longo := "Microfone (Universal Audio Volt 276 Studio Edition USB Interface)"
	var m := _microfone([REALTEK, longo])
	m.opcoes.guardar_microfone(longo)
	var tela := _abrir_microfone(raiz, m)
	tela.abre_o_windows = false
	for painel in [Painel.LIGANDO, Painel.OUVINDO, Painel.TOQUE, Painel.SEM_SOM, Painel.BLOQUEADO, Painel.SAIU]:
		tela._painel = painel
		tela._mostrar()
		var titulo := INF
		var ultima := 0.0
		for letra in tela._texto.get_children().filter(func(n): return n is Letra and n.position.x == TelaDoMicrofone.PAINEL_X):
			if letra.texto == "nome inteiro":
				titulo = letra.position.y
			elif letra.tamanho == 50.0:
				ultima = maxf(ultima, letra.position.y)
		c.certo(titulo < INF and titulo - ultima > 56.0, "%s: %.0f de folga" % [Painel.keys()[painel], titulo - ultima])
	_fechar(tela)


func na_arvore_o_que_o_painel_diz(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK, USB])
	var tela := _abrir_microfone(raiz, m)
	tela.abre_o_windows = true
	var agora := func(estado: Estado, db: float, passa: float) -> Painel:
		m.estado = estado
		_som(m, db)
		tela._process(passa)
		return tela._painel
	c.igual(agora.call(Estado.LIGANDO, -120.0, 0.1), Painel.LIGANDO, "acabou de abrir")
	c.igual(agora.call(Estado.MUDO, -120.0, 2.0), Painel.LIGANDO, "ate 3 s ainda esta ligando")
	c.igual(agora.call(Estado.MUDO, -120.0, 1.0), Painel.SEM_SOM, "3 s de silencio total")
	c.certo(tela._area_do_botao.visible and tela._fantasminhas.dorme.visible, "com o botao e o fantasminha dormindo")
	c.igual(agora.call(Estado.OUVINDO, -80.0, 0.1), Painel.TOQUE, "um chiado fraco: esta vivo")
	c.igual(agora.call(Estado.OUVINDO, -30.0, 0.1), Painel.OUVINDO, "chegou som")
	c.certo(tela._fantasminhas.feliz.visible and not tela._fantasminhas.dorme.visible and not tela._area_do_botao.visible, "feliz e sem botao")
	c.igual(agora.call(Estado.OUVINDO, -80.0, 0.6), Painel.OUVINDO, "a barra desce")
	c.igual(agora.call(Estado.OUVINDO, -80.0, 1.3), Painel.OUVINDO, "nem 2 s de silencio")
	c.igual(agora.call(Estado.OUVINDO, -80.0, 1.0), Painel.TOQUE, "2 s depois do ultimo som")
	m.causa = Entrada.Causa.SEM_PERMISSAO
	c.igual(agora.call(Estado.NEGADO, -120.0, 0.1), Painel.BLOQUEADO, "o Windows nao deixou")
	c.igual(agora.call(Estado.MUDO, -120.0, 0.1), Painel.BLOQUEADO, "nao deixou, e manda silencio")
	m.causa = Entrada.Causa.OCUPADO
	c.igual(agora.call(Estado.NEGADO, -120.0, 0.1), Painel.OCUPADO, "o padrao nao abre, ocupado")
	m.causa = Entrada.Causa.NAO_SEI
	c.igual(agora.call(Estado.NEGADO, -120.0, 0.1), Painel.NAO_ABRIU, "o padrao nao abre, sem dizer por que")
	m.entrada.de_verdade = "Outro"
	c.igual(agora.call(Estado.NEGADO, -120.0, 0.1), Painel.SEM_SOM, "preso em outro microfone")
	m.causa = Entrada.Causa.OCUPADO
	c.igual([agora.call(Estado.NEGADO, -120.0, 0.1), tela._areas[0].visible, tela._sem_lista()], [Painel.SEM_SOM, true, false], "ocupado e o escolhido, nao o do Windows: a lista segue acesa")
	m.causa = Entrada.Causa.NAO_SEI
	m.entrada.de_verdade = "Default"
	c.igual(agora.call(Estado.DESCONECTADO, -120.0, 0.1), Painel.SEM_SOM, "esta na lista e nao manda nada")
	# Emudeceu depois de ouvir: ja diz.
	Teclado.tecla(raiz, KEY_DOWN)
	c.igual(tela._painel, Painel.LIGANDO, "outro microfone comeca do zero")
	agora.call(Estado.OUVINDO, -30.0, 0.1)
	c.igual(agora.call(Estado.MUDO, -120.0, 0.7), Painel.SEM_SOM, "emudeceu depois de ouvir")
	_fechar(tela)


## O principal do Windows nao abre: trocar na lista nao resolve, e ela nao responde.
func na_arvore_lista_apagada(c: Conferidor, raiz: Window) -> void:
	for ocupado in [true, false]:
		for quantos in [3, 6]:
			var nomes := [REALTEK, USB, "Microfone (C)", "Microfone (D)", "Microfone (E)", "Microfone (F)"].slice(0, quantos)
			var m := _microfone(nomes)
			var tela := _abrir_microfone(raiz, m)
			tela.abre_o_windows = true
			m.causa = Entrada.Causa.OCUPADO if ocupado else Entrada.Causa.NAO_SEI
			m.estado = Estado.NEGADO
			tela._process(1.0)
			var texto := "ocupado %s, %d microfones" % [ocupado, quantos]
			if not ocupado:
				Teclado.tecla(raiz, KEY_ENTER)
				c.igual(tela.abre_o_windows, true, texto + ": o Enter que vinha a caminho nao abre o Windows")
			var testando := tela._testando
			for tecla in [KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT]:
				Teclado.tecla(raiz, tecla)
			Teclado.clique(raiz, Vector2(500, 420))
			c.igual([tela._testando, tela._painel], [testando, Painel.OCUPADO if ocupado else Painel.NAO_ABRIU], texto + ": nada muda")
			c.igual(tela._area_do_botao.visible, not ocupado, texto + ": o botao do Windows")
			var frases := tela._lista.get_children().filter(func(q): return q is Letra).map(func(q): return q.texto)
			c.igual("Trocar aqui não resolve" in frases, quantos <= 3, texto + ": a frase so cabe com ate 4 na lista")
			tela.abre_o_windows = false
			tela._mostrar()
			c.certo(not tela._area_do_botao.visible, texto + ": pagina que nao abre, sem botao")
			m.estado = Estado.OUVINDO
			tela._process(0.1)
			c.igual([tela._painel, tela._areas[0].visible], [Painel.TOQUE, true], texto + ": abriu, a lista acende")
			_fechar(tela)


## So o apontado nao abre: a lista responde, e Enter nele nao faz nada.
func na_arvore_so_este_nao_abre(c: Conferidor, raiz: Window) -> void:
	for causa in [Microfone.Entrada.Causa.OCUPADO, Microfone.Entrada.Causa.NAO_SEI]:
		var m := _microfone([REALTEK, "USB"])
		m.opcoes.guardar_microfone("USB")
		m._em_uso = "USB"
		m._so_este_falha = true
		m.causa = causa
		m.estado = Estado.DESCONECTADO
		var tela := _abrir_microfone(raiz, m)
		tela.abre_o_windows = true
		tela._mostrar()
		var saiu := [0]
		tela.saiu.connect(func(): saiu[0] += 1)
		c.igual([tela._painel, tela._testando], [Painel.ESTE_OCUPADO if causa == Microfone.Entrada.Causa.OCUPADO else Painel.ESTE_NAO_ABRIU, "USB"], "o motivo, com o anel nele")
		c.certo(not tela._area_do_botao.visible and tela._areas[0].visible, "a lista responde, sem botao do Windows")
		var frases := tela._texto.get_children().filter(func(q): return q is Letra).map(func(q): return q.texto)
		c.certo(not "usar este" in frases and "testar outro" in frases, "%s" % [frases])
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual(saiu[0], 0, "Enter nao faz nada")
		Teclado.tecla(raiz, KEY_UP)
		c.igual([tela._testando, tela._painel], [REALTEK, Painel.LIGANDO], "cima testa outro")
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual([saiu[0], m.escolhido()], [1, REALTEK], "e Enter usa")
		_fechar(tela)


## A tela ja nasce com o botao escolhido: o segundo Enter de um duplo nao abre o Windows.
func na_arvore_enter_duplo_ao_abrir(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK])
	m.estado = Estado.NEGADO
	var tela := _abrir_microfone(raiz, m)
	tela.abre_o_windows = true
	tela._mostrar()
	c.igual([tela._painel, tela._no_botao], [Painel.NAO_ABRIU, true], "nasce no botao")
	tela._process(0.1)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(tela.abre_o_windows, "o Enter que ja vinha nao vale")
	tela._process(0.25)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(not tela.abre_o_windows, "o de depois tenta abrir")
	_fechar(tela)


func na_arvore_botao_que_abre_o_windows(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK])
	var tela := _abrir_microfone(raiz, m)
	tela.abre_o_windows = false
	m.estado = Estado.DESCONECTADO
	tela._process(0.1)
	c.certo(tela._painel == Painel.SEM_SOM and not tela._area_do_botao.visible, "fora do Windows nao tem botao, e os passos ficam")
	Teclado.tecla(raiz, KEY_RIGHT)
	c.certo(not tela._no_botao, "e a seta nao vai para ele")
	tela.abre_o_windows = true
	tela._mostrar()
	Teclado.tecla(raiz, KEY_RIGHT)
	c.certo(tela._no_botao, "a seta vai para o botao")
	Teclado.tecla(raiz, KEY_LEFT)
	c.certo(not tela._no_botao, "e volta para a lista")
	Teclado.tecla(raiz, KEY_RIGHT)
	tela._process(0.3)
	m.entrada.pagina_abre = true
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual([m.entrada.paginas, tela.abre_o_windows, tela._no_botao], [PackedStringArray(["ms-settings:sound"]), true, true], "abriu: o botao fica")
	m.entrada.pagina_abre = false
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(not tela.abre_o_windows and not tela._area_do_botao.visible and not tela._no_botao, "nao abriu: o botao sai")
	c.igual(m.escolhido(), Microfone.PADRAO, "Enter no botao nao escolhe o microfone")
	_fechar(tela)


func na_arvore_microfone_sai_e_volta(c: Conferidor, raiz: Window) -> void:
	var m := _microfone([REALTEK, USB, WEBCAM])
	m.opcoes.guardar_microfone(USB)
	m.estado = Estado.OUVINDO
	var tela := _abrir_microfone(raiz, m)
	var tira := func(nomes: Array) -> void:
		m.entrada.nomes = PackedStringArray([Microfone.PADRAO] + nomes)
		m.conferir_lista()
		tela._process(0.016)
	tira.call([REALTEK, WEBCAM])
	c.igual(tela._itens, PackedStringArray([Microfone.PADRAO, REALTEK, USB, WEBCAM]), "fica no lugar em que estava")
	c.igual([tela._painel, tela._testando], [Painel.SAIU, USB], "diz que saiu")
	_som(m, -10.0)
	tela._process(0.1)
	c.igual(tela._barra.acesas, 0, "a barra nao mostra o som do que ouve no lugar dele")
	tira.call([REALTEK, WEBCAM, USB])
	c.certo(tela._painel != Painel.SAIU and tela._testando == USB, "voltou")
	# Em teste, e sai: some da lista quando a pessoa vai para outro.
	Teclado.tecla(raiz, KEY_UP)
	c.igual(tela._testando, WEBCAM, "testando a webcam")
	tira.call([REALTEK, USB])
	c.igual(tela._painel, Painel.SAIU, "saiu durante o teste")
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(m.escolhido(), USB, "nao da para usar um que saiu")
	Teclado.tecla(raiz, KEY_UP)
	c.igual(tela._itens, PackedStringArray([Microfone.PADRAO, REALTEK, USB]), "a lista fica so com os que existem")
	tira.call([])
	c.igual(tela._painel, Painel.NENHUM, "sem nenhum")
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.clique(raiz, Vector2(500, 270))
	c.igual(m.escolhido(), USB, "sem nenhum, nada escolhe")
	tira.call([USB])
	c.igual([tela._testando, tela._painel == Painel.NENHUM], [REALTEK, false], "ligou um, a lista volta")
	_fechar(tela)


func na_arvore_lista_comprida(c: Conferidor, raiz: Window) -> void:
	var nomes := range(10).map(func(i): return "Microfone (Aparelho %d)" % i)
	var tela := _abrir_microfone(raiz, _microfone(nomes))
	c.igual([tela._primeiro(), tela._conta.texto], [0, "1 de 11"], "no comeco")
	for i in 4:
		Teclado.tecla(raiz, KEY_DOWN)
	c.igual([tela._primeiro(), tela._conta.texto], [2, "5 de 11"], "o do teste fica no meio")
	for i in 9:
		Teclado.tecla(raiz, KEY_DOWN)
	c.igual([tela._primeiro(), tela._conta.texto], [6, "11 de 11"], "no fim")
	Teclado.clique(raiz, Vector2(500, 270))
	c.igual(tela._testando, nomes[5], "o clique vale para o que esta na tela")
	_fechar(tela)


func na_arvore_do_menu_ao_microfone(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(jogo)
	for t in [KEY_DOWN, KEY_DOWN, KEY_ENTER]:
		Teclado.tecla(raiz, t)
	c.certo(jogo._tela is TelaDeOpcoes, "Opcoes abre")
	for t in [KEY_RIGHT, KEY_ENTER, KEY_DOWN, KEY_DOWN, KEY_ENTER]:
		Teclado.tecla(raiz, t)
	c.certo(jogo._tela is TelaDoMicrofone, "Microfone abre")
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual(jogo._tela._escolhas.escolhido(), Botao.MICROFONE, "volta para o botao Microfone")
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.certo(jogo._tela is Menu and jogo._tela._escolhas.escolhido() == 2, "Esc volta ao menu, no botao Opcoes")
	jogo._tocar("res://musicas/estrelinha")
	c.certo(jogo._tela.com_nome, "a musica ja abre com o nome da nota")
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO)


## Um microfone falso ja ligado, com a linha de execucao do som parada.
func _microfone(nomes: Array) -> Microfone:
	DirAccess.remove_absolute(DO_SOM)
	var m := Microfone.new()
	m.entrada = Falsa.new()
	m.entrada.nomes = PackedStringArray([Microfone.PADRAO] + nomes)
	m.opcoes = OpcoesDoSom.new(DO_SOM)
	m._lista = m.entrada.nomes
	m.estado = Estado.LIGANDO
	return m


func _som(m: Microfone, db: float) -> void:
	m.leitura = m.leitura.duplicate()
	m.leitura.entrada_db = db


func _abrir_opcoes(raiz: Window, m: Microfone) -> TelaDeOpcoes:
	var tela: TelaDeOpcoes = load("res://opcoes/tela_de_opcoes.tscn").instantiate()
	tela.opcoes = Opcoes.new(ARQUIVO)
	tela.microfone = m
	raiz.add_child(tela)
	tela.set_process(false)
	tela._trava.aberta_ha = 1.0
	return tela


func _abrir_microfone(raiz: Window, m: Microfone) -> TelaDoMicrofone:
	var tela: TelaDoMicrofone = load("res://opcoes/tela_do_microfone.tscn").instantiate()
	tela.microfone = m
	raiz.add_child(tela)
	tela.set_process(false)
	tela._trava.aberta_ha = 1.0
	return tela


func _fechar(tela: Control) -> void:
	tela.microfone.desligar()
	tela.microfone.free()
	tela.free()
	DirAccess.remove_absolute(DO_SOM)


func _marcados(tela: TelaDeOpcoes) -> Array:
	return range(tela._cartoes.size()).filter(func(i): return tela._cartoes[i].marcado.visible)
