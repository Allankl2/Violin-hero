extends RefCounted
## A conta que separa o violino da musica que volta pela caixa, sem tela nem microfone.

const Conferidor := preload("res://testes/conferidor.gd")
const Forca := preload("res://tocar/forca_do_violino.gd")
## Com o violino em -20 dB, a musica pode chegar ate aqui.
const LIMITE_DB := -32.04


func teste_diz_se_a_musica_esta_alta(c: Conferidor) -> void:
	for caso in [["bem baixa", -60.0, false], ["logo abaixo do limite", -32.1, false], ["logo acima", -32.0, true], ["mais alta que o violino", -10.0, true]]:
		var forca := Forca.new()
		forca.mediu_a_musica(caso[1], caso[1], -20.0)
		c.perto(forca.limite_db, LIMITE_DB, 0.01, caso[0] + ": um quarto da forca do violino")
		c.igual(forca.musica_alta(), caso[2], caso[0])
		forca.mudar_a_forca(10.0)
		c.certo(not forca.musica_alta(), caso[0] + ": com violino bem mais forte, nao esta")


## Cada caso: a musica medida, ate onde ela pode estar, o violino guardado, e o volume que ja e violino.
func teste_violino_e_o_que_passa_da_musica(c: Conferidor) -> void:
	for caso in [
		["medida sem duvida", -50.0, -50.0, -20.0, -44.0],
		["na duvida, ate o limite", -50.0, -25.0, -20.0, LIMITE_DB + 6.0],
		["alta de verdade", -28.0, -25.0, -20.0, -22.0],
		["sem violino guardado", -50.0, -25.0, NAN, -19.0],
	]:
		for acima in [false, true]:
			var forca := Forca.new()
			# A introducao soou como uma nota.
			forca.ouvir(_leitura(-1.0), -1)
			c.certo(forca.ouviu_o_violino, "antes de medir, tudo parece violino")
			forca.mediu_a_musica(caso[1], caso[2], caso[3])
			c.certo(not forca.ouviu_o_violino, caso[0] + ": o de antes nao conta")
			forca.ouvir(_leitura(caso[4] + (0.1 if acima else -0.1)), -1)
			c.igual(forca.ouviu_o_violino, acima, "%s, acima: %s" % [caso[0], acima])


func teste_corda_parada_nao_e_violino(c: Conferidor) -> void:
	var forca := Forca.new()
	forca.ouvir(_leitura(-20.0, 69, false), 0)
	forca.ouvir(_leitura(-20.0, -1), 0)
	c.certo(not forca.ouviu_o_violino, "sem arco, ou sem nota")


## Baixou a caixa: dali em diante a musica passa a ser no maximo o limite.
func teste_depois_que_baixou(c: Conferidor) -> void:
	var forca := Forca.new()
	forca.mediu_a_musica(-10.0, -10.0, -20.0)
	forca.ouvir(_leitura(-20.0), -1)
	c.certo(not forca.ouviu_o_violino, "com a musica alta, o violino se perde nela")
	forca.a_musica_baixou()
	forca.ouvir(_leitura(-20.0), -1)
	c.certo(forca.ouviu_o_violino, "com ela baixa, aparece")


func teste_a_forca_da_musica(c: Conferidor) -> void:
	for caso in [
		# Cada nota: quantas leituras, e o volume.
		["quase nada", [[100, -20.0], [72, -20.0]], NAN],
		["o bastante", [[100, -20.0], [73, -20.0]], -20.0],
		["quase o topo de uma nota que some", [[200, -30.0], [100, -20.0]], -20.0],
		["poucas leituras fortes nao mandam", [[200, -30.0], [40, -10.0]], -30.0],
		["quatro notas: nao compara", [[60, -20.0], [60, -32.0], [60, -20.0], [60, -32.0]], -20.0],
		["cinco notas: vale a fraca mais 6 dB", [[60, -20.0], [60, -32.0], [60, -20.0], [60, -32.0], [60, -20.0]], -26.0],
		["a quinta mal soou", [[60, -20.0], [60, -32.0], [60, -20.0], [60, -32.0], [5, -20.0]], -20.0],
		["diferenca comum", [[60, -20.0], [60, -25.0], [60, -20.0], [60, -25.0], [60, -20.0]], -20.0],
	]:
		var forca := Forca.new()
		for i in caso[1].size():
			for vez in caso[1][i][0]:
				forca.ouvir(_leitura(caso[1][i][1]), i)
			# Fora da nota certa, nao entra na conta.
			forca.ouvir(_leitura(0.0), -1)
		var deu := forca.da_musica()
		if is_nan(caso[2]):
			c.certo(is_nan(deu), "%s: %s" % [caso[0], deu])
		else:
			c.perto(deu, caso[2], 0.01, caso[0])


## Uma nota firme de 1 s. Trocar de nota ou parar comeca de novo; a batida do jogo so nao entra na conta.
func teste_a_nota_firme(c: Conferidor) -> void:
	for caso in [
		# Quantas leituras, a nota, se tocava, e se o jogo estava calado.
		["firme", [[87, 69, true, true]], true],
		["ainda curta", [[86, 69, true, true]], false],
		["trocou de nota", [[60, 69, true, true], [60, 71, true, true]], false],
		["parou no meio", [[60, 69, true, true], [1, 69, false, true], [60, 69, true, true]], false],
		["parou com a batida soando", [[60, 69, true, true], [1, 69, false, false], [60, 69, true, true]], false],
		["a batida no meio", [[60, 69, true, true], [50, 69, true, false], [27, 69, true, true]], true],
		["uma leitura sem nota no meio", [[60, 69, true, true], [5, -1, true, true], [27, 69, true, true]], true],
		["so com a batida", [[200, 69, true, false]], false],
	]:
		var forca := Forca.new()
		var deram: Array[float] = []
		for parte in caso[1]:
			for i in parte[0]:
				var deu := forca.da_nota_firme(_leitura(-30.0 + i % 3, parte[1], parte[2]), parte[3])
				if not is_nan(deu):
					deram.append(deu)
		c.igual(deram, [-29.0] as Array[float] if caso[2] else [] as Array[float], caso[0])


func teste_ha_quanto_tempo_a_nota_soa(c: Conferidor) -> void:
	var forca := Forca.new()
	c.igual(forca.nota_firme_ha_s(), -1.0, "nenhuma")
	for i in 10:
		forca.da_nota_firme(_leitura(-30.0), true)
	c.perto(forca.nota_firme_ha_s(), 0.116, 1e-6, "dez leituras")
	forca.esquecer_a_nota_firme()
	c.igual(forca.nota_firme_ha_s(), -1.0, "esqueceu")
	for i in 87:
		forca.da_nota_firme(_leitura(-30.0), true)
	c.igual(forca.nota_firme_ha_s(), -1.0, "completou: a seguinte comeca do zero")


func _leitura(volume_db: float, nota := 69, tocando := true) -> Dictionary:
	return {"nota": nota, "tocando": tocando, "volume_db": volume_db}
