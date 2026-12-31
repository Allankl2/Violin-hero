extends RefCounted
## A musica espera quando nao ha microfone, e volta do comeco da nota.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Preparo := preload("res://antes_da_musica/preparo_do_som.gd")
const Lista := preload("res://opcoes/tela_do_microfone.gd")
const Placar := preload("res://tocar/placar.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Musica := preload("res://tocar/musica.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Aviso := preload("res://pausa/aviso.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Microfone := Tela.Microfone
const Liga := Microfone.Estado
const Causa := Microfone.Entrada.Causa
const Motivo := Microfone.Motivo
const Estado := Tela.Estado


func teste_pecas_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Aviso.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Aviso.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


## A nota refeita comeca do zero. As de antes ainda recebem o som a caminho, e as seguintes nao.
func teste_o_juiz_refaz_a_nota(c: Conferidor) -> void:
	var m := Musica.new()
	m.bpm = 60.0
	for i in 4:
		m.notas.append(Musica.nota(i, 1.0, "A4", 69 + 2 * i, 2, 0))
	var j := Juiz.new(m)
	var ouvir := func(de: float, ate: float, midi: int) -> void:
		var s := de
		while s < ate:
			j.ler(s, 440.0 * pow(2.0, (midi - 69) / 12.0), -20.0, true)
			s += 0.01
	ouvir.call(0.0, 0.5, 69)
	j.refazer(1)
	ouvir.call(0.5, 0.97, 69)
	c.igual(j.estados, [Estado.ACERTOU, Estado.VEM, Estado.VEM, Estado.VEM], "a de antes acabou certa")
	ouvir.call(1.0, 2.5, 60)
	c.igual(j.atual, 1, "a refeita espera")
	j.retomar(0.9)
	ouvir.call(1.0, 1.4, 71)
	j.refazer(1)
	j.retomar(0.9)
	c.igual(j.estados[1], Estado.VEM, "o que ela tinha sumiu")
	j.avancar(1.6)
	c.igual(j.estados[1], Estado.ERROU, "e nao tocar de novo e erro")


func na_arvore_sem_microfone_a_musica_nao_comeca(c: Conferidor, raiz: Window) -> void:
	for motivo in [Liga.SEM_MICROFONE, Liga.NEGADO, Liga.DESCONECTADO]:
		var tela := _abrir(raiz, motivo)
		tela.comecar()
		_passar(tela, 1.6 if motivo == Liga.DESCONECTADO else 0.016)
		c.igual([tela._som.playing, tela._sem_microfone.visible], [false, true], "%s: avisa, e nada toca" % Liga.keys()[motivo])
		tela._process(20.0)
		c.igual([tela._partitura.batida, tela.placar.julgadas, tela.placar.plateia], [tela._partitura.batida, 0, 70], "nada conta")
		tela.microfone.estado = Liga.LIGANDO
		tela._process(0.016)
		c.certo(tela._sem_microfone.visible, "abrindo ainda nao e ouvindo")
		tela.microfone.estado = Liga.OUVINDO
		var antes := Tela._agora()
		tela._process(0.016)
		c.igual([tela._som.playing, tela._sem_microfone.visible, tela._volta.visible], [true, false, false], "volta sozinha, do comeco da musica")
		# O relogio e o de verdade: num computador ocupado, este teste demora.
		var agora := Tela._agora()
		c.certo(tela._relogio.segundo(agora) < agora - antes + 0.1, "com a contagem dela")
		_fechar(tela)


## Cada motivo diz o que resolve, e troca de texto se mudar no meio da espera.
func na_arvore_o_cartao_diz_o_motivo(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.NEGADO)
	var aviso := tela._sem_microfone
	aviso.abre_o_windows = true
	tela.comecar()
	var frases := func() -> Array:
		return aviso._cartao.get_children().filter(func(q): return q is Aviso.Letra).map(func(q): return q.texto)
	const ANTES := "A música só começa quando ele abrir."
	tela._process(0.016)
	c.igual(frases.call(), ["O microfone não abriu", "Escolha outro como padrão no som", "do Windows e o jogo volta sozinho", ANTES, "Abrir o som do Windows", "Menu"], "sem saber por que")
	tela.microfone.causa = Causa.OCUPADO
	tela._process(0.016)
	c.igual(frases.call(), ["Microfone ocupado", "Outro programa está usando ele.", "Feche e o jogo volta sozinho", ANTES, "Menu"], "o motivo mudou")
	tela.microfone.causa = Causa.SEM_PERMISSAO
	tela._process(0.016)
	c.igual(frases.call(), ["O Windows não deixou", "O jogo está sem permissão.", "Permita e ele volta sozinho", ANTES, "Abrir a permissão", "Menu"], "sem permissao")
	tela.microfone.estado = Liga.LIGANDO
	tela._process(0.016)
	c.igual(frases.call()[0], "O Windows não deixou", "tentando de novo, ainda vale")
	tela.microfone.estado = Liga.SEM_MICROFONE
	tela._process(0.016)
	c.igual([aviso._geral.visible, frases.call(), aviso._menu.position], [true, [], aviso.MENU.position], "desligado: o aviso de sempre")
	_fechar(tela)


func na_arvore_no_meio_da_musica_nada_conta(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.OUVINDO)
	tela.comecar()
	tela._volta_em = 100.0
	tela._relogio.pausar(Tela._agora())
	tela.microfone.estado = Liga.NEGADO
	tela._process(0.016)
	var frases := tela._sem_microfone._cartao.get_children().filter(func(q): return q is Aviso.Letra).map(func(q): return q.texto)
	c.certo("A música espera. Nada conta como erro." in frases, "depois da primeira nota: %s" % [frases])
	_fechar(tela)


## Enter e clique abrem a pagina do Windows. O que ja vinha a caminho, nao. Se nao abre, o botao sai.
func na_arvore_botao_do_cartao(c: Conferidor, raiz: Window) -> void:
	for clique in [false, true]:
		for motivo in [Motivo.SEM_PERMISSAO, Motivo.NAO_ABRIU]:
			var tela := _abrir(raiz, Liga.NEGADO)
			var aviso := tela._sem_microfone
			aviso.abre_o_windows = true
			tela.microfone.causa = Causa.SEM_PERMISSAO if motivo == Motivo.SEM_PERMISSAO else Causa.NAO_SEI
			tela.comecar()
			tela._process(0.016)
			var entrada := Falsa.new()
			tela.microfone.entrada = entrada
			var pagina := "ms-settings:privacy-microphone" if motivo == Motivo.SEM_PERMISSAO else "ms-settings:sound"
			var apertar := func() -> void:
				if clique:
					Teclado.clique(raiz, Vector2(700, 970))
				else:
					Teclado.tecla(raiz, KEY_ENTER)
			_esperar(aviso, 0.2)
			aviso._process(3.0)
			apertar.call()
			c.igual(entrada.paginas, PackedStringArray(), "sobra da tela de antes, tambem com a tela congelada por 3 s")
			# Fica um tempo sem botao. Quando ele entra no lugar do Menu, a trava comeca de novo.
			tela.microfone.causa = Causa.OCUPADO
			tela._process(0.016)
			_esperar(aviso, 0.5)
			tela.microfone.causa = Causa.SEM_PERMISSAO if motivo == Motivo.SEM_PERMISSAO else Causa.NAO_SEI
			tela._process(0.016)
			_esperar(aviso, 0.2)
			apertar.call()
			c.igual(entrada.paginas, PackedStringArray(), "o botao acabou de entrar no lugar do Menu")
			_esperar(aviso, 0.2)
			apertar.call()
			c.igual(entrada.paginas, PackedStringArray([pagina]), "abre a pagina")
			# Nos testes, a pagina nao abre.
			tela._process(0.016)
			c.igual([aviso._abrir.visible, aviso._menu.position.x], [false, aviso.MENU_DO_MOTIVO.position.x], "o botao sai e o Menu volta ao meio")
			apertar.call()
			c.igual(entrada.paginas.size(), 1, "sem botao, nada")
			var saiu := [0]
			tela.saiu.connect(func(): saiu[0] += 1)
			Teclado.clique(raiz, Vector2(960, 970))
			Teclado.tecla(raiz, KEY_ESCAPE)
			c.igual(saiu[0], 2, "Menu e Esc")
			_fechar(tela)


## Na musica e no preparo do som, o botao do aviso faz o mesmo: abre a pagina certa do Windows, e so sai se
## ela nao abriu. Ou abre a lista por cima de tudo, que volta para a tela certa.
func na_arvore_o_aviso_resolve_igual_nas_duas_telas(c: Conferidor, raiz: Window) -> void:
	for cena in ["res://tocar/tela_de_tocar.tscn", "res://antes_da_musica/preparo_do_som.tscn"]:
		for caso in [[Motivo.SEM_PERMISSAO, true], [Motivo.SEM_PERMISSAO, false], [Motivo.NAO_ABRIU, true], [Motivo.NAO_ABRIU, false], [Motivo.ESTE_NAO_ABRIU, true]]:
			var texto := "%s, %s" % [cena.get_file(), caso]
			var na_medida: bool = "preparo" in cena
			var m := Microfone.new()
			var entrada := Falsa.new()
			entrada.pagina_abre = caso[1]
			m.entrada = entrada
			m.opcoes = Opcoes.new("user://teste_aviso_nas_duas.cfg")
			m.estado = Liga.NEGADO
			m.causa = Causa.SEM_PERMISSAO if caso[0] == Motivo.SEM_PERMISSAO else Causa.NAO_SEI
			if caso[0] == Motivo.ESTE_NAO_ABRIU:
				m.opcoes.guardar_microfone("USB")
				_falhar_so_este(m)
			var tela: Control = load(cena).instantiate()
			tela.microfone = m
			raiz.add_child(tela)
			tela.set_process(false)
			if na_medida:
				tela._trava.aberta_ha = 1.0
			else:
				tela.comecar()
			var aviso: Node2D = tela._sem_microfone
			aviso.abre_o_windows = true
			tela._process(0.016)
			c.igual([aviso.visible, aviso._motivo], [true, caso[0]], texto + ": o aviso")
			_esperar(aviso, 0.4)
			Teclado.tecla(raiz, KEY_ENTER)
			tela._process(0.016)
			if caso[0] == Motivo.ESTE_NAO_ABRIU:
				var lista := tela.get_child(-1) as Lista
				c.certo(lista != null and not aviso.visible, texto + ": a lista por cima de tudo")
				if lista:
					c.igual([lista.microfone == m, lista.na_medida, lista.na_musica], [true, na_medida, not na_medida], texto + ": a lista sabe para onde volta")
				Teclado.tecla(raiz, KEY_ESCAPE)
				# Ele tenta abrir de novo, e nao abre.
				_falhar_so_este(m)
				tela._process(0.016)
				c.igual([tela.get_child(-1) is Lista, aviso.visible], [false, true], texto + ": Esc volta ao aviso")
				c.igual(entrada.paginas, PackedStringArray(), texto + ": nada do Windows")
			else:
				var pagina := "ms-settings:privacy-microphone" if caso[0] == Motivo.SEM_PERMISSAO else "ms-settings:sound"
				c.igual([entrada.paginas, aviso._abrir.visible], [PackedStringArray([pagina]), caso[1]], texto + ": a pagina, e o botao")
			raiz.remove_child(tela)
			tela.free()
			m.free()
			DirAccess.remove_absolute("user://teste_aviso_nas_duas.cfg")


static func _esperar(aviso: Node, segundos: float) -> void:
	for i in roundi(segundos / 0.02):
		aviso._process(0.02)


func na_arvore_espera_o_microfone_abrir(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.LIGANDO)
	tela.comecar()
	tela._process(0.3)
	c.igual([tela._som.playing, tela._sem_microfone.visible], [false, false], "espera sem dizer nada")
	tela.microfone.estado = Liga.OUVINDO
	tela._process(0.016)
	c.certo(tela._som.playing, "ouviu: comeca")
	_fechar(tela)
	tela = _abrir(raiz, Liga.LIGANDO)
	tela.comecar()
	for i in 12:
		tela._process(0.1)
	c.certo(tela._som.playing, "demorou: comeca assim mesmo")
	for i in 20:
		tela._process(0.1)
	c.igual([tela._som.stream_paused, tela._sem_microfone.visible], [true, true], "nao abriu: para")
	_fechar(tela)


## O microfone corta o som fraco: so chega zero ate a pessoa tocar a primeira nota.
func na_arvore_zeros_ate_a_primeira_nota(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.LIGANDO)
	tela.microfone._primeiro_som_us = 1
	tela.comecar()
	var avisou := false
	for i in 40:
		tela._process(0.1)
		avisou = avisou or tela._sem_microfone.visible
	c.igual([avisou, tela._som.playing], [false, true], "aberto e em silencio, por 4 s: nao e falta de microfone")
	tela.microfone.estado = Liga.MUDO
	for tempo in [-9.0, -5.0, -1.0, 0.1]:
		_por_no_tempo(tela, tempo)
		tela._vigiar_o_microfone(0.016)
		c.igual([tela._sem_microfone.visible, tela._som.stream_paused], [false, false], "tempo %.1f, so zeros" % tempo)
	tela.microfone.estado = Liga.OUVINDO
	for i in 20:
		_por_no_tempo(tela, 0.1 + 0.05 * i)
		var hora: float = Tela._agora() + tela._atraso()
		tela.microfone.leitura = {"nota": 69, "hz": 440.0, "cents": 0.0, "volume_db": -20.0, "certeza": 1.0, "tocando": true, "hora": hora, "entrada_db": -20.0}
		tela._vigiar_o_microfone(0.016)
		tela._ouvir()
		avisou = avisou or tela._sem_microfone.visible or tela._volta.visible
	c.igual([avisou, tela.juiz.estados[0], tela.placar.julgadas], [false, Estado.ACERTOU, 1], "tocou: a primeira vale, sem parar nada")
	_fechar(tela)


## Mudo de verdade: avisa quando a primeira nota passa inteira, e ela nao fica como erro.
func na_arvore_segue_mudo(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.MUDO)
	var antes := tela.placar.guardar()
	tela.comecar()
	tela._process(0.016)
	c.certo(tela._som.playing, "a musica comeca")
	tela.microfone.estado = Liga.OUVINDO
	tela._vigiar_o_microfone(2.1)
	tela._ultima_leitura = Tela._agora()
	tela.microfone.estado = Liga.MUDO
	var atraso: float = tela._atraso() / tela.musica.batida_s()
	_por_no_tempo(tela, 0.98 + atraso)
	tela._vigiar_o_microfone(0.016)
	tela._ouvir()
	c.igual([tela.juiz.estados[0], tela._sem_microfone.visible], [Estado.ERROU, false], "a nota ainda nao acabou")
	_por_no_tempo(tela, 1.02 + atraso)
	tela._vigiar_o_microfone(0.016)
	c.igual([tela._sem_microfone.visible, tela._relogio.pausado], [true, true], "acabou, e nada chegou")
	for i in 20:
		tela._process(1.0)
	c.igual([tela._sem_microfone.visible, tela.placar.julgadas], [true, 1], "espera o tempo que for")
	tela.microfone.estado = Liga.OUVINDO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._volta.visible, tela._partitura.batida], [false, true, 0.0], "volta na primeira nota")
	c.igual([tela.placar.guardar(), tela.juiz.estados[0], tela.juiz.atual], [antes, Estado.VEM, 0], "sem o erro")
	_fechar(tela)


