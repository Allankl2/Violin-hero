extends RefCounted
## Cada linha da tabela "Acerto e pontos" do GDD, a barra da plateia e a tela de tocar.

const Conferidor := preload("res://testes/conferidor.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Musica := preload("res://tocar/musica.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Placar := preload("res://tocar/placar.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Notas := preload("res://microfone/notas.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Estado := Juiz.Estado

const LEITURA_S := 0.0116


func teste_estrelinha_inteira(c: Conferidor) -> void:
	var m: Musica = Musica.abrir("res://musicas/estrelinha")
	c.igual(m.notas.size(), 42, "notas")
	c.perto(m.comeco_s + (m.notas[-1].tempo + m.notas[-1].dura) * m.batida_s(), 48.5, 0.01, "fim da melodia")
	c.perto(m.som.get_length(), m.duracao_s, 0.05, "tamanho do som")
	c.igual(m.notas[4].degrau, 8, "Fa sustenido na 5a linha")
	for i in m.notas.size() - 1:
		c.perto(m.notas[i].tempo + m.notas[i].dura, m.notas[i + 1].tempo, 1e-3, "nota %d emenda na proxima" % (i + 1))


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
	c.igual(p.porcentagem(60), 50, "porcentagem")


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
	for i in 5:
		p.contar(Estado.ERROU)
	c.igual([p.plateia, p.perdeu()], [10, false], "ultima chance")
	p.contar(Estado.ERROU)
	p.contar(Estado.ERROU)
	c.igual([p.plateia, p.perdeu()], [0, true], "a chance e uma so")
	for i in 60:
		p.contar(Estado.ACERTOU)
	c.igual(p.plateia, 100, "teto")


func teste_pecas_de_tocar_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Tela.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Tela.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


func na_arvore_a_tela_mostra_o_que_aconteceu(c: Conferidor, raiz: Window) -> void:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.microfone = Microfone.new()
	raiz.add_child(tela)
	tela.set_process(false)
	var b := tela.musica.batida_s()
	tela.mostrar(0.0)
	c.igual(tela._partitura.da_vez(), -1, "introducao sem nota na linha")
	c.certo(tela._pecas.agora_la.visible and tela._pecas.depois_mi.visible, "corda da primeira nota")
	tela.juiz.ler(tela.musica.comeco_s, 440.0)
	for i in 10:
		tela.juiz.ler(tela.musica.comeco_s + i * LEITURA_S, 440.0)
	tela.mostrar(tela.musica.comeco_s + 0.3 * b)
	c.certo(tela._pecas.aviso_acertou.visible and tela._partitura._fogo.visible, "nota certa pega fogo")
	tela.juiz.avancar(tela.musica.comeco_s + 1.9 * b)
	tela.mostrar(tela.musica.comeco_s + 1.9 * b)
	c.certo(tela._pecas.aviso_errou.visible and tela._pecas.trono_nao_gostou.visible, "nota perdida e cara feia")
	c.certo(tela._pecas.seta_mi.visible, "seta da troca de corda")
	c.igual(Tela._com_ponto(1012400), "1.012.400", "numero com ponto")
	# O erro tira o sorriso na hora; o sorriso novo espera o descanso.
	tela._reagir("trono_gostou")
	tela._cara_desde -= 10.0
	tela._reagir("trono_gostou")
	tela._reagir("trono_nao_gostou")
	tela._mostrar_trono()
	c.certo(tela._pecas.trono_nao_gostou.visible, "o erro interrompe o sorriso")
	tela._reagir("trono_gostou")
	c.igual(tela._cara, "trono_nao_gostou", "nao sorri logo depois do erro")
	var saidas := [0]
	tela.saiu.connect(func(): saidas[0] += 1)
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	raiz.push_input(e)
	c.igual(saidas[0], 1, "Esc sai")
	tela.microfone.free()
	tela.free()


## Toca trechos [midi, cents, de, ate] sobre uma musica com estas notas de 1 batida.
## Tempos em batidas. Com queda, a corda segue soando depois de cada trecho, cada vez
## mais fraca, e o jogo e avisado de cada toque, como faz o reconhecimento. O trecho pode
## dizer tambem o volume e se o toque foi percebido. falso = hora de um toque que nao houve.
func _tocar(trechos: Array, notas: Array = [69], queda := 0.0, falso := INF) -> Juiz:
	var m := Musica.new()
	m.bpm = 70.0
	for i in notas.size():
		m.notas.append(Musica.nota(i, 1.0, "A4", notas[i], 2, 0))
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
		j.ler(t * m.batida_s(), hz, volume, volume > -34.0)
		t += LEITURA_S / m.batida_s()
	return j
