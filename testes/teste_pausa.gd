extends RefCounted
## Esc para a musica, e ela volta do comeco da nota depois de contar 3, 2, 1.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Volta := preload("res://pausa/volta.gd")
const Microfone := Tela.Microfone
const Liga := Microfone.Estado
const Estado := Tela.Estado
const Diz := Volta.Diz


func na_arvore_esc_pausa_e_continua(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	var antes := tela.placar.guardar()
	var saidas := _ligar(tela)
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual([tela._pausa.visible, tela._relogio.pausado, tela._som.stream_paused], [true, true, true], "Esc pausa")
	c.igual(tela._pausa._escolhas.escolhido(), 0, "com Continuar escolhido")
	tela._process(0.016)
	var batida: float = tela._partitura.batida
	for i in 30:
		tela._process(1.0)
	c.igual([tela._partitura.batida, tela._pausa.visible, tela.placar.guardar()], [batida, true, antes], "nada anda")
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual([tela._pausa.visible, tela._volta.visible, tela._volta._numero.texto], [false, true, "3"], "Esc de novo continua, contando")
	tela._process(0.016)
	c.perto(tela._partitura.batida, 6.0, 1e-6, "a nota interrompida em cima da linha")
	c.certo(not tela._partitura._fogo.visible, "sem fogo")
	_terminar_a_contagem(tela)
	c.igual([tela._volta.visible, tela._som.playing, tela._som.stream_paused], [false, true, false], "a musica volta")
	c.perto(tela._relogio.segundo(Tela._agora()), tela._segundo_da_nota(6), 0.4, "no comeco da nota")
	c.igual(saidas, [], "sem sair")
	_fechar(tela)


func na_arvore_botoes_da_pausa(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.5)
	var pedidos := _ligar(tela)
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(not tela._pausa.visible and not tela._volta.visible, "fechada, a pausa nao ouve o Enter")
	Teclado.tecla(raiz, KEY_ESCAPE)
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_DOWN)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(pedidos, ["de novo", "menu"], "setas e Enter")
	Teclado.clique(raiz, Vector2(960, 650))
	Teclado.clique(raiz, Vector2(960, 820))
	c.igual(pedidos, ["de novo", "menu", "de novo", "menu"], "mouse")
	Teclado.clique(raiz, Vector2(960, 450))
	c.igual([tela._pausa.visible, tela._volta.visible], [false, true], "Continuar")
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.igual(tela._pausa._escolhas.escolhido(), 0, "abre sempre com Continuar")
	_fechar(tela)


## Onde a pausa caiu decide a nota da volta e o que a faixa diz.
## Um aviso que ficou aberto por baixo nao recebe o clique dado na pausa nem na volta.
func na_arvore_a_pausa_segura_o_clique(c: Conferidor, raiz: Window) -> void:
	for tem_a_pausa in [true, false]:
		var tela := _no_meio(raiz, 6.5)
		var saidas := _ligar(tela)
		tela._aviso_de_som.mostrar(0)
		if tem_a_pausa:
			tela._pausa.abrir()
		else:
			tela._volta.dizer(Diz.PREPARE)
			tela._volta.mostrar(3)
		Teclado.clique(raiz, tela.AvisoDeSom.MENU.get_center())
		c.igual(saidas, [], "o Menu do aviso de baixo nao abre")
		_fechar(tela)


func na_arvore_onde_a_pausa_caiu(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 0.0)
	var solta: float = tela.musica.solta_em(6)
	for caso in [[-3.0, 0, Diz.PREPARE], [0.2, 0, Diz.DE_NOVO], [6.05, 6, Diz.DE_NOVO], [solta - 0.02, 6, Diz.DE_NOVO], [solta + 0.02, 7, Diz.PREPARE], [46.5, 41, Diz.DE_NOVO]]:
		for i in range(tela.juiz.atual, caso[1]):
			_acertar(tela, i)
		_por_no_tempo(tela, caso[0])
		_esc(tela)
		_esc(tela)
		var texto := "tempo %.2f" % caso[0]
		c.igual(tela._diz_na_volta, caso[2], texto)
		c.perto(tela._na_tela, tela._segundo_da_nota(caso[1]), 1e-6, texto + ": a nota na linha")
		for diz in Diz.values():
			for no in tela._volta._faixas[diz]:
				c.igual(no.visible, diz == caso[2], texto + ": faixa")
		_terminar_a_contagem(tela)
	_acertar(tela, 41)
	_por_no_tempo(tela, 47.99)
	_esc(tela)
	_esc(tela)
	c.igual([tela._volta.visible, tela._relogio.pausado], [false, false], "depois da ultima nota, so continua")
	_fechar(tela)