## O microfone que caiu volta, mas so manda som quando a pessoa toca.
## So o escolhido nao abre: Enter abre a lista por cima da musica parada. Esc volta ao aviso, e um
## que abriu faz a musica voltar.
func na_arvore_escolher_outro_no_meio(c: Conferidor, raiz: Window) -> void:
	for antes_de_tudo in [false, true]:
		var tela := _abrir(raiz, Liga.LIGANDO if antes_de_tudo else Liga.OUVINDO)
		var m := tela.microfone
		m.opcoes = Opcoes.new("user://teste_lista_na_musica.cfg")
		m.opcoes.guardar_microfone("USB")
		var saiu := [0]
		tela.saiu.connect(func(): saiu[0] += 1)
		tela.comecar()
		tela._process(0.016)
		if not antes_de_tudo:
			tela._ja_ouviu = true
			_por_no_tempo(tela, 3.3)
			tela.juiz.atual = 3
		_falhar_so_este(m)
		tela._process(0.016)
		var aviso := tela._sem_microfone
		var frases := aviso._cartao.get_children().filter(func(q): return q is Aviso.Letra).map(func(q): return q.texto)
		c.igual(frases, ["O microfone não abriu", "Escolha outro na lista do jogo", "e a música começa" if antes_de_tudo else "e a música volta desta nota",
				"A música só começa com um que abra." if antes_de_tudo else "A música espera. Nada conta como erro.", "Escolher outro", "Menu"], "o aviso")
		var placar := tela.placar.guardar()
		_esperar(aviso, 0.4)
		Teclado.tecla(raiz, KEY_ENTER)
		c.certo(tela._sem_microfone.lista != null and not aviso.visible, "Enter abre a lista")
		var dicas := func() -> Array: return tela._sem_microfone.lista._texto.get_children().filter(func(q): return q is Aviso.Letra).map(func(q): return q.texto)
		c.certo("voltar à música" in dicas.call() and not "usar este e tocar" in dicas.call(), "sem usar este: %s" % [dicas.call()])
		Teclado.tecla(raiz, KEY_ENTER)
		c.certo(tela._sem_microfone.lista != null, "Enter no que nao abre nao faz nada")
		for i in 5:
			tela._process(1.0)
		c.igual([aviso.visible, tela._relogio.pausado or tela._espera_abrir], [false, true], "a musica segue parada, sem aviso por cima")
		Teclado.tecla(raiz, KEY_ESCAPE)
		c.igual([tela._sem_microfone.lista, aviso.visible, saiu[0]], [null, true, 0], "Esc volta ao aviso, e nao ao menu")
		_esperar(aviso, 0.4)
		Teclado.tecla(raiz, KEY_ENTER)
		m.estado = Liga.OUVINDO
		tela._sem_microfone.lista._testando = "Webcam"
		tela._sem_microfone.lista._process(0.016)
		c.certo("usar este e tocar" in dicas.call(), "este abriu: %s" % [dicas.call()])
		c.certo(tela._sem_microfone.lista != null and not tela._volta.visible, "abriu, e a tela nao some da mao")
		m._em_uso = "Webcam"
		m._lista = PackedStringArray(["Default", "Webcam"])
		m.entrada = Falsa.new()
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual([tela._sem_microfone.lista, aviso.visible, saiu[0], m.escolhido()], [null, false, 0, "Webcam"], "Enter usa e guarda")
		c.igual([tela._volta.visible, tela.placar.guardar()], [not antes_de_tudo, placar], "a contagem, ou a musica do zero")
		if antes_de_tudo:
			c.certo(tela._som.playing, "comeca")
		else:
			c.igual([tela._diz_na_volta, tela.juiz.atual], [tela.Volta.Diz.VOLTEI_A_OUVIR, 3], "na mesma nota")
		DirAccess.remove_absolute(m.opcoes._arquivo._caminho)
		_fechar(tela)


