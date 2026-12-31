extends RefCounted
## Cada linha da tabela "Acerto e pontos" do GDD, a barra da plateia e a tela de tocar.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Musica := preload("res://tocar/musica.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Placar := preload("res://tocar/placar.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Esteira := preload("res://tocar/esteira.gd")
const Partitura := preload("res://tocar/partitura.gd")
const Painel := preload("res://tocar/painel.gd")
const Palco := preload("res://tocar/palco.gd")
const Notas := preload("res://microfone/notas.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const Estado := Juiz.Estado

const TAXA := 44100.0
const BLOCO := 735
const LEITURA_S := 0.0116


func teste_musicas_inteiras(c: Conferidor) -> void:
	# pasta, notas, quando a melodia acaba e degrau da nota mais grave (o Mi da 1a linha e 0)
	for caso in [["estrelinha", 42, 48.5, 3], ["ode_a_alegria", 62, 48.5, -4], ["frere_jacques", 32, 30.5, -4]]:
		var m: Musica = Musica.abrir("res://musicas/" + caso[0])
		c.igual(m.notas.size(), caso[1], caso[0] + ": notas")
		c.perto(m.comeco_s + (m.notas[-1].tempo + m.notas[-1].dura) * m.batida_s(), caso[2], 0.01, caso[0] + ": fim da melodia")
		c.perto(m.som.get_length(), m.duracao_s, 0.05, caso[0] + ": tamanho do som")
		c.igual(m.notas.map(func(n): return n.degrau).min(), caso[3], caso[0] + ": nota mais grave")
		c.igual([m.desce_ao_sol(), m.tem_meio_tempo()], [caso[0] != "estrelinha", caso[0] != "estrelinha"], caso[0] + ": pauta e velocidade")
		for i in m.notas.size() - 1:
			c.perto(m.notas[i].tempo + m.notas[i].dura, m.notas[i + 1].tempo, 1e-3, "%s: nota %d emenda na proxima" % [caso[0], i + 1])


## Quem comeca um pouco tarde num trecho rapido ainda acerta, e quem pula a nota erra. Com
## som (violino simulado), porque ouvir a nota tambem leva tempo.
func teste_nota_rapida_atrasada(c: Conferidor) -> void:
	for bpm in [80.0, 90.0]:
		for atraso in [0.0, 0.1, 0.15, 0.2, INF]:
			var m := Musica.new()
			m.bpm = bpm
			m.solta_antes = Musica.SOLTA_ANTES_COM_MEIO_TEMPO
			var v := Violino.new(TAXA, 5.0)
			for n in [[1.0, 1.0, 66], [2.0, 0.5, 67], [2.5, 0.5, 69], [3.0, 0.5, 67], [3.5, 0.5, 66], [4.0, 1.0, 64]]:
				m.notas.append(Musica.nota(n[0], n[1], "A4", n[2], 1, 0))
				if atraso < INF or n[1] == 1.0:
					v.nota(n[0] * m.batida_s() + minf(atraso, 1.0), n[1] * m.batida_s() - 0.03, Notas.nota_para_hz(n[2]), {"ataque": 0.08})
			var r := Reconhecedor.new(TAXA)
			var j := Juiz.new(m)
			for k in v.som.size() / BLOCO:
				for e in r.ouvir(v.som.slice(k * BLOCO, (k + 1) * BLOCO)):
					if e.tipo == "tocou":
						j.ouviu_tocar(e.tempo, e.nota)
				j.ler(r.tempo, r.hz if r.nota >= 0 else 0.0, r.volume_db, r.tocando)
			var certas := range(1, 5).filter(func(i): return j.estados[i] == Estado.ACERTOU).size()
			if atraso <= 0.15:
				c.igual(certas, 4, "%d por minuto, atraso de %.2f s" % [bpm, atraso])
			elif atraso == INF:
				c.igual(certas, 0, "%d por minuto, sem tocar as rapidas" % bpm)
			else:
				c.anotar("%d por minuto, atraso de %.2f s: %d de 4 rapidas certas" % [bpm, atraso, certas])


func teste_cada_caso_da_tabela(c: Conferidor) -> void:
	# desvio em cents, quando comeca e quando para (em batidas), e o que o jogo diz
	for caso in [
		["certa", 0.0, 0.0, 1.0, Estado.ACERTOU],
		["certa, um pouco fora", 25.0, 0.05, 0.9, Estado.ACERTOU],
		["comecou um pouco antes", 0.0, -0.2, 0.9, Estado.ACERTOU],
		["comecou um pouco depois", 0.0, 0.25, 1.0, Estado.ACERTOU],
		["soltou tarde", 0.0, 0.0, 1.3, Estado.ACERTOU],
		["aguda", 55.0, 0.0, 1.0, Estado.AGUDO],
		["grave", -55.0, 0.0, 1.0, Estado.GRAVE],
		["soltou cedo", 0.0, 0.0, 0.2, Estado.SOLTOU_CEDO],
		["outra nota", 200.0, 0.0, 1.0, Estado.ERROU],
		["nao tocou", 0.0, 0.0, 0.0, Estado.ERROU],
		["tocou tarde demais", 0.0, 0.7, 1.0, Estado.ERROU],
	]:
		var j := _tocar([[69, caso[1], caso[2], caso[3]]])
		c.igual(Estado.keys()[j.estados[0]], Estado.keys()[caso[4]], caso[0])


## A pessoa acerta o dedo depois de comecar desafinada.
func teste_ajustar_o_dedo_vale(c: Conferidor) -> void:
	var j := _tocar([[69, 50.0, 0.0, 0.15], [69, 0.0, 0.15, 1.0]])
	c.igual(j.estados[0], Estado.ACERTOU, "estado")


## O que sobra da nota anterior nao conta para a seguinte.
func teste_nota_desafinada_nao_estraga_a_seguinte(c: Conferidor) -> void:
	for desvio in [45.0, -45.0]:
		var j := _tocar([[69, desvio, 0.0, 1.0], [69, 0.0, 1.0, 2.0]], [69, 69])
		c.igual(j.estados[0], Estado.AGUDO if desvio > 0.0 else Estado.GRAVE, "a desafinada")
		c.igual(j.estados[1], Estado.ACERTOU, "a seguinte, certa")
	# Re 25 cents grave ainda e certo, e fica a 75 cents do Do sustenido que vem depois.
	var j := _tocar([[74, -25.0, 0.0, 1.05], [73, 0.0, 1.05, 2.0]], [74, 73])
	c.igual(j.estados, [Estado.ACERTOU, Estado.ACERTOU] as Array[Estado], "Re baixo e Do sustenido")
	j = _tocar([[69, 0.0, 0.0, 1.0], [69, 45.0, 1.0, 2.0]], [69, 69])
	c.igual(j.estados, [Estado.ACERTOU, Estado.AGUDO] as Array[Estado], "so a segunda desafinada")


## A corda ressoa depois do arco parar. queda = dB por segundo.
func teste_nota_repetida_precisa_ser_tocada(c: Conferidor) -> void:
	for queda in [400.0, 60.0, 30.0]:
		var j := _tocar([[69, 0.0, 0.0, 0.95]], [69, 69], queda)
		c.igual(j.estados[0], Estado.ACERTOU, "a primeira")
		c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou, com queda de %d dB por segundo" % queda)
	var j := _tocar([[69, 0.0, 0.0, 2.0]], [69, 69])
	c.igual(j.estados[1], Estado.ACERTOU, "uma arcada so para as duas")
	j = _tocar([[69, 0.0, 0.0, 0.8], [69, 0.0, 1.1, 2.0]], [69, 69], 30.0)
	c.igual(j.estados[1], Estado.ACERTOU, "parou e tocou de novo")
	j = _tocar([[69, 0.0, 0.0, 0.95], [66, 0.0, 1.0, 2.0]], [69, 69])
	c.igual(j.estados[1], Estado.ERROU, "a segunda com outra nota")
	for desvio in [45.0, -45.0]:
		j = _tocar([[69, desvio, 0.0, 0.95]], [69, 69], 45.0)
		c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou, depois de uma desafinada")


## Com pausa curta, o reconhecimento pode nao perceber o arco novo. O volume conta quem foi.
func teste_nota_repetida_mais_fraca_vale(c: Conferidor) -> void:
	for fraca in [-23.0, -26.0, -32.0]:
		var j := _tocar([[69, 0.0, 0.0, 0.94], [69, 0.0, 1.0, 2.0, fraca, false]], [69, 69], 45.0)
		c.igual(j.estados[1], Estado.ACERTOU, "a segunda, %d dB mais fraca" % (-20.0 - fraca))


## A corda que so ressoa as vezes parece um toque, mas o volume continua caindo.
func teste_toque_falso_na_corda_que_ressoa(c: Conferidor) -> void:
	var j := _tocar([[69, 0.0, 0.0, 0.95]], [69, 69], 45.0, 1.05)
	c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou")


## Uma arcada curta depois de uma pausa logo cai, como a corda que ressoa, mas antes subiu muito.
func teste_arcada_curta_na_nota_repetida(c: Conferidor) -> void:
	for dura in [0.15, 0.25, 0.35]:
		for queda in [400.0, 100.0]:
			var j := _tocar([[69, 0.0, 0.0, dura], [69, 0.0, 1.0, 1.0 + dura]], [69, 69], queda)
			c.igual(j.estados[1], j.estados[0], "a repetida igual a primeira, %.2f da nota, queda de %d dB por segundo" % [dura, queda])
			c.certo(j.estados[1] != Estado.ERROU, "nao e erro, %.2f da nota, queda de %d dB por segundo" % [dura, queda])
	# Notas rapidas, a primeira um pouco tarde, e a segunda ninguem tocou: a subida e da primeira.
	var j := _tocar([[69, 0.0, 0.15, 0.35]], [69, 69], 100.0, INF, 0.35)
	c.igual(j.estados, [Estado.ACERTOU, Estado.ERROU] as Array[Estado], "a segunda, que ninguem tocou, com a primeira atrasada")


## A primeira vai ate a troca do arco, e a segunda e curta: o volume nao sobe, mas se segura um pouco.
func teste_so_a_repetida_e_curta(c: Conferidor) -> void:
	for dura in [0.15, 0.25, 0.35]:
		for queda in [150.0, 60.0]:
			var j := _tocar([[69, 0.0, 0.0, 1.0], [69, 0.0, 1.0, 1.0 + dura]], [69, 69], queda)
			c.certo(j.estados[1] != Estado.ERROU, "a segunda tocada em %.2f da nota, queda de %d dB por segundo" % [dura, queda])
	for passa in [0.0, 0.05, 0.1]:
		var j := _tocar([[69, 0.0, 0.0, 1.0 + passa]], [69, 69], 45.0, 1.02 + passa)
		c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou, com o arco parando %.2f depois da linha" % passa)


## O som do microfone some um instante e volta como estava: nao e arcada nova. Se volta mais forte, e.
func teste_microfone_que_engasga(c: Conferidor) -> void:
	for corte in [[1.05, 1.09], [1.1, 1.17], [1.02, 1.16]]:
		var j := _tocar([[69, 0.0, 0.0, 0.95]], [69, 69], 45.0, corte[1] + 0.02, 1.0, corte)
		c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou, com o som cortado de %.2f a %.2f" % corte)
		j = _tocar([[69, 0.0, 0.0, 2.0]], [69], 45.0, INF, 1.0, corte)
		c.igual(j.estados[0], Estado.ACERTOU, "a nota segurada, com o som cortado")
	var j := _tocar([[69, 0.0, 0.0, 0.5], [69, 0.0, 1.05, 1.3]], [69, 69], 100.0, INF, 1.0, [0.9, 1.05])
	c.certo(j.estados[1] != Estado.ERROU, "a segunda, tocada depois de um microfone que corta o ruido")


## O microfone falha em cima da linha e esconde a troca de arco. Quem tocou a segunda nao perde; a corda
## que so ressoa continua nao valendo.
func teste_microfone_que_falha_na_linha(c: Conferidor) -> void:
	for corte in [[0.98, 1.05], [0.9, 1.05], [0.95, 1.12], [0.84, 1.06], [0.98, 1.2]]:
		var j := _tocar([[69, 0.0, 0.0, 0.94], [69, 0.0, 1.0, 1.94]], [69, 69], 100.0, INF, 1.0, corte)
		c.igual(j.estados[1], Estado.ACERTOU, "a segunda, com o som cortado de %.2f a %.2f" % corte)
		j = _tocar([[69, 0.0, 0.0, 0.94]], [69, 69], 45.0, INF, 1.0, corte)
		c.igual(j.estados[1], Estado.ERROU, "a segunda, que ninguem tocou, com o som cortado de %.2f a %.2f" % corte)


## O microfone para por uns 0,6 s em cima da nota, mandando zero ou nada. Vale o que se ouve quando ele
## volta: quem tocava a nota nao perde, e quem nao tocava nao ganha. Uma batida dura 0,86 s.
func teste_microfone_que_para_em_cima_da_nota(c: Conferidor) -> void:
	for some in [false, true]:
		for corte in [[0.65, 1.35], [0.8, 1.6], [0.94, 1.64], [1.1, 1.8]]:
			var diz := "%s de %.2f a %.2f: " % ["nada" if some else "zeros", corte[0], corte[1]]
			for notas in [[69, 71], [69, 69]]:
				var j := _tocar([[69, 0.0, 0.0, 0.96], [notas[1], 0.0, 1.0, 1.96]], notas, 60.0, INF, 1.0, corte, some)
				c.igual(j.estados, [Estado.ACERTOU, Estado.ACERTOU] as Array[Estado], diz + "tocou %s" % [notas])
			if corte[0] < 1.0:
				var j := _tocar([[69, 0.0, 0.0, 0.96]], [69, 71], 30.0, INF, 1.0, corte, some)
				c.igual(j.estados[1], Estado.ERROU, diz + "a outra, que ninguem tocou")
				j = _tocar([[69, 0.0, 0.0, 0.96]], [69, 69], 30.0, INF, 1.0, corte, some)
				c.igual(j.estados[1], Estado.ERROU, diz + "a repetida, que so ressoa")
				j = _tocar([[69, 0.0, 0.0, 0.96], [73, 0.0, 1.0, 1.96]], [69, 71], 60.0, INF, 1.0, corte, some)
				c.igual(j.estados[1], Estado.ERROU, diz + "tocou outra nota")
				var volta: float = corte[1] + 0.12
				j = _tocar([[69, 0.0, 0.0, 0.96], [71, 0.0, volta, 1.96]], [69, 71], 60.0, INF, 1.0, corte, some)
				c.igual(j.estados[1], Estado.ERROU, diz + "entrou depois da volta, tarde")


## O microfone que corta o ruido manda zero quando o arco para: o tempo para entrar na nota nao muda. E
## um que para de vez nao segura a nota para sempre.
func teste_silencio_depois_do_som_nao_e_microfone_parado(c: Conferidor) -> void:
	var j := _tocar([[69, 0.0, 0.0, 0.7], [71, 0.0, 1.6, 1.96]], [69, 71], 100.0, INF, 1.0, [0.9, 1.6])
	c.igual(j.estados[1], Estado.ERROU, "entrou 0,5 s tarde, com o ruido cortado")
	j = _tocar([[69, 0.0, 0.0, 0.96], [71, 0.0, 1.0, 1.96]], [69, 71, 72], 60.0, INF, 1.0, [0.8, 3.5])
	c.igual(j.estados[1], Estado.ERROU, "parou de vez")
	j = _tocar([[69, 0.0, 0.0, 0.96], [69, 0.0, 2.0, 2.2]], [69, 71, 69], 100.0, INF, 1.0, [0.7, 2.0])
	c.certo(j.estados[2] != Estado.ERROU, "tocou depois de um silencio comprido")


func teste_pontos_e_sequencia(c: Conferidor) -> void:
	var p := Placar.new()
	for i in 30:
		p.contar(Estado.ACERTOU)
	# 9 x 50 + 10 x 100 + 10 x 150 + 1 x 200
	c.igual(p.pontos, 3150, "30 certas")
	c.igual(p.vezes(), 4, "multiplicador")
	p.contar(Estado.AGUDO)
	c.igual(p.pontos, 3250, "agudo vale metade")
	c.igual(p.seguidas, 30, "agudo nao zera a sequencia")
	p.contar(Estado.SOLTOU_CEDO)
	c.igual(p.pontos, 3350, "soltar cedo vale metade")
	p.contar(Estado.ERROU)
	c.igual([p.pontos, p.seguidas, p.vezes()], [3350, 0, 1], "errar zera a sequencia, nao os pontos")
	c.igual(p.porcentagem(60), 52, "30 certas e 2 meias")


func teste_barra_da_plateia(c: Conferidor) -> void:
	var p := Placar.new()
	c.igual(p.plateia, 70, "comeco")
	for i in 4:
		p.contar(Estado.ERROU)
	c.igual(p.plateia, 70, "as 4 primeiras nao descontam")
	p.contar(Estado.ACERTOU)
	p.contar(Estado.GRAVE)
	c.igual(p.plateia, 74, "certa soma 4 e grave nao muda")
	for i in 7:
		p.contar(Estado.ERROU)
	c.igual([p.plateia, p.perto()], [32, Placar.Plateia.PERTO], "perto")
	p.contar(Estado.ERROU)
	c.igual(p.perto(), Placar.Plateia.QUASE, "quase")
	for i in 4:
		p.contar(Estado.ERROU)
	c.igual(p.plateia, 2, "um erro antes de zerar")
	p.contar(Estado.ERROU)
	c.igual([p.plateia, p.perdeu()], [2, false], "ultima chance: a barra fica onde estava")
	p.contar(Estado.ACERTOU)
	p.contar(Estado.ERROU)
	c.igual([p.plateia, p.perdeu()], [0, true], "a chance e uma so")
	for i in 60:
		p.contar(Estado.ACERTOU)
	c.igual(p.plateia, 100, "teto")


func teste_pecas_de_tocar_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Palco.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Palco.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)
	for parte in ["esteira", "partitura", "painel", "plateia"]:
		var pasta := "%s/%s" % [Palco.PASTA, parte]
		var carimbos: Dictionary = (load(pasta + "/carimbos.json") as JSON).data
		c.certo(not carimbos.is_empty(), parte)
		for nome in carimbos:
			c.certo(ResourceLoader.exists("%s/%s.png" % [pasta, nome]), "falta a imagem %s de %s" % [nome, parte])


