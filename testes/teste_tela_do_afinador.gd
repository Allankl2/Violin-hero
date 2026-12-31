extends RefCounted
## As telas do afinador mostram as pecas e as palavras do design em cada situacao.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Margens := preload("res://ajustes/margens.gd")
const Tela := preload("res://afinador/tela_do_afinador.gd")
const Afinar := preload("res://afinador/afinar.gd")
const Trava := preload("res://desenho/trava_de_clique.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Estado := Tela.Estado
const SOL := 0
const RE := 1
const LA := 2
const MI := 3

var _hora := 1.0


func teste_pecas_do_afinador_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Afinar.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Afinar.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


func teste_lugar_na_pista(c: Conferidor) -> void:
	for quadro in [[350.0, LA, 104.6], [372.0, LA, 177.2], [432.0, LA, 624.0], [440.2, LA, 973.6], [262.0, RE, 281.1], [288.0, RE, 615.8], [580.0, MI, 250.0], [226.0, SOL, 1698.6], [770.0, MI, 1721.8]]:
		var cents: float = Tela.Afinador.Notas.cents(quadro[0], Tela.Afinador.Notas.nota_para_hz(Tela.Afinador.CORDAS[quadro[1]].nota))
		c.perto(960.0 + Afinar._lugar_na_pista(cents), quadro[2], 1.5, "%.1f Hz" % quadro[0])


func na_arvore_abre_perguntando_a_corda(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	c.certo(tela._qual.visible and not tela._afinar.visible, "abre na escolha")
	c.igual(tela.regras.corda, -1, "nenhuma escolhida")
	c.igual(tela._qual.marcada(), LA, "o teclado comeca na La")
	c.igual(tela._qual._agora.texto, "--", "sem som")
	_tocar(tela, 350.0, 0.6)
	c.igual(tela._qual._agora.texto, "350 Hz", "o que esta soando")
	_tecla(raiz, KEY_RIGHT)
	_tecla(raiz, KEY_RIGHT)
	c.igual(tela._qual.marcada(), MI, "para na ultima")
	_tecla(raiz, KEY_LEFT)
	_tecla(raiz, KEY_ENTER)
	c.certo(tela._afinar.visible and not tela._qual.visible, "Enter abre a corda")
	c.igual(tela.regras.corda, LA, "a La")
	tela.free()


## Todas as cordas, para cima e para baixo: a seta, a cor e a ordem dizem a mesma coisa.
func na_arvore_aumente_e_diminua_nas_quatro(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	for corda in 4:
		var nome: String = Afinar.NOMES[corda]
		for cents in [-350.0, -30.0, 30.0, 350.0]:
			tela.regras.recomecar()
			tela._escolher(corda)
			_tocar(tela, _hz(corda, cents), 0.9)
			var quando := "%s em %d cents" % [nome, cents]
			var sobe: bool = cents < 0.0
			var longe := absf(cents) > 100.0
			var t := tela._afinar
			c.igual(t._palavra.texto, "Aumente" if sobe else "Diminua", quando)
			var seta := ("seta_%s_" % ("subir" if sobe else "descer") if longe else "relogio_%s_" % ("como" if sobe else "contra")) + nome
			c.igual(_visiveis(t._setas), [seta], quando + ": seta")
			c.igual(_visiveis(t._violinos), [("cravelha_" if longe else "parafuso_") + nome], quando + ": desenho")
			c.igual(_visiveis(t._icones), ["aumente" if sobe else "diminua"], quando + ": icone")
			c.certo(("caracol" if sobe else "corpo") in t._ordem.texto if longe else ("como o relógio" if sobe else "contra o relógio") in t._ordem.texto, quando + ": " + t._ordem.texto)
			c.igual(t._dica.texto.begins_with("É a "), longe, quando + ": a pergunta so de longe")
			c.certo(t._falta.texto.begins_with("faltam" if sobe else "passou"), quando + ": " + t._falta.texto)
			c.certo(t._alvos[corda].visible and t._certos[corda].visible and t._fichas[corda][1].visible, quando + ": cor da corda")
			c.perto(t._pista.position.x, Afinar._lugar_na_pista(cents), 8.0, quando + ": fantasminha")
	tela.free()


## No Tiquinho a seta fica na cravelha da corda escolhida.
func na_arvore_seta_do_tiquinho(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	for caso in [[LA, 270.0, "faltam 170", "seta_subir_la"], [LA, 880.0, "passou 440", "seta_descer_la"], [LA, 110.0, "faltam 330", "seta_subir_la"], [SOL, 120.0, "faltam 76", "seta_subir_sol"]]:
		tela.regras.recomecar()
		tela._escolher(caso[0])
		_tocar(tela, caso[1], 0.9)
		c.igual([tela.regras.estado, t._falta.texto, _visiveis(t._setas)], [Estado.TIQUINHO, caso[2], [caso[3]]], "%.0f Hz" % caso[1])
	tela.free()


## Nos avisos nao ha seta nenhuma, e o Hz segue na tela.
func na_arvore_avisos_sem_seta(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	for caso in [
		[294.0, "Parece a Ré", "294", "toque a Lá"], [660.0, "Parece a Mi", "660", "toque a Lá"],
		[196.0, "Parece a Sol", "196", "toque a Lá"], [220.0, "Muito grave", "220", "belisque a Lá"],
	]:
		tela.regras.recomecar()
		tela._escolher(LA)
		_tocar(tela, caso[0], 0.9)
		c.igual([t._palavra.texto, t._numero.texto, t._falta.texto], caso.slice(1), "%.0f Hz" % caso[0])
		c.igual(_visiveis(t._setas), [], "%.0f Hz: sem seta" % caso[0])
		c.certo(t._tua.texto == "Tua corda" and t._interrogacao.visible, "%.0f Hz: numero aceso" % caso[0])
	tela._escolher(0)
	_tocar(tela, 440.0, 0.9)
	_tocar(tela, 0.0, 1.2)
	c.igual([t._palavra.texto, t._tua.texto, t._numero.texto, t._falta.texto], ["Toque", "Último som", "440", ""], "sem som, o numero fica apagado")
	c.igual(_visiveis(t._fantasminhas), ["dorme"], "e ele dorme")
	_tocar(tela, 350.0, 0.9)
	_tocar(tela, 350.0, 0.5, true)
	c.igual([t._palavra.texto, t._tua.texto, _visiveis(t._setas)], ["Duas cordas", "Último som", []], "duas cordas")
	tela.free()


func na_arvore_enter_confirma_e_a_pergunta_sai(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	tela._escolher(LA)
	_tocar(tela, 350.0, 0.9)
	c.igual(tela._afinar._dica.texto, "É a Lá? Toque a Ré: o número tem que mudar", "com a pergunta")
	_tocar(tela, 0.0, 0.7)
	var t := tela._afinar
	# Sem o som de antes, que ficou parado enquanto a tela mandava girar.
	for qual in [0, LA]:
		tela._escolher(qual)
	_tocar(tela, 300.0, 0.9)
	c.igual([t._palavra.texto, t._dica.texto], ["Parece a Ré", "Esse som bate com o da corda Ré: 293,7"], "antes, espera a La soar")
	_tocar(tela, 300.0, 4.0)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Parece a Ré", "Não gire. Sinta com o dedo a Lá e a Ré", "A Lá é a mais mole? Aperte Enter ou clique aqui", "toque a Lá"], "perto da Re")
	_tocar(tela, 0.0, 1.2)
	c.igual([t._palavra.texto, t._tua.texto, t._falta.texto, tela.regras.estado], ["Parece a Ré", "Último som", "", Estado.PARECE_ESPERA], "a pergunta espera")
	_tecla(raiz, KEY_ENTER)
	_tocar(tela, 300.0, 0.9)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["É a Lá?", "Gire só um tiquinho, rumo ao caracol", "Subiu o número? Siga. Não subiu? Pare e volte", "faltam 140"], "o Enter so abre a prova")
	for i in 24:
		_tocar(tela, 300.5 + i * 0.5, 0.05)
	_tocar(tela, 312.0, 0.6)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Toque a Ré", "Não gire. Belisque só a Ré com o dedo", "Se o número não mudar, essa aí já é a Ré", "belisque a Ré"], "passou da Re")
	_tocar(tela, 0.0, 0.7)
	_tocar(tela, 270.0, 0.9)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Toque a Ré", "Não gire. Esse som não é o da Ré", "A Ré também está frouxa? Clique nela e afine", "toque a Ré"], "a Re tambem frouxa")
	for vez in 2:
		_tocar(tela, 0.0, 0.6)
		_tocar(tela, 293.7, 0.7)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["É a Ré", "Isso. Agora volte o arco para a Lá", "Depois é só seguir aumentando", "toque a Lá"], "a Re respondeu")
	_tocar(tela, 312.0, 0.9)
	c.igual([t._palavra.texto, t._dica.texto], ["Aumente", "Empurre ela para dentro enquanto gira"], "de volta, ja sem a pergunta")
	tela.regras.estado = Estado.CRAVELHA_TROCADA
	t._mostrar_a_faixa()
	t._mostrar_os_numeros()
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Parou", "A cravelha que tu girou é a da Ré", "Volte ela. Depois gire só a que está acesa", "volte a Ré"], "a cravelha errada")
	tela._escolher(MI)
	_tocar(tela, 0.0, 0.7)
	_tocar(tela, 950.0, 0.9)
	c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto], ["É a Mi?", "Gire só um tiquinho, rumo ao corpo", "Baixou o número? Siga. Não baixou? Pare e volte"], "alta demais")
	tela.free()


## Clicar na faixa vale o Enter, so quando ela pede Enter.
func na_arvore_clique_na_faixa(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_soltar_a_trava(tela)
	var area: Button = tela._afinar._area_da_faixa
	var lugares := [Vector2(60, 900), Vector2(960, 970), Vector2(1860, 1040)]
	tela._escolher(LA)
	for caso in [[0.0, Estado.SILENCIO], [659.0, Estado.OUTRA], [270.0, Estado.TIQUINHO], [350.0, Estado.LONGE], [436.0, Estado.PERTO], [440.0, Estado.CERTO]]:
		# Com menos silencio, a tela esperaria um som firme.
		_tocar(tela, 0.0, 2.1)
		_tocar(tela, caso[0], 0.9)
		c.igual([tela.regras.estado, area.visible], [caso[1], false], "%.0f Hz" % caso[0])
		var antes: Array = [tela.regras._provando, tela.regras.corda]
		for onde in lugares:
			Teclado.clique(raiz, onde)
		c.igual([tela.regras._provando, tela.regras.corda, tela._pronto], antes + [null], "%.0f Hz: clicar nao faz nada" % caso[0])
	for onde in lugares:
		tela.regras.recomecar()
		tela._escolher(LA)
		_tocar(tela, 300.0, 5.0)
		c.igual([area.visible, area.mouse_default_cursor_shape], [true, Control.CURSOR_POINTING_HAND], "a mao na pergunta")
		Teclado.clique(raiz, onde)
		_tocar(tela, 300.0, 0.5)
		c.igual([tela.regras.estado, tela.regras.girar], [Estado.TIQUINHO, Tela.Afinador.Girar.SUBIR], "clique abre a prova em %s" % onde)
	for corda in 4:
		tela._escolher(corda)
		_tocar(tela, _hz(corda, 0.0), 1.8)
	Teclado.clique(raiz, lugares[1])
	c.certo(tela._pronto != null, "clique termina")
	tela.free()


## Quem clicou ou apertou Enter antes de ler a pergunta nao confirma nada.
func na_arvore_sobra_nao_confirma(c: Conferidor, raiz: Window) -> void:
	for clique in [false, true]:
		var tela := _abrir(raiz)
		_soltar_a_trava(tela)
		tela._escolher(LA)
		while tela.regras.estado != Estado.PARECE_VIZINHA:
			_tocar(tela, 300.0, 1.0 / 60.0)
		var apertar := func() -> void:
			if clique:
				Teclado.clique(raiz, Vector2(960, 970))
			else:
				_tecla(raiz, KEY_ENTER)
		for i in 17:
			apertar.call()
			c.certo(not tela.regras._provando and tela.regras.girar == Tela.Afinador.Girar.NADA, "%d quadros depois da pergunta" % i)
			_tocar(tela, 300.0, 1.0 / 60.0)
		_tocar(tela, 300.0, 0.1)
		apertar.call()
		c.certo(tela.regras._provando, "depois de 0,3 s vale")
		tela.free()


func na_arvore_nada_passa_sozinho_ate_o_fim(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var fim := [0]
	tela.terminou.connect(func(): fim[0] += 1)
	for corda in [LA, MI, RE, SOL]:
		tela._escolher(corda)
		_tocar(tela, _hz(corda, 1.0), 1.8)
		c.igual(tela.regras.corda, corda, "segue na mesma corda")
		c.certo(tela._afinar._fichas[corda][5].visible, "ganhou o visto")
		_tecla(raiz, KEY_ENTER)
		if corda != SOL:
			c.igual(tela._afinar._palavra.texto, "Afinada", "certo")
			c.certo(tela._pronto == null, "Enter so termina com as quatro")
	c.igual(tela._pronto != null, true, "Enter termina")
	c.igual(tela._pronto._numero.texto, "3", "contagem")
	for i in 200:
		tela._pronto._process(1.0 / 60.0)
	c.igual(fim[0], 1, "avisa uma vez que terminou")
	tela.free()


## O jogo usa o cenario para escurecer os lados numa janela larga.
func na_arvore_janela_larga(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var cenario: Sprite2D = tela.get_node("fundo").get_child(0)
	var fim := cenario.position.x + cenario.texture.get_width()
	c.certo(cenario.position.x < -200.0 and fim > 2120.0, "o cenario passa dos lados")
	c.certo(Tela.CENARIO.position.x == cenario.position.x and absf(Tela.CENARIO.end.x - fim) <= 1.0, "e o escuro acaba junto: %.0f" % fim)
	tela.free()


func na_arvore_tudo_certo(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	for corda in 4:
		tela._escolher(corda)
		_tocar(tela, _hz(corda, 0.0), 1.8)
	c.igual([tela._afinar._palavra.texto, tela._afinar._falta.texto], ["Tudo certo", "certo"], "a ultima ganhou o visto")
	_tocar(tela, 0.0, 1.5)
	c.igual(tela._afinar._palavra.texto, "Tudo certo", "fica depois que o som para")
	_tecla(raiz, KEY_LEFT)
	c.igual(tela.regras.corda, LA, "a seta confere outra")
	tela.free()


func na_arvore_esc_e_setas(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	_tecla(raiz, KEY_ESCAPE)
	c.igual(saidas[0], 1, "Esc sai da escolha")
	tela._escolher(SOL)
	_tecla(raiz, KEY_LEFT)
	c.igual(tela.regras.corda, SOL, "nao da a volta")
	_tecla(raiz, KEY_RIGHT)
	c.igual(tela.regras.corda, RE, "seta troca sem confirmar")
	_tecla(raiz, KEY_ESCAPE)
	c.igual(saidas[0], 2, "Esc sai de afinar")
	tela.free()


func na_arvore_mouse(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_soltar_a_trava(tela)
	Teclado.clique(raiz, Vector2(1660, 500))
	c.igual(tela.regras.corda, MI, "clique no cartao Mi")
	for corda in [SOL, RE, LA, MI, RE]:
		Teclado.clique(raiz, Vector2(555 + 382 * corda, 98), corda % 2 == 1)
		c.igual(tela.regras.corda, corda, "clique na ficha")
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	Teclado.clique(raiz, Vector2(190, 98))
	c.igual(saidas[0], 1, "Menu")
	tela.free()


## O que cada passo da corda quase solta diz, e o que muda na Sol, sem primeira parada em Hz.
func na_arvore_textos_da_corda_quase_solta(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	for caso in [[SOL, "Sol", "Ré", "Gire devagar até quase igualar a Ré", "rumo ao caracol", "A Sol está bem mais mole? Enter ou clique aqui", "iguais? toque a Sol", "até quase a Ré"], [MI, "Mi", "Lá", "Gire devagar, rumo ao caracol, até 392", "primeiro, 392", "A Mi é a mais mole? Aperte Enter ou clique aqui", "firme? toque a Mi", "primeiro, 392"]]:
		tela._escolher(caso[0])
		for vez in 3:
			_tocar(tela, _hz(caso[0], -1150.0), 1.0)
			_tocar(tela, 0.0, 1.1)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Na dúvida", "Não gire. Sinta com o dedo a %s e a %s" % [caso[1], caso[2]], caso[5], caso[6]], "passo 1")
		tela._responder()
		_tocar(tela, 0.0, 1.5)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Prepare", "Não gire. Pegue a cravelha acesa", "Pegou? Aperte Enter ou clique aqui", "cravelha da " + caso[1]], "passo 2")
		tela._responder()
		_tocar(tela, 0.0, 1.0)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Aumente", caso[3], "Vá beliscando. O número não subiu? Pare", caso[4]], "passo 3")
		_tocar(tela, 0.0, Margens.AFINADOR_SUBA_S)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Parou", "Não gire. Confira: é a cravelha acesa?", "Clique aqui ou aperte Enter para testar ela", "girou outra? volte"], "passo 4")
		_tocar(tela, _hz(caso[0], -1150.0), 1.2)
		tela._responder()
		_tocar(tela, 0.0, 0.5)
		var ate := str(int(_hz(caso[0], -1150.0 - Margens.AFINADOR_TESTE_CENTS)))
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Diminua", "Gire só um tiquinho, rumo ao corpo", "Belisque a %s. O número não caiu? Pare" % caso[1], "baixe até " + ate], "passo 5")
		c.igual(_visiveis(t._setas) + _visiveis(t._icones) + _visiveis(t._fantasminhas), ["seta_descer_" + t.NOMES[caso[0]], "diminua", "ouve"], "para baixo")
		_tocar(tela, 0.0, 3.5)
		c.igual([t._tua.texto, t._palavra.texto], ["Último som", "Diminua"], "sem som, o numero apaga e a tela fica")
		for vez in 2:
			_tocar(tela, _hz(caso[0], -1150.0 - Margens.AFINADOR_TESTE_CENTS - 5.0), 1.0)
			_tocar(tela, 0.0, 0.8)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["É essa", "Não solte. Agora gire rumo ao caracol", "Devagar, beliscando. O número não subiu? Pare", caso[7]], "passo 6")
		c.igual(_visiveis(t._setas) + _visiveis(t._icones) + _visiveis(t._fantasminhas), ["seta_subir_" + t.NOMES[caso[0]], "aumente", "feliz"], "para cima")
		_tocar(tela, 0.0, Margens.AFINADOR_CERTA_S)
		c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto, t._falta.texto], ["Pare aqui", "Não gire mais. Peça ajuda a quem toca", "Siga com outra corda, ali em cima, ou Esc para sair", "confira as outras"], "passo 7")
	tela._escolher(LA)
	tela.regras.estado = Estado.VIZINHA_OK
	for caso in [[RE, "Depois é só seguir aumentando"], [SOL, "Toque a Lá antes de girar de novo"]]:
		tela.regras.de_baixo = caso[0]
		t._mostrar_a_faixa()
		c.igual(t._dica.texto, caso[1], "a que respondeu nao e a do lado: a ordem ainda pode mudar")
	tela.free()


## Os cinco passos da corda quase solta: Enter ou clique na faixa, so depois de 1 s de cada um. Clicar na
## corda ja marcada so vale onde a tela pede para clicar.
func na_arvore_corda_quase_solta_em_passos(c: Conferidor, raiz: Window) -> void:
	for com_clique in [false, true]:
		var tela := _abrir(raiz)
		_soltar_a_trava(tela)
		tela._escolher(LA)
		var ficha := Vector2(555 + 382 * LA, 98)
		var responder := func():
			if com_clique:
				Teclado.clique(raiz, Vector2(960, 970))
			else:
				_tecla(raiz, KEY_ENTER)
		for vez in 3:
			_tocar(tela, _hz(LA, -1150.0), 1.0)
			_tocar(tela, 0.0, 0.3)
			Teclado.clique(raiz, ficha)
			_tocar(tela, 0.0, 0.5)
		for passo in [Estado.SINTA, Estado.PEGUE, Estado.SUBA]:
			c.igual(tela.regras.estado, passo, "passo")
			if passo == Estado.SUBA:
				break
			if passo == Estado.PEGUE:
				for k in 3:
					_tocar(tela, 0.0, 0.2)
					responder.call()
				c.igual(tela.regras.estado, passo, "resposta antes de 1 s nao vale")
				_tocar(tela, 0.0, 0.6)
			Teclado.clique(raiz, ficha, true)
			c.igual(tela.regras.estado, passo, "clicar na corda marcada nao muda nada")
			responder.call()
			_tocar(tela, 0.0, 0.1)
		c.igual(tela._afinar._ordem.texto, "Gire devagar, rumo ao caracol, até 262", "so este manda girar")
		c.igual(_visiveis(tela._afinar._setas), ["seta_subir_la"], "seta na cravelha")
		_tocar(tela, 0.0, Margens.AFINADOR_SUBA_S - 2.0)
		responder.call()
		Teclado.clique(raiz, ficha)
		_tocar(tela, 0.0, 2.2)
		c.igual([tela.regras.estado, _visiveis(tela._afinar._setas)], [Estado.NAO_SUBIU, []], "o tempo acabou, e o clique nao estica")
		Teclado.clique(raiz, ficha)
		c.igual(tela.regras.estado, Estado.NAO_SUBIU, "clique que sobrou")
		_tocar(tela, 0.0, 1.1)
		if com_clique:
			Teclado.clique(raiz, ficha, true)
		else:
			responder.call()
		_tocar(tela, 0.0, 1.1)
		c.igual([tela.regras.estado, _visiveis(tela._afinar._setas)], [Estado.TESTE_DA_CRAVELHA, ["seta_descer_la"]], "testa a cravelha")
		for vez in 3:
			responder.call()
			Teclado.clique(raiz, ficha)
			_tocar(tela, 0.0, 1.1)
		c.igual(tela.regras.estado, Estado.TESTE_DA_CRAVELHA, "Enter e clique nao respondem ao teste")
		_tocar(tela, 0.0, Margens.AFINADOR_TESTE_S)
		for vez in 3:
			responder.call()
			Teclado.clique(raiz, ficha)
			_tocar(tela, 0.0, 1.1)
		c.igual([tela.regras.estado, tela.regras.girar], [Estado.PARE_AQUI, Tela.Afinador.Girar.NADA], "para de vez")
		Teclado.clique(raiz, Vector2(555 + 382 * RE, 98))
		c.igual(tela.regras.corda, RE, "outra corda")
		tela.free()


## A La quase afinada escorregou ate o tom da Re: Enter ou clique na faixa abre a prova. Clicar na corda
## ja marcada nao muda nada.
func na_arvore_a_quase_afinada_que_escorregou(c: Conferidor, raiz: Window) -> void:
	for com_clique in [false, true]:
		var tela := _abrir(raiz)
		_soltar_a_trava(tela)
		tela._escolher(LA)
		var ficha := Vector2(555 + 382 * LA, 98)
		_tocar(tela, 432.0, 1.5)
		Teclado.clique(raiz, ficha)
		c.igual(tela.regras.estado, Estado.PERTO, "um clique a toa nao recomeca")
		_tocar(tela, 0.0, 0.7)
		_tocar(tela, 295.0, 5.0)
		Teclado.clique(raiz, ficha)
		_tocar(tela, 295.0, 0.5)
		c.igual([tela.regras.estado, tela._afinar._dica.texto], [Estado.PARECE_VIZINHA, "A Lá é a mais mole? Aperte Enter ou clique aqui"], "pergunta")
		if com_clique:
			Teclado.clique(raiz, Vector2(960, 970))
		else:
			_tecla(raiz, KEY_ENTER)
		_tocar(tela, 295.0, 0.5)
		c.igual(tela.regras.estado, Estado.TIQUINHO, "abre a prova")
		tela.free()


func na_arvore_sem_microfone(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	tela.microfone.estado = Microfone.Estado.SEM_MICROFONE
	tela._process(0.016)
	c.igual(tela._qual._ouvindo.texto, "Nenhum microfone ligado", "na escolha")
	tela._escolher(LA)
	for i in 40:
		tela._process(0.016)
	c.igual([tela._afinar._ordem.texto, tela._afinar._dica.texto], ["Nenhum microfone ligado", "Confira o microfone e tente de novo"], "afinando")
	c.igual(tela._afinar._numero.texto, "--", "nunca ouviu nada")
	tela.free()


## O microfone para no meio: a tela diz, nenhuma seta fica acesa, Enter e clique nao valem. Quando ele
## volta, a tela segue de onde estava, com o mesmo tempo no passo que manda girar.
func na_arvore_o_microfone_para_nos_passos(c: Conferidor, raiz: Window) -> void:
	var parou := Microfone.Estado.DESCONECTADO
	for passo in [Estado.MUITO_GRAVE, Estado.SINTA, Estado.PEGUE, Estado.SUBA, Estado.NAO_SUBIU, Estado.TESTE_DA_CRAVELHA, Estado.CRAVELHA_CERTA, Estado.PARE_AQUI, Estado.PARECE_ESPERA]:
		for caso in [[parou, "O microfone parou de responder"], [Microfone.Estado.MUDO, "O microfone está mudo"], [Microfone.Estado.NEGADO, "Microfone ocupado"]]:
			var tela := _no_passo(raiz, passo)
			var t := tela._afinar
			var antes := [tela.regras.estado, t._palavra.texto, t._ordem.texto, t._dica.texto, _visiveis(t._setas)]
			c.igual(antes[0], passo, "chegou")
			var girando := func() -> float: return tela.regras._quase_solta._subindo_ha + tela.regras._quase_solta._testando_ha
			var antes_girou: float = girando.call()
			tela.microfone.estado = caso[0]
			tela.microfone.causa = Microfone.Entrada.Causa.OCUPADO if caso[0] == Microfone.Estado.NEGADO else Microfone.Entrada.Causa.NAO_SEI
			_sem_ouvir(tela, 0.4)
			c.igual(t._palavra.texto, antes[1], "uma falha curta nao aparece")
			_sem_ouvir(tela, 0.3)
			var calada: bool = caso[0] == Microfone.Estado.MUDO and passo in Tela.CALADA
			if calada:
				c.igual(t._ordem.texto, antes[2], "quem sente com o dedo esta calado mesmo")
			else:
				c.igual([t._palavra.texto, t._ordem.texto, t._dica.texto], ["Toque", caso[1], "Confira o microfone e tente de novo"], Estado.keys()[passo])
				c.igual([_visiveis(t._setas), t._falta.texto, t._tua.texto, t._area_da_faixa.visible], [[], "", "Último som", false], "nada manda girar")
				c.certo(girando.call() - antes_girou < 0.6, "o tempo de girar para com o aviso")
				_sem_ouvir(tela, 12.0)
				_tecla(raiz, KEY_ENTER)
				Teclado.clique(raiz, Vector2(960, 970))
				tela._escolher(LA)
			c.igual(tela.regras.estado, passo, "Enter e clique nao respondem ao que nao esta na tela")
			tela.microfone.estado = Microfone.Estado.OUVINDO
			_tocar(tela, 0.0, 0.1)
			c.igual([tela.regras.estado, t._palavra.texto, t._ordem.texto, t._dica.texto, _visiveis(t._setas)], antes, "volta para onde estava")
			tela.free()


## Tentando voltar, o microfone passa por "ligando": o aviso fica. "Tudo certo" nao precisa mais dele.
func na_arvore_o_aviso_do_microfone_nao_pisca(c: Conferidor, raiz: Window) -> void:
	var tela := _no_passo(raiz, Estado.SUBA)
	tela.microfone.estado = Microfone.Estado.DESCONECTADO
	_sem_ouvir(tela, 0.6)
	for estado in [Microfone.Estado.LIGANDO, Microfone.Estado.DESCONECTADO, Microfone.Estado.LIGANDO]:
		tela.microfone.estado = estado
		_sem_ouvir(tela, 0.1)
		c.igual(tela._afinar._ordem.texto, "O microfone parou de responder", "segue")
	tela.regras.estado = Estado.TUDO
	_sem_ouvir(tela, 0.1)
	c.igual(tela._afinar._palavra.texto, "Tudo certo", "acabou")
	tela.free()


## Nem sempre a culpa e da permissao.
func na_arvore_diz_por_que_nao_abriu(c: Conferidor, raiz: Window) -> void:
	var causas := Microfone.Entrada.Causa
	for caso in [[causas.SEM_PERMISSAO, "O Windows não liberou o microfone"], [causas.OCUPADO, "Microfone ocupado"], [causas.NAO_SEI, "O microfone não abriu"]]:
		var tela := _abrir(raiz)
		tela.microfone.estado = Microfone.Estado.NEGADO
		tela.microfone.causa = caso[0]
		tela._process(0.016)
		c.igual(tela._qual._ouvindo.texto, caso[1], "na escolha")
		tela._escolher(LA)
		for i in 40:
			tela._process(0.016)
		c.igual(tela._afinar._ordem.texto, caso[1], "afinando")
		tela.free()


## Nenhuma frase passa da borda, nem o numero sai da caixa, em nenhuma corda.
func na_arvore_tudo_cabe(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	tela._escolher(SOL)
	tela.regras._quase_solta._ouvidas.assign([-850.0])
	for corda in 4:
		tela.regras.corda = corda
		for estado in Estado.values():
			for cents in [-2400.0, -350.0, -30.0, 30.0, 350.0, 1800.0]:
				for confirmada in [false, true]:
					for outra in 4:
						tela.regras._confirmada = confirmada
						tela.regras.parece_a_corda = outra
						tela.regras.estado = estado
						tela.regras.cents = cents
						tela.regras.hz = _hz(corda, cents)
						t.mostrar(1.0)
						_cabe(c, t._ordem, 1865.0)
						_cabe(c, t._dica, 1865.0)
						_cabe(c, t._palavra, 700.0)
						_cabe(c, t._hz, 760.0)
						c.certo(t._numero.position.x > 50.0, "numero fora da caixa: " + t._numero.texto)
						c.certo(Letra.largura(t._falta.texto, t._falta.tamanho) < 490.0, "nao cabe: " + t._falta.texto)
	for problema in Tela.PROBLEMAS.values() + Tela.POR_MOTIVO.values():
		tela.regras.estado = Estado.SILENCIO
		t.problema = problema
		t.mostrar(1.0)
		_cabe(c, t._ordem, 1865.0)
		tela._qual.mostrar(0.0, problema)
		_cabe(c, tela._qual._ouvindo, 1500.0)
	tela.free()


func _cabe(c: Conferidor, letra: Letra, ate: float) -> void:
	c.certo(letra.position.x + Letra.largura(letra.texto, letra.tamanho) < ate, "nao cabe: " + letra.texto)


func _abrir(raiz: Window) -> Tela:
	var tela: Tela = load("res://afinador/tela_do_afinador.tscn").instantiate()
	tela.microfone = Microfone.new()
	tela.microfone.estado = Microfone.Estado.OUVINDO
	tela.tree_exiting.connect(tela.microfone.free)
	raiz.add_child(tela)
	return tela


## O som chega em blocos de 0,4 s, com todas as leituras de uma vez.
func na_arvore_som_em_blocos_grandes(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	tela.regras.escolher_corda(2)
	for bloco in 4:
		for i in 34:
			_hora += 0.0116
			tela.microfone.leitura = {"hora": _hora, "hz": _hz(2, -50.0), "duas": false}
			tela.microfone.leu.emit(tela.microfone.leitura)
		tela._process(0.4)
	c.certo(tela.regras.soando, "ouve")
	c.perto(tela.regras.hz, _hz(2, -50.0), 0.5, "mostra os Hz")
	c.igual(tela.regras.girar, Tela.Afinador.Girar.SUBIR, "e manda girar")
	tela.free()


## A tela no passo pedido, com a La tocada de verdade ate la.
func _no_passo(raiz: Window, passo: int) -> Tela:
	var tela := _abrir(raiz)
	_soltar_a_trava(tela)
	tela._escolher(LA)
	tela._agora = func() -> float: return _hora
	if passo == Estado.PARECE_ESPERA:
		_tocar(tela, _hz(LA, -700.0), 6.0)
		_tocar(tela, 0.0, 1.0)
	else:
		for vez in 1 if passo == Estado.MUITO_GRAVE else 3:
			_tocar(tela, _hz(LA, -1150.0), 1.0)
			_tocar(tela, 0.0, 1.0)
		for vez in 40:
			if tela.regras.estado == passo or passo == Estado.MUITO_GRAVE:
				break
			if tela.regras.estado == Estado.NAO_SUBIU:
				_tocar(tela, _hz(LA, -1150.0), 1.0)
			if passo == Estado.CRAVELHA_CERTA and tela.regras.estado == Estado.TESTE_DA_CRAVELHA:
				_tocar(tela, _hz(LA, -1155.0 - Margens.AFINADOR_TESTE_CENTS), 0.8)
			elif not tela.regras.estado in Tela.Afinador.GIRAM_SEM_SOM:
				tela._responder()
			_tocar(tela, 0.0, 1.1)
	return tela


func _sem_ouvir(tela: Tela, segundos: float) -> void:
	for i in roundi(segundos * 60.0):
		_hora += 1.0 / 60.0
		tela._process(1.0 / 60.0)


func _soltar_a_trava(tela: Tela) -> void:
	for filho in tela.get_children():
		if filho is Trava:
			filho.aberta_ha = 1.0


func _hz(corda: int, cents: float) -> float:
	return 440.0 * pow(2.0, (Tela.Afinador.CORDAS[corda].nota - 69) / 12.0 + cents / 1200.0)


## hz = 0 e silencio.
func _tocar(tela: Tela, hz: float, segundos: float, duas := false) -> void:
	for i in roundi(segundos * 60.0):
		_hora += 1.0 / 60.0
		tela.microfone.leitura = {"hora": _hora, "hz": hz, "duas": duas}
		tela._process(1.0 / 60.0)


func _visiveis(nos: Dictionary) -> Array:
	return nos.keys().filter(func(q): return nos[q].visible)


func _tecla(raiz: Window, qual: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = qual
	e.physical_keycode = qual
	e.pressed = true
	raiz.push_input(e)