static func _falhar_so_este(m: Microfone) -> void:
	m._em_uso = "USB"
	m._so_este_falha = true
	m.causa = Causa.NAO_SEI
	m.estado = Liga.DESCONECTADO


## Tiraram a permissao no meio da musica: o Windows manda silencio, e o jogo leva 2 s para saber.
## As notas desse tempo voltam.
func na_arvore_sem_permissao_no_meio_nao_vira_erro(c: Conferidor, raiz: Window) -> void:
	for causa in [Causa.SEM_PERMISSAO, Causa.NAO_SEI]:
		var tela := _abrir(raiz, Liga.OUVINDO)
		tela.comecar()
		tela._process(0.016)
		tela._ja_ouviu = true
		for i in 4:
			tela.juiz.estados[i] = Estado.ACERTOU
			tela.juiz.atual = i + 1
			tela._julgou(i, Estado.ACERTOU)
		var antes := tela.placar.guardar()
		for i in [4, 5]:
			tela.juiz.estados[i] = Estado.ERROU
			tela.juiz.atual = i + 1
			tela._julgou(i, Estado.ERROU)
		_por_no_tempo(tela, 6.3)
		var faz: float = 2.2 * tela.musica.batida_s()
		tela.microfone._ultimo_som_vivo_us = int((Tela._agora() - faz) * 1e6)
		tela.microfone.causa = causa
		tela.microfone.estado = Liga.MUDO
		tela._vigiar_o_microfone(0.016)
		var sem: bool = causa == Causa.SEM_PERMISSAO
		c.igual(tela._sem_microfone.visible, sem, "so para se foi a permissao")
		if sem:
			tela.microfone.estado = Liga.OUVINDO
			tela._vigiar_o_microfone(0.016)
			c.igual([tela.juiz.atual, tela.placar.guardar()], [4, antes], "volta na nota em que o som sumiu, sem os erros")
		_fechar(tela)


