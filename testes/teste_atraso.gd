extends RefCounted
## Medida do atraso, com o som "gravado" por conta.

const Conferidor := preload("res://testes/conferidor.gd")
const Medidor := preload("res://microfone/medidor_de_atraso.gd")
const Relogio := preload("res://microfone/relogio_do_som.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const COMECO := 0.13
## Menos amostras por segundo, para as cenas longas.
const TAXA_LEVE := 16000.0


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


## Nenhum bipe, e o microfone ouvindo a sala, alguem falando, violino ou batidas na mesa: nunca mede.
func teste_sem_bipe_nunca_mede(c: Conferidor) -> void:
	for cena in ["sala", "fala", "violino", "batidas", "no ritmo"]:
		for vez in [5, 10]:
			var r := medir(TAXA_LEVE, _sem_bipe(cena, vez))
			c.certo(not r.ok, "%s %d: mediu %.1f ms com %d" % [cena, vez, r.atraso_s * 1000.0, r.ouvidos])


## As mesmas cenas, com os bipes: continua medindo.
func teste_bipe_no_meio_do_barulho(c: Conferidor) -> void:
	for cena in ["sala", "fala", "violino", "batidas"]:
		var x := _sem_bipe(cena, 9)
		var bipes := gravar(TAXA_LEVE, 0.07, Medidor.FORCA, 0.0)
		for i in x.size():
			x[i] += bipes[i]
		var r := medir(TAXA_LEVE, x)
		c.certo(r.ok, "%s: nao mediu" % cena)
		c.perto(r.atraso_s, 0.07, 0.001, cena)


## Cada cena de um sorteio diferente. Fala: silabas de voz grave. Violino: arcadas com vibrato.
static func _sem_bipe(cena: String, vez: int) -> PackedFloat32Array:
	var x := gravar(TAXA_LEVE, 0.0, 0.0, 0.003)
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 100 + vez
	for i in x.size():
		x[i] = acaso.randfn(0.0, 0.01 if cena == "sala" else 0.001)
	if cena == "sala":
		return x
	if cena == "no ritmo":
		# Beliscando a corda com os bipes que so a pessoa ouve, cada vez um pouco fora.
		for t in Medidor.instantes():
			var comeca := int((COMECO + t + 0.1 + acaso.randfn(0.0, 0.02)) * TAXA_LEVE)
			for i in range(comeca, mini(comeca + 8000, x.size())):
				var foi := (i - comeca) / TAXA_LEVE
				for h in range(1, 9):
					x[i] += 0.05 / h * exp(-4.0 * h * foi) * sin(TAU * 440.0 * h * foi + h)
		return x
	var de := 0
	while de < x.size():
		var dura := int({"fala": acaso.randf_range(0.08, 0.25), "violino": acaso.randf_range(0.2, 0.8), "batidas": 0.03}[cena] * TAXA_LEVE)
		var hz := acaso.randf_range(90.0, 220.0) if cena == "fala" else 196.0 * pow(2.0, acaso.randi_range(0, 24) / 12.0)
		var forca := acaso.randf_range(0.02, 0.1)
		var fase := 0.0
		for i in range(de, mini(de + dura, x.size())):
			var foi := float(i - de) / dura
			if cena == "batidas":
				x[i] += acaso.randfn(0.0, forca) * exp(-6.0 * foi)
				continue
			fase += TAU * hz * (1.0 + 0.01 * sin(TAU * 5.5 * i / TAXA_LEVE)) / TAXA_LEVE
			for h in range(1, 9):
				x[i] += forca * sin(PI * foi) / h * sin(h * fase + h)
		de += dura + int(acaso.randf_range(0.02, 0.4) * TAXA_LEVE)
	return x


## Achado antes de o bipe sair: e outro som, e nunca vira atraso negativo.
func teste_antes_do_bipe_nao_vale(c: Conferidor) -> void:
	c.igual(Medidor.resumir(PackedFloat64Array([-0.018, -0.019, -0.018, -0.02, NAN, 0.06])).ok, false, "tudo antes")
	var r := Medidor.resumir(PackedFloat64Array([-0.001, 0.0, -0.001, -0.001, NAN, -0.019]))
	c.igual([r.ok, r.atraso_s, r.ouvidos], [true, 0.0, 4], "o erro da conta conta como zero")


## Fone Bluetooth: o atraso anda para um lado, ou balanca, durante os bipes.
func teste_atraso_que_anda(c: Conferidor) -> void:
	for quanto in [PackedFloat64Array([0.0, 0.0025, 0.005, 0.0075, 0.01, 0.0125]), PackedFloat64Array([0.0, 0.012, 0.001, 0.011, 0.006, 0.0])]:
		var atrasos := PackedFloat64Array()
		for q in quanto:
			atrasos.append(0.18 + q)
		var r := Medidor.resumir(atrasos)
		c.certo(r.ok, "nao mediu: %s" % r)
		c.perto(r.atraso_s, 0.186, 0.003, "o do meio")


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
		o._arquivo.guardar("atraso", "caixa", estragado)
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