## A nota acabou no desenho, mas o juiz ainda esperava o fim do som dela. Sem o resto do som, ela
## volta, em vez de virar erro.
func na_arvore_nota_sem_resultado_volta(c: Conferidor, raiz: Window) -> void:
	for cai in [false, true]:
		var tela := _no_meio(raiz, 0.0)
		for i in 6:
			_acertar(tela, i)
		var antes := tela.placar.guardar()
		_por_no_tempo(tela, tela.musica.solta_em(6) + 0.05)
		c.igual(tela.juiz.atual, 6, "a sexta ainda sem resultado")
		_esc(tela)
		if cai:
			tela.microfone.estado = Liga.DESCONECTADO
			tela._process(1.0)
			tela.microfone.estado = Liga.OUVINDO
		for i in 5:
			tela._process(0.1)
		_esc(tela)
		c.igual([tela.juiz.atual, tela.placar.guardar(), tela._diz_na_volta], [6, antes, Diz.DE_NOVO], "volta nela, microfone caiu: %s" % cai)
		_terminar_a_contagem(tela)
		c.igual(tela.juiz.estados[6], Estado.VEM, "e nao vira erro")
		_fechar(tela)


## Pausar muitas vezes na mesma nota, tambem na contagem: ela vale uma vez so.
func na_arvore_a_nota_vale_uma_vez(c: Conferidor, raiz: Window) -> void:
	for estado in [Estado.ACERTOU, Estado.ERROU, Estado.AGUDO]:
		var tela := _no_meio(raiz, 6.1)
		var antes := tela.placar.guardar()
		for vez in 5:
			tela.juiz.estados[6] = estado
			tela.juiz.atual = 7
			tela._julgou(6, estado)
			c.igual(tela.placar.julgadas, 7, "julgada")
			_por_no_tempo(tela, 6.3)
			_esc(tela)
			_esc(tela)
			c.igual([tela.placar.guardar(), tela._erros_seguidos, tela.juiz.estados[6], tela.juiz.atual], [antes, 0, Estado.VEM, 6], "desfeita, vez %d" % vez)
			# Pausa na contagem, antes e depois de o arco ja poder comecar.
			for falta in [1.5, 0.1]:
				tela._acaba_a_volta = Tela._agora() + falta
				tela._process(0.016)
				_esc(tela)
				c.igual([tela._volta.visible, tela._relogio.pausado], [false, true], "pausa na contagem, faltando %.1f" % falta)
				tela._process(5.0)
				_esc(tela)
				c.igual([tela._volta._numero.texto, tela.juiz.atual, tela._diz_na_volta], ["3", 6, Diz.DE_NOVO], "conta tudo de novo, na mesma nota")
			_terminar_a_contagem(tela)
		_fechar(tela)


## O microfone cai com o jogo pausado. A pausa fica, no mesmo ponto, e nada zera.
func na_arvore_microfone_cai_na_pausa(c: Conferidor, raiz: Window) -> void:
	for ja_tinha_caido in [false, true]:
		var tela := _no_meio(raiz, 2.5 if ja_tinha_caido else 6.5)
		if ja_tinha_caido:
			tela.microfone.estado = Liga.DESCONECTADO
			tela._process(0.016)
			tela.microfone.estado = Liga.OUVINDO
			tela._process(0.016)
			_terminar_a_contagem(tela)
			for i in range(2, 6):
				_acertar(tela, i)
			_por_no_tempo(tela, 6.5)
		var antes := tela.placar.guardar()
		c.igual(tela.placar.julgadas, 6, "seis notas valendo")
		_esc(tela)
		for estado in [Liga.DESCONECTADO, Liga.LIGANDO, Liga.OUVINDO, Liga.NEGADO, Liga.MUDO, Liga.OUVINDO]:
			tela.microfone.estado = estado
			for i in 3:
				tela._process(1.0)
			c.igual([tela._pausa.visible, tela._sem_microfone.visible, tela._relogio.pausado], [true, false, true], "a pausa fica com o microfone em %s" % Liga.keys()[estado])
		_esc(tela)
		c.igual([tela.placar.guardar(), tela.juiz.atual, tela._volta.visible], [antes, 6, true], "volta onde parou")
		_esc(tela)
		# Continuou ainda sem ele.
		tela.microfone.estado = Liga.DESCONECTADO
		tela._process(0.016)
		_esc(tela)
		for i in 16:
			tela._process(0.1)
		c.igual([tela._pausa.visible, tela._sem_microfone.visible, tela._volta.visible], [false, true, false], "sem microfone, avisa em vez de contar")
		tela.microfone.estado = Liga.OUVINDO
		tela._process(0.016)
		c.igual([tela.placar.guardar(), tela.juiz.atual, tela._volta.visible, tela._diz_na_volta], [antes, 6, true, Diz.VOLTEI_A_OUVIR], "e volta na mesma nota")
		_esc(tela)
		_esc(tela)
		c.igual([tela._volta.visible, tela._diz_na_volta], [true, Diz.VOLTEI_A_OUVIR], "Esc no meio da contagem: a faixa segue dizendo o mesmo")
		_fechar(tela)