## Tiraram a permissao, e a musica perdeu antes de o jogo saber: a derrota espera.
func na_arvore_a_derrota_espera_o_silencio_total(c: Conferidor, raiz: Window) -> void:
	for causa in [Causa.SEM_PERMISSAO, Causa.NAO_SEI]:
		var tela := _no_meio(raiz, 6.5)
		_calar(tela, 1.0)
		tela.placar.plateia = 0.0
		tela._process(0.016)
		c.igual(tela.ja_perdeu, false, "calado ha 1 s: espera")
		_calar(tela, 2.1)
		tela.microfone.causa = causa
		tela.microfone.estado = Liga.MUDO
		tela._process(0.016)
		var sem: bool = causa == Causa.SEM_PERMISSAO
		c.igual([tela._sem_microfone.visible, tela.ja_perdeu], [sem, not sem], "soube: so perde se nao foi a permissao")
		_fechar(tela)


## Esc antes de o jogo saber que tiraram a permissao: volta onde o som sumiu.
func na_arvore_pausa_no_silencio_total(c: Conferidor, raiz: Window) -> void:
	for causa in [Causa.SEM_PERMISSAO, Causa.NAO_SEI]:
		var tela := _no_meio(raiz, 6.5)
		_calar(tela, 1.5)
		tela._ultima_leitura = Tela._agora()
		tela._na_tela = tela._relogio.segundo(Tela._agora())
		var agora: float = tela._na_tela
		tela._pausar_e_perguntar()
		tela.microfone.causa = causa
		tela.microfone.estado = Liga.MUDO
		tela.microfone.estado_mudou.emit(Liga.MUDO)
		c.perto(tela._volta_em, agora - (1.5 + tela._atraso() if causa == Causa.SEM_PERMISSAO else 0.0), 0.05, "causa %d" % causa)
		_fechar(tela)


