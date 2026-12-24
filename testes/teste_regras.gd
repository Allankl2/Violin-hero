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
	c.igual(p.porcentagem(5), 20, "so a certa conta")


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
	c.certo(not r.vale(109.9), "som ouvido na pausa nao vale")
	r.continuar(170.0)
	r.continuar(175.0)
	c.perto(r.segundo(172.0), 12.0, 1e-9, "volta do mesmo ponto")
	c.certo(r.vale(170.1) and not r.vale(169.9), "so vale o som de depois da volta")
	r.acertar(172.0, 12.02, 0.1)
	c.perto(r.segundo(172.0), 12.008, 1e-6, "diferenca pequena, aos poucos")
	r.acertar(172.0, 12.5, 0.1)
	c.perto(r.segundo(172.0), 12.5, 1e-6, "diferenca grande, de uma vez")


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
