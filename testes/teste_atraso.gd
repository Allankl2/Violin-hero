extends RefCounted
## Medida do atraso, com o som "gravado" por conta.

const Conferidor := preload("res://testes/conferidor.gd")
const Medidor := preload("res://microfone/medidor_de_atraso.gd")
const Relogio := preload("res://microfone/relogio_do_som.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const COMECO := 0.13


## Som que o microfone ouviria. eco = forca do eco da sala, 25 ms depois.
static func gravar(taxa: float, atraso: float, forca: float, chiado: float, eco := 0.0, perdidos: Array = []) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(int((Medidor.duracao() + 0.5) * taxa))
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 7
	for i in x.size():
		x[i] = acaso.randfn(0.0, chiado)
	var um := Medidor.assobio(taxa)
	var t := Medidor.instantes()
	for k in t.size():
		if k in perdidos:
			continue
		var de := int(round((COMECO + t[k] + atraso) * taxa))
		var depois := int(0.025 * taxa)
		for i in um.size():
			x[de + i] += um[i] * forca
			x[de + depois + i] += um[i] * forca * eco
	return x


static func medir(taxa: float, x: PackedFloat32Array) -> Dictionary:
	return Medidor.resumir(Medidor.procurar(x, taxa, COMECO))


func teste_atrasos_diferentes(c: Conferidor) -> void:
	for atraso in [0.008, 0.06, 0.25, 0.5]:
		var r := medir(44100.0, gravar(44100.0, atraso, 0.1, 0.005))
		c.certo(r.ok, "nao mediu %.3f s: %s" % [atraso, r])
		c.perto(r.atraso_s, atraso, 0.0005, "atraso")


func teste_microfone_de_48000(c: Conferidor) -> void:
	var r := medir(48000.0, gravar(48000.0, 0.08, 0.1, 0.005))
	c.certo(r.ok, "nao mediu")
	c.perto(r.atraso_s, 0.08, 0.0005, "atraso")


func teste_som_fraco_com_chiado(c: Conferidor) -> void:
	var r := medir(44100.0, gravar(44100.0, 0.07, 0.02, 0.01))
	c.certo(r.ok, "nao mediu: %s" % r)
	c.perto(r.atraso_s, 0.07, 0.001, "atraso")


func teste_eco_nao_engana(c: Conferidor) -> void:
	var r := medir(44100.0, gravar(44100.0, 0.07, 0.05, 0.003, 1.3))
	c.certo(r.ok, "nao mediu")
	c.perto(r.atraso_s, 0.07, 0.001, "atraso")


func teste_perde_dois_e_ainda_mede(c: Conferidor) -> void:
	var r := medir(44100.0, gravar(44100.0, 0.07, 0.1, 0.003, 0.0, [1, 4]))
	c.certo(r.ok, "nao mediu")
	c.igual(r.ouvidos, 4, "assobios ouvidos")


func teste_com_fone_nao_inventa(c: Conferidor) -> void:
	var r := medir(44100.0, gravar(44100.0, 0.07, 0.0, 0.01))
	c.igual(r.ok, false, "mediu sem ouvir nada")
	c.igual(r.motivo, "nao_ouviu", "motivo")


func teste_medidas_espalhadas_nao_valem(c: Conferidor) -> void:
	var r := Medidor.resumir(PackedFloat64Array([0.05, 0.08, 0.11, 0.14, 0.17, 0.2]))
	c.igual(r.ok, false, "aceitou medidas espalhadas")


func teste_guarda_por_aparelho(c: Conferidor) -> void:
	var arquivo := "user://teste_guarda_atraso.cfg"
	DirAccess.remove_absolute(arquivo)
	Opcoes.new(arquivo).guardar_atraso("caixa", 0.07)
	Opcoes.new(arquivo).guardar_atraso("fone", 0.21)
	var o := Opcoes.new(arquivo)
	c.perto(o.atraso("caixa"), 0.07, 1e-6, "atraso da caixa")
	c.perto(o.atraso("fone"), 0.21, 1e-6, "atraso do fone")
	c.certo(o.atraso("outro") < 0.0, "aparelho novo deveria pedir medida")
	for estragado in [NAN, INF, "abc"]:
		o._guardar("atraso", "caixa", estragado)
		c.certo(Opcoes.new(arquivo).atraso("caixa") < 0.0, "%s no arquivo: mede de novo" % estragado)
	DirAccess.remove_absolute(arquivo)


func teste_relogio_ignora_solavancos(c: Conferidor) -> void:
	var r := Relogio.new(44100.0)
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 3
	var pior := 0.0
	for i in 2000:
		var som := (i + 1) * 441 / 44100.0
		r.chegou(441, int((5.0 + som + absf(acaso.randfn(0.0, 0.004))) * 1e6))
		if i > 50:
			pior = maxf(pior, absf(r.hora(som) - 5.0 - som))
	c.certo(pior < 0.001, "relogio saiu %.2f ms do lugar" % (pior * 1000.0))


## O som falha e volta: a hora se acerta logo, e nao so quando o que veio antes e esquecido.
func teste_relogio_com_som_que_falha(c: Conferidor) -> void:
	for falta in [0.05, 0.1, 0.3, 0.7]:
		var r := Relogio.new(44100.0)
		var agora := 5.0
		for i in 1000:
			agora += 0.01
			if i > 0 and i % 200 == 0:
				agora += falta
			r.chegou(441, int(agora * 1e6))
			if i % 200 == 60:
				c.perto(r.hora(r.amostras() / 44100.0), agora, 0.001, "faltou %.2f s, 0,6 s depois" % falta)
		c.igual(r.buracos, 4, "faltou %.2f s quatro vezes" % falta)


## O computador trava, e o som que ficou guardado chega todo junto: nada se perdeu.
func teste_relogio_com_som_atrasado(c: Conferidor) -> void:
	var r := Relogio.new(44100.0)
	var agora := 5.0
	for i in 1000:
		agora += 0.01
		if i == 500:
			agora += 0.8
		r.chegou(441 * (81 if i == 500 else 1), int(agora * 1e6))
		c.perto(r.hora(r.amostras() / 44100.0), agora, 0.001, "bloco %d" % i)
	c.igual(r.buracos, 0, "nenhum buraco")