## O aparelho sai logo depois do silencio total: vale o ultimo som de verdade.
func na_arvore_aparelho_sai_no_silencio_total(c: Conferidor, raiz: Window) -> void:
	for caso in [[1.0, 1.0], [0.1, 0.0], [5.0, 0.0]]:
		var tela := _no_meio(raiz, 6.5)
		_calar(tela, caso[0])
		tela._ultima_leitura = Tela._agora()
		tela.microfone.estado = Liga.DESCONECTADO
		c.perto(tela._ouviu_ate(), tela._relogio.segundo(Tela._agora()) - tela._atraso() - caso[1], 0.05, "calado ha %.1f s" % caso[0])
		_fechar(tela)


## Microfone que corta todo o som fraco: o erro que perde veio no meio da nota, e a pessoa aperta Esc
## antes de o jogo saber por que calou. A pausa nao apaga esse erro.
func na_arvore_esc_no_silencio_nao_foge_da_derrota(c: Conferidor, raiz: Window) -> void:
	for caso in ["continua ja", "espera", "tocou na pausa", "permissao", "permissao que voltou", "esc quando ja sabe"]:
		var tela := _no_meio(raiz, 6.5)
		tela.placar.usou_a_chance = true
		tela.placar.plateia = 1
		_calar(tela, 1.0)
		tela._ultima_leitura = Tela._agora()
		tela._na_tela = tela._relogio.segundo(Tela._agora())
		tela._julgou(6, Estado.ERROU)
		c.igual([tela.placar.perdeu(), tela.ja_perdeu], [true, false], "%s: a derrota espera" % caso)
		if caso == "esc quando ja sabe":
			# O microfone acabou de virar mudo, e o Esc entra antes de a derrota ser conferida.
			_calar(tela, 2.1)
			tela.microfone.estado = Liga.MUDO
			tela.microfone.estado_mudou.emit(Liga.MUDO)
		tela._pausar_e_perguntar()
		if caso == "tocou na pausa":
			_calar(tela, 0.0)
		elif caso != "continua ja":
			_calar(tela, 2.1)
			tela.microfone.causa = Causa.SEM_PERMISSAO if "permissao" in caso else Causa.NAO_SEI
			tela.microfone.estado = Liga.MUDO
			tela.microfone.estado_mudou.emit(Liga.MUDO)
		if caso == "permissao que voltou":
			_calar(tela, 0.0)
			tela.microfone.estado = Liga.OUVINDO
			tela.microfone.estado_mudou.emit(Liga.OUVINDO)
		tela._continuar_da_pausa()
		if caso == "continua ja":
			c.igual([tela.ja_perdeu, tela._volta.visible, tela.placar.perdeu()], [false, false, true], "ainda nao sabe: segue, sem apagar o erro")
			_calar(tela, 0.0)
			tela._process(0.016)
		var fugiu: bool = "permissao" in caso
		c.igual([tela.ja_perdeu, tela._sem_microfone.visible, tela._volta.visible], [not fugiu, caso == "permissao", caso == "permissao que voltou"], caso)
		_fechar(tela)


