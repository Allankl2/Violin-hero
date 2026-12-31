extends RefCounted
## O aquecimento da primeira vez, a musica que entra no microfone e o violino que ele nao ouve.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Tela := preload("res://tocar/tela_de_tocar.gd")
const Vazamento := preload("res://microfone/vazamento.gd")
const Aviso := preload("res://pausa/aviso_de_som.gd")
const Musica := preload("res://tocar/musica.gd")
const Volta := preload("res://pausa/volta.gd")
const Placar := preload("res://tocar/placar.gd")
const OpcoesDoSom := preload("res://microfone/opcoes_do_som.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const Preparo := preload("res://antes_da_musica/preparo_do_som.gd")
const Microfone := Tela.Microfone
const Liga := Microfone.Estado
const Estado := Tela.Estado
const Qual := Aviso.Qual
const Batida := Vazamento.Batida
const ESTRELINHA := "res://musicas/estrelinha"
const ARQUIVO := "user://teste_avisos.cfg"
const ARQUIVO_DO_JOGO := "user://teste_avisos_jogo.cfg"


## A musica volta pela sala com eco, e o violino toca junto, bem mais forte. Mesmo assim a medida
## acha a forca dela.
func teste_acha_a_musica_no_microfone(c: Conferidor) -> void:
	var m: Musica = Musica.abrir(ESTRELINHA)
	var b: float = m.batida_s()
	var musica := Vazamento.da_musica(m.som, Vector2(m.comeco_s - 8.0 * b, m.comeco_s - 4.0 * b))
	c.perto(musica.size() / Vazamento.TAXA, 4.0 * b, 0.01, "o trecho todo")
	var violino := Violino.new(Vazamento.TAXA, 4.0 * b)
	for i in 7:
		violino.nota(i * 0.5, 0.45, [440.0, 659.3, 740.0, 554.4][i % 4], {"forca": 0.1})
	for com_violino in [false, true]:
		for parte in [0.0, 0.03, 0.1, 0.4]:
			var ouvido := PackedFloat32Array()
			ouvido.resize(musica.size())
			for i in musica.size():
				# Chega 5 ms fora da hora, e a parede devolve um pouco depois.
				var direto := musica[i - 55] if i >= 55 else 0.0
				var eco := musica[i - 300] * 0.4 if i >= 300 else 0.0
				ouvido[i] = parte * (direto + eco) + (violino.som[i] if com_violino else 0.0)
			var r := Vazamento.comparar(ouvido, musica)
			var o_que := "%.2f da musica, %s violino" % [parte, "com" if com_violino else "sem"]
			if parte == 0.0:
				c.certo(r.musica_db < Vazamento.forca_db(musica) - 28.0, "%s: %.1f" % [o_que, r.musica_db])
			else:
				c.perto(r.musica_db, Vazamento.forca_db(musica) + linear_to_db(parte), 4.0 if com_violino else 2.5, o_que)
			if com_violino:
				c.certo(r.tudo_db > r.musica_db, "%s: ha outro som junto" % o_que)


## Quem ja segura a La quando a musica entra: ela combina com a La do acompanhamento, e nao pode
## passar por musica. E a musica que volta mesmo nao some por causa dela.
func teste_corda_parada_na_introducao(c: Conferidor) -> void:
	for nome in ["estrelinha", "frere_jacques", "ode_a_alegria"]:
		var m: Musica = Musica.abrir("res://musicas/" + nome)
		var b: float = m.batida_s()
		var musica := Vazamento.da_musica(m.som, Vector2(m.comeco_s - 8.0 * b, m.comeco_s - 4.0 * b))
		var da_musica := Vazamento.forca_db(musica)
		for hz in [440.0, 440.1, 441.0, 293.7]:
			var corda := PackedFloat32Array()
			corda.resize(musica.size())
			for i in corda.size():
				for h in range(1, 8):
					corda[i] += 0.1 / h * sin(TAU * hz * h * i / Vazamento.TAXA + h)
			var limite := Vazamento.forca_db(corda) + linear_to_db(0.25)
			for volta_db in [-64.0, -40.0, -26.0]:
				var ouvido := corda.duplicate()
				for i in range(55, ouvido.size()):
					ouvido[i] += musica[i - 55] * db_to_linear(volta_db - da_musica)
				var r := Vazamento.comparar(ouvido, musica)
				var o_que := "%s, %.1f Hz, musica em %.0f: %s" % [nome, hz, volta_db, r]
				if volta_db < -60.0:
					c.certo(r.musica_db < limite - 10.0, o_que)
				else:
					c.perto(r.musica_db, volta_db, 4.0, o_que)
				c.certo(r.no_maximo_db > volta_db - 1.5, "pode estar ate " + o_que)


## A caixinha de celular quase nao toca graves: a musica volta em menos da metade das frequencias.
func teste_caixinha_sem_graves(c: Conferidor) -> void:
	for nome in ["estrelinha", "frere_jacques", "ode_a_alegria"]:
		var m: Musica = Musica.abrir("res://musicas/" + nome)
		var b: float = m.batida_s()
		var musica := Vazamento.da_musica(m.som, Vector2(m.comeco_s - 8.0 * b, m.comeco_s - 4.0 * b))
		var volta := musica.duplicate()
		var anda := 1.0 / (1.0 + TAU * 800.0 / Vazamento.TAXA)
		for vez in 4:
			var antes := 0.0
			var saiu := 0.0
			for i in volta.size():
				saiu = anda * (saiu + volta[i] - antes)
				antes = volta[i]
				volta[i] = saiu
		var ganho := db_to_linear(-26.0 - Vazamento.forca_db(volta))
		for i in volta.size():
			volta[i] *= ganho
		var limite := -20.0 + linear_to_db(0.25)
		c.certo(Vazamento.comparar(volta, musica).musica_db > limite, "%s, 6 dB abaixo do violino: %s" % [nome, Vazamento.comparar(volta, musica)])
		for i in volta.size():
			volta[i] *= db_to_linear(-10.0)
		c.certo(Vazamento.comparar(volta, musica).musica_db < limite, "%s, 16 dB abaixo do violino" % nome)


## A medida do atraso pode errar uns milesimos. A batida da contagem e um estalo, e com 15 ms de erro
## parecia baixa com a caixa alta: o aviso sumia sozinho. Sem musica nenhuma, procurar nao inventa uma.
func teste_musica_fora_da_hora(c: Conferidor) -> void:
	for nome in ["estrelinha", "frere_jacques", "ode_a_alegria"]:
		var m: Musica = Musica.abrir("res://musicas/" + nome)
		var b: float = m.batida_s()
		for caso in [["introducao", Vector2(-8.0 * b, -4.0 * b), Vazamento.FORA_DA_HORA_S, [-0.03, 0.0, 0.015, 0.08]], ["batida", Vector2(-2.0 * b - 0.02, -b - 0.05), Vazamento.BATIDA_FORA_DA_HORA_S, [-0.015, 0.0, 0.015, 0.028]]]:
			var trecho: Vector2 = caso[1] + Vector2.ONE * m.comeco_s
			var musica := Vazamento.da_musica(m.som, trecho)
			var folga := int(caso[2] * Vazamento.TAXA)
			var violino := Violino.new(Vazamento.TAXA, (musica.size() + 2 * folga) / Vazamento.TAXA + 0.1)
			for i in 9:
				violino.nota(i * 0.5, 0.45, [440.0, 659.3, 740.0, 554.4][i % 4], {"forca": 0.02})
			for com_violino in [false, true]:
				var na_hora := 0.0
				for fora in [0.0] + caso[3] + [NAN]:
					var ouvido := PackedFloat32Array()
					ouvido.resize(musica.size() + 2 * folga)
					for i in ouvido.size():
						var j := i - folga - int((0.0 if is_nan(fora) else fora) * Vazamento.TAXA)
						ouvido[i] = (musica[j] if j >= 0 and j < musica.size() and not is_nan(fora) else 0.0) + (violino.som[i] if com_violino else 0.0)
					var r := Vazamento.comparar_na_hora(ouvido, musica)
					var o_que := "%s, %s, %s violino, %.3f s: %s" % [nome, caso[0], "com" if com_violino else "sem", fora, r]
					if is_nan(fora):
						c.certo(r.musica_db < na_hora - 15.0, "so o violino. " + o_que)
						continue
					if na_hora == 0.0:
						na_hora = r.musica_db
					c.perto(r.musica_db, na_hora, 1.5, o_que)
					c.perto(r.fora_s, fora, 0.002, o_que)


## O microfone manda 44100 ou 48000 amostras por segundo, e o jogo compara as duas contas.
func teste_reduz_sem_perder_a_hora(c: Conferidor) -> void:
	for taxa in [44100.0, 48000.0]:
		var x := PackedFloat32Array()
		x.resize(int(taxa))
		for i in x.size():
			x[i] = sin(TAU * 300.0 * i / taxa)
		var r := Vazamento.reduzir(x, taxa, 0.25, 5000)
		var erro := 0.0
		for i in r.size():
			erro = maxf(erro, absf(r[i] - sin(TAU * 300.0 * (0.25 + i / Vazamento.TAXA))))
		c.certo(erro < 0.12, "%d: erro de %.3f" % [taxa, erro])


func teste_quando_a_batida_diz_que_baixou(c: Conferidor) -> void:
	for caso in [[-40.0, -38.0, Batida.BAIXA], [-25.0, -24.0, Batida.ALTA], [-40.0, -10.0, Batida.NAO_SEI], [-120.0, -10.0, Batida.NAO_SEI], [-20.0, -5.0, Batida.ALTA]]:
		c.igual(Vazamento.o_que_foi(caso[0], caso[1], -32.0), caso[2], "musica %d, tudo %d" % [caso[0], caso[1]])
	c.igual([Vazamento.o_que_foi(-25.0, -5.0, -32.0, -10.0), Vazamento.o_que_foi(-25.0, -5.0, -32.0, -20.0)], [Batida.DUVIDA, Batida.ALTA], "com outra musica bem alta na sala, o erro da conta diz se vale")
	for caso in [["bb", true], ["bab", false], ["babb", true], ["ab", false], ["nnn", false], ["nnnn", true], ["nnnabn", false], ["bnb", true], ["dddd", false], ["nndnn", true], ["bdb", true], ["ddddaddddddd", false], ["dddddddd", true]]:
		var v := Vazamento.new()
		var vezes := [0]
		v.baixou.connect(func(): vezes[0] += 1)
		for letra in caso[0]:
			v._julgar({"b": Batida.BAIXA, "a": Batida.ALTA, "n": Batida.NAO_SEI, "d": Batida.DUVIDA}[letra])
		c.igual(vezes[0] == 1, caso[1], "batidas %s" % caso[0])
		v.free()


func teste_guarda_a_forca_por_microfone(c: Conferidor) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	OpcoesDoSom.new(ARQUIVO).guardar_forca_do_violino("USB", -23.5)
	var o := OpcoesDoSom.new(ARQUIVO)
	c.igual([o.forca_do_violino("USB"), is_nan(o.forca_do_violino("Default"))], [-23.5, true], "so o USB")
	DirAccess.remove_absolute(ARQUIVO)


## As quatro notas entram antes da primeira, sem mudar mais nada da musica.
func teste_quatro_notas_antes(c: Conferidor) -> void:
	for nome in ["estrelinha", "frere_jacques", "ode_a_alegria"]:
		var m: Musica = Musica.abrir("res://musicas/" + nome)
		var antes: Array = m.notas.duplicate(true)
		var fatos := [m.tem_meio_tempo(), m.desce_ao_sol(), m.solta_antes]
		m.aquecer()
		c.igual(m.notas.slice(0, 4).map(func(n): return [n.tempo, n.midi, n.corda, n.dedo]), [[-4.0, 69, 2, 0], [-3.0, 69, 2, 0], [-2.0, 69, 2, 0], [-1.0, 69, 2, 0]], nome)
		c.igual([m.notas.slice(4), m.aquece, fatos], [antes, 4, [m.tem_meio_tempo(), m.desce_ao_sol(), m.solta_antes]], nome + ": o resto igual")
		c.certo(m.comeco_s >= 8.0 * m.batida_s(), nome + ": a contagem cabe antes")


## Conta 1, 2, 3, 4, aquece, e so depois vale: pontos, plateia, erros seguidos e porcentagem.
func na_arvore_o_aquecimento_nao_conta(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz, true)
	for caso in [[-8.5, "", false], [-8.0, "1", false], [-4.1, "4", false], [-4.0, "", true], [-0.1, "", true], [0.0, "", false]]:
		tela.mostrar(tela.musica.comeco_s + caso[0] * tela.musica.batida_s())
		c.igual([tela._contagem._numero.texto if tela._contagem.visible else "", tela._painel.aquecendo], [caso[1], caso[2]], "tempo %.1f" % caso[0])
	var antes := tela.placar.guardar()
	tela._forca.ouviu_o_violino = true
	for i in 4:
		tela._julgou(i, [Estado.ACERTOU, Estado.ERROU, Estado.AGUDO, Estado.ERROU][i])
	c.igual([tela.placar.guardar(), tela._erros_seguidos, tela._cara], [antes, 0, ""], "nada mudou")
	for i in range(4, tela.musica.notas.size()):
		tela._julgou(i, Estado.ACERTOU)
	c.igual([tela.placar.certas, tela._porcentagem()], [42, 100], "todas as que valem")
	_fechar(tela)


## O aquecimento vem logo depois do preparo do som, e uma vez so.
func na_arvore_so_depois_do_preparo(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO_DO_JOGO)
	var jogo: Control = load("res://jogo/inicio.tscn").instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO_DO_JOGO)
	raiz.add_child(jogo)
	jogo._preparar_o_som(ESTRELINHA)
	if jogo._tela is Preparo:
		jogo._tela.pronto.emit()
		c.igual(jogo._tela.musica.aquece, 4, "vindo do preparo")
		jogo._tela.de_novo.emit()
		c.igual(jogo._tela.musica.aquece, 4, "comecou de novo sem aquecer: ainda falta")
		jogo._tela._forca.ouviu_o_violino = true
		for i in 4:
			c.certo(jogo._opcoes.falta_aquecer(), "ainda na nota %d" % i)
			jogo._tela._julgou(i, Estado.ACERTOU)
		c.certo(not jogo._opcoes.falta_aquecer(), "fez as quatro")
		jogo._tela.de_novo.emit()
	c.igual(jogo._tela.musica.aquece, 0, "de novo, ou ja medido: sem aquecer")
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO_DO_JOGO)