## O lugar de cada nota na partitura vem do design. Aqui ele e conferido com as notas do jogo.
func teste_partitura_diz_as_mesmas_notas(c: Conferidor) -> void:
	for nome in ["estrelinha", "ode_a_alegria", "frere_jacques"]:
		var m: Musica = Musica.abrir("res://musicas/" + nome)
		var i := 0
		for qual in m.partitura.metades.size():
			var metade: Dictionary = m.partitura.metades[qual]
			for onde in metade.notas:
				var texto := "%s, nota %d" % [nome, i + 1]
				var n: Dictionary = m.notas[i]
				c.igual(floori(n.tempo / Partitura.METADE), qual, texto + ": a metade dela")
				c.igual([int(onde.grau), onde.y], [n.degrau, Partitura.PAUTA_Y - n.degrau * Partitura.ENTRE_LINHAS / 2.0], texto + ": a altura")
				var escrito: String = Esteira.NOMES_DAS_NOTAS[n.nota[0]].to_lower() + ("#" if "#" in n.nota else "") + "(%d)" % n.dedo
				c.igual(onde.rotulo, escrito, texto + ": o nome e o dedo")
				c.perto(Partitura._x_da_linha(metade.linha, n.tempo - qual * Partitura.METADE), onde.x, 0.01, texto + ": a linha passa em cima")
				i += 1
		c.igual(i, m.notas.size(), nome + ": todas as notas")