## O erro que perde veio na ultima nota, em silencio, e a musica acabou antes de o jogo saber por que.
func na_arvore_perder_na_ultima_nota_em_silencio(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	var fatos := []
	tela.acabou.connect(func(_p): fatos.append("acabou"))
	_calar(tela, 1.0)
	tela.placar.usou_a_chance = true
	tela.placar.plateia = 0
	tela._som.stop()
	tela._process(0.016)
	c.igual([fatos, tela.ja_perdeu], [[], false], "espera")
	_calar(tela, 2.1)
	tela.microfone.estado = Liga.MUDO
	tela._process(0.016)
	c.igual([fatos, tela.ja_perdeu], [[], true], "perdeu")
	_fechar(tela)


func _calar(tela: Tela, faz: float) -> void:
	tela.microfone._ultimo_som_vivo_us = int((Tela._agora() - faz) * 1e6)


func na_arvore_volta_em_silencio(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	tela.microfone.estado = Liga.DESCONECTADO
	tela._process(0.016)
	tela.microfone.estado = Liga.MUDO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._volta.visible], [false, true], "abriu: conta e volta")
	_fechar(tela)


## So o que o jogo sabe. Quem parou de tocar perde como sempre.
func na_arvore_silencio_nao_para_a_musica(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	tela.microfone.estado = Liga.MUDO
	tela._process(0.016)
	c.certo(not tela._sem_microfone.visible, "ja ouviu antes: e silencio")
	tela.microfone.causa = Microfone.Entrada.Causa.SEM_PERMISSAO
	tela._process(0.016)
	c.certo(tela._sem_microfone.visible, "o Windows tirou a permissao")
	_fechar(tela)


## Caiu no meio da nota 7. O jogo so nota um segundo depois, com a 7 e a 8 ja erradas.
func na_arvore_volta_no_comeco_da_nota(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	var antes := tela.placar.guardar()
	tela._ultima_leitura = Tela._agora() + tela._atraso() - 1.0
	tela._relogio._zero -= 1.0
	for i in [6, 7]:
		tela.juiz.estados[i] = Estado.ERROU
		tela.juiz.atual = i + 1
		tela._julgou(i, Estado.ERROU)
	tela._esteira.atualizar()
	tela.microfone.estado = Liga.DESCONECTADO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._relogio.pausado, tela._som.stream_paused], [false, true, true], "para na hora, e o aviso espera o motivo")
	_passar(tela, 1.6)
	c.certo(tela._sem_microfone.visible, "avisa")
	tela.microfone.estado = Liga.OUVINDO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._volta.visible, tela._volta._numero.texto], [false, true, "3"], "voltei a ouvir")
	c.igual([tela.placar.guardar(), tela._erros_seguidos, tela.juiz.atual], [antes, 0, 6], "os dois erros sumiram")
	c.igual([tela.juiz.estados[6], tela.juiz.estados[7]], [Estado.VEM, Estado.VEM], "e as notas voltam a esperar")
	c.perto(tela._partitura.batida, tela.musica.notas[6].tempo, 1e-6, "a nota em cima da linha")
	c.igual([tela._esteira.fogo(6), tela._esteira.aviso(6), tela._esteira.aviso(7), tela._esteira.aviso(5)], [0.0, 0.0, 0.0, 0.0], "sem fogo e sem aviso")
	# Cai de novo na contagem: ela recomeca, na mesma nota.
	tela._acaba_a_volta = Tela._agora() + 0.1
	tela._process(0.016)
	c.igual([tela._volta._numero.texto, tela._relogio.pausado], ["1", false], "o arco ja pode comecar")
	tela.microfone.estado = Liga.DESCONECTADO
	tela._process(0.016)
	c.igual([tela._volta.visible, tela._sem_microfone.visible, tela._relogio.pausado], [false, false, true], "caiu de novo")
	tela.microfone.estado = Liga.OUVINDO
	tela._process(0.016)
	c.igual([tela._volta._numero.texto, tela.juiz.atual], ["3", 6], "conta de novo, na mesma nota")
	tela._acaba_a_volta = Tela._agora() + 0.1
	tela._process(0.016)
	tela._acaba_a_volta = Tela._agora()
	tela._process(0.016)
	c.igual([tela._volta.visible, tela._som.playing, tela._som.stream_paused], [false, true, false], "a musica volta")
	c.perto(tela._som.get_playback_position(), tela._relogio.segundo(Tela._agora()), 0.03, "som e partitura juntos")
	_fechar(tela)