## Musica alta no microfone: para, avisa, e volta a contar quando baixa. So duas vezes.
func na_arvore_a_musica_entra_no_microfone(c: Conferidor, raiz: Window) -> void:
	for caixa in [false, true]:
		Tela._avisos_de_vazar = 0
		for vez in 3:
			var tela := _abrir(raiz, vez == 1)
			var antes := tela.placar.guardar()
			tela.microfone.opcoes.guardar_usa_caixa(caixa)
			tela.microfone.opcoes.guardar_forca_do_violino(tela.microfone.nome_atual(), -20.0)
			tela.comecar()
			_por_no_tempo(tela, -3.6)
			tela._mediu_a_musica(-31.9, -31.9)
			c.igual(tela._aviso_de_som.visible, vez < 2, "caixa %s, vez %d" % [caixa, vez + 1])
			if vez < 2:
				c.igual(tela._aviso_de_som.qual, Qual.BAIXE_A_CAIXA if caixa else Qual.CADE_O_FONE, "o aviso certo")
				c.igual([tela._relogio.pausado, tela._som.stream_paused, tela._contagem.visible], [true, true, false], "tudo parado")
				for i in 20:
					tela._process(0.1)
				c.igual([tela._aviso_de_som.visible, tela.placar.guardar()], [true, antes], "espera")
				tela._vazamento.baixou.emit()
				tela._process(0.016)
				c.igual([tela._aviso_de_som.visible, tela._volta.visible, tela._relogio.pausado, tela.juiz.atual], [false, false, false, 0], "baixou")
				c.perto(tela._relogio.segundo(Tela._agora()), tela._segundo_da_nota(0) - 4.0 * tela.musica.batida_s() - 0.1, 0.1, "na contagem 1, 2, 3, 4")
				c.igual([tela._som.playing, tela._som.stream_paused], [true, false], "com som")
			_fechar(tela)
	Tela._avisos_de_vazar = 0