## No jogo, a 60 quadros por segundo, o rastro que surge no fundo ou acaba na linha passa por fino demais. O
## Godot nao desenha um assim, e escreve um erro no registro.
func teste_rastro_fino_demais(c: Conferidor) -> void:
	for pasta in ["estrelinha", "ode_a_alegria", "frere_jacques"]:
		var musica := Musica.abrir("res://musicas/" + pasta)
		var recusados := 0
		var desenhados := 0
		for quadro in int(musica.som.get_length() * 60.0):
			var batida: float = (quadro / 60.0 - musica.comeco_s) / musica.batida_s()
			for n in musica.notas:
				var falta: float = n.tempo - batida
				var fim := minf(falta + n.dura - Esteira.VAO, Esteira.A_VISTA)
				var quatro := Esteira.cantos(n.corda, maxf(falta, 0.0), fim, Esteira.RASTRO)
				if not quatro.is_empty():
					desenhados += 1
					recusados += 1 if Geometry2D.triangulate_polygon(quatro).is_empty() else 0
		c.certo(desenhados > 1000, "%s: %d rastros" % [pasta, desenhados])
		c.igual(recusados, 0, "%s: rastros que o Godot recusa" % pasta)
	c.certo(Esteira.altura(0.0) - Esteira.altura(Esteira.FINO_DEMAIS) < 0.1, "o que sai nao chega a um decimo de ponto")