## O erro que faria perder so conta se veio antes de o microfone cair.
func na_arvore_perder_e_ficar_sem_microfone(c: Conferidor, raiz: Window) -> void:
	for perdeu_antes in [false, true]:
		var tela := _no_meio(raiz, 6.5)
		tela.placar.usou_a_chance = true
		tela.placar.plateia = 5
		tela._relogio.pausar(Tela._agora())
		var quais := [5, 6] if perdeu_antes else [6, 7]
		tela._julgou(quais[0], Estado.ERROU)
		tela._julgou(quais[1], Estado.ACERTOU)
		c.igual([tela.placar.plateia, tela.ja_perdeu], [0, false], "acabou a plateia, com o jogo parado")
		tela._volta_em = tela._segundo_da_nota(6) + 0.1
		tela.microfone.estado = Liga.DESCONECTADO
		tela._process(0.016)
		tela.microfone.estado = Liga.OUVINDO
		tela._process(0.016)
		c.igual([tela.ja_perdeu, tela._volta.visible, tela.placar.plateia], [perdeu_antes, not perdeu_antes, 0 if perdeu_antes else 5], "perdeu antes: %s" % perdeu_antes)
		_fechar(tela)


## Entre duas notas, volta na que vem. Depois da ultima, segue ate o fim.
func na_arvore_volta_na_nota_certa(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	var b: float = tela.musica.batida_s()
	for caso in [[6.0, 6], [6.5, 6], [tela.musica.solta_em(6) + 0.01, 7], [7.0, 6], [8.0, 7], [46.5, 41], [47.99, -1]]:
		tela._volta_em = tela.musica.comeco_s + caso[0] * b
		tela.juiz.atual = caso[1] if caso[1] >= 0 else tela.musica.notas.size()
		c.igual(tela._nota_da_volta(), caso[1], "parou no tempo %.2f" % caso[0])
		if caso[1] > 0:
			tela.juiz.atual = caso[1] - 1
			c.igual(tela._nota_da_volta(), caso[1] - 1, "tempo %.2f: a de antes ainda sem resultado" % caso[0])
	_fechar(tela)


## A musica para na hora. O aviso so vem quando o jogo sabe o motivo, ou depois de 1,5 s.
func na_arvore_o_aviso_espera_o_motivo(c: Conferidor, raiz: Window) -> void:
	for caso in [["USB", true, 0.3, Motivo.ESTE_OCUPADO], ["USB", false, 1.6, Motivo.ESTE_NAO_ABRIU], ["Default", false, 1.6, Motivo.NAO_ABRIU]]:
		var tela := _no_meio(raiz, 6.5)
		var m := tela.microfone
		m._em_uso = caso[0]
		m.estado = Liga.DESCONECTADO
		_passar(tela, 0.2)
		c.igual([tela._relogio.pausado, tela._som.stream_paused, tela._sem_microfone.visible], [true, true, false], "%s: para, e nada de aviso" % [caso])
		m._so_este_falha = caso[1]
		m.causa = Causa.OCUPADO if caso[1] else Causa.NAO_SEI
		_passar(tela, caso[2] - 0.2)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "%s: o aviso certo, de primeira" % [caso])
		m.estado = Liga.LIGANDO
		m._so_este_falha = false
		_passar(tela, 0.3)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "abrindo de novo, o aviso fica")
		m.estado = Liga.OUVINDO
		tela._process(0.016)
		c.igual([tela._sem_microfone.visible, tela._volta.visible, tela.juiz.atual], [false, true, 6], "volta na mesma nota")
		_fechar(tela)