## A forca guardada no preparo saiu fraca demais, e o aviso apareceu a toa. Uma nota firme, com o
## jogo calado, corrige a forca, e a musica segue. Fala, nota mais fraca e a propria batida nao.
func na_arvore_nota_firme_corrige_a_forca(c: Conferidor, raiz: Window) -> void:
	for caso in [
		["violino firme", [69], -25.0, -58.0, true, -25.0],
		["fala, que muda de nota", [57, 60, 58, 62], -20.0, -58.0, true, -51.0],
		["nota mais fraca que a guardada", [69], -55.0, -58.0, true, -51.0],
		["com a batida tocando", [69], -25.0, -58.0, false, -51.0],
		["musica alta de verdade", [69], -25.0, -31.0, true, -25.0],
		["a mesma nota, curta, muitas vezes", [69, 69, 69, -1], -25.0, -58.0, true, -51.0],
	]:
		Tela._avisos_de_vazar = 0
		var tela := _abrir(raiz)
		var opcoes: OpcoesDoSom = tela.microfone.opcoes
		var nome: String = tela.microfone.nome_atual()
		opcoes.guardar_forca_do_violino(nome, -51.0)
		tela.comecar()
		_por_no_tempo(tela, -3.6)
		tela._mediu_a_musica(caso[3], caso[3])
		c.certo(tela._aviso_de_som.visible, caso[0] + ": o aviso aparece")
		tela._vazamento._calou_em = Tela._agora() - (10.0 if caso[4] else 0.0)
		for i in 120:
			_soa(tela, caso[1][i / 10 % caso[1].size()], caso[2])
			tela.microfone.leitura.hora += i * 1e-4
			tela._leu(tela.microfone.leitura)
		c.perto(opcoes.forca_do_violino(nome), caso[5], 0.01, caso[0] + ": a forca guardada")
		c.igual(tela._aviso_de_som.visible, caso[0] != "violino firme", caso[0] + ": segue no aviso")
		_fechar(tela)
	Tela._avisos_de_vazar = 0


