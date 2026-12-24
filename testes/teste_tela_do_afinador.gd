extends RefCounted
## As telas do afinador mostram as pecas e as palavras do design em cada situacao.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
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


## Nos avisos nao ha seta nenhuma, e o Hz segue na tela.
func na_arvore_avisos_sem_seta(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	for caso in [
		[294.0, "Parece a Ré", "294", "toque a Lá"], [250.0, "É a Lá?", "250", "faltam 190"], [660.0, "Parece a Mi", "660", "toque a Lá"],
		[880.0, "É a Lá?", "880", "passou 440"], [220.0, "É a Lá?", "220", "faltam 220"], [110.0, "É a Lá?", "110", "faltam 330"],
	]:
		tela.regras.recomecar()
		tela._escolher(LA)
		_tocar(tela, caso[0], 0.9)
		c.igual([t._palavra.texto, t._numero.texto, t._falta.texto], caso.slice(1), "%.0f Hz" % caso[0])
		c.igual(_visiveis(t._setas), [], "%.0f Hz: sem seta" % caso[0])
		c.certo(t._tua.texto == "Tua corda" and t._interrogacao.visible, "%.0f Hz: numero aceso" % caso[0])
	_tocar(tela, 0.0, 0.9)
	c.igual([t._palavra.texto, t._tua.texto, t._numero.texto, t._falta.texto], ["Toque", "Último som", "110", ""], "sem som, o numero fica apagado")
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
	_tocar(tela, 250.0, 0.9)
	c.igual(tela._afinar._palavra.texto, "É a Lá?", "a mais de 6 meios-tons")
	_tecla(raiz, KEY_ENTER)
	_tocar(tela, 250.0, 0.9)
	c.igual([tela._afinar._palavra.texto, tela._afinar._dica.texto], ["Aumente", "Empurre ela para dentro enquanto gira"], "depois do Enter")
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
	for filho in tela.get_children():
		if filho is Trava:
			filho.aberta_ha = 1.0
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


## Nenhuma frase passa da borda, nem o numero sai da caixa, em nenhuma corda.
func na_arvore_tudo_cabe(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var t := tela._afinar
	tela._escolher(SOL)
	for corda in 4:
		tela.regras.corda = corda
		for estado in Estado.values():
			for cents in [-2400.0, -350.0, -30.0, 30.0, 350.0, 1800.0]:
				for confirmada in [false, true]:
					for outra in 4:
						tela.regras._confirmadas[corda] = confirmada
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
	for problema in Tela.PROBLEMAS.values():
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