func na_arvore_a_tela_mostra_o_que_aconteceu(c: Conferidor, raiz: Window) -> void:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.microfone = Microfone.new()
	raiz.add_child(tela)
	tela.set_process(false)
	var b := tela.musica.batida_s()
	var esteira := tela._esteira
	tela.mostrar(0.0)
	c.igual(esteira.da_vez(), -1, "introducao sem nota na linha")
	c.igual(tela.musica.notas[esteira._de_quem_e_a_vez()].corda, 2, "corda da primeira nota")
	tela.juiz.ler(tela.musica.comeco_s, 440.0)
	for i in 10:
		tela.juiz.ler(tela.musica.comeco_s + i * LEITURA_S, 440.0)
	tela.mostrar(tela.musica.comeco_s + 0.3 * b)
	c.igual([esteira.fogo(0), esteira.visto(0)], [1.0, 0.0], "nota certa pega fogo")
	for i in range(10, 80):
		tela.juiz.ler(tela.musica.comeco_s + i * LEITURA_S, 440.0)
	tela.mostrar(tela.musica.comeco_s + 0.7 * b)
	tela.juiz.avancar(tela.musica.comeco_s + 1.1 * b)
	tela.mostrar(tela.musica.comeco_s + 1.1 * b)
	c.igual([esteira.fogo(0), esteira.visto(0)], [0.0, 1.0], "e depois o visto")
	tela.juiz.avancar(tela.musica.comeco_s + 1.9 * b)
	tela.mostrar(tela.musica.comeco_s + 1.9 * b)
	c.igual(tela._palco.cara, "trono_nao_gostou", "nota perdida e cara feia")
	c.igual(tela.musica.notas[esteira._de_quem_e_a_vez()].corda, 3, "a corda acesa muda antes de a nota chegar")
	tela.mostrar(tela.musica.comeco_s + 2.1 * b)
	c.igual([esteira.aviso(1), esteira.fogo(1)], [1.0, 0.0], "o aviso, sem fogo")
	c.igual(Painel.com_ponto(1012400), "1.012.400", "numero com ponto")
	# O erro tira o sorriso na hora; o sorriso novo espera o descanso.
	tela._reagir("trono_gostou")
	tela._cara_desde -= 10.0
	tela._reagir("trono_gostou")
	tela._reagir("trono_nao_gostou")
	tela._mostrar_o_palco()
	c.igual(tela._palco.cara, "trono_nao_gostou", "o erro interrompe o sorriso")
	tela._reagir("trono_gostou")
	c.igual(tela._cara, "trono_nao_gostou", "nao sorri logo depois do erro")
	tela.microfone.free()
	tela.free()