## A batida e medida a partir da hora em que a introducao chegou de verdade, e nao da esperada.
func na_arvore_a_batida_usa_a_hora_da_introducao(c: Conferidor, raiz: Window) -> void:
	for fora in [0.0, 0.06]:
		var tela := _abrir(raiz)
		var v: Vazamento = tela._vazamento
		var b: float = tela.musica.batida_s()
		var batida := Vector2(tela.musica.comeco_s - 2.0 * b - 0.02, tela.musica.comeco_s - b - 0.05)
		tela.microfone._taxa = Vazamento.TAXA
		v.limite_db = -120.0
		var mediu := []
		v.mediu.disconnect(tela._mediu_a_musica)
		v.mediu.connect(func(musica_db: float, _no_maximo: float): mediu.append(musica_db))
		v.medir(tela._introducao(), 0.0)
		_ouviu_a_musica(tela, fora)
		while v._medindo:
			v.seguir(100.0, 0.0)
			OS.delay_msec(5)
		c.perto(v._fora_s, fora, 0.002, "a introducao chegou %.2f s depois" % fora)
		v.esperar_baixar(tela._introducao(), batida, 100.0)
		_ouviu_a_musica(tela, fora)
		v._zeros.append(0.0)
		v._baixas = 1
		v.esperar(0.0, 100.0, 0.0)
		c.certo(v._conta != null, "mede a batida")
		while v._conta:
			v.esperar(0.0, 100.0, 0.0)
			OS.delay_msec(5)
		c.igual([v._baixas, v._esperando], [0, true], "a batida se ouve, %.2f s depois" % fora)
		_fechar(tela)


