extends RefCounted
## O bote, a tela final e a cortina, do ultimo erro ate os botoes.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Cena := preload("res://perder/cena.gd")
const Bote := preload("res://perder/bote.gd")
const Cortina := preload("res://perder/cortina.gd")
const Tocar := preload("res://tocar/tela_de_tocar.gd")
const Menu := preload("res://menu/menu.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Margens := preload("res://ajustes/margens.gd")
const Estado := Tocar.Estado
const Susto := Opcoes.Susto
const ARQUIVO := "user://teste_perder.cfg"


func teste_pecas_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Cena.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Cena.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)
	for quem in ["jane", "beethoven", "jacques"]:
		var bote := Bote.new(quem)
		for camada in bote._camadas:
			c.certo(bote._quadros.has(camada), "%s sem os tempos de %s" % [quem, camada])
		_soltar(bote, [bote._camadas.values(), bote._dentro.values(), [bote._boca, bote._preto, bote.fim]])


func teste_anda_em_linha_reta(c: Conferidor) -> void:
	var q := [[1.0, 0.0, 10.0, 1.0, 0.0], [2.0, 100.0, 20.0, 3.0, 1.0], [2.5, 0.0, 0.0, 1.0, 1.0]]
	for caso in [[0.0, [0.0, 10.0, 1.0, 0.0]], [1.5, [50.0, 15.0, 2.0, 0.5]], [2.0, [100.0, 20.0, 3.0, 1.0]], [9.0, [0.0, 0.0, 1.0, 1.0]]]:
		c.igual(Cena.em(q, caso[0]), caso[1], "aos %.1f s" % caso[0])


## Nada pisca: o vermelho, o preto e o fim entram uma vez e nao voltam.
func teste_nada_pisca(c: Conferidor) -> void:
	for quem in ["jane", "beethoven", "jacques"]:
		var bote := Bote.new(quem)
		for camada in ["vermelho", "boca", "preto", "final"]:
			var antes := 0.0
			for i in 300:
				var agora: float = Cena.em(bote._quadros[camada], i / 60.0)[3]
				c.certo(agora >= antes and agora - antes < 0.2, "%s aos %.2f s" % [camada, i / 60.0])
				antes = agora
		_soltar(bote, [bote._camadas.values(), bote._dentro.values(), [bote._boca, bote._preto, bote.fim]])


## Os dois panos se encontram no meio, e nenhum pedaco do palco sobra dentro do quadro.
func na_arvore_a_cortina_fecha_sem_vao(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Susto.SEM)
	_errar_ate_perder(tela)
	tela._process(2.3)
	var panos: Array = tela._cortina._panos
	var esquerda: Rect2 = panos[0].transform * _area(panos[0])
	var direita: Rect2 = panos[1].transform * _area(panos[1])
	c.certo(esquerda.position.x <= 0.0 and direita.end.x >= 1920.0, "de ponta a ponta")
	c.certo(esquerda.end.x > direita.position.x + 20.0, "sem vao no meio")
	c.certo(esquerda.position.y <= 0.0 and esquerda.end.y >= 1080.0, "de cima a baixo")
	c.certo(tela._frente.position.y > 1080.0, "a partitura e o painel ja sairam")
	_fechar(tela)


func na_arvore_no_bote_a_tela_para_com_o_trono_vazio(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Susto.COMPLETO)
	tela.juiz.estados[0] = Estado.ERROU
	tela.mostrar(tela.musica.comeco_s + 0.3 * tela.musica.batida_s())
	_errar_ate_perder(tela, false)
	var trono: Node2D = tela._palco._caras.trono_quase
	var vazio: Array = trono.get_children().map(func(_n): return false)
	vazio[0] = true
	c.igual([tela._palco.cara, trono.get_children().map(func(n): return n.visible)], ["trono_quase", vazio], "o trono fica, e quem estava nele nao")
	c.certo(tela._bote.sorrindo.visible, "quem estava nele agora e do bote")
	c.igual(tela._painel._pontos.texto, "0", "o painel fica como estava")
	c.igual(tela._esteira.aviso(0), 1.0, "com o ultimo aviso")
	var batida: float = tela._partitura.batida
	tela._process(1.0)
	c.igual(tela._partitura.batida, batida, "a partitura para")
	c.igual(trono.get_children().map(func(n): return n.visible), vazio, "e o trono segue vazio")
	_fechar(tela)