## O aparelho saiu do computador: isso o jogo sabe na hora.
func na_arvore_o_aparelho_saiu(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	tela.microfone._sumiu = true
	tela.microfone.estado = Liga.DESCONECTADO
	_passar(tela, 0.04)
	c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, Motivo.OUTRO], "Sem microfone")
	_fechar(tela)


## Um quadro de 3 s, com o Windows abrindo o microfone, nao vira o motivo errado.
func na_arvore_tela_congelada_nao_gasta_a_espera(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	tela.microfone.estado = Liga.DESCONECTADO
	tela._process(0.016)
	tela._process(3.0)
	c.certo(not tela._sem_microfone.visible, "ainda espera")
	_fechar(tela)


## Esc no meio da espera pausa. Continuar volta na nota em que ele caiu, ou avisa se ele nao voltou.
func na_arvore_esc_enquanto_descobre(c: Conferidor, raiz: Window) -> void:
	for voltou in [true, false]:
		var tela := _no_meio(raiz, 6.5)
		tela._ultima_leitura = Tela._agora() + tela._atraso() - 1.0
		tela._relogio._zero -= 1.0
		tela.juiz.estados[6] = Estado.ERROU
		tela.juiz.atual = 7
		tela._julgou(6, Estado.ERROU)
		tela.microfone.estado = Liga.DESCONECTADO
		_passar(tela, 0.2)
		Teclado.tecla(raiz, KEY_ESCAPE)
		_passar(tela, 3.0)
		c.igual([tela._pausa.visible, tela._sem_microfone.visible], [true, false], "a pausa fica sozinha")
		if voltou:
			tela.microfone.estado = Liga.OUVINDO
		Teclado.tecla(raiz, KEY_ESCAPE)
		_passar(tela, 0.016 if voltou else 1.6)
		c.igual([tela._pausa.visible, tela._sem_microfone.visible, tela._volta.visible], [false, not voltou, voltou], "voltou: %s" % voltou)
		tela.microfone.estado = Liga.OUVINDO
		tela._process(0.016)
		c.igual([tela._volta.visible, tela.juiz.atual], [true, 6], "a nota em que caiu")
		_fechar(tela)


static func _passar(tela: Tela, segundos: float) -> void:
	for i in maxi(1, roundi(segundos / 0.1)):
		tela._process(minf(segundos, 0.1))


func na_arvore_esc_e_o_botao_vao_ao_menu(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.SEM_MICROFONE)
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	tela.comecar()
	tela._process(0.016)
	Teclado.clique(raiz, Vector2(960, 975))
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual(saidas[0], 2, "os dois")
	_fechar(tela)


func _abrir(raiz: Window, estado: Liga) -> Tela:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.microfone = Microfone.new()
	tela.microfone.estado = estado
	raiz.add_child(tela)
	tela.set_process(false)
	return tela


## A Estrelinha neste tempo, ouvindo, com as notas de antes certas.
func _no_meio(raiz: Window, tempo: float) -> Tela:
	var tela := _abrir(raiz, Liga.OUVINDO)
	tela.comecar()
	tela._process(0.016)
	for i in int(tempo):
		tela.juiz.estados[i] = Estado.ACERTOU
		tela.juiz.atual = i + 1
		tela._julgou(i, Estado.ACERTOU)
	var s: float = tela.musica.comeco_s + tempo * tela.musica.batida_s()
	tela._relogio._zero = Tela._agora() - s
	tela._som.play(s)
	tela._na_tela = -INF
	tela._ja_ouviu = true
	tela._ultima_leitura = Tela._agora() + tela._atraso()
	tela.microfone.leitura = {"nota": 69, "hz": 0.0, "cents": 0.0, "volume_db": -60.0, "certeza": 0.0, "tocando": false, "hora": tela._ultima_leitura, "entrada_db": -60.0}
	return tela


func _por_no_tempo(tela: Tela, tempo: float) -> void:
	tela._relogio._zero = Tela._agora() - tela._segundo_da_nota(0) - tempo * tela.musica.batida_s()
	tela._na_tela = -INF


func _fechar(tela: Tela) -> void:
	tela.microfone.free()
	tela.free()