## O microfone ja tinha caido um instante antes do Esc: volta para onde ainda ouvia.
func na_arvore_pausa_logo_depois_da_queda(c: Conferidor, raiz: Window) -> void:
	var tela := _no_meio(raiz, 6.2)
	tela._ultima_leitura = Tela._agora() + tela._atraso() - 0.6
	_esc(tela)
	_esc(tela)
	c.igual(tela.juiz.atual, 5, "a nota em que parou de ouvir")
	_fechar(tela)


func na_arvore_pausa_antes_de_o_som_comecar(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Liga.LIGANDO)
	tela.comecar()
	_esc(tela)
	tela.microfone.estado = Liga.OUVINDO
	for i in 20:
		tela._process(0.5)
	c.igual([tela._pausa.visible, tela._som.playing], [true, false], "o microfone abriu, e a pausa segura")
	_esc(tela)
	tela._process(0.016)
	c.igual([tela._pausa.visible, tela._som.playing, tela._volta.visible], [false, true, false], "continuou: comeca")
	_fechar(tela)


## O erro que acabou com a plateia chega com o jogo pausado. Se for da nota refeita, some.
func na_arvore_perder_na_pausa(c: Conferidor, raiz: Window) -> void:
	for qual in [5, 6]:
		var tela := _no_meio(raiz, 6.5)
		tela.placar.usou_a_chance = true
		tela.placar.plateia = 5
		_esc(tela)
		tela._julgou(qual, Estado.ERROU)
		tela._process(0.016)
		c.igual([tela.placar.plateia, tela.ja_perdeu], [0, false], "parado, espera")
		_esc(tela)
		c.igual([tela.ja_perdeu, tela._volta.visible], [qual == 5, qual == 6], "erro na nota %d" % qual)
		_fechar(tela)


func _esc(tela: Tela) -> void:
	Teclado.tecla(tela.get_window(), KEY_ESCAPE)


func _terminar_a_contagem(tela: Tela) -> void:
	tela._acaba_a_volta = Tela._agora() + 0.1
	tela._process(0.016)
	tela._acaba_a_volta = Tela._agora()
	tela._process(0.016)


func _ligar(tela: Tela) -> Array:
	var pedidos := []
	tela.saiu.connect(func(): pedidos.append("menu"))
	tela.de_novo.connect(func(): pedidos.append("de novo"))
	return pedidos


func _acertar(tela: Tela, qual: int) -> void:
	tela.juiz.estados[qual] = Estado.ACERTOU
	tela.juiz.atual = qual + 1
	tela._julgou(qual, Estado.ACERTOU)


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
	tela._ja_ouviu = true
	for i in int(tempo):
		_acertar(tela, i)
	_por_no_tempo(tela, tempo)
	return tela


func _por_no_tempo(tela: Tela, tempo: float) -> void:
	var s: float = tela._segundo_da_nota(0) + tempo * tela.musica.batida_s()
	tela._relogio._zero = Tela._agora() - s
	tela._na_tela = s
	tela._som.play(s)
	tela._ultima_leitura = Tela._agora() + tela._atraso()
	tela.microfone.leitura = {"nota": 69, "hz": 0.0, "cents": 0.0, "volume_db": -60.0, "certeza": 0.0, "tocando": false, "hora": tela._ultima_leitura, "entrada_db": -60.0}


func _fechar(tela: Tela) -> void:
	tela.microfone.free()
	tela.free()