## O microfone falha por um instante na introducao: a medida sai do que ele ouviu antes e depois. So
## jogar fora o de antes deixava pouco demais, e o aviso nao vinha.
func na_arvore_microfone_falha_na_introducao(c: Conferidor, raiz: Window) -> void:
	for buracos in [[], [[1.0, 1.1]], [[0.9, 1.2], [2.6, 3.1]], [[0.0, 3.0]]]:
		var tela := _abrir(raiz)
		var v: Vazamento = tela._vazamento
		var mediu := []
		v.mediu.disconnect(tela._mediu_a_musica)
		v.mediu.connect(func(musica_db: float, _no_maximo: float): mediu.append(musica_db))
		tela.microfone._taxa = Vazamento.TAXA
		var trecho := tela._introducao()
		v.medir(trecho, 0.0)
		var de := 0.0
		for buraco in buracos + [[tela.musica.comeco_s, INF]]:
			if buraco[0] > 0.0:
				tela.microfone._guardado_antes.append({"amostras": Vazamento.da_musica(tela.musica.som, Vector2(de, buraco[0])), "hora": de})
			de = minf(buraco[1], tela.musica.comeco_s)
		v.seguir(100.0, 0.0)
		while v._conta:
			v.seguir(100.0, 0.0)
			OS.delay_msec(5)
		var o_que := "falhou em %s: %s" % [buracos, mediu]
		if buracos and buracos[0][1] == 3.0:
			c.igual(mediu, [], "quase nada ouvido, nao mede. " + o_que)
		else:
			c.igual(mediu.size(), 1, o_que)
			c.perto(mediu[0], Vazamento.forca_db(Vazamento.da_musica(tela.musica.som, trecho)), 1.5, o_que)
		_fechar(tela)