## Nestas duas a cara feia so vem com dois erros seguidos, mas um ja tira o sorriso.
func na_arvore_ode_e_frere_jacques(c: Conferidor, raiz: Window) -> void:
	for musica in ["ode_a_alegria", "frere_jacques"]:
		var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
		tela.pasta_da_musica = "res://musicas/" + musica
		tela.microfone = Microfone.new()
		raiz.add_child(tela)
		tela.set_process(false)
		c.igual(String(tela._palco._caras.trono_ouvindo.name), "trono_%s_ouvindo" % tela.musica.trono, "quem esta no trono")
		tela.mostrar(tela.musica.comeco_s)
		for passo in [[Estado.ERROU, "trono_ouvindo"], [Estado.ERROU, "trono_nao_gostou"], [Estado.ACERTOU, "trono_nao_gostou"], [Estado.ERROU, "trono_nao_gostou"]]:
			tela._julgou(0, passo[0])
			tela._mostrar_o_palco()
			c.igual(tela._palco.cara, passo[1], musica)
			c.igual(tela._palco._caras.keys().filter(func(cara): return tela._palco._caras[cara].visible), [passo[1]], "%s: so uma cara" % musica)
		# Num trecho rapido, a nota certa pega fogo, e o visto vem quando a proxima ja esta na linha.
		var i: int = range(1, tela.musica.notas.size()).filter(func(n): return tela.musica.notas[n - 1].dura < 1.0 and tela.musica.notas[n].dura < 1.0)[0]
		var e := tela._esteira
		var hora := func(batidas: float) -> void: tela.mostrar(tela.musica.comeco_s + (tela.musica.notas[i].tempo + batidas) * tela.musica.batida_s())
		hora.call(-0.45)
		tela.juiz.estados[i - 1] = Estado.TOCANDO
		hora.call(-0.4)
		c.igual([e.fogo(i - 1), e.visto(i - 1)], [1.0, 0.0], "%s: a nota rapida pega fogo" % musica)
		tela.juiz.estados[i - 1] = Estado.ACERTOU
		hora.call(-0.3)
		for batidas in [-0.05, 0.05]:
			hora.call(batidas)
			c.certo(e.fogo(i - 1) == 0.0 and e.visto(i - 1) == 1.0, "%s: visto %.2f batida depois" % [musica, batidas])
		hora.call(0.4)
		c.igual([e.visto(i - 1), e.fogo(i), e.visto(i), e.aviso(i)], [0.0, 0.0, 0.0, 0.0], "%s: a nota que ninguem tocou nao mostra nada" % musica)
		tela._cara = "trono_gostou"
		tela._cara_ate = 1e6
		tela._erros_seguidos = 0
		tela._julgou(0, Estado.ERROU)
		tela._mostrar_o_palco()
		c.igual(tela._palco.cara, "trono_ouvindo", "%s: um erro tira o sorriso" % musica)
		tela.microfone.free()
		tela.free()


