extends RefCounted
## As regras por tras das telas que ainda esperam o desenho: Opcoes, fim da musica,
## perder em cada nivel de susto e pausa.

const Conferidor := preload("res://testes/conferidor.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const Placar := preload("res://tocar/placar.gd")
const Relogio := preload("res://tocar/relogio_da_musica.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Estado := Placar.Estado
const Susto := Opcoes.Susto
const Fim := Placar.Fim
const Plateia := Placar.Plateia


func teste_opcoes_ficam_guardadas(c: Conferidor) -> void:
	var arquivo := "user://teste_opcoes.cfg"
	DirAccess.remove_absolute(arquivo)
	var o := Opcoes.new(arquivo)
	c.igual([o.nota(), o.susto()], [Opcoes.Nota.NUMERO, Susto.COMPLETO], "antes de escolher")
	c.igual([o.escolheu_a_nota(), o.escolheu_o_susto()], [false, false], "ninguem escolheu ainda")
	for nota in Opcoes.Nota.values():
		for susto in Susto.values():
			o.guardar_nota(nota)
			o.guardar_susto(susto)
			var outra := Opcoes.new(arquivo)
			c.igual([outra.nota(), outra.susto()], [nota, susto], "depois de fechar e abrir")
			c.certo(outra.escolheu_a_nota() and outra.escolheu_o_susto(), "lembra que ja escolheu")
	var estragado := ConfigFile.new()
	estragado.set_value("opcoes", "susto", 7)
	estragado.save(arquivo)
	o = Opcoes.new(arquivo)
	c.igual([o.susto(), o.escolheu_o_susto()], [Susto.COMPLETO, false], "arquivo estragado")
	DirAccess.remove_absolute(arquivo)


func teste_porcentagem_no_fim(c: Conferidor) -> void:
	for caso in [[42, 42, 100], [21, 42, 50], [0, 42, 0], [41, 42, 98], [299, 300, 99]]:
		var p := Placar.new()
		for i in caso[0]:
			p.contar(Estado.ACERTOU)
		c.igual(p.porcentagem(caso[1]), caso[2], "%d certas de %d" % [caso[0], caso[1]])
	var p := Placar.new()
	for estado in [Estado.ACERTOU, Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO, Estado.ERROU]:
		p.contar(estado)
	c.igual(p.porcentagem(5), 50, "uma certa e tres meias, de cinco")
	for estado in [Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO]:
		p = Placar.new()
		for i in 42:
			p.contar(estado)
		c.igual([p.porcentagem(42), p.porcentagem(84)], [50, 25], "todas %s" % Estado.keys()[estado])
	p = Placar.new()
	for i in 299:
		p.contar(Estado.ACERTOU)
	var antes := p.guardar()
	p.contar(Estado.GRAVE)
	c.igual(p.porcentagem(300), 99, "uma so desafinada nao deixa dar 100")
	p.voltar_ao_guardado(antes)
	p.contar(Estado.ACERTOU)
	c.igual(p.porcentagem(300), 100, "a nota desfeita nao fica contada")


## A barra e a mesma nos tres niveis. Muda ate onde a plateia chega e como acaba.
func teste_perder_em_cada_nivel_de_susto(c: Conferidor) -> void:
	for caso in [[Susto.COMPLETO, Plateia.QUASE, Fim.BOTE], [Susto.LEVE, Plateia.PERTO, Fim.CORTINA], [Susto.SEM, Plateia.LONGE, Fim.CORTINA]]:
		var p := Placar.new()
		p.susto = caso[0]
		c.igual(p.fim(), Fim.MUSICA_COMPLETA, "sem perder")
		var mais_perto := Plateia.LONGE
		var erros := 0
		while not p.perdeu():
			p.contar(Estado.ERROU)
			erros += 1
			mais_perto = maxi(mais_perto, p.perto()) as Plateia
		c.igual(erros, 17, "erros ate perder")
		c.igual([mais_perto, p.fim(), p.perigo()], [caso[1], caso[2], Plateia.QUASE], "susto %s" % Opcoes.SUSTOS[caso[0]])


func teste_relogio_para_na_pausa(c: Conferidor) -> void:
	var r := Relogio.new()
	r.comecar(100.0)
	c.perto(r.segundo(110.0), 10.0, 1e-9, "tocando")
	r.pausar(110.0)
	r.pausar(115.0)
	r.acertar(150.0, 3.0, 0.1)
	c.perto(r.segundo(160.0), 10.0, 1e-9, "parado")
	c.certo(r.vale(109.9) and not r.vale(110.1), "vale o que foi tocado antes de parar, e nada na pausa")
	c.perto(r.segundo(109.9), 9.9, 1e-9, "no segundo em que foi tocado")
	r.continuar(170.0)
	r.continuar(175.0)
	c.perto(r.segundo(172.0), 12.0, 1e-9, "volta do mesmo ponto")
	c.certo(r.vale(170.1) and not r.vale(169.9), "so vale o som de depois da volta")
	c.certo(r.vale(109.8), "e o de antes da pausa, que chegou tarde")
	c.perto(r.segundo(109.8), 9.8, 1e-9, "ainda no segundo dele")
	r.acertar(172.0, 12.02, 0.1)
	c.perto(r.segundo(172.0), 12.008, 1e-6, "diferenca pequena, aos poucos")
	r.acertar(172.0, 12.5, 0.1)
	c.perto(r.segundo(172.0), 12.5, 1e-6, "diferenca grande, de uma vez")
	c.perto(r.segundo(109.8), 9.8, 1e-9, "o acerto de depois nao mexe no que passou")
	# Tres pausas curtas seguidas, antes de o som da primeira chegar.
	r = Relogio.new()
	r.comecar(0.0)
	for i in 3:
		r.pausar(10.0 + 0.1 * i)
		r.continuar(10.05 + 0.1 * i)
	for caso in [[9.99, true, 9.99], [10.02, false, 10.0], [10.07, true, 10.02], [10.12, false, 10.05], [10.17, true, 10.07], [10.3, true, 10.15]]:
		c.igual(r.vale(caso[0]), caso[1], "vale aos %.2f" % caso[0])
		c.perto(r.segundo(caso[0]), caso[2], 1e-6, "segundo aos %.2f" % caso[0])


func _abrir(raiz: Window, susto := Susto.COMPLETO) -> Tela:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.microfone = Microfone.new()
	tela.placar.susto = susto
	raiz.add_child(tela)
	tela.set_process(false)
	return tela


func _fechar(tela: Tela) -> void:
	tela.microfone.free()
	tela.free()


func na_arvore_pausa_congela_tudo(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var acabou := [false]
	tela.acabou.connect(func(_p: int): acabou[0] = true)
	tela.pausar()
	c.certo(not tela._relogio.pausado, "antes de comecar nao ha o que pausar")
	tela.comecar()
	tela._process(0.016)
	tela.pausar()
	var batida: float = tela._partitura.batida
	var estados: Array = tela.juiz.estados.duplicate()
	OS.delay_msec(50)
	for i in 100:
		tela.microfone.leitura = {"nota": 69, "hz": 440.0, "cents": 0.0, "volume_db": -20.0, "certeza": 1.0, "tocando": true, "hora": Tela._agora() + i}
		tela._aconteceu({"tipo": "tocou", "nota": 69, "hora": Tela._agora() + i})
		tela._process(0.5)
	c.igual(tela._partitura.batida, batida, "a partitura para")
	c.igual(tela.juiz.estados, estados, "nada e julgado")
	c.certo(tela._som.stream_paused and not acabou[0], "a musica para sem acabar")
	c.igual([tela.placar.plateia, tela.placar.pontos], [70, 0], "a barra e os pontos nao mexem")
	tela.continuar()
	c.certo(not tela._som.stream_paused, "a musica volta")
	c.perto(tela._relogio.segundo(Tela._agora()), tela._relogio._parou_em, 0.02, "do mesmo ponto")
	_fechar(tela)


## O som do violino leva um tempo para chegar. O fim da nota tocado antes de pausar chega com o
## jogo parado, e conta. O que e tocado com o jogo parado, nao.
func na_arvore_o_som_a_caminho_vale_na_pausa(c: Conferidor, raiz: Window) -> void:
	for atraso in [0.06, 0.15, 0.25]:
		var tela := _abrir(raiz)
		DirAccess.remove_absolute("user://teste_pausa.cfg")
		tela.microfone.opcoes = load("res://microfone/opcoes_do_som.gd").new("user://teste_pausa.cfg")
		tela.microfone.opcoes.guardar_atraso(tela.microfone.chave_do_atraso(), atraso)
		tela.microfone.estado = Microfone.Estado.OUVINDO
		tela.comecar()
		tela._som.stop()
		# A musica esta 0,01 s depois do fim da folga da primeira nota, e o jogo para.
		var agora := Tela._agora()
		var nota: float = tela.musica.comeco_s
		tela._relogio._zero = agora - nota - 0.36
		tela.pausar()
		var ouvir := func(segundo: float) -> void:
			tela.microfone.leitura = {"nota": 69, "hz": 440.0, "cents": 0.0, "volume_db": -20.0, "certeza": 1.0, "tocando": true, "hora": agora - 0.36 + segundo + atraso, "entrada_db": -20.0}
			tela._process(0.001)
		for i in 14:
			ouvir.call(0.2 + 0.011 * i)
		c.igual(tela.juiz.estados[0], Estado.TOCANDO, "com %.2f s de atraso, a nota conta" % atraso)
		var antes: float = tela.juiz._antes
		for i in 20:
			ouvir.call(0.4 + 0.05 * i)
		c.igual([tela.juiz._antes, tela.juiz.estados[0], tela.placar.julgadas], [antes, Estado.TOCANDO, 0], "o que e tocado na pausa nao conta")
		_fechar(tela)
	DirAccess.remove_absolute("user://teste_pausa.cfg")


## O ultimo erro chega com o jogo parado. O bote espera a pessoa voltar.
func na_arvore_perder_espera_a_pausa_acabar(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	tela.comecar()
	tela._process(0.016)
	tela.pausar()
	for i in 30:
		if not tela.placar.perdeu():
			tela._julgou(i, Estado.ERROU)
	tela._process(0.5)
	c.certo(not tela.ja_perdeu, "parado, nada acontece")
	tela.continuar()
	c.certo(tela.ja_perdeu, "na volta, perde")
	_fechar(tela)


## O erro que faz perder e o acerto seguinte chegam na mesma pausa: perdeu do mesmo jeito.
func na_arvore_acerto_depois_nao_salva(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, Susto.COMPLETO)
	tela.comecar()
	tela.placar.julgadas = 10
	tela.placar.usou_a_chance = true
	tela.placar.plateia = 5
	tela.pausar()
	tela._julgou(0, Estado.ERROU)
	var pontos: int = tela.placar.pontos
	tela._julgou(1, Estado.ACERTOU)
	c.igual([tela.placar.plateia, tela.placar.pontos, tela.ja_perdeu], [0, pontos, false], "parado, espera")
	tela.continuar()
	c.certo(tela.ja_perdeu, "na volta, perde")
	_fechar(tela)


## Uma vez so, com a porcentagem. Ninguem julga mais nada, e a musica nao "chega ao fim".
func na_arvore_perder_para_de_julgar(c: Conferidor, raiz: Window) -> void:
	for susto in Susto.values():
		var tela := _abrir(raiz, susto)
		var avisos := []
		tela.perdeu.connect(func(fim: Fim, porcentagem: int): avisos.append([fim, porcentagem]))
		tela.acabou.connect(func(_p: int): avisos.append("acabou"))
		tela.comecar()
		tela._julgou(0, Estado.ACERTOU)
		for i in range(1, 30):
			tela._julgou(i, Estado.ERROU)
		c.igual(tela._som.playing, susto != Susto.COMPLETO, "no bote a musica corta, na cortina ela ainda segue")
		var julgadas := tela.placar.julgadas
		c.certo(julgadas < 30, "para de julgar")
		for i in 60:
			tela._process(0.1)
		c.igual(avisos, [[Fim.BOTE if susto == Susto.COMPLETO else Fim.CORTINA, 2]], "avisa uma vez")
		c.igual([tela.placar.julgadas, tela._som.playing], [julgadas, false], "no fim, silencio")
		_fechar(tela)