func _ouviu_a_musica(tela: Tela, fora: float) -> void:
	tela.microfone._guardado = Vazamento.da_musica(tela.musica.som, Vector2(0.0, tela.musica.comeco_s))
	tela.microfone._hora_do_guardado = fora


## Quem segura uma nota com o aviso na tela e ouvido logo, sem a batida em cima. Mas so um pouco: um
## som que nao para nao pode calar a batida. Depois de duas batidas sem saber, so espera a nota que ja
## vem de antes.
func na_arvore_a_batida_espera_a_nota(c: Conferidor, raiz: Window) -> void:
	for nota_ha_s in [-1.0, 0.0, 0.5]:
		var com_nota: bool = nota_ha_s >= 0.0
		var tela := _abrir(raiz)
		var v: Vazamento = tela._vazamento
		v.esperar_baixar(tela._introducao(), Vector2(1.0, 1.3), 0.0)
		v.esperar(Vazamento.BATIDA_A_CADA_S - 0.1, 0.0, 0.0, nota_ha_s)
		c.certo(not v._tocador.playing, "antes da hora")
		v.esperar(0.2, 0.0, 0.0, nota_ha_s)
		c.igual(v._tocador.playing, not com_nota, "na hora, com nota: %s" % com_nota)
		v.esperar(Vazamento.ESPERA_A_NOTA_S, 0.0, 0.0, nota_ha_s)
		c.certo(v._tocador.playing, "um pouco depois, com nota: %s" % com_nota)
		v._tocador.stop()
		v._zeros.clear()
		v._nao_sei = Vazamento.ESPERA_VEZES
		v._ate_a_batida = 0.1
		v.esperar(0.2, 0.0, 0.0, nota_ha_s)
		c.igual(v._tocador.playing, nota_ha_s < Vazamento.NOTA_QUE_FICA_S, "sem saber ha duas batidas, nota ha %.1f s" % nota_ha_s)
		_fechar(tela)


## Pausar na introducao nao joga fora o que ja se ouviu da musica.
func na_arvore_pausar_na_introducao_ainda_mede(c: Conferidor, raiz: Window) -> void:
	for caso in [["alta", 0.5, 2.5, true], ["baixa", 0.01, 2.5, false], ["parou cedo demais", 0.5, 0.6, false]]:
		Tela._avisos_de_vazar = 0
		var tela := _abrir(raiz)
		tela.microfone.opcoes.guardar_forca_do_violino(tela.microfone.nome_atual(), -20.0)
		tela.comecar()
		var de: float = tela._introducao().x
		_por_no_tempo(tela, (de + caso[2] - tela.musica.comeco_s) / tela.musica.batida_s())
		var ouvido := Vazamento.da_musica(tela.musica.som, Vector2(de, de + caso[2]))
		for i in ouvido.size():
			ouvido[i] *= caso[1]
		tela.microfone._taxa = Vazamento.TAXA
		tela.microfone._guardado = ouvido
		tela.microfone._hora_do_guardado = Tela._agora() - caso[2] + tela._atraso()
		tela._na_tela = tela._relogio.segundo(Tela._agora())
		tela._pausar_e_perguntar()
		c.igual([tela._pausa.visible, tela._aviso_de_som.visible], [true, false], caso[0] + ": na pausa, so a pausa")
		tela._continuar_da_pausa()
		c.igual([tela._pausa.visible, tela._aviso_de_som.visible, tela._volta.visible], [false, caso[3], not caso[3]], caso[0] + ": ao continuar")
		_fechar(tela)
	Tela._avisos_de_vazar = 0