## Depois do ultimo erro, notas, resultados e painel ficam como estavam. O aviso da nota que
## acabou com a musica ja aparece inteiro.
func na_arvore_a_partitura_para_no_ultimo_erro(c: Conferidor, raiz: Window) -> void:
	for musica in ["estrelinha", "ode_a_alegria", "frere_jacques"]:
		for susto in Susto.values():
			var tela := _abrir(raiz, susto, musica)
			tela.comecar()
			var qual: int = {"estrelinha": 12, "ode_a_alegria": 14, "frere_jacques": 16}[musica]
			for i in qual:
				tela.juiz.estados[i] = Estado.ACERTOU
			tela.juiz.atual = qual
			tela.placar.julgadas = 30
			tela.placar.plateia = 3
			tela.placar.usou_a_chance = true
			tela.mostrar(tela.musica.comeco_s + (tela.musica.notas[qual].tempo + 0.4) * tela.musica.batida_s())
			tela.juiz.estados[qual] = Estado.ERROU
			tela._julgou(qual, Estado.ERROU)
			var curta: bool = tela.musica.notas[qual].dura < 1.0
			var e := tela._esteira
			var diz := func() -> Array: return [e.aviso(qual), e.aviso_rapido()[0], e.aviso_rapido()[1], e.visto(qual), e.fogo(qual)]
			var errou := [0.0, qual, 1.0, 0.0, 0.0] if curta else [1.0, -1, 0.0, 0.0, 0.0]
			c.certo(tela.ja_perdeu, musica)
			c.igual(diz.call(), errou, "%s: a esteira ja diz Errou" % musica)
			var batida: float = tela._partitura.batida
			var estados: Array = tela.juiz.estados.duplicate()
			for i in 60:
				tela._process(0.05)
				c.certo(tela._partitura.batida == batida and tela.juiz.estados == estados and diz.call() == errou, "parada aos %.2f s" % tela._perdeu_ha)
			_fechar(tela)


## O som da cena comeca no primeiro quadro dela, uma vez so. O tempo dele ja conta da perda.
func na_arvore_a_cena_comeca_com_o_som(c: Conferidor, raiz: Window) -> void:
	for susto in [Susto.COMPLETO, Susto.LEVE]:
		var tela := _abrir(raiz, susto)
		var cena := _cena(tela)
		c.certo(not cena.som.playing, "calado antes")
		_errar_ate_perder(tela)
		c.certo(cena.som.playing, "comeca na perda")
		c.igual(cena.som.volume_db, 0.0, "no volume do arquivo")
		cena.som.stop()
		tela._process(1.0)
		c.certo(not cena.som.playing, "uma vez so")
		_fechar(tela)


## Ao abrir a musica a cena e desenhada uma vez, escondida, e some. Quem perde antes disso
## tambem ve a cena certa.
func na_arvore_a_cena_e_desenhada_antes(c: Conferidor, raiz: Window) -> void:
	for susto in [Susto.COMPLETO, Susto.LEVE]:
		var tela := _abrir(raiz, susto)
		var cena := _cena(tela)
		c.certo(cena.visible and cena.z_index < -50 and cena.modulate.a < 0.02 and not cena.som.playing, "atras do cenario, e calada")
		_errar_ate_perder(tela)
		c.igual([cena.visible, cena.z_index, cena.modulate.a, cena.fim.visible], [true, 0, 1.0, false], "perdeu logo")
		raiz.get_tree().process_frame.emit()
		raiz.get_tree().process_frame.emit()
		raiz.get_tree().process_frame.emit()
		c.certo(cena.visible, "e a cena segue")
		_fechar(tela)
		tela = _abrir(raiz, susto)
		for i in 3:
			raiz.get_tree().process_frame.emit()
		c.igual([_cena(tela).visible, _cena(tela).z_index, _cena(tela).modulate.a, _cena(tela).fim.visible], [false, 0, 1.0, false], "some sozinha")
		_fechar(tela)


## Dura ate os botoes aparecerem inteiros. Antes, nenhuma tecla nem clique vale.
func na_arvore_os_botoes_so_valem_no_fim(c: Conferidor, raiz: Window) -> void:
	for susto in Susto.values():
		var tela := _abrir(raiz, susto)
		var pedidos := []
		tela.saiu.connect(func(): pedidos.append("menu"))
		tela.de_novo.connect(func(): pedidos.append("de novo"))
		_errar_ate_perder(tela)
		var fim: Node = _cena(tela).fim
		var dura: float = _cena(tela).dura
		c.igual(dura, 4.8 if susto == Susto.COMPLETO else 2.8, "duracao")
		c.igual(fim._numero.texto, "2%", "porcentagem")
		for i in 10:
			for t in [KEY_ENTER, KEY_SPACE, KEY_DOWN, KEY_ESCAPE]:
				Teclado.tecla(raiz, t)
			Teclado.clique(raiz, Vector2(960, 660))
			Teclado.clique(raiz, Vector2(960, 880))
			tela._process((dura - 0.02) / 10.0)
		c.igual(pedidos, [], "nada antes do fim")
		c.certo(not fim.aberto, "ainda fechado")
		tela._process(0.03)
		c.certo(fim.aberto and fim.visible and is_equal_approx(fim.self_modulate.a, 1.0), "aberto e inteiro")
		Teclado.tecla(raiz, KEY_ENTER)
		Teclado.tecla(raiz, KEY_DOWN)
		Teclado.tecla(raiz, KEY_ENTER)
		Teclado.clique(raiz, Vector2(960, 660))
		Teclado.clique(raiz, Vector2(960, 880))
		Teclado.tecla(raiz, KEY_ESCAPE)
		c.igual(pedidos, ["de novo", "menu", "de novo", "menu", "menu"], "abre em tentar de novo")
		_fechar(tela)


