extends RefCounted
## Atraso medido com a pessoa tocando junto com as batidas, em som gerado.

const Conferidor := preload("res://testes/conferidor.gd")
const Medidor := preload("res://microfone/medidor_tocando_junto.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const TAXA := 44100.0
const BATIDA_S := 0.75
const COMECO := 0.8
## Quanto a pessoa erra em cada batida. A soma e zero.
const AMADOR: Array[float] = [0.03, -0.02, 0.0, 0.035, -0.04, 0.01, -0.03, 0.015]
const PERDIDO: Array[float] = [0.3, -0.12, 0.2, -0.05, 0.33, 0.1, -0.15, 0.24]


## clique = forca da batida que entra no microfone.
func _medir(atraso: float, erros: Array[float], ressoa := 0.3, clique := 0.0) -> Dictionary:
	var m := Medidor.new(BATIDA_S)
	var v := Violino.new(TAXA, COMECO + m.duracao() + 0.2)
	for k in erros.size():
		v.nota(COMECO + (4 + k) * BATIDA_S + atraso + erros[k], 0.45, 440.0, {"fim": ressoa * 0.5})
	if clique > 0.0:
		for k in 12:
			var de := int((COMECO + k * BATIDA_S + atraso) * TAXA)
			for i in int(0.05 * TAXA):
				v.som[de + i] += clique * sin(TAU * 1000.0 * i / TAXA) * exp(-i / TAXA / 0.012)
	m.ouvir(v.som, TAXA, COMECO)
	return m.resultado()


func teste_mede_quem_toca_no_ritmo(c: Conferidor) -> void:
	for ressoa in [0.1, 0.5]:
		for atraso in [0.02, 0.12, 0.28]:
			var r := _medir(atraso, AMADOR, ressoa)
			c.certo(r.ok, "nao mediu %.2f s: %s" % [atraso, r])
			c.perto(r.atraso_s, atraso, 0.045, "atraso de %.2f s, corda ressoando %.1f s" % [atraso, ressoa])


func teste_nao_inventa_medida(c: Conferidor) -> void:
	c.igual(_medir(0.1, PERDIDO).motivo, "fora_do_ritmo", "quem toca fora do tempo")
	c.igual(_medir(0.1, []).motivo, "nao_ouviu", "quem nao toca")
	c.igual(_medir(0.1, AMADOR, 0.3, 0.05).motivo, "ouviu_a_batida", "sem fone")


## Limite do jeito: nao da para saber se quem demora e a pessoa ou o computador.
func teste_quem_toca_sempre_tarde_sai_como_atraso(c: Conferidor) -> void:
	var tarde: Array[float] = []
	for e in AMADOR:
		tarde.append(e + 0.15)
	var r := _medir(0.05, tarde)
	c.certo(r.ok, "nao mediu: %s" % r)
	c.perto(r.atraso_s, 0.2, 0.045, "computador de 0,05 s e pessoa 0,15 s tarde")