func na_arvore_musica_baixa_nao_avisa(c: Conferidor, raiz: Window) -> void:
	Tela._avisos_de_vazar = 1
	for caso in [[-20.0, -32.2, 0], [NAN, -5.0, 0]]:
		var tela := _abrir(raiz)
		if not is_nan(caso[0]):
			tela.microfone.opcoes.guardar_forca_do_violino(tela.microfone.nome_atual(), caso[0])
		tela.comecar()
		tela._mediu_a_musica(caso[1], caso[1])
		c.igual([tela._aviso_de_som.visible, Tela._avisos_de_vazar], [false, caso[2]], "violino %s, musica %s" % [caso[0], caso[1]])
		_fechar(tela)


## Quatro notas em silencio nao sao erro da pessoa. Ouviu uma corda, volta na primeira.
func na_arvore_nao_ouviu_o_violino(c: Conferidor, raiz: Window) -> void:
	for aquece in [false, true]:
		var tela := _abrir(raiz, aquece)
		var antes := tela.placar.guardar()
		tela.comecar()
		_por_no_tempo(tela, 4.0 if not aquece else 0.0)
		tela._process(0.016)
		c.igual([tela._aviso_de_som.visible, tela._aviso_de_som.qual, tela._relogio.pausado], [true, Qual.NAO_OUVI, true], "depois de quatro notas")
		_soa(tela, 69, -90.0)
		tela.microfone.leitura.tocando = false
		for i in 10:
			tela._process(0.1)
		c.certo(tela._aviso_de_som.visible, "so a corda parada: espera")
		_soa(tela, 55, -30.0)
		for i in 4:
			tela._process(0.1)
		c.igual([tela._aviso_de_som.visible, tela._volta.visible, tela._diz_na_volta], [false, true, Volta.Diz.VOLTEI_A_OUVIR], "ouviu a corda Sol")
		c.igual([tela.placar.guardar(), tela.juiz.atual, tela._partitura.batida], [antes, 0, tela.musica.notas[0].tempo], "na primeira, sem erro")
		tela._acaba_a_volta = Tela._agora()
		tela._process(0.016)
		_por_no_tempo(tela, tela.musica.notas[5].tempo)
		tela._process(0.016)
		c.igual([tela._aviso_de_som.visible, tela.juiz.atual], [false, 5], "agora silencio e erro")
		_fechar(tela)


func na_arvore_quem_tocou_errado_foi_ouvido(c: Conferidor, raiz: Window) -> void:
	for caso in [["o violino", -120.0, -40.0, false], ["mais alto que a musica", -40.0, -30.0, false], ["so a musica", -40.0, -36.0, true]]:
		var tela := _abrir(raiz)
		tela.comecar()
		# A introducao entrou no microfone e pareceu uma nota.
		tela._forca.ouviu_o_violino = true
		tela._mediu_a_musica(caso[1], caso[1])
		_por_no_tempo(tela, 0.2)
		_soa(tela, 62, caso[2])
		tela._ouvir()
		_por_no_tempo(tela, 4.0)
		tela._process(0.016)
		c.igual(tela._aviso_de_som.visible, caso[3], caso[0])
		_fechar(tela)


## O microfone sai com o aviso na tela: vale o cartao dele. Esc e o botao levam ao menu.
func na_arvore_aviso_e_microfone_que_sai(c: Conferidor, raiz: Window) -> void:
	for qual in [Qual.CADE_O_FONE, Qual.NAO_OUVI]:
		Tela._avisos_de_vazar = 0
		var tela := _abrir(raiz)
		tela.microfone.opcoes.guardar_forca_do_violino(tela.microfone.nome_atual(), -20.0)
		tela.comecar()
		_por_no_tempo(tela, -3.6 if qual == Qual.CADE_O_FONE else 4.0)
		if qual == Qual.CADE_O_FONE:
			tela._mediu_a_musica(-10.0, -10.0)
		tela._process(0.016)
		c.igual([tela._aviso_de_som.visible, tela._aviso_de_som.qual], [true, qual], "o aviso")
		var saidas := [0]
		tela.saiu.connect(func(): saidas[0] += 1)
		Teclado.clique(raiz, Aviso.MENU.get_center())
		Teclado.tecla(raiz, KEY_ESCAPE)
		c.igual([saidas[0], tela._pausa.visible], [2, false], "menu")
		tela.microfone.estado = Liga.DESCONECTADO
		for i in 16:
			tela._process(0.1)
		c.igual([tela._aviso_de_som.visible, tela._sem_microfone.visible], [false, true], "sem microfone")
		tela.microfone.estado = Liga.OUVINDO
		tela._process(0.016)
		c.igual([tela._sem_microfone.visible, tela._volta.visible, tela.juiz.atual], [false, qual == Qual.NAO_OUVI, 0], "voltou: do zero, ou na primeira nota")
		_fechar(tela)
	Tela._avisos_de_vazar = 0


