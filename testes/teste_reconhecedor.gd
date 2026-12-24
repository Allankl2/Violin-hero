extends RefCounted
## Comeco, troca, repeticao e fim das notas, em som gerado.

const Conferidor := preload("res://testes/conferidor.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Notas := preload("res://microfone/notas.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")


static func ouvir(v: Violino, bloco := 441) -> Array[Dictionary]:
	var r := Reconhecedor.new(v.taxa)
	var tudo: Array[Dictionary] = []
	var i := 0
	while i < v.som.size():
		tudo.append_array(r.ouvir(v.som.slice(i, i + bloco)))
		i += bloco
	return tudo


static func toques(eventos: Array[Dictionary]) -> Array[Dictionary]:
	return eventos.filter(func(e): return e.tipo == "tocou")


## Quantos tempos esperados tem um toque da nota certa por perto, e quantos sobram.
static func comparar(achados: Array[Dictionary], esperados: Array, folga := 0.06) -> Dictionary:
	var livres := achados.duplicate()
	var certos := 0
	var pior := 0.0
	for e in esperados:
		for a in livres:
			if a.nota == e[1] and absf(a.tempo - e[0]) <= folga:
				certos += 1
				pior = maxf(pior, absf(a.tempo - e[0]))
				livres.erase(a)
				break
	return {"certos": certos, "sobras": livres.size(), "pior": pior}


func teste_silencio_e_chiado_nao_tocam(c: Conferidor) -> void:
	var v := Violino.new(44100.0, 4.0)
	v.chiado(0.003)
	c.igual(ouvir(v).size(), 0, "acontecimentos em sala com chiado")


func teste_escala_com_tempo_certo(c: Conferidor) -> void:
	var v := Violino.new(44100.0, 5.0)
	v.chiado(0.001)
	var esperados := []
	var notas := [57, 62, 64, 66, 67, 69, 71, 73]
	for i in notas.size():
		var t := 0.5 + i * 0.5
		v.nota(t, 0.46, Notas.nota_para_hz(notas[i]), {"fim": 0.03})
		esperados.append([t, notas[i]])
	var r := comparar(toques(ouvir(v)), esperados)
	c.igual(r.certos, 8, "notas da escala")
	c.igual(r.sobras, 0, "toques que nao existiram")
	c.anotar("maior erro de tempo: %.0f ms" % (r.pior * 1000.0))


func _repetidas(c: Conferidor, queda: float, opcoes := {}, musica := 0.0, minimo := 24) -> void:
	var certos := 0
	var sobras := 0
	var pior := 0.0
	for nota in [57, 69, 76, 78]:
		var v := Violino.new(44100.0, 6.2, nota)
		v.chiado(0.001)
		var esperados := []
		for t in v.arcos(0.6, 0.857, 6, Notas.nota_para_hz(nota), queda, opcoes):
			esperados.append([t, nota])
		if musica > 0.0:
			v.musica(musica)
		var r := comparar(toques(ouvir(v)), esperados)
		certos += r.certos
		sobras += r.sobras
		pior = maxf(pior, r.pior)
	c.certo(certos >= minimo, "percebeu %d de 24 toques, o minimo aqui e %d" % [certos, minimo])
	c.certo(sobras <= 24 - minimo + 1, "%d toques que nao existiram" % sobras)
	c.anotar("%d de 24 toques, %d falsos, maior erro de tempo %.0f ms" % [certos, sobras, pior * 1000.0])


func teste_mesma_nota_com_queda_grande(c: Conferidor) -> void:
	_repetidas(c, 12.0)


func teste_mesma_nota_com_queda_pequena(c: Conferidor) -> void:
	_repetidas(c, 4.0)


func teste_mesma_nota_com_vibrato(c: Conferidor) -> void:
	_repetidas(c, 8.0, {"vibrato_cents": 20.0})


func teste_mesma_nota_com_musica_a_um_quarto(c: Conferidor) -> void:
	_repetidas(c, 8.0, {}, 0.25, 20)


func teste_nota_longa_nao_vira_varias(c: Conferidor) -> void:
	for vibrato in [0.0, 25.0]:
		var v := Violino.new(44100.0, 6.0)
		v.chiado(0.001)
		v.nota(0.5, 5.0, 440.0, {"vibrato_cents": vibrato})
		var e := ouvir(v)
		c.igual(toques(e).size(), 1, "toques numa nota de 5 s com vibrato de %d cents" % vibrato)


func teste_ouve_quando_solta(c: Conferidor) -> void:
	for resto in [0.06, 0.6]:  # corda abafada e corda solta que continua soando
		var v := Violino.new(44100.0, 3.0)
		v.chiado(0.001)
		v.nota(0.5, 1.0, 440.0, {"fim": resto})
		var soltas := ouvir(v).filter(func(e): return e.tipo == "soltou")
		c.igual(soltas.size(), 1, "vezes que soltou")
		if soltas.size() == 1:
			c.perto(soltas[0].tempo, 1.5, 0.06 + resto * 0.5, "quando soltou, com resto de %.2f s" % resto)
			c.anotar("resto de %.2f s: soltou percebido %.0f ms depois do arco parar" % [resto, (soltas[0].tempo - 1.5) * 1000.0])


func teste_afinacao_da_nota_tocada(c: Conferidor) -> void:
	for desvio in [-30.0, 0.0, 30.0]:
		var v := Violino.new(44100.0, 2.0)
		v.nota(0.4, 1.0, Notas.nota_para_hz(69 + desvio / 100.0), {"vibrato_cents": 10.0})
		var soltas := ouvir(v).filter(func(e): return e.tipo == "soltou")
		c.igual(soltas.size(), 1, "vezes que soltou")
		if soltas.size() == 1:
			c.perto(soltas[0].cents, desvio, 4.0, "afinacao")


func teste_tamanho_do_bloco_nao_importa(c: Conferidor) -> void:
	var v := Violino.new(44100.0, 3.0)
	v.arcos(0.4, 0.6, 4, 440.0, 8.0)
	var a := ouvir(v, 100)
	var b := ouvir(v, 5000)
	c.igual(a.size(), b.size(), "quantidade de acontecimentos")
	c.igual(str(a), str(b), "acontecimentos")