func na_arvore_na_cortina_a_musica_some_aos_poucos(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Susto.LEVE)
	_errar_ate_perder(tela)
	var volumes := []
	for ate in [0.5, 1.1, 1.65, 2.19]:
		tela._process(ate - tela._perdeu_ha)
		volumes.append(db_to_linear(tela._som.volume_db - Margens.MUSICA_DB))
	for i in 4:
		c.perto(volumes[i], [1.0, 1.0, 0.5, 0.01][i], 0.01, "volume")
	c.certo(tela._som.playing, "ainda baixinho")
	tela._process(0.1)
	c.certo(not tela._som.playing, "silencio")
	_fechar(tela)


## Perdeu na ultima nota, ou o som dela chegou depois de a musica acabar.
func na_arvore_perder_na_ultima_nota(c: Conferidor, raiz: Window) -> void:
	for musica in ["estrelinha", "ode_a_alegria", "frere_jacques"]:
		for susto in Susto.values():
			var tela := _abrir(raiz, susto, musica)
			var avisos := []
			tela.perdeu.connect(func(_f, _p): avisos.append("perdeu"))
			tela.acabou.connect(func(_p): avisos.append("acabou"))
			tela.placar.julgadas = 30
			tela.placar.plateia = 3
			tela.placar.usou_a_chance = true
			tela._som.stop()
			tela._julgou(tela.musica.notas.size() - 1, Estado.ERROU)
			for i in 100:
				tela._process(0.1)
			c.igual(avisos, ["perdeu"], "%s, uma tela so" % musica)
			c.certo(_cena(tela).fim.aberto, "com os botoes")
			_fechar(tela)


func na_arvore_tentar_de_novo_comeca_do_zero(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(jogo)
	for susto in Susto.values():
		jogo._opcoes.guardar_susto(susto)
		jogo._tocar("res://musicas/ode_a_alegria")
		for vez in 3:
			var antes: Tocar = jogo._tela
			_errar_ate_perder(antes, false)
			antes._process(5.0)
			Teclado.tecla(raiz, KEY_ENTER)
			var tela: Tocar = jogo._tela
			# O computador dos testes pode nao ter microfone.
			tela.microfone.desligar()
			tela.comecar()
			c.certo(tela != antes and not antes.is_inside_tree(), "outra tela")
			c.igual([tela.pasta_da_musica, tela.placar.susto], ["res://musicas/ode_a_alegria", susto], "a mesma musica e o mesmo susto")
			c.igual([tela.placar.plateia, tela.placar.pontos, tela.placar.usou_a_chance, tela.ja_perdeu], [70, 0, false, false], "do zero")
			c.igual([tela._som.playing, tela._som.volume_db, tela._frente.position.y], [true, Margens.MUSICA_DB, 0.0], "com som, e a partitura no lugar")
			c.certo(not _cena(tela)._comecou, "sem nada do fim na tela")
		_errar_ate_perder(jogo._tela, false)
		jogo._tela._process(5.0)
		Teclado.tecla(raiz, KEY_DOWN)
		Teclado.tecla(raiz, KEY_ENTER)
		c.certo(jogo._tela is Menu and jogo._tela._escolhas.escolhido() == 0, "Menu volta ao menu")
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO)


func _abrir(raiz: Window, susto: Susto, musica := "estrelinha") -> Tocar:
	var tela: Tocar = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.microfone = Tocar.Microfone.new()
	tela.placar.susto = susto
	tela.pasta_da_musica = "res://musicas/" + musica
	raiz.add_child(tela)
	tela.set_process(false)
	return tela


func _errar_ate_perder(tela: Tocar, comeca := true) -> void:
	if comeca:
		tela.comecar()
		tela._process(0.016)
	tela.juiz.estados[0] = Estado.ERROU
	tela.placar.certas = 1
	for i in 30:
		if not tela.ja_perdeu:
			tela._julgou(1, Estado.ERROU)


func _cena(tela: Tocar) -> Cena:
	return tela._bote if tela._bote else tela._cortina


func _area(peca: Node2D) -> Rect2:
	var s: Sprite2D = peca.get_child(0)
	return Rect2(s.position, s.texture.get_size())


func _fechar(tela: Tocar) -> void:
	tela.microfone.free()
	tela.free()


func _soltar(cena: Node, grupos: Array) -> void:
	for grupo in grupos:
		for no in grupo:
			if no.get_parent() == null:
				no.free()
	cena.free()