## Depois de 2 s de violino certo, guarda a forca dele para a proxima musica.
func na_arvore_guarda_a_forca_ao_acabar(c: Conferidor, raiz: Window) -> void:
	for quanto in [100, 200]:
		var tela := _abrir(raiz)
		for i in quanto:
			tela._forca._volumes.get_or_add(i / 20, PackedFloat32Array()).append(-30.0 + i % 11)
		tela._guardar_a_forca_do_violino()
		var forca: float = tela.microfone.opcoes.forca_do_violino(tela.microfone.nome_atual())
		if quanto == 100:
			c.certo(is_nan(forca), "pouco som")
		else:
			c.perto(forca, -22.0, 1.0, "quase o mais forte")
		_fechar(tela)


## Umas notas fortes no meio de outras bem fracas: a forca guardada nao pode ser so a das fortes, ou a
## musica tapa as fracas sem aviso. Uma diferenca comum, ou umas poucas notas, nao mexe nela.
func na_arvore_notas_fortes_nao_escondem_as_fracas(c: Conferidor, raiz: Window) -> void:
	for caso in [["todas iguais", 0, 0.0, -20.0], ["resto 5 dB mais fraco", 0, 5.0, -20.0], ["resto 12 dB mais fraco", 0, 12.0, -26.0], ["so quatro notas", 3, 12.0, -20.0]]:
		var tela := _abrir(raiz)
		tela._relogio.comecar(0.0)
		tela._comecou = true
		for i in range(caso[1], 7 if caso[1] else 20):
			var nota: Dictionary = tela.musica.notas[i]
			tela.juiz.ouviu_tocar(tela._segundo_da_nota(i), nota.midi)
			for vez in int((tela._segundo_da_nota(i + 1) - tela._segundo_da_nota(i)) / 0.01):
				_soa(tela, nota.midi, -20.0 - (caso[2] if i % 2 else 0.0))
				tela.microfone.leitura.hora = tela._segundo_da_nota(i) + tela._atraso() + vez * 0.01
				tela._leu(tela.microfone.leitura)
		tela._guardar_a_forca_do_violino()
		c.perto(tela.microfone.opcoes.forca_do_violino(tela.microfone.nome_atual()), caso[3], 0.01, caso[0])
		_fechar(tela)


func _abrir(raiz: Window, aquecer := false) -> Tela:
	DirAccess.remove_absolute(ARQUIVO)
	var tela: Tela = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.aquecer = aquecer
	tela.microfone = Microfone.new()
	tela.microfone.opcoes = OpcoesDoSom.new(ARQUIVO)
	tela.microfone.estado = Liga.OUVINDO
	raiz.add_child(tela)
	tela.set_process(false)
	return tela


func _por_no_tempo(tela: Tela, tempo: float) -> void:
	var s: float = tela.musica.comeco_s + tempo * tela.musica.batida_s()
	tela._som.play(s)
	tela._relogio._zero = Tela._agora() - s
	tela._na_tela = -INF
	tela._ultima_leitura = Tela._agora()
	_soa(tela, -1, -90.0)


func _soa(tela: Tela, nota: int, volume_db: float) -> void:
	var hz := 440.0 * pow(2.0, (nota - 69) / 12.0) if nota >= 0 else 0.0
	tela.microfone.leitura = {"nota": nota, "hz": hz, "cents": 0.0, "volume_db": volume_db, "certeza": 1.0, "tocando": nota >= 0, "duas": false, "hora": Tela._agora() + tela._atraso(), "entrada_db": volume_db}


func _fechar(tela: Tela) -> void:
	tela.microfone.free()
	tela.free()
	DirAccess.remove_absolute(ARQUIVO)
