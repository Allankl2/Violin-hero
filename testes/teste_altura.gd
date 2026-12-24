extends RefCounted
## A nota certa, a afinacao certa e a oitava certa, em som gerado.

const Conferidor := preload("res://testes/conferidor.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Notas := preload("res://microfone/notas.gd")
const Filtro := preload("res://microfone/filtro.gd")
const Detector := preload("res://microfone/detector_de_altura.gd")


static func ler(taxa: float, hz: float, opcoes := {}, chiado := 0.0) -> Dictionary:
	var v := Violino.new(taxa, 0.45)
	v.nota(0.0, 0.45, hz, opcoes)
	if chiado > 0.0:
		v.chiado(chiado)
	var x := Filtro.new(taxa).passar(v.som)
	var d := Detector.new(taxa)
	var lidas := 0
	var erros := PackedFloat32Array()
	for k in 5:
		if d.medir(x.slice(0, int((0.2 + 0.05 * k) * taxa))):
			lidas += 1
			erros.append(Notas.cents(d.hz, hz))
	erros.sort()
	return {"lidas": lidas, "pior": 9999.0 if erros.is_empty() else maxf(absf(erros[0]), absf(erros[-1]))}


func _todas(c: Conferidor, forma: String, folga: float, taxa := 44100.0, chiado := 0.0) -> void:
	var pior := 0.0
	for nota in range(55, 84):  # Sol solto (196 Hz) ate Si do quarto dedo (988 Hz)
		var r := ler(taxa, Notas.nota_para_hz(nota), {"forma": forma}, chiado)
		c.igual(r.lidas, 5, "%s %d, leituras com nota" % [Notas.nome(nota), nota])
		c.certo(r.pior < folga, "%s %d saiu %.1f cents fora" % [Notas.nome(nota), nota, r.pior])
		pior = maxf(pior, r.pior)
	c.anotar("maior erro: %.2f cents" % pior)


func teste_todas_as_notas(c: Conferidor) -> void:
	_todas(c, "normal", 3.0)


func teste_todas_em_48000(c: Conferidor) -> void:
	_todas(c, "normal", 3.0, 48000.0)


func teste_todas_com_segundo_harmonico_forte(c: Conferidor) -> void:
	_todas(c, "oitava", 5.0)


func teste_todas_sem_o_som_grave(c: Conferidor) -> void:
	_todas(c, "sem_grave", 5.0)


func teste_todas_com_som_puro(c: Conferidor) -> void:
	_todas(c, "puro", 3.0)


func teste_todas_com_chiado(c: Conferidor) -> void:
	_todas(c, "normal", 12.0, 44100.0, 0.02)


func teste_outras_taxas_de_microfone(c: Conferidor) -> void:
	for taxa in [16000.0, 96000.0]:
		for nota in [55, 62, 69, 76, 83]:
			var r := ler(taxa, Notas.nota_para_hz(nota))
			c.certo(r.lidas == 5 and r.pior < 5.0, "%d Hz, nota %d: %d leituras, %.1f cents" % [taxa, nota, r.lidas, r.pior])


func teste_desafinado_para_o_lado_certo(c: Conferidor) -> void:
	for nota in [55, 62, 69, 76]:
		for desvio in [-50.0, -20.0, -10.0, -5.0, 5.0, 10.0, 20.0, 50.0]:
			var hz := Notas.nota_para_hz(nota + desvio / 100.0)
			var r := ler(44100.0, hz)
			c.certo(r.lidas == 5 and r.pior < 3.0, "corda %d a %+d cents: erro de %.1f" % [nota, desvio, r.pior])


func teste_chiado_sozinho_nao_e_nota(c: Conferidor) -> void:
	var v := Violino.new(44100.0, 4.0)
	v.chiado(0.1)
	var x := Filtro.new(44100.0).passar(v.som)
	var d := Detector.new(44100.0)
	var falsas := 0
	for k in 60:
		if d.medir(x.slice(0, 8000 + k * 2500)):
			falsas += 1
	c.igual(falsas, 0, "leituras falsas em 60")