## Nota de menos de uma batida que falha: a bola cinza entra no aviso, que fica 0,45 s e 0,9 batida.
func na_arvore_nota_rapida_que_falha_sai_em_cinza(c: Conferidor, raiz: Window) -> void:
	for nome in [false, true]:
		var tela := _no_canto_rapido(raiz, nome)
		var e := tela._esteira
		var hora := func(tempo: float) -> void: tela.mostrar(tela.musica.comeco_s + tempo * tela.musica.batida_s())
		# Quatro iguais seguidas: um aviso so, que nao apaga e troca de bola.
		for i in range(14, 18):
			var tempo: float = tela.musica.notas[i].tempo + 0.4
			hora.call(tempo)
			tela.juiz.estados[i] = Estado.ERROU
			c.igual(e._texto(i), (["Lá", "Si", "Lá", "Sol"] if nome else ["0", "1", "0", "3"])[i - 14], "o que vai escrito")
			for passo in 5:
				hora.call(tempo + passo * 0.1)
				if i > 14 or passo > 0:
					c.igual(e.aviso_rapido(), [i, 1.0], "o vermelho nao apaga entre as erradas")
				c.igual([e.aviso(i), e.fogo(i), e.visto(i)], [0.0, 0.0, 0.0], "e so ele")
		var ultima: float = tela.musica.notas[17].tempo + 0.4
		var dura := maxf(0.45 / tela.musica.batida_s(), 0.9)
		hora.call(ultima + dura - 0.2)
		c.igual(e.aviso_rapido(), [17, 1.0], "ainda na tela")
		hora.call(ultima + dura - 0.05)
		c.certo(e.aviso_rapido()[1] > 0.0 and e.aviso_rapido()[1] < 1.0, "sumindo")
		hora.call(ultima + dura + 0.01)
		c.igual(e.aviso_rapido()[0], -1, "acabou")
		# Falha de outro jeito: o aviso novo toma o lugar na hora, surgindo.
		_esperar_de_novo(tela, 14)
		hora.call(16.4)
		tela.juiz.estados[14] = Estado.AGUDO
		hora.call(16.4)
		hora.call(16.7)
		c.igual(e.aviso_rapido(), [14, 1.0], "agudo")
		tela.juiz.estados[15] = Estado.GRAVE
		hora.call(16.9)
		c.certo(e.aviso_rapido()[0] == 15 and e.aviso_rapido()[1] < 0.01, "o grave comeca")
		hora.call(17.1)
		c.igual(e.aviso_rapido(), [15, 1.0], "e fica")
		# O erro de uma nota maior toma o lugar, com o aviso dela.
		tela.juiz.estados[16] = Estado.ACERTOU
		tela.juiz.estados[17] = Estado.AGUDO
		hora.call(17.9)
		c.igual(e.aviso_rapido()[0], 17, "a ultima rapida")
		hora.call(18.3)
		tela.juiz.estados[18] = Estado.ERROU
		hora.call(18.3)
		hora.call(18.5)
		c.igual([e.aviso(18), e.aviso_rapido()[0]], [1.0, -1], "a nota maior toma o lugar")
		# Voltar no tempo apaga o aviso.
		e.voltar_a(14)
		_esperar_de_novo(tela, 14)
		hora.call(16.2)
		c.igual([e.aviso(18), e.aviso_rapido()[0]], [0.0, -1], "a musica voltou")
		tela.microfone.free()
		tela.free()


