extends RefCounted
## A tela do afinador mostra as pecas e as palavras do design em cada situacao.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Tela := preload("res://afinador/tela_do_afinador.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Estado := Tela.Estado

var _hora := 1.0


func teste_pecas_do_afinador_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Tela.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Tela.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


## Todas as cordas, grave e agudo: a seta, a cor e a ordem precisam dizer a mesma coisa.
func na_arvore_grave_e_agudo_nas_quatro_cordas(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	for corda in 4:
		for cents in [-60.0, 60.0]:
			tela.regras.escolher_corda(corda)
			_tocar(tela, cents, 0.45)
			var nome: String = Tela.NOMES[corda]
			var quando := "%s em %d cents" % [nome, cents]
			var sobe: bool = cents < 0.0
			c.igual(tela._estado.texto, "Grave" if sobe else "Agudo", quando)
			c.certo(_ve(tela, "seta_%s_%s" % ["sobe" if sobe else "desce", nome]), quando + ": seta")
			c.certo(not _ve(tela, "seta_%s_%s" % ["desce" if sobe else "sobe", nome]), quando + ": seta trocada")
			c.certo(_ve(tela, "placa_" + nome) and _ve(tela, "violino_" + nome), quando + ": desenho da corda")
			c.igual(_ve(tela, "ponteiro_grave"), sobe, quando + ": ponteiro")
			c.igual(tela._ordem.cor, Tela.CORES[corda], quando + ": cor")
			if corda < 3:
				c.certo(("para cima" if sobe else "para baixo") in tela._ordem.texto, quando + ": ordem")
			else:
				c.certo(("como o relógio" if sobe else "ao contrário") in tela._ordem.texto, quando + ": ordem")
	tela.free()


## Som longe demais pode ser outra corda. Mandar apertar arrebentaria a corda.
func na_arvore_longe_nao_manda_girar(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_tocar(tela, 700.0, 1.0)
	c.igual(tela.regras.estado, Estado.LONGE, "estado")
	c.igual(tela._estado.texto, "Ouvindo", "palavra")
	for peca in tela._pecas:
		c.certo(not (peca.begins_with("seta_") and _ve(tela, peca)), "nao devia mostrar " + peca)
	tela.free()


func na_arvore_do_sol_ao_fim(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var fim := [0]
	tela.terminou.connect(func(): fim[0] += 1)
	c.igual(tela._ordem.texto, "Toque só a corda Sol, solta", "comeco")
	_tocar(tela, 0.0, 0.5)
	c.igual(tela._ordem.texto, "Agora vem a corda Ré", "Sol certa")
	c.certo(_ve(tela, "ponteiro_certo") and _ve(tela, "ficha_sol_certa"), "desenho de certo")
	for corda in 4:
		c.igual(tela.regras.corda, corda, "corda da vez")
		_tocar(tela, 0.0, 1.15, corda)
		_tocar(tela, 0.0, 0.6, -1)
	c.igual(tela._estado.texto, "Afinado", "fim")
	c.certo(_ve(tela, "pronto_violinista") and _ve(tela, "pronto_sombra") and not _ve(tela, "botao_pular"), "desenho do fim")
	c.igual(tela._numero.texto, "3", "contagem")
	c.igual(fim[0], 0, "ainda contando")
	for i in 200:
		tela._process(1.0 / 60.0)
	c.igual(fim[0], 1, "avisa uma vez que terminou")
	tela.free()


func na_arvore_esc_espaco_e_sem_microfone(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	_tecla(raiz, KEY_SPACE)
	c.igual(tela.regras.corda, 1, "Espaco pula a corda")
	_tecla(raiz, KEY_ESCAPE)
	c.igual(saidas[0], 1, "Esc sai")
	tela.microfone.estado = Microfone.Estado.SEM_MICROFONE
	tela._process(0.016)
	c.igual(tela._ordem.texto, "Nenhum microfone ligado", "aviso")
	tela.free()


## Nenhuma frase pode passar da borda direita da faixa.
## Quem clica depressa em Pular manda cliques duplos, e cada um pula uma corda.
func na_arvore_cliques_rapidos_em_pular(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var pular := Vector2(1690, 115)
	for i in 3:
		Teclado.clique(raiz, pular, i % 2 == 1)
		c.igual(tela.regras.corda, i + 1, "depois de %d cliques" % (i + 1))
	tela.free()


func na_arvore_frases_cabem_na_faixa(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	for corda in 4:
		for cents in [-60.0, 60.0, 700.0, 0.0]:
			tela.regras.recomecar()
			tela.regras.escolher_corda(corda)
			_tocar(tela, cents, 0.4)
			_cabe(c, tela)
	for problema in Microfone.Estado.values():
		tela.regras.recomecar()
		tela.microfone.estado = problema
		tela._process(0.016)
		_cabe(c, tela)
	tela.regras.estado = Estado.TUDO_AFINADO
	tela.atualizar()
	_cabe(c, tela)
	tela.free()


func _cabe(c: Conferidor, tela: Tela) -> void:
	for letra in [tela._ordem, tela._dica]:
		var largura: float = tela.Letra.FONTE.get_string_size(letra.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 1000).x * letra.tamanho / 1000.0
		c.certo(letra.position.x + largura < 815.0 * Tela.K, "nao cabe na faixa: " + letra.texto)


func _abrir(raiz: Window) -> Tela:
	var tela: Tela = load("res://afinador/tela_do_afinador.tscn").instantiate()
	tela.microfone = Microfone.new()
	tela.microfone.estado = Microfone.Estado.OUVINDO
	tela.tree_exiting.connect(tela.microfone.free)
	raiz.add_child(tela)
	return tela


## corda = -1 e silencio. Sem dizer a corda, toca a da vez.
func _tocar(tela: Tela, cents: float, segundos: float, corda := -2) -> void:
	var qual: int = tela.regras.corda if corda == -2 else corda
	var hz := 0.0 if qual < 0 else 440.0 * pow(2.0, (tela.regras.CORDAS[qual].nota - 69) / 12.0 + cents / 1200.0)
	for i in roundi(segundos * 60.0):
		_hora += 1.0 / 60.0
		tela.microfone.leitura = {"hora": _hora, "hz": hz}
		tela._process(1.0 / 60.0)


func _ve(tela: Tela, peca: String) -> bool:
	return tela._pecas[peca].visible


func _tecla(raiz: Window, qual: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = qual
	e.physical_keycode = qual
	e.pressed = true
	raiz.push_input(e)
