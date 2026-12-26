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
const Violino := preload("res://testes/violino_simulado.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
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


## O microfone que corta o ruido depressa manda zero logo que o arco para, sem o som cair antes: parece
## parado. Ele ja mandava zero na introducao; o comum, ali, ouve a sala.
func teste_microfone_que_corta_o_ruido_depressa(c: Conferidor) -> void:
	for sala_db in [-60.0, -INF]:
		var corta: bool = sala_db == -INF
		var j := _tocar([[69, 0.0, 0.0, 0.96], [71, 0.0, 1.5, 1.96]], [69, 71], 0.0, INF, 1.0, [0.96, 1.5], false, -2.0, sala_db)
		c.igual(j.estados, [Estado.ACERTOU, Estado.ERROU if corta else Estado.ACERTOU] as Array[Estado], "ouviu a segunda 0,4 s tarde, corta o ruido: %s" % corta)
		j = _tocar([[69, 0.0, 0.0, 0.96], [71, 0.0, 1.0, 1.96]], [69, 71], 0.0, INF, 1.0, [INF, INF], false, -2.0, sala_db)
		c.igual(j.estados, [Estado.ACERTOU, Estado.ACERTOU] as Array[Estado], "tocou as duas, corta o ruido: %s" % corta)
	# Ouviu a sala antes: por mais que a falha dure, nao e corte de ruido.
	var j := _tocar([[69, 0.0, 0.0, 0.96], [71, 0.0, 3.0, 3.96], [72, 0.0, 4.0, 4.96]], [69, 69, 69, 71, 72], 0.0, INF, 1.0, [0.5, 2.5], false, -2.0, -60.0)
	c.certo(not j.corte.cortou(-20.0), "falha comprida")


## Quem corta o ruido so deixa passar o que e quase tao forte quanto o violino. Um som fraco que dura e a
## sala, ou a corda morrendo. O instante antes de cortar nao conta.
func teste_conhece_quem_corta_o_ruido(c: Conferidor) -> void:
	# (volume, ate que segundo)
	for caso in [
		["mudo ate a primeira nota", [[-120.0, 2.0], [-20.0, 3.0]], true],
		["falou na introducao", [[-120.0, 1.2], [-25.0, 2.0], [-120.0, 2.3], [-20.0, 3.0]], true],
		["o som acaba antes do corte", [[-120.0, 2.0], [-20.0, 3.0], [-45.0, 3.05]], true],
		["a sala, um instante antes da nota", [[-120.0, 2.0], [-60.0, 2.15], [-20.0, 3.0]], false],
		["a corda morrendo", [[-120.0, 2.0], [-20.0, 3.0], [-45.0, 3.15]], false],
		["silencio curto", [[-120.0, 0.8], [-20.0, 3.0]], false],
	]:
		var corte := Juiz.CorteDeRuido.new()
		var s := 0.0
		for trecho in caso[1]:
			while s < trecho[1]:
				corte.ouvir(s, trecho[0])
				s += LEITURA_S
		c.igual(corte.cortou(-20.0), caso[2], caso[0])


## Na tela inteira, com o som chegando ao microfone. Com silencio na introducao, o que corta o ruido parece
## mudo ate a primeira nota.
func na_arvore_entrou_tarde_com_o_ruido_cortado(c: Conferidor, raiz: Window) -> void:
	for sala in [0.0, 0.002]:
		var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
		var entrada := Falsa.new()
		tela.microfone = Microfone.new()
		tela.microfone.entrada = entrada
		tela.microfone.opcoes = Opcoes.new("user://teste_ruido_cortado.cfg")
		raiz.add_child(tela.microfone)
		raiz.add_child(tela)
		tela.set_process(false)
		tela.microfone.set_process(false)
		tela.microfone.ligar()
		var notas := tela.musica.notas
		var b := tela.musica.batida_s()
		const INTRODUCAO_S := 2.5
		var v := Violino.new(TAXA, INTRODUCAO_S + 3.2 * b)
		for i in v.som.size():
			v.som[i] = sala * sin(i * 0.31)
		for i in 3:
			var tarde := 0.5 if i == 2 else 0.0
			v.nota(INTRODUCAO_S + notas[i].tempo * b + tarde, notas[i].dura * b * 0.96 - tarde, Notas.nota_para_hz(notas[i].midi), {"fim": 0.01})
		# Entre a segunda e a terceira, so zeros: o ruido cortado, ou o microfone que falhou.
		for i in range(int((INTRODUCAO_S + 1.97 * b) * TAXA), int((INTRODUCAO_S + 2.0 * b + 0.5) * TAXA)):
			v.som[i] = 0.0
		tela._comecou = true
		tela._relogio.comecar(entrada.agora_us() / 1e6 + tela._atraso(), tela.musica.comeco_s - INTRODUCAO_S)
		var pedaco := int(TAXA / 10.0)
		var viu := {}
		for i in range(0, v.som.size(), pedaco):
			entrada.passar(0.1, v.som.slice(i, i + pedaco))
			tela.microfone._process(0.1)
			if i < INTRODUCAO_S * TAXA:
				viu[tela.microfone.estado] = true
		var corta: bool = sala == 0.0
		c.igual(viu.has(Microfone.Estado.OUVINDO), not corta, "na introducao, estados %s" % [viu.keys()])
		c.igual(tela.juiz.estados.slice(0, 3), [Estado.ACERTOU, Estado.ACERTOU, Estado.ERROU if corta else Estado.ACERTOU], "a terceira 0,5 s tarde, corta o ruido: %s" % corta)
		tela.microfone.desligar()
		tela.microfone.free()
		tela.free()


## O juiz conhece o microfone pela introducao: a tela tem que entregar as leituras dela tambem. Trocou o
## microfone, comeca de novo.
func na_arvore_a_introducao_mostra_o_microfone(c: Conferidor, raiz: Window) -> void:
	for caso in [[-120.0, Microfone.Estado.LIGANDO], [-120.0, Microfone.Estado.MUDO], [-120.0, Microfone.Estado.OUVINDO], [-60.0, Microfone.Estado.OUVINDO]]:
		var volume_db: float = caso[0]
		var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
		tela.microfone = Microfone.new()
		tela.microfone.estado = caso[1]
		raiz.add_child(tela)
		tela.set_process(false)
		tela._relogio.comecar(0.0)
		tela._comecou = true
		for i in 120:
			tela.microfone.leu.emit({"nota": -1, "hz": 0.0, "volume_db": volume_db, "tocando": false, "hora": tela._atraso() + 0.2 + i * LEITURA_S})
		c.igual(tela.juiz.corte.cortou(-20.0), volume_db < -95.0, "so ouviu %d dB na introducao, estado %d" % caso)
		tela.microfone._em_uso = "outro"
		tela.microfone.leu.emit({"nota": -1, "hz": 0.0, "volume_db": -120.0, "tocando": false, "hora": tela._atraso() + 3.0})
		c.certo(not tela.juiz.corte.cortou(-20.0), "trocou o microfone")
		tela.microfone.free()
		tela.free()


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
		c.igual(tela._pecas.trono_placa.name, "trono_%s_placa" % tela.musica.trono, "quem esta no trono")
		for i in tela.musica.notas.size():
			c.certo(tela._partitura._imagens.has(tela._partitura._haste(i)), "%s: haste da nota %d" % [musica, i + 1])
		tela.mostrar(tela.musica.comeco_s)
		for passo in [[Estado.ERROU, "trono_ouvindo"], [Estado.ERROU, "trono_nao_gostou"], [Estado.ACERTOU, "trono_nao_gostou"], [Estado.ERROU, "trono_nao_gostou"]]:
			tela._julgou(0, passo[0])
			tela._mostrar_trono()
			c.certo(tela._pecas[passo[1]].visible, "%s: esperava %s" % [musica, passo[1]])
		# Num trecho rapido, a nota certa pega fogo e vira visto, que fica ate a proxima.
		var i: int = range(1, tela.musica.notas.size()).filter(func(n): return tela.musica.notas[n - 1].dura < 1.0 and tela.musica.notas[n].dura < 1.0)[0]
		var p := tela._partitura
		var hora := func(batidas: float) -> void: tela.mostrar(tela.musica.comeco_s + (tela.musica.notas[i].tempo + batidas) * tela.musica.batida_s())
		tela.juiz.estados[i - 1] = Estado.ACERTOU
		hora.call(-0.35)
		c.certo(p._fogo.visible and not p._discos.certo.visible, "%s: a nota rapida pega fogo" % musica)
		for batidas in [-0.1, 0.1]:
			hora.call(batidas)
			c.certo(p._discos.certo.visible and not p._fogo.visible and tela._pecas.aviso_acertou.visible, "%s: visto %.1f batida depois" % [musica, batidas])
		hora.call(0.4)
		c.certo(not p._discos.certo.visible and not tela._pecas.aviso_acertou.visible, "%s: a nota que ninguem tocou apaga" % musica)
		# O vermelho nunca passa para cima da nota seguinte.
		tela.juiz.estados[i - 1] = Estado.ERROU
		for batidas in [0.1, 0.4]:
			hora.call(batidas)
			c.certo(not p._discos.errou.visible and not p._luz_do_erro.visible, "%s: vermelho na nota seguinte" % musica)
		tela._cara = "trono_gostou"
		tela._cara_ate = 1e6
		tela._erros_seguidos = 0
		tela._julgou(0, Estado.ERROU)
		tela._mostrar_trono()
		c.certo(tela._pecas.trono_ouvindo.visible, "%s: um erro tira o sorriso" % musica)
		tela.microfone.free()
		tela.free()


## Toca trechos [midi, cents, de, ate] sobre uma musica com estas notas de 1 batida.
## Tempos em batidas. Com queda, a corda segue soando depois de cada trecho, cada vez
## mais fraca, e o jogo e avisado de cada toque, como faz o reconhecimento. O trecho pode
## dizer tambem o volume e se o toque foi percebido. falso = hora de um toque que nao houve.
## Nota de meio tempo que falha: nada acende na linha, e o aviso cinza dura 0,45 s.
func na_arvore_nota_rapida_que_falha_sai_em_cinza(c: Conferidor, raiz: Window) -> void:
	for nome in [false, true]:
		var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
		tela.pasta_da_musica = "res://musicas/frere_jacques"
		tela.com_nome = nome
		tela.microfone = Microfone.new()
		raiz.add_child(tela)
		tela.set_process(false)
		var partitura := tela._partitura
		var rapida := partitura.rapida
		var acende := func(): return partitura._luz_do_erro.visible or partitura._discos.values().any(func(d): return d.visible)
		for i in 14:
			tela.juiz.estados[i] = Estado.ACERTOU
		var agora: float = tela.musica.comeco_s + 16.4 * tela.musica.batida_s()
		tela.mostrar(agora)
		# Quatro seguidas: um disco so, que nao apaga e muda de altura.
		for i in range(14, 18):
			tela.juiz.estados[i] = Estado.ERROU
			tela.mostrar(agora)
			c.igual(rapida._simbolos.size(), 1, "um disco so")
			c.igual(rapida._notas[-1].texto, (["Lá", "Si", "Lá", "Sol"] if nome else ["0", "1", "0", "3"])[i - 14], "o que vai escrito")
			for passo in 5:
				agora += 0.075
				tela.mostrar(agora)
				c.certo(rapida._forca(rapida._simbolos[0]) > 0.9, "o vermelho nao apaga entre as erradas")
				c.certo(not acende.call(), "nada acende na linha")
				c.certo(tela._pecas.aviso_errou.visible, "a faixa diz Errou")
			c.perto(rapida._altura(rapida._simbolos[0]), partitura.altura(i), 1e-3, "o disco vai para a altura da nova")
			c.igual(rapida._notas.size(), 1, "a cinza antiga saiu")
		tela.mostrar(agora + 0.08)
		c.igual([rapida._simbolos.size(), rapida._notas.size(), rapida.palavra()], [0, 0, Estado.VEM], "some 0,45 s depois da ultima")
		# Avisos diferentes: o antigo sai em 0,05 s.
		tela.mostrar(agora - 5.0)
		partitura._contadas = 14
		tela.juiz.estados[14] = Estado.AGUDO
		for i in range(15, 18):
			tela.juiz.estados[i] = Estado.VEM
		tela.mostrar(agora)
		tela.mostrar(agora + 0.2)
		c.certo(tela._pecas.aviso_agudo.visible, "a faixa diz Agudo")
		tela.juiz.estados[15] = Estado.GRAVE
		tela.mostrar(agora + 0.21)
		c.igual(rapida._simbolos.size(), 2, "o antigo ainda sai")
		c.certo(tela._pecas.aviso_grave.visible, "a palavra nova entra na hora")
		tela.mostrar(agora + 0.27)
		c.igual(rapida._simbolos.map(func(s): return s.estado), [Estado.GRAVE], "fica o novo")
		# O erro de uma nota longa toma o lugar, na linha como sempre.
		tela.juiz.estados[16] = Estado.ACERTOU
		tela.juiz.estados[17] = Estado.ACERTOU
		tela.juiz.estados[18] = Estado.ERROU
		tela.mostrar(tela.musica.comeco_s + 18.5 * tela.musica.batida_s())
		c.certo(partitura._luz_do_erro.visible and rapida.palavra() == Estado.VEM, "nota longa: como antes")
		# Voltar no tempo apaga o aviso.
		partitura._contadas = 15
		tela.mostrar(agora + 3.0)
		c.igual(rapida._simbolos.size(), 1, "aviso na tela")
		tela.mostrar(agora)
		c.igual(rapida._simbolos.size(), 0, "a musica voltou")
		tela.microfone.free()
		tela.free()


## O relogio que recua uns milesimos nao apaga o aviso, e quem esta sumindo nao clareia.
func na_arvore_aviso_que_nao_some_a_toa(c: Conferidor, raiz: Window) -> void:
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.pasta_da_musica = "res://musicas/frere_jacques"
	tela.microfone = Microfone.new()
	raiz.add_child(tela)
	tela.set_process(false)
	var rapida := tela._partitura.rapida
	var hora := func(tempo: float) -> float: return tela.musica.comeco_s + tempo * tela.musica.batida_s()
	for i in 14:
		tela.juiz.estados[i] = Estado.ACERTOU
	tela.mostrar(hora.call(16.4))
	tela.juiz.estados[14] = Estado.ERROU
	var falhou: float = hora.call(16.45)
	for recuo in [0.0, 0.0005, 0.02, 0.08]:
		tela.mostrar(falhou + 0.1)
		tela.mostrar(falhou + 0.1 - recuo)
		c.igual([rapida._notas.size(), rapida.palavra()], [1, Estado.ERROU], "recuo de %.4f s" % recuo)
	# Ja esta sumindo quando a proxima falha entra.
	tela.mostrar(falhou + 0.1 + 0.33)
	var antes: Dictionary = rapida._notas[0]
	antes.ate = rapida._agora + 0.06
	antes.sai = 0.08
	var forca: float = rapida._forca(antes)
	rapida.tirar()
	c.perto(rapida._forca(antes), forca, 1e-4, "segue de onde estava")
	# Falha, certa e a proxima ainda sem resultado: a palavra acaba, e a faixa fica vazia.
	rapida._palavra = Estado.ERROU
	rapida._palavra_ate = 17.05 * tela.musica.batida_s()
	tela.juiz.estados[15] = Estado.ACERTOU
	tela.juiz.estados[16] = Estado.TOCANDO
	tela.mostrar(hora.call(17.04))
	c.igual(_na_faixa(tela), "errou", "ate o fim do tempo dela")
	for tempo in [17.06, 17.2, 17.45]:
		for estado in [Estado.VEM, Estado.TOCANDO]:
			tela.juiz.estados[16] = estado
			tela.mostrar(hora.call(tempo))
			c.igual(_na_faixa(tela), "", "vazia no tempo %.2f" % tempo)
	tela.juiz.estados[16] = Estado.ACERTOU
	tela.mostrar(hora.call(17.46))
	c.igual(_na_faixa(tela), "acertou", "teve resultado: ja diz")
	tela.juiz.estados[17] = Estado.TOCANDO
	tela.mostrar(hora.call(17.6))
	c.igual(_na_faixa(tela), "acertou", "na nota seguinte, como antes")
	# A musica volta de proposito, como na volta da pausa.
	tela.mostrar(hora.call(16.0))
	c.igual([rapida._notas.size(), rapida.palavra()], [0, Estado.VEM], "voltou de verdade")
	c.igual([Tela.sem_recuar(5.0, 4.98), Tela.sem_recuar(5.0, 5.02), Tela.sem_recuar(5.0, 3.0), Tela.sem_recuar(-INF, 0.0)], [5.0, 5.02, 3.0, 0.0], "a tela espera em vez de recuar")
	tela.microfone.free()
	tela.free()


## A nota certa que vem depois de uma cinza: queima com a cinza na tela, e o visto tira a cinza.
func na_arvore_visto_da_proxima_tira_a_cinza(c: Conferidor, raiz: Window) -> void:
	for falha in [Estado.ERROU, Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO]:
		var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
		tela.pasta_da_musica = "res://musicas/frere_jacques"
		tela.microfone = Microfone.new()
		raiz.add_child(tela)
		tela.set_process(false)
		var partitura := tela._partitura
		var rapida := partitura.rapida
		# A nota 14 fica na linha do tempo 16 ao 16,5.
		var hora := func(tempo: float) -> float: return tela.musica.comeco_s + tempo * tela.musica.batida_s()
		for i in 14:
			tela.juiz.estados[i] = Estado.ACERTOU
		tela.mostrar(hora.call(16.3))
		tela.juiz.estados[14] = falha
		tela.mostrar(hora.call(16.45))
		c.igual([rapida._notas[0].vem_de, rapida._simbolos[0].vem_de], [20.0, 20.0], "antes da proxima chegar, vem da linha")
		tela.juiz.estados[15] = Estado.TOCANDO
		tela.mostrar(hora.call(16.6))
		c.certo(partitura._fogo.visible and rapida.palavra() == falha, "a proxima so queima, e a cinza fica")
		tela.juiz.estados[15] = Estado.ACERTOU
		var visto: float = hora.call(16.6)
		while not partitura._discos.certo.visible and visto < hora.call(17.0):
			visto += 0.01
			tela.mostrar(visto)
		c.certo(visto < hora.call(16.45) + 0.4, "o visto entrou com a cinza na tela")
		c.igual([rapida._simbolos.size(), rapida._notas.size()], [1, 1], "a cinza e o simbolo ainda saem")
		tela.mostrar(visto + 0.03)
		c.perto(rapida._forca(rapida._notas[0]), 0.4, 0.01, "some em 0,05 s")
		tela.mostrar(visto + 0.06)
		c.igual([rapida._simbolos.size(), rapida._notas.size()], [0, 0], "a cinza e o simbolo sumiram")
		var fim: float = hora.call(16.45) + 0.45
		tela.mostrar(fim - 0.01)
		c.certo(rapida.palavra() == falha and not tela._pecas.aviso_acertou.visible, "a palavra fica 0,45 s inteiros")
		# A 16 acabou de chegar na linha, ainda sem resultado.
		tela.mostrar(fim + 0.01)
		c.igual([rapida.palavra(), _na_faixa(tela)], [Estado.VEM, ""], "e so. Depois, a faixa fica vazia")
		# Decidida com a proxima ja na linha: surge no lugar.
		tela.mostrar(hora.call(15.0))
		tela.juiz.estados[15] = Estado.VEM
		partitura._contadas = 14
		tela.mostrar(hora.call(16.52))
		c.igual([rapida._notas[0].vem_de, rapida._simbolos[0].vem_de], [0.0, 0.0], "com a proxima na linha, surge no lugar")
		tela.microfone.free()
		tela.free()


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


func _na_faixa(tela: Tela) -> String:
	for a in ["acertou", "errou", "segure", "agudo", "grave", "soltou"]:
		if tela._pecas["aviso_" + a].visible:
			return a
	return ""


## Cada trecho: nota, cents, de, ate, e se quiser o volume e se ha arco novo. Os tempos sao em batidas.
func _tocar(trechos: Array, notas: Array = [69], queda := 0.0, falso := INF, dura := 1.0, corte := [INF, INF], some := false, t := -1.0, sala_db := -INF) -> Juiz:
	var m := Musica.new()
	m.bpm = 70.0
	for i in notas.size():
		m.notas.append(Musica.nota(i * dura, dura, "A4", notas[i], 2, 0))
	var j := Juiz.new(m)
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
			volume = maxf(sala_db, volume - (queda * LEITURA_S if queda > 0.0 else 100.0))
			hz = hz if volume > -55.0 else 0.0
		tocando = trecho
		if t >= falso:
			j.ouviu_tocar(t * m.batida_s(), notas[-1])
			falso = INF
		if t >= corte[0] and t < corte[1]:
			if not some:
				j.corte.ouvir(t * m.batida_s(), -120.0)
				j.ler(t * m.batida_s(), 0.0, -120.0, true)
		else:
			j.corte.ouvir(t * m.batida_s(), volume)
			j.ler(t * m.batida_s(), hz, volume, volume > -34.0)
		t += LEITURA_S / m.batida_s()
	return j