## O relogio que recua uns milesimos nao apaga o aviso.
func na_arvore_aviso_que_nao_some_a_toa(c: Conferidor, raiz: Window) -> void:
	var tela := _no_canto_rapido(raiz)
	var e := tela._esteira
	var hora := func(tempo: float) -> float: return tela.musica.comeco_s + tempo * tela.musica.batida_s()
	tela.mostrar(hora.call(16.4))
	tela.juiz.estados[14] = Estado.ERROU
	tela.mostrar(hora.call(16.4))
	for recuo in [0.0, 0.0005, 0.02]:
		tela.mostrar(hora.call(16.4) + 0.1)
		tela.mostrar(hora.call(16.4) + 0.1 - recuo)
		c.igual(e.aviso_rapido(), [14, 1.0], "recuo de %.4f s" % recuo)
	c.igual([Tela.sem_recuar(5.0, 4.98), Tela.sem_recuar(5.0, 5.02), Tela.sem_recuar(5.0, 3.0), Tela.sem_recuar(-INF, 0.0)], [5.0, 5.02, 3.0, 0.0], "a tela espera em vez de recuar")
	tela.microfone.free()
	tela.free()


## A nota certa que vem depois de uma cinza queima com o aviso na tela, e o visto dela nao cobre o aviso.
func na_arvore_visto_da_proxima_nao_cobre_o_aviso(c: Conferidor, raiz: Window) -> void:
	for falha in [Estado.ERROU, Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO]:
		var tela := _no_canto_rapido(raiz)
		var e := tela._esteira
		var hora := func(tempo: float) -> void: tela.mostrar(tela.musica.comeco_s + tempo * tela.musica.batida_s())
		hora.call(16.45)
		tela.juiz.estados[14] = falha
		hora.call(16.45)
		tela.juiz.estados[15] = Estado.TOCANDO
		hora.call(16.6)
		c.igual([e.fogo(15), e.aviso_rapido()], [1.0, [14, 1.0]], "a proxima queima, e o aviso fica")
		tela.juiz.estados[15] = Estado.ACERTOU
		hora.call(16.7)
		hora.call(17.1)
		c.igual([e.visto(15), e.aviso_rapido()], [1.0, [14, 1.0]], "o visto e o aviso na mesma hora")
		var caixas := [[Vector2(700, 1200), 1.0]]
		c.igual([e.visto_na_tela(15, caixas), e.visto_na_tela(15, [])], [0.0, 1.0], "e o visto nao entra em cima dele")
		tela.microfone.free()
		tela.free()


## Frere Jacques, com as 14 primeiras certas: dali em diante vem quatro notas de meia batida e uma longa.
func _no_canto_rapido(raiz: Window, nome := false) -> Tela:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.pasta_da_musica = "res://musicas/frere_jacques"
	tela.com_nome = nome
	tela.microfone = Microfone.new()
	raiz.add_child(tela)
	tela.set_process(false)
	for i in 14:
		tela.juiz.estados[i] = Estado.ACERTOU
	return tela


func _esperar_de_novo(tela: Tela, qual: int) -> void:
	for i in range(qual, tela.juiz.estados.size()):
		tela.juiz.estados[i] = Estado.VEM


## Certa e errada tem som. Aguda, grave e solta cedo ficam caladas.
func na_arvore_som_do_resultado(c: Conferidor, raiz: Window) -> void:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.pasta_da_musica = "res://musicas/estrelinha"
	tela.microfone = Microfone.new()
	raiz.add_child(tela)
	tela.set_process(false)
	for caso in [[Estado.ACERTOU, [true, false]], [Estado.ERROU, [false, true]], [Estado.TOCANDO, [false, false]], [Estado.AGUDO, [false, false]], [Estado.GRAVE, [false, false]], [Estado.SOLTOU_CEDO, [false, false]]]:
		for som: AudioStreamPlayer in tela._sons.values():
			som.stop()
		tela._julgou(0, caso[0])
		c.igual([tela._sons[Estado.ACERTOU].playing, tela._sons[Estado.ERROU].playing], caso[1], Estado.keys()[caso[0]])
	for som: AudioStreamPlayer in tela._sons.values():
		c.igual(som.volume_db, tela._som.volume_db, "no volume da musica")
	tela.microfone.free()
	tela.free()


## Toca trechos [midi, cents, de, ate] sobre uma musica com estas notas de 1 batida.
## Tempos em batidas. Com queda, a corda segue soando depois de cada trecho, cada vez
## mais fraca, e o jogo e avisado de cada toque, como faz o reconhecimento. O trecho pode
## dizer tambem o volume e se o toque foi percebido. falso = hora de um toque que nao houve.
func _tocar(trechos: Array, notas: Array = [69], queda := 0.0, falso := INF, dura := 1.0, corte := [INF, INF], some := false) -> Juiz:
	var m := Musica.new()
	m.bpm = 70.0
	for i in notas.size():
		m.notas.append(Musica.nota(i * dura, dura, "A4", notas[i], 2, 0))
	var j := Juiz.new(m)
	var t := -1.0
	var hz := 0.0
	var volume := -100.0
	var tocando := -1
	while t < notas.size() + 1.0:
		var trecho := -1
		for i in trechos.size():
			if t >= trechos[i][2] and t < trechos[i][3]:
				trecho = i
		if trecho >= 0:
			hz = Notas.nota_para_hz(trechos[trecho][0] + trechos[trecho][1] / 100.0)
			volume = trechos[trecho][4] if trechos[trecho].size() > 4 else -20.0
			if trecho != tocando and queda > 0.0 and (trechos[trecho].size() < 6 or trechos[trecho][5]):
				j.ouviu_tocar(t * m.batida_s(), trechos[trecho][0])
		else:
			volume -= queda * LEITURA_S if queda > 0.0 else 100.0
			hz = hz if volume > -55.0 else 0.0
		tocando = trecho
		if t >= falso:
			j.ouviu_tocar(t * m.batida_s(), notas[-1])
			falso = INF
		if t >= corte[0] and t < corte[1]:
			if not some:
				j.ler(t * m.batida_s(), 0.0, -120.0, true)
		else:
			j.ler(t * m.batida_s(), hz, volume, volume > -34.0)
		t += LEITURA_S / m.batida_s()
	return j
