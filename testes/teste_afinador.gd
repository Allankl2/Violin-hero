extends RefCounted
## Regras do afinador, com leituras prontas e com som gerado.

const Conferidor := preload("res://testes/conferidor.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Notas := preload("res://microfone/notas.gd")
const Margens := preload("res://ajustes/margens.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const Afinador := preload("res://afinador/afinador.gd")
const Estado := Afinador.Estado
const Girar := Afinador.Girar


## Manda leituras iguais por um tempo. Devolve o tempo em que parou.
static func tocar(a: Afinador, de: float, dura: float, nota: float) -> float:
	var t := de
	while t < de + dura:
		a.ler(t, Notas.nota_para_hz(nota) if nota > 0.0 else 0.0)
		t += 0.0116
	return t


## A distancia que a tela pede para cada altura: qual aviso, e se manda girar.
func teste_o_aviso_de_cada_distancia(c: Conferidor) -> void:
	for i in 4:
		for meios in range(-24, 25):
			for resto in [0.0, 0.5]:
				var solta: int = Afinador.CORDAS[i].nota
				var nota: float = solta + meios + resto
				var a := Afinador.new()
				a.escolher_corda(i)
				var na_de_baixo: bool = [55, 62, 69].any(func(n): return n < solta and absf(n - nota) <= 1.0)
				var t := tocar(a, 0.0, 0.8, nota)
				if na_de_baixo:
					c.igual(a.estado, Estado.OUTRA, "antes de perguntar, espera a escolhida soar")
					tocar(a, t, 4.0, nota)
				var longe := absf(nota - solta)
				var de_outra := [55, 62, 69, 76].any(func(n): return n != solta and absf(n - nota) <= 1.0)
				var espera := Estado.LONGE
				if na_de_baixo:
					espera = Estado.PARECE_VIZINHA
				elif de_outra:
					espera = Estado.OUTRA
				elif nota - solta >= -13.0 and nota - solta <= -9.0:
					espera = Estado.MUITO_GRAVE
				elif longe >= 6.0:
					espera = Estado.TIQUINHO
				elif longe == 0.0:
					espera = Estado.CERTO
				elif longe <= 1.0:
					espera = Estado.PERTO
				var texto := "%s, som a %+.1f meios-tons" % [a.nome_da_corda(), nota - solta]
				c.igual(Estado.keys()[a.estado], Estado.keys()[espera], texto)
				var girar := Girar.NADA
				if espera in Afinador.MANDAM:
					girar = Girar.SUBIR if nota < solta else Girar.DESCER
				c.igual(a.girar, girar, texto + ", girar")
				c.certo(a.soando, texto + ": o Hz aparece")
				c.perto(a.hz, Notas.nota_para_hz(nota), 0.1, texto + ", Hz")


func teste_comeca_sem_corda_e_nada_passa_sozinho(c: Conferidor) -> void:
	var a := Afinador.new()
	c.igual(a.corda, -1, "nenhuma corda escolhida")
	var t := tocar(a, 0.0, 1.0, 64.9)
	c.certo(a.soando and absf(a.hz - Notas.nota_para_hz(64.9)) < 0.1, "ja mostra o Hz antes de escolher")
	c.igual([a.estado, a.girar], [Estado.SILENCIO, Girar.NADA], "sem comparar com nada")
	a.escolher_corda(2)
	t = tocar(a, t, 3.0, 69.0)
	c.igual([a.corda, a.estado, a.prontas], [2, Estado.CERTO, [false, false, true, false] as Array[bool]], "fica na mesma corda, com o visto")
	a.escolher_corda(0)
	c.certo(a.prontas[2], "o visto continua ao trocar")


func teste_sem_som_guarda_o_ultimo_numero(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(0)
	var t := tocar(a, 0.0, 0.8, 54.0)
	c.igual([a.estado, a.girar], [Estado.PERTO, Girar.SUBIR], "antes")
	tocar(a, t, 1.2, 0.0)
	c.igual([a.estado, a.girar, a.soando], [Estado.SILENCIO, Girar.NADA, false], "depois do silencio")
	c.perto(a.hz, Notas.nota_para_hz(54.0), 0.1, "ultimo som")


func teste_duas_cordas_nao_mandam_girar(c: Conferidor) -> void:
	for enter in [false, true]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 1.0, 62.3)
		if enter:
			a.confirmar()
		for i in 60:
			a.ler(t + i * 0.0116, Notas.nota_para_hz(62.3), true)
		c.igual([a.estado, a.girar, a.soando], [Estado.DUAS, Girar.NADA, false], "Enter %s" % enter)


## Longe demais para saber de quem e o som: gira so um pouco, e o numero prova se e ela.
func teste_o_tiquinho_prova_a_corda(c: Conferidor) -> void:
	for corda in 4:
		for lado in [-1.0, 1.0]:
			var de: float = Afinador.CORDAS[corda].nota + lado * (8.0 if lado > 0.0 and corda == 3 else 8.5)
			if lado > 0.0 and corda < 3:
				continue  # Bate com a corda de cima.
			var texto := "%s a %+.1f" % [Afinador.CORDAS[corda].nome, de - Afinador.CORDAS[corda].nota]
			var a := Afinador.new()
			a.escolher_corda(corda)
			var t := tocar(a, 0.0, 1.0, de)
			c.igual([a.estado, a.mandou, a.confirmada()], [Estado.TIQUINHO, Girar.SUBIR if lado < 0.0 else Girar.DESCER, false], texto)
			t = tocar(a, t, 3.0, de)
			c.igual(a.estado, Estado.TIQUINHO, texto + ": ainda nos 4 s")
			t = tocar(a, t, 1.0, de)
			c.igual([a.estado, a.girar], [Estado.PAROU, Girar.NADA], texto + ": o numero nao mudou")
			t = tocar(a, t, 3.0, de)
			c.igual(a.estado, Estado.PAROU, texto + ": fica ate o numero andar")
			t = tocar(a, t, 2.5, de - lado * 0.3)
			c.igual(a.estado, Estado.TIQUINHO, texto + ": andou 30 cents, ainda sem prova")
			t = tocar(a, t, 1.5, de - lado * 0.8)
			c.igual([a.estado, a.confirmada()], [Estado.LONGE, true], texto + ": provou")


## Girando devagar, cada 10 cents renovam os 4 s.
func teste_o_tiquinho_espera_quem_gira_devagar(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 1.0, 61.0 - 0.5)
	a.escolher_corda(0)
	t = tocar(a, t, 1.0, 47.0)
	for k in 700:
		t = tocar(a, t, 0.0116, 47.0 + k * 0.0116 * 0.05)
		c.certo(a.estado != Estado.PAROU, "disse Parou em %.1f s" % (k * 0.0116))


## Enter diz que o som e da corda escolhida, mas nunca manda apertar direto.
func teste_enter_so_abre_a_prova(c: Conferidor) -> void:
	for espera in [false, true]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 5.0, 62.4)
		c.igual([a.estado, a.girar, a.nome_da_de_baixo()], [Estado.PARECE_VIZINHA, Girar.NADA, "Ré"], "La em 300 Hz")
		if espera:
			t = tocar(a, t, 3.0, 0.0)
			c.igual([a.estado, a.soando], [Estado.PARECE_ESPERA, false], "sem som, a pergunta fica")
		a.confirmar()
		t = tocar(a, t, 1.0, 62.4)
		c.igual([a.estado, a.girar, a.confirmada()], [Estado.TIQUINHO, Girar.SUBIR, false], "Enter, em espera %s" % espera)
		t = tocar(a, t, 4.5, 62.4)
		c.igual([a.estado, a.girar], [Estado.PAROU, Girar.NADA], "o numero nao mudou")


func teste_enter_na_espera_vale_para_o_ultimo_som(c: Conferidor) -> void:
	for nota in [62.0, 61.2, 60.5, 66.0, 76.0]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 5.0, 62.4)
		t = tocar(a, t, 1.0, 0.0)
		a.confirmar()
		tocar(a, t, 1.0, nota)
		var espera := {62.0: Estado.TIQUINHO, 61.2: Estado.PARECE_VIZINHA, 60.5: Estado.TIQUINHO, 66.0: Estado.LONGE, 76.0: Estado.OUTRA}
		c.igual(Estado.keys()[a.estado], Estado.keys()[espera[nota]], "Enter em 62,4 e depois %.1f" % nota)
		c.certo(not a.confirmada(), "ainda falta a prova")


## Sobe a corda ate passar da de baixo. So segue se a de baixo, tocada, tiver outro som.
func teste_confere_com_a_corda_de_baixo(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 5.0, 62.0)
	a.confirmar()
	var nota := 62.0
	while a.estado != Estado.TOQUE_VIZINHA and nota < 64.0:
		nota += 0.005
		t = tocar(a, t, 0.0116, nota)
		c.certo(a.estado in [Estado.PARECE_VIZINHA, Estado.TIQUINHO, Estado.LONGE, Estado.TOQUE_VIZINHA], "subindo, em %.2f: %s" % [nota, Estado.keys()[a.estado]])
	c.certo(nota > 62.75 and nota < 63.0, "pediu a Re em %.2f" % nota)
	c.igual(a.girar, Girar.NADA, "e parou de mandar girar")
	var antes := t
	t = tocar(a, t, 6.0, nota)
	c.igual([a.estado, a.girar], [Estado.TOQUE_VIZINHA, Girar.NADA], "o numero nao mudou: nao sai daqui")
	t = tocar(a, t, 1.0, 0.0)
	c.igual([a.estado, a.soando], [Estado.TOQUE_VIZINHA, false], "nem no silencio")
	t = uma_beliscada(a, t, 60.5)
	c.igual([a.estado, a.girar], [Estado.VIZINHA_FROUXA, Girar.NADA], "a Re tambem frouxa")
	t = uma_beliscada(a, t, 62.0)
	c.igual(a.estado, Estado.TOQUE_VIZINHA, "a Re respondeu, mas uma vez so")
	t = uma_beliscada(a, t, 62.0)
	c.igual([a.estado, a.girar], [Estado.VIZINHA_OK, Girar.NADA], "a Re respondeu")
	t = tocar(a, t, 1.0, nota)
	c.igual([a.estado, a.girar, a.confirmada()], [Estado.LONGE, Girar.SUBIR, true], "de volta na La: segue")
	while nota < 68.9:
		nota += 0.005
		t = tocar(a, t, 0.0116, nota)
		c.certo(a.estado in [Estado.LONGE, Estado.PERTO, Estado.CERTO], "uma vez so, em %.2f: %s" % [nota, Estado.keys()[a.estado]])
	c.certo(t > antes, "")


## Um som curto, depois de um silencio. Devolve o tempo em que parou.
static func uma_beliscada(a: Afinador, de: float, nota: float) -> float:
	return tocar(a, tocar(a, de, 0.6, 0.0), 0.7, nota)


## Vai de "Parece a Re" ate o jogo pedir para beliscar a Re. Devolve [afinador, tempo, nota].
static func ate_beliscar_a_de_baixo() -> Array:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 5.0, 62.0)
	a.confirmar()
	var nota := 62.0
	while a.estado != Estado.TOQUE_VIZINHA and nota < 64.0:
		nota += 0.005
		t = tocar(a, t, 0.0116, nota)
	return [a, t, nota]


## Tres beliscadas que nao mudam o numero: a cravelha na mao e a da Re. So sai quando o som cai, ou com
## outra corda, e ai tudo recomeca.
func teste_cravelha_trocada(c: Conferidor) -> void:
	for sai in ["o som cai", "outra corda"]:
		var feito := ate_beliscar_a_de_baixo()
		var a: Afinador = feito[0]
		var t: float = feito[1]
		var nota: float = feito[2]
		t = tocar(a, t, Afinador.IGUAL_CONTA_DEPOIS_S, 0.0)
		for vez in 3:
			c.igual(a.estado, Estado.TOQUE_VIZINHA, "%d iguais ainda nao bastam" % vez)
			t = uma_beliscada(a, t, nota + [0.0, 0.25, -0.1][vez])
		c.igual([a.estado, a.girar, a.nome_da_de_baixo()], [Estado.CRAVELHA_TROCADA, Girar.NADA, "Ré"], "e a da Re")
		t = tocar(a, t, 5.0, 0.0)
		t = uma_beliscada(a, t, nota + 1.0)
		a.confirmar()
		t = uma_beliscada(a, t, nota - 0.3)
		c.igual([a.estado, a.girar], [Estado.CRAVELHA_TROCADA, Girar.NADA], "o silencio, a subida e o Enter nao tiram")
		if sai == "o som cai":
			t = uma_beliscada(a, t, nota - 0.5)
			c.igual([a.estado, a.confirmada()], [Estado.OUTRA, false], "voltou a cravelha: recomeca")
			t = tocar(a, t, 5.0, nota - 0.5)
			c.igual(a.estado, Estado.PARECE_VIZINHA, "pergunta de novo")
		else:
			a.escolher_corda(1)
			t = tocar(a, t, 2.0, nota)
			c.certo(a.estado in [Estado.PERTO, Estado.LONGE], "afina a Re")


## A cravelha ja foi trocada, e a pessoa insiste com a mesma: volta um pouco e sobe outra vez. O som acima
## da Re vai direto para a conferencia, e o tiquinho com a La parada soma so 2 s.
func teste_quem_insiste_com_a_cravelha_trocada(c: Conferidor) -> void:
	var feito := ate_beliscar_a_de_baixo()
	var a: Afinador = feito[0]
	var t: float = feito[1]
	var nota: float = feito[2]
	t = tocar(a, t, Afinador.IGUAL_CONTA_DEPOIS_S, 0.0)
	for vez in 3:
		t = uma_beliscada(a, t, nota)
	c.igual(a.estado, Estado.CRAVELHA_TROCADA, "trocada")
	t = uma_beliscada(a, t, nota - 0.45)
	nota = 63.3
	t = uma_beliscada(a, t, nota)
	c.igual([a.estado, a.girar], [Estado.TOQUE_VIZINHA, Girar.NADA], "subiu de novo: confere, sem tiquinho")
	t = tocar(a, t, Afinador.IGUAL_CONTA_DEPOIS_S, 0.0)
	for vez in 3:
		t = uma_beliscada(a, t, nota)
	c.igual(a.estado, Estado.CRAVELHA_TROCADA, "a mesma")
	var mandou_por := 0.0
	for vez in 1600:
		t = tocar(a, t, 0.0116, 62.0)
		a.confirmar()
		mandou_por += 0.0116 if a.girar == Girar.SUBIR else 0.0
	c.perto(mandou_por, Afinador.SUSPEITA_S, 0.3, "tiquinho sem o numero andar, com Enter em tudo")
	c.igual(a.estado, Estado.PAROU, "e para")
	for k in 260:
		t = tocar(a, t, 0.0116, 62.0 + k * 0.005)
	for vez in 2:
		t = uma_beliscada(a, t, 62.0)
	c.igual(a.estado, Estado.VIZINHA_OK, "pegou a certa: a Re responde")
	t = uma_beliscada(a, t, 63.3)
	t = tocar(a, t, 1.0, 63.4)
	c.igual(a.girar, Girar.SUBIR, "e segue")


## Iguais e diferentes misturadas, ou o mesmo som comprido, nao provam nada.
func teste_so_beliscadas_seguidas_contam(c: Conferidor) -> void:
	var feito := ate_beliscar_a_de_baixo()
	var a: Afinador = feito[0]
	var t: float = feito[1]
	var nota: float = feito[2]
	for som in [nota, nota, 62.0, nota, nota, 60.5, 62.0, nota, 62.0, 66.0, 62.0]:
		t = uma_beliscada(a, t, som)
		c.certo(a.estado in [Estado.TOQUE_VIZINHA, Estado.VIZINHA_FROUXA], "%.2f: %s" % [som, Estado.keys()[a.estado]])
	t = uma_beliscada(a, t, nota)
	t = tocar(a, t, 10.0, nota)
	c.igual(a.estado, Estado.TOQUE_VIZINHA, "um som comprido e uma vez so")


## Quem demora a ler segue beliscando a dela. Por 4 s isso nao acusa ninguem, e a Re ainda responde. Quem
## insiste depois disso ouve que a cravelha e a outra.
func teste_demora_a_ler_e_segue_na_dela(c: Conferidor) -> void:
	for le in [true, false]:
		var feito := ate_beliscar_a_de_baixo()
		var a: Afinador = feito[0]
		var t: float = feito[1]
		var pediu := t
		while t < pediu + Afinador.IGUAL_CONTA_DEPOIS_S + 0.5:
			t = uma_beliscada(a, t, feito[2])
			c.igual(a.estado, Estado.TOQUE_VIZINHA, "%.1f s depois" % (t - pediu))
		for vez in 3:
			if le:
				c.igual(a.estado, Estado.TOQUE_VIZINHA, "%d da Ré ainda nao bastam" % vez)
			t = uma_beliscada(a, t, 62.0 if le else feito[2])
		c.igual(a.estado, Estado.VIZINHA_OK if le else Estado.CRAVELHA_TROCADA, "leu: %s" % le)


## Beliscar com a corda ainda soando conta, a da Re e a igual. Uma beliscada comprida segue sendo uma so. O
## arco que fica na Re vale a cada 3 s, e o que fica na escolhida, nunca.
func teste_confere_com_a_corda_ainda_soando(c: Conferidor) -> void:
	for caso in [["duas na Ré", 62.0, 2, 1.0, -24.0, Estado.VIZINHA_OK], ["duas iguais", 0.0, 2, 1.0, -24.0, Estado.TOQUE_VIZINHA], ["três iguais", 0.0, 3, 1.0, -24.0, Estado.CRAVELHA_TROCADA],
			["uma comprida na Ré", 62.0, 1, 5.0, -8.0, Estado.TOQUE_VIZINHA], ["o arco na Ré por 2,9 s", 62.0, 1, 2.9, 0.0, Estado.TOQUE_VIZINHA], ["por 4 s", 62.0, 1, 4.0, 0.0, Estado.VIZINHA_OK],
			["o arco na escolhida", 0.0, 1, 12.0, 0.0, Estado.TOQUE_VIZINHA]]:
		var feito := ate_beliscar_a_de_baixo()
		var a: Afinador = feito[0]
		var t: float = tocar(a, feito[1], 1.1 if caso[1] > 0.0 else Afinador.IGUAL_CONTA_DEPOIS_S, 0.0)
		por_cima(a, t, caso[2], caso[3], caso[4], 0.08, caso[1] if caso[1] > 0.0 else feito[2])
		c.igual([a.estado, a.girar], [caso[5], Girar.NADA], caso[0])


## A La quase afinada escorregou ate a Re: pergunta, e o Enter abre a prova. Com uma corda de cima, nao.
func teste_pergunta_tambem_se_a_escolhida_ja_soou(c: Conferidor) -> void:
	for caso in [[62.0, Estado.PARECE_VIZINHA, Estado.TIQUINHO], [76.0, Estado.OUTRA, Estado.OUTRA]]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 2.0, 68.5)
		t = tocar(a, tocar(a, t, 0.7, 0.0), 3.0, caso[0])
		c.igual([a.estado, a.girar], [Estado.OUTRA, Girar.NADA], "%.0f: antes, espera" % caso[0])
		t = tocar(a, t, 3.0, caso[0])
		c.igual([a.estado, a.girar], [caso[1], Girar.NADA], "%.0f" % caso[0])
		a.confirmar()
		t = tocar(a, t, 1.0, caso[0])
		c.igual(a.estado, caso[2], "%.0f, Enter" % caso[0])
		if caso[2] == Estado.TIQUINHO:
			for k in 200:
				t = tocar(a, t, 0.0116, 62.0 + k * 0.0045)
			c.igual(a.estado, Estado.TOQUE_VIZINHA, "e segue para a conferencia")


## A confirmacao vale para aquele som. Outro som recomeca tudo, mesmo depois de um silencio.
## A La ja soou perto do tom, a pessoa aperta Enter no som da Re e gira a cravelha da Re depressa, com
## ela soando ou no silencio entre dois toques. O jogo confere, e nao manda seguir.
func teste_quem_gira_depressa_depois_do_enter(c: Conferidor) -> void:
	for no_silencio in [false, true]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 1.5, 68.6)
		t = tocar(a, t, 0.5, 0.0)
		t = tocar(a, t, 6.0, 62.0)
		c.igual(a.estado, Estado.PARECE_VIZINHA, "pergunta")
		a.confirmar()
		t = tocar(a, t, 0.8, 62.0)
		c.igual(a.estado, Estado.TIQUINHO, "a prova")
		if no_silencio:
			t = tocar(a, t, 0.7, 0.0)
			t = tocar(a, t, 1.5, 65.0)
		else:
			var nota := 62.0
			while nota < 65.0 and a.estado == Estado.TIQUINHO:
				nota += 3.0 * 0.0116
				t = tocar(a, t, 0.0116, nota)
			c.certo(nota < 63.5, "confere antes de subir muito: %.2f" % nota)
		c.igual([a.estado, a.girar, a.nome_da_de_baixo()], [Estado.TOQUE_VIZINHA, Girar.NADA, "Ré"], "no silencio: %s" % no_silencio)


func teste_outro_som_derruba_a_confirmacao(c: Conferidor) -> void:
	for silencio in [0.0, 2.0]:
		for outro in [[60.6, Estado.OUTRA], [62.0, Estado.OUTRA], [58.0, Estado.MUITO_GRAVE], [76.0, Estado.OUTRA]]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var t := tocar(a, 0.0, 1.0, 66.0)
			a._confirmada = true
			t = tocar(a, t, silencio, 0.0)
			tocar(a, t, 2.2, outro[0])
			c.igual([Estado.keys()[a.estado], a.confirmada()], [Estado.keys()[outro[1]], false], "foi para %.1f, silencio %.0f s" % [outro[0], silencio])


## Arco passeando entre duas cordas: cada salto recomeca o "Parou", mas nao o tempo de apertar.
func teste_o_salto_nao_zera_o_tempo_de_apertar(c: Conferidor) -> void:
	for caso in [[2, 66.0, 60.0, 1.5, 0.4], [1, 60.0, 56.5, 2.0, 0.4], [0, 48.0, 51.0, 3.0, 0.8]]:
		var a := Afinador.new()
		a.escolher_corda(caso[0])
		var apertou := 0.0
		var saltou_em := 0.0
		for k in 3500:
			var t := k * 0.0116
			if t > saltou_em + caso[3] + caso[4]:
				saltou_em = t
			var nota: float = caso[2] if t > saltou_em + caso[3] else caso[1]
			a.ler(t, Notas.nota_para_hz(nota + 0.1 * sin(t * 9.0)))
			apertou += 0.0116 if a.girar == Girar.SUBIR else 0.0
		# Arcada de 1,5 s nunca fica firme: ai mal manda girar.
		c.certo(apertou > (3.5 if caso[3] > 1.5 else 1.0) and apertou < Margens.AFINADOR_APERTA_NO_MAXIMO_S + 1.5, "%s: mandou apertar por %.1f s de 40" % [caso, apertou])
		var t := tocar(a, 41.0, 1.0, caso[1])
		c.igual(a.estado, Estado.PAROU if caso[3] > 1.5 else Estado.DUAS, "%s: continua sem mandar" % [caso])
		for k in 200:
			t = tocar(a, t, 0.0116, caso[1] + k * 0.004)
		t = tocar(a, t, 3.5, caso[1] + 0.8)
		c.igual([a.estado in Afinador.MANDAM, a.girar], [true, Girar.SUBIR], "%s: a corda andou de verdade" % [caso])


## O arco passa pelas duas cordas, a pessoa aperta Enter em toda pergunta, e a cravelha na mao e a da
## de baixo, perto do tom. Ela sobe pouco, e nunca mais de 5 semitons.
func teste_arco_nas_duas_e_a_cravelha_errada(c: Conferidor) -> void:
	var passou := 0
	for falta in [-8.5, -5.0, -3.0]:
		for arco in [[1.0, 1.0], [2.0, 1.0], [1.0, 2.0], [1.5, 0.5], [3.0, 3.0]]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var outra := 62.0
			var viu := []
			for k in 2600:
				var t := k * 0.0116
				a.ler(t, Notas.nota_para_hz((69.0 + falta if fmod(t, arco[0] + arco[1]) < arco[0] else outra) + 0.12 * sin(t * 9.0)))
				a.confirmar()
				# Faz o que a tela mandou ha meio segundo, meio semitom por segundo.
				viu.append(a.girar)
				if viu.size() > 43 and viu.pop_front() == Girar.SUBIR:
					outra += 0.0058
			passou += int(outra > 63.0)
			c.certo(outra < 67.0, "La a %.1f, arco %s: a Re subiu %.1f" % [falta, arco, outra - 62.0])
	c.certo(passou <= 6, "passou de 1 semitom em %d de 15" % passou)


## A La muito frouxa nao anda, porque a cravelha na mao e a da Re. Depois a pessoa toca so a Re, que ja
## passou do tom dela: antes de mandar apertar, a tela pede para conferir.
func teste_pulou_para_logo_acima_da_de_baixo(c: Conferidor) -> void:
	for da_re in [63.2, 63.8]:
		for arco in [[1.0, 0.7], [1.5, 0.5], [2.85, 0.15]]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var re: float = da_re
			for k in 2600:
				var t := k * 0.0116
				var soa: bool = fmod(t, arco[0] + arco[1]) < arco[0]
				a.ler(t, Notas.nota_para_hz((60.4 if t < 3.0 else re) + 0.03 * sin(t * 9.0)) if soa else 0.0)
				if a.girar == Girar.SUBIR and t > 3.0:
					re += 0.0058
			c.certo(re < da_re + 0.6, "Re em %.1f, arco %s: subiu mais %.1f" % [da_re, arco, re - da_re])


## A mesma cena, com a cravelha certa: encostar na vizinha nao prende ninguem.
func teste_encostar_na_vizinha_nao_prende(c: Conferidor) -> void:
	for caso in [[66.0, 60.7], [66.0, 62.0], [66.0, 75.6], [62.2, 60.7], [62.2, 59.5], [62.2, 62.0]]:
		for encosta in [0.6, 1.0]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var altura: float = caso[0]
			var viu := []
			var t := 0.0
			var pediu := 0.0
			while t < 60.0 and altura < 68.9:
				t += 0.0116
				a.confirmar()
				var som: float = caso[1] if fmod(t, 6.0) > 6.0 - encosta else altura
				# Belisca a Re quando a tela pede.
				pediu = pediu + 0.0116 if a.estado in [Estado.TOQUE_VIZINHA, Estado.VIZINHA_FROUXA] else 0.0
				var belisca := pediu > 0.5 and fmod(pediu, 1.2) > 0.5
				if pediu > 0.5:
					som = 62.0
				a.ler(t, Notas.nota_para_hz(som + 0.12 * sin(t * 9.0)) if pediu < 0.5 or belisca else 0.0)
				viu.append(a.girar)
				if viu.size() > 43:
					altura += {Girar.SUBIR: 0.0041, Girar.DESCER: -0.0041}.get(viu.pop_front(), 0.0)
			c.certo(t < 60.0, "%s, encosta %.1f s: ficou em %.1f" % [caso, encosta, altura])


## Quase afinada, a cravelha na mao e a da de baixo, e o arco encosta nela. O som dela perto do tom da
## de baixo nao vira pergunta, e a errada nao sobe 1 semitom, com ou sem Enter.
func teste_quase_afinada_e_a_cravelha_errada(c: Conferidor) -> void:
	for corda in [1, 2, 3]:
		for arco in [[1.5, 1.0], [2.5, 0.5], [1.0, 2.0], [2.0, 2.0]]:
			for enter in [false, true]:
				var a := Afinador.new()
				a.escolher_corda(corda)
				var tom: float = Afinador.CORDAS[corda].nota
				var outra: float = Afinador.CORDAS[corda - 1].nota
				var de := outra
				var viu := []
				for k in 3400:
					var t := k * 0.0116
					a.ler(t, Notas.nota_para_hz((tom - 0.6 if fmod(t, arco[0] + arco[1]) < arco[0] else outra) + 0.04 * sin(t * 3.0)))
					if enter:
						a.confirmar()
					viu.append(a.girar if a.estado != Estado.PERTO or k % 5 == 0 else Girar.NADA)
					if viu.size() > 22 and viu.pop_front() == Girar.SUBIR:
						outra += 0.0058
				var texto := "%s, arco %s, Enter %s" % [Afinador.CORDAS[corda].nome, arco, enter]
				c.certo(outra - de < 1.0, "%s: a errada subiu %.2f" % [texto, outra - de])
				c.certo(not a.prontas[corda], texto + ": e nada ficou Afinada")


## Depois de ouvir a escolhida, som um pouco acima do tom da de baixo e da de baixo. Firme por 8 s, pode
## ser a escolhida, que escorregou: quem diz e a de baixo. Encostar nela de vez em quando nao pergunta.
func teste_som_perto_do_da_de_baixo_depois_da_escolhida(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 1.0, 68.5)
	for vez in 2:
		t = tocar(a, t, 3.0, 62.0)
		c.igual([a.estado, a.girar, a.parece_a_corda], [Estado.OUTRA, Girar.NADA, 1], "parece a Re, sem pergunta")
		t = tocar(a, t, 1.0, 68.5)
		c.igual([a.estado, a.girar], [Estado.PERTO, Girar.SUBIR], "de volta na La")
	t = tocar(a, t, 6.0, 62.0)
	c.igual(a.estado, Estado.PARECE_VIZINHA, "6 s so na Re: pergunta")
	t = tocar(a, t, 1.0, 68.5)
	c.igual([a.estado, a.girar], [Estado.PERTO, Girar.SUBIR], "sem resposta, a La segue de onde estava")
	t = tocar(a, t, 7.0, 63.8)
	c.igual([a.estado, a.girar, a.parece_a_corda], [Estado.OUTRA, Girar.NADA, 1], "63.8: parece a Re")
	t = tocar(a, t, 1.0, 68.5)
	t = tocar(a, t, 9.0, 63.8)
	c.igual([a.estado, a.girar], [Estado.TOQUE_VIZINHA, Girar.NADA], "firme: pede a Re")
	t = tocar(a, t, 30.0, 63.8)
	c.igual([a.estado, a.girar], [Estado.TOQUE_VIZINHA, Girar.NADA], "o mesmo som nao responde")
	t = tocar(a, t, 1.0, 68.5)
	c.igual([a.estado, a.girar], [Estado.PERTO, Girar.SUBIR], "a La esta onde estava")
	t = tocar(a, t, 9.0, 63.8)
	t = uma_beliscada(a, uma_beliscada(a, t, 62.0), 62.0)
	c.igual([a.estado, a.girar], [Estado.VIZINHA_OK, Girar.NADA], "a Re respondeu com outro som")
	t = tocar(a, t, 2.0, 63.8)
	c.igual([a.estado, a.girar], [Estado.LONGE, Girar.SUBIR], "a La escorregou mesmo")
	t = tocar(a, t, 1.0, 68.5)
	t = tocar(a, t, 9.0, 60.6)
	c.igual([a.estado, a.girar], [Estado.TOQUE_VIZINHA, Girar.NADA], "longe demais: tambem pede a Re")


## Encostar na do lado nao apaga o "Parou" da corda parada, e nao diz "Parou" por uma encostada.
func teste_encostar_nao_apaga_o_parou(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 7.5, 68.3)
	c.igual(a.estado, Estado.PAROU, "6 s sem andar")
	for vez in 4:
		t = tocar(a, t, 0.8, 62.0)
		c.igual(a.estado, Estado.OUTRA, "encostou")
		t = tocar(a, t, 0.7, 68.3)
		c.igual([a.estado, a.girar], [Estado.SILENCIO, Girar.NADA], "voltou agora")
		t = tocar(a, t, 1.5, 68.3)
		c.igual([a.estado, a.girar], [Estado.PAROU, Girar.NADA], "segue parado")
	for k in 250:
		t = tocar(a, t, 0.0116, 68.3 + k * 0.002)
	c.igual([a.estado, a.girar], [Estado.PERTO, Girar.SUBIR], "andou: volta a mandar girar")


## Gira a certa bem devagar, encostando: o avanco do teto segue ao voltar para o mesmo som.
func teste_o_avanco_segue_depois_de_encostar(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var nota := 65.0
	for k in 3400:
		var t := k * 0.0116
		var encosta := fmod(t, 4.0) > 3.5
		a.ler(t, Notas.nota_para_hz(60.0 if encosta else nota))
		nota += 0.0 if encosta else 0.07 * 0.0116
		c.certo(not a._apertando.acabou(), "o teto acabou em %.1f s, em %.2f" % [t, nota])


## Beliscando e girando bem devagar perto do tom, cada som anda pouco. A soma conta: nao e "Parou".
func teste_arcadas_curtas_perto_do_tom(c: Conferidor) -> void:
	for por_segundo in [0.04, 0.05]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var nota := 68.15
		for k in 2000:
			var t := k * 0.0116
			var soa := fmod(t, 2.0) < 1.2
			a.ler(t, Notas.nota_para_hz(nota + 0.08 * sin(t * 9.0)) if soa else 0.0)
			if soa and nota < 69.0:
				nota += por_segundo * 0.0116
			c.certo(a.estado != Estado.PAROU, "%.2f por s: disse Parou em %.1f s, a %.2f" % [por_segundo, t, nota])


## A corda certa subindo, em toques curtos com silencio entre eles: nunca e "Parou". A da cravelha
## errada, no mesmo jeito de tocar, e "Parou" no tempo de sempre.
func teste_toques_curtos(c: Conferidor) -> void:
	for jeito in [[0.5, 0.7], [0.5, 1.5], [0.8, 1.0], [1.0, 0.7], [1.0, 1.5], [1.0, 2.0]]:
		for por_segundo in [0.1, 0.25, 0.5, 0.0]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var nota := 65.5
			var parou := -1.0
			var mandou_ha := 0.0
			for k in 5200:
				var t := k * 0.0116
				var soa: bool = fmod(t, jeito[0] + jeito[1]) < jeito[0]
				if a.girar == Girar.SUBIR and nota < 69.0:
					nota += por_segundo * 0.0116
					mandou_ha += 0.0116
				a.ler(t, Notas.nota_para_hz(nota + 0.04 * sin(t * 9.0)) if soa else 0.0)
				if a.estado == Estado.PAROU:
					parou = mandou_ha
					break
			var texto := "%.1f s de som e %.1f s sem, a %.2f por s" % [jeito[0], jeito[1], por_segundo]
			if por_segundo > 0.0:
				c.certo(parou < 0.0, "%s: disse Parou em %.2f" % [texto, nota])
			else:
				c.certo(parou > 0.0 and parou <= 8.1, "%s: parada, disse Parou aos %.1f s de ordem" % [texto, parou])


## Toques curtos ora na La, frouxa e parada, ora na Re, que sobe porque a cravelha e a dela. O valor da
## La volta sempre ao mesmo lugar: a Re subindo nao conta como avanco sem fim.
func teste_toques_curtos_em_duas_cordas(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var re := 61.9
	for k in 5200:
		var t := k * 0.0116
		var vez := int(t / 1.8)
		if a.girar == Girar.SUBIR:
			re += 0.5 * 0.0116
		a.ler(t, Notas.nota_para_hz((re if vez % 5 > 2 else 64.7) + 0.03 * sin(t * 9.0)) if fmod(t, 1.8) < 0.8 else 0.0)
	c.certo(re < 66.5, "a Re subiu %.1f" % (re - 62.0))
	c.certo(not a.prontas[2], "e nada ficou Afinada")


## Em toques curtos, a cravelha escorrega uma vez, 2 semitons ou mais, sem som. Quem volta a subir chega
## ao tom sem "Parou".
func teste_escorrega_em_toques_curtos(c: Conferidor) -> void:
	for caiu in [2.0, 2.5, 3.0]:
		for jeito in [[0.8, 1.0], [1.0, 1.5], [1.0, 2.0]]:
			var a := Afinador.new()
			a.escolher_corda(2)
			var nota := 66.0
			var escorregou := false
			var parou := false
			for k in 7000:
				var t := k * 0.0116
				var soa: bool = fmod(t, jeito[0] + jeito[1]) < jeito[0]
				if a.girar == Girar.SUBIR:
					nota += 0.5 * 0.0116
				if not escorregou and nota > 67.5 and not soa:
					escorregou = true
					nota -= caiu
				a.ler(t, Notas.nota_para_hz(nota + 0.04 * sin(t * 9.0)) if soa else 0.0)
				parou = parou or a.estado == Estado.PAROU
				if escorregou and nota > 68.4:
					break
			c.certo(escorregou and not parou and nota > 68.4, "caiu %.1f, %.1f s de som: parou %s em %.2f" % [caiu, jeito[0], parou, nota])


## A La nao anda, porque a cravelha na mao e a da Re. Tocar a Re, mais embaixo, nao e escorregao: o
## "Parou" vem na hora de sempre e fica.
func teste_outra_corda_nao_e_escorregao(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var girou := 0.0
	for k in 3400:
		var t := k * 0.0116
		if a.girar == Girar.SUBIR:
			girou += 0.0116
		var nota := 65.0 if t < 16.0 else 63.4
		a.ler(t, Notas.nota_para_hz(nota + 0.03 * sin(t * 9.0)) if fmod(t, 1.8) < 0.8 else 0.0)
	c.certo(girou <= 8.1, "girou %.1f s" % girou)


## Tocou outra corda por engano e depois a certa: nao fica perguntando.
func teste_pulou_para_a_corda_certa(c: Conferidor) -> void:
	for caso in [[69.0, Estado.CERTO], [68.6, Estado.PERTO], [69.5, Estado.PERTO]]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 1.0, 64.0)
		tocar(a, t, 0.9, caso[0])
		c.igual(a.estado, caso[1], "foi para %.1f" % caso[0])


## O ouvido do jogo pode errar de oitava. Isso nunca manda apertar.
func teste_oitava_errada(c: Conferidor) -> void:
	for i in 4:
		var solta: int = Afinador.CORDAS[i].nota
		for desvio in [-0.5, 0.0, 0.5]:
			for oitava in [-12.0, 12.0]:
				for enter in [false, true]:
					var a := Afinador.new()
					a.escolher_corda(i)
					var t := tocar(a, 0.0, 1.0, solta + desvio)
					if enter:
						a._confirmada = true
					var texto := "%s %+.1f, oitava %+d, Enter %s" % [a.nome_da_corda(), desvio, oitava, enter]
					var de := a.hz
					for k in 60:
						a.ler(t, Notas.nota_para_hz(solta + desvio + oitava))
						t += 0.0116
					c.igual(a.hz, de, texto + ": sem parar o som, e erro de leitura")
					for k in 200:
						a.ler(t, Notas.nota_para_hz(solta + desvio + oitava))
						t += 0.0116
						c.certo(a.girar != Girar.SUBIR or a.hz == de, texto + ": mandou apertar")
					# E se ja comeca errado.
					t = tocar(a, t, 1.0, 0.0)
					tocar(a, t, 1.0, solta + desvio + oitava)
					c.certo(a.girar != Girar.SUBIR, texto + ", desde o comeco")


## A corda ja certa, com o arco encostando na do lado, pode ser lida uma oitava abaixo. Nem com
## Enter manda apertar: pede para beliscar.
func teste_oitava_abaixo_nao_aceita_enter(c: Conferidor) -> void:
	for i in 4:
		for leitura in [-12.8, -12.4, -12.0, -11.5, -10.0, -9.2]:
			var nota: float = Afinador.CORDAS[i].nota + leitura
			var texto := "%s lida %.1f meios-tons abaixo" % [Afinador.CORDAS[i].nome, -leitura]
			for antes in ["nada", "Enter mais perto", "a vizinha"]:
				var a := Afinador.new()
				a.escolher_corda(i)
				var t := 0.0
				if antes == "Enter mais perto":
					t = tocar(a, t, 1.0, Afinador.CORDAS[i].nota - 8.5)
					a.confirmar()
				t = tocar(a, t, 1.0, nota)
				if antes == "a vizinha":
					t = tocar(a, t, 1.0, Afinador.CORDAS[Afinador.CORDAS[i].vizinha].nota)
				for vez in 5:
					a.confirmar()
					for k in 86:
						a.ler(t, Notas.nota_para_hz(nota + 0.15 * sin(t * 30.0)))
						t += 0.0116
						c.certo(a.girar != Girar.SUBIR or k < 43, "%s, antes %s: mandou apertar" % [texto, antes])
				c.igual([a.estado, a.girar, a.soando], [Estado.MUITO_GRAVE, Girar.NADA, true], texto + ", antes " + antes)


## Toques sem silencio de verdade no meio: a corda perde queda_db por segundo, e cala so por calado.
static func por_cima(a: Afinador, t: float, vezes: int, cada: float, queda_db: float, calado: float, nota: float) -> float:
	var passo := 512.0 / 44100.0
	for vez in vezes:
		for i in roundi(cada / passo):
			t += passo
			var soa := i * passo < cada - calado
			a.ler(t, Notas.nota_para_hz(nota) if soa and i > 1 else 0.0, false, -20.0 + queda_db * i * passo if soa else -70.0)
	return t


## Belisca a corda: soa, e silencio. Devolve o tempo em que parou.
static func beliscar(a: Afinador, de: float, nota: float) -> float:
	return tocar(a, tocar(a, de, 1.2, nota), 0.8, 0.0)


## Escolhe a corda e vai ate o passo SUBA, com o som em nota. Devolve [afinador, tempo].
static func ate_subir(corda: int, nota: float) -> Array:
	var a := Afinador.new()
	a.escolher_corda(corda)
	var t := 0.0
	for vez in 3:
		t = beliscar(a, t, nota)
	for vez in 2:
		a.confirmar()
		t = tocar(a, t, 0.9, 0.0)
	return [a, t]


## Perto de uma oitava abaixo: 3 beliscadas levam a pergunta do dedo. So as respostas da pessoa levam
## ao passo que manda girar, e ele nao chega sozinho.
func teste_corda_quase_solta(c: Conferidor) -> void:
	for i in 4:
		var solta: int = Afinador.CORDAS[i].nota
		for falta in [-12.8, -11.0, -9.2]:
			var a := Afinador.new()
			a.escolher_corda(i)
			var t := 0.0
			var passos := []
			for vez in 6:
				t = beliscar(a, t, solta + falta)
				a.confirmar() if vez < 2 else null
				passos.append(a.estado)
			c.igual(passos, [Estado.MUITO_GRAVE, Estado.MUITO_GRAVE, Estado.SINTA, Estado.SINTA, Estado.SINTA, Estado.SINTA], "%s a %.1f" % [a.nome_da_corda(), falta])
			for passo in [Estado.PEGUE, Estado.SUBA]:
				c.certo(a.girar == Girar.NADA and not a.confirmada(), "%s a %.1f: ainda nao manda girar" % [a.nome_da_corda(), falta])
				a.confirmar()
				t = beliscar(a, t, solta + falta)
				c.igual(a.estado, passo, "respondeu")
			c.igual(a.girar, Girar.SUBIR, "%s a %.1f: agora manda" % [a.nome_da_corda(), falta])


## Quem belisca de novo com a corda ainda soando: o dedo cala ela por 0,08 s, e ela volta mais forte. O
## arco que troca de lado volta com a mesma forca, e nao conta. Um toque so tambem nao.
func teste_beliscar_por_cima_da_corda_soando(c: Conferidor) -> void:
	for caso in [["a cada 0,7 s", 0.7, -24.0, 0.08, Estado.SINTA], ["a cada 1 s", 1.0, -15.0, 0.08, Estado.SINTA], ["a cada 2 s", 2.0, -15.0, 0.08, Estado.SINTA],
			["dedo que cala 0,25 s", 1.0, 0.0, 0.25, Estado.SINTA], ["arcadas de 1 s", 1.0, 0.0, 0.08, Estado.MUITO_GRAVE], ["arco com forca que passeia", 1.0, -4.0, 0.08, Estado.MUITO_GRAVE]]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := por_cima(a, 0.0, 2, caso[1], caso[2], caso[3], 57.5)
		c.igual(a.estado, Estado.MUITO_GRAVE, "%s: duas ainda nao bastam" % caso[0])
		por_cima(a, t, 2, caso[1], caso[2], caso[3], 57.5)
		c.igual(a.estado, caso[4], caso[0])
	var so_uma := Afinador.new()
	so_uma.escolher_corda(2)
	por_cima(so_uma, 0.0, 1, 8.0, -6.0, 0.08, 57.5)
	c.igual(so_uma.estado, Estado.MUITO_GRAVE, "uma beliscada comprida e uma so")


## A corda mole sobe. Cada 10 cents recomecam o tempo, e ao sair da faixa vem o tiquinho.
func teste_corda_quase_solta_que_sobe(c: Conferidor) -> void:
	for i in 4:
		var nota: float = Afinador.CORDAS[i].nota - 12.0
		var feito := ate_subir(i, nota)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		c.igual([a.estado, roundf(a.primeira_parada_hz())], [Estado.SUBA, [0.0, 175.0, 262.0, 392.0][i]], "a primeira parada")
		while nota < Afinador.CORDAS[i].nota - 9.0:
			nota += 0.2
			t = beliscar(a, t, nota)
			if nota < Afinador.CORDAS[i].nota - 9.1:
				c.igual([a.estado, a.girar], [Estado.SUBA, Girar.SUBIR], "%s subindo, a %.1f" % [a.nome_da_corda(), nota - Afinador.CORDAS[i].nota])
		tocar(a, t, 1.2, nota + 0.3)
		c.igual([a.estado, a.girar], [Estado.TIQUINHO, Girar.SUBIR], "passou da primeira parada")


## O numero fica aceso 3 s entre uma beliscada e outra, e o passo continua na tela.
func teste_o_numero_da_corda_quase_solta(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := 0.0
	for vez in 3:
		t = beliscar(a, t, 57.5)
	c.certo(a.numero_aceso() and not a.soando, "entre uma beliscada e outra")
	tocar(a, t, 3.0, 0.0)
	c.igual([a.estado, a.numero_aceso()], [Estado.SINTA, false], "3 s: apaga")


## Manda subir por um tempo, com ou sem som. Se o numero nao sobe, para, e so o teste da cravelha segue.
## Sem o numero andar, o teste tambem acaba, e para de vez: nem Enter, nem outra corda, nem o balanco do som
## trazem o convite de volta. O numero subir, traz.
func teste_o_convite_para_subir_acaba(c: Conferidor) -> void:
	for com_som in [true, false]:
		var nota := 57.5
		var feito := ate_subir(2, nota)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		for vez in [[Estado.SUBA, Margens.AFINADOR_SUBA_S - 0.9, Estado.NAO_SUBIU], [Estado.TESTE_DA_CRAVELHA, Margens.AFINADOR_TESTE_S - 0.6, Estado.PARE_AQUI]]:
			var mandou_por := 0.0
			while a.estado == vez[0] and mandou_por < 20.0:
				mandou_por += 0.0116
				t = tocar(a, t, 0.0116, nota + 0.03 * sin(t * 9.0) if com_som and fmod(mandou_por, 2.0) > 0.8 else 0.0)
			c.igual([a.estado, a.girar], [vez[2], Girar.NADA], "com som %s: parou" % com_som)
			c.perto(mandou_por, vez[1], 0.4, "com som %s: por quanto tempo mandou" % com_som)
			if vez[2] == Estado.NAO_SUBIU:
				a.confirmar()
				t = tocar(a, t, 0.9, 0.0)
				c.igual([a.estado, a.girar], [Estado.TESTE_DA_CRAVELHA, Girar.DESCER], "testa a cravelha")
		for som in [nota, nota + 0.03, 62.0, nota, nota, nota, nota + 0.6, nota, nota - 0.1, nota, nota]:
			t = beliscar(a, t, som)
			a.confirmar()
			c.igual(a.girar, Girar.NADA, "%.2f: nao convida" % som)
		a.escolher_corda(1)
		a.escolher_corda(2)
		t = beliscar(a, t, nota)
		c.igual(a.estado, Estado.PARE_AQUI, "escolher outra corda nao zera")
		t = beliscar(a, t, nota + 0.5)
		c.igual(a.estado, Estado.PARE_AQUI, "uma beliscada so ainda nao prova")
		t = beliscar(a, t, nota + 0.5)
		c.igual(a.estado, Estado.SINTA, "subiu 50 cents: era a certa")


## Escolhe a corda e vai ate o teste da cravelha, com o numero aceso ou apagado. Devolve [afinador, tempo].
static func ate_o_teste(corda: int, nota: float, aceso := true) -> Array:
	var feito := ate_subir(corda, nota)
	var a: Afinador = feito[0]
	var t: float = feito[1]
	while a.estado == Estado.SUBA:
		t = tocar(a, t, 0.1, 0.0)
	t = beliscar(a, t, nota) if aceso else tocar(a, t, 3.0, 0.0)
	a.confirmar()
	return [a, tocar(a, t, 0.4, 0.0)]


## Duas beliscadas seguidas a 40 cents da partida, do mesmo lado, provam a cravelha na hora. So entao a tela
## manda subir. Sem o numero aceso, a partida e a primeira do teste.
func teste_a_cravelha_que_anda_e_a_certa(c: Conferidor) -> void:
	var gasta := Margens.AFINADOR_TESTE_CENTS / 100.0
	for corda in 4:
		for lado in [-1.0, 1.0]:
			for aceso in [true, false]:
				var nota: float = Afinador.CORDAS[corda].nota - 11.0
				var texto := "%s, para o lado %d, aceso %s" % [Afinador.CORDAS[corda].nome, lado, aceso]
				var feito := ate_o_teste(corda, nota, aceso)
				var a: Afinador = feito[0]
				var t: float = feito[1]
				c.igual([a.estado, a.girar], [Estado.TESTE_DA_CRAVELHA, Girar.DESCER], texto)
				c.perto(a.baixe_ate_hz(), Notas.nota_para_hz(nota - gasta), 0.2, texto + ": baixe ate")
				if not aceso:
					t = beliscar(a, t, nota)
				for som in [nota + lado * (gasta + 0.03), nota + lado * (gasta - 0.05), nota + lado * (gasta + 0.03)]:
					t = beliscar(a, t, som)
					c.igual(a.estado, Estado.TESTE_DA_CRAVELHA, texto + ": ainda nao provou")
				t = tocar(a, t, 0.8, nota + lado * (gasta + 0.08))
				c.igual([a.estado, a.girar], [Estado.CRAVELHA_CERTA, Girar.SUBIR], texto + ": provou")


## O som de outra corda nao prova e nao para o tempo. A tela fica, mesmo com o som fora da faixa.
func teste_outra_corda_nao_prova_a_cravelha(c: Conferidor) -> void:
	var nota := 57.5
	var feito := ate_o_teste(2, nota)
	var a: Afinador = feito[0]
	var t: float = feito[1]
	var mandou_por := 0.4
	for som in [62.0, 55.0, 69.0, 59.2]:
		t = beliscar(a, t, som)
		mandou_por += 2.0
		c.igual([a.estado, a.girar], [Estado.TESTE_DA_CRAVELHA, Girar.DESCER], "%.1f: a tela fica" % som)
	for k in 100:
		a.ler(t, 0.0, true)
		t += 0.0116
	c.igual([a.estado, a.girar], [Estado.DUAS, Girar.NADA], "duas cordas: aviso por cima")
	while a.estado != Estado.PARE_AQUI and mandou_por < 20.0:
		mandou_por += 0.0116
		t = tocar(a, t, 0.0116, 0.0)
	c.perto(mandou_por, Margens.AFINADOR_TESTE_S, 0.6, "so as duas cordas param o tempo")


## A corda desce pelo teste ate abaixo da faixa e ate o tom solto de outra, e continua sendo ela.
func teste_a_certa_sobe_de_onde_o_teste_deixou(c: Conferidor) -> void:
	for corda in 4:
		var nota: float = Afinador.CORDAS[corda].nota - 12.7
		var feito := ate_o_teste(corda, nota)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		for vez in 2:
			nota -= 0.7
			t = beliscar(a, t, nota)
		while nota < Afinador.CORDAS[corda].nota - 9.3:
			c.igual([a.estado, a.girar], [Estado.CRAVELHA_CERTA, Girar.SUBIR], "%s a %.1f" % [a.nome_da_corda(), nota - Afinador.CORDAS[corda].nota])
			nota += 0.25
			t = beliscar(a, t, nota)
		tocar(a, t, 1.2, nota + 0.6)
		c.igual([a.estado, a.girar], [Estado.TIQUINHO, Girar.SUBIR], "passou da primeira parada: ordem normal")


## Provada a cravelha, o tempo sem subir e contado do mesmo jeito. Quem nao subiu para de vez, e quem subiu
## 40 cents pode testar de novo. Trocar de corda no meio gasta o teste.
func teste_a_certa_que_nao_sobe(c: Conferidor) -> void:
	for caso in [[0.0, Estado.PARE_AQUI], [0.3, Estado.PARE_AQUI], [0.6, Estado.NAO_SUBIU]]:
		var feito := ate_o_teste(2, 57.5)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		for vez in 2:
			t = beliscar(a, t, 57.0)
		for vez in 3:
			t = beliscar(a, t, 57.0 + caso[0] * minf(1.0, (vez + 1) / 2.0))
		c.igual(a.estado, Estado.CRAVELHA_CERTA, "subindo %.1f" % caso[0])
		var ha := 0.0
		while a.estado == Estado.CRAVELHA_CERTA and ha < 20.0:
			ha += 0.0116
			t = tocar(a, t, 0.0116, 0.0)
		c.igual(a.estado, caso[1], "subiu %.1f" % caso[0])
		c.certo(ha < Margens.AFINADOR_CERTA_S, "o tempo acaba")
		if caso[1] == Estado.NAO_SUBIU:
			t = beliscar(a, t, 57.6)
			a.confirmar()
			t = tocar(a, t, 0.4, 0.0)
			c.igual(a.estado, Estado.TESTE_DA_CRAVELHA, "testa de novo")
			a.escolher_corda(1)
			a.escolher_corda(2)
			beliscar(a, t, 57.6)
			c.igual(a.estado, Estado.PARE_AQUI, "foi a outra corda no meio do teste")


## Ir a outra corda ou responder tudo de novo nao da mais tempo a quem gira a cravelha errada.
func teste_o_tempo_de_subir_soma(c: Conferidor) -> void:
	for jeito in ["toca a do lado", "escolhe outra e volta", "duas cordas"]:
		var nota := 57.5
		var feito := ate_subir(2, nota)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		var mandou_por := 0.0
		for vez in 14:
			for k in 172:
				mandou_por += 0.0116 if a.girar == Girar.SUBIR else 0.0
				t = tocar(a, t, 0.0116, 0.0)
			if jeito == "escolhe outra e volta":
				a.escolher_corda(1)
				a.escolher_corda(2)
			elif jeito == "duas cordas":
				for k in 100:
					a.ler(t, 0.0, true)
					t += 0.0116
				c.igual(a.girar, Girar.NADA, "duas cordas: nao gire")
			else:
				t = beliscar(a, t, 62.0)
			for k in 3:
				t = beliscar(a, t, nota)
			for k in 3:
				a.confirmar()
				t = tocar(a, t, 0.4, 0.0)
		c.certo(a.estado in [Estado.PARE_AQUI, Estado.NAO_SUBIU] and a.girar == Girar.NADA, "%s: parou em %d" % [jeito, a.estado])
		c.certo(mandou_por < Margens.AFINADOR_SUBA_S + 1.0, "%s: mandou girar por %.1f s" % [jeito, mandou_por])


## Quem sobe 40 cents e para nao gastou o teste: depois dele, o que subiu abre outro.
func teste_a_tentativa_que_subiu_nao_conta(c: Conferidor) -> void:
	var nota := 57.0
	var feito := ate_subir(2, nota)
	var a: Afinador = feito[0]
	var t: float = feito[1]
	for vez in 4:
		for vez_2 in 3:
			nota += 0.3
			t = beliscar(a, t, nota)
		while a.estado != Estado.NAO_SUBIU and t < 500.0:
			t = tocar(a, t, 0.1, 0.0)
		c.igual(a.estado, Estado.NAO_SUBIU, "parou de girar, vez %d" % vez)
		t = beliscar(a, t, nota)
		a.confirmar()
		for vez_2 in 2:
			t = beliscar(a, t, nota - 0.45)
		nota -= 0.45
		c.igual(a.estado, Estado.CRAVELHA_CERTA, "testou e e ela")


## Corda firme lida uma oitava abaixo: o som certo dela leva a ordem normal, e o caminho recomeca.
func teste_corda_firme_lida_uma_oitava_abaixo(c: Conferidor) -> void:
	for passo in 3:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := 0.0
		for vez in 3:
			t = beliscar(a, t, 57.0)
		for vez in passo:
			a.confirmar()
			t = tocar(a, t, 0.9, 0.0)
		t = tocar(a, t, 2.0, 69.0)
		c.igual([a.estado, a.girar], [Estado.CERTO, Girar.NADA], "a corda esta certa")
		t = beliscar(a, tocar(a, t, 1.0, 0.0), 57.0)
		c.igual([a.estado, a.girar], [Estado.MUITO_GRAVE, Girar.NADA], "recomeca")


## Quem gira devagar a corda certa nao e mandado parar por uma beliscada mal lida.
func teste_corda_quase_solta_com_beliscada_mal_lida(c: Conferidor) -> void:
	for erro in [0.8, -0.8]:
		var nota: float = Afinador.CORDAS[2].nota - 12.0
		var feito := ate_subir(2, nota)
		var a: Afinador = feito[0]
		var t: float = feito[1]
		for vez in 12:
			nota += 0.12
			t = beliscar(a, t, nota + (erro if vez % 4 == 1 else 0.0))
			c.igual(a.estado, Estado.SUBA, "erro de %+.1f, beliscada %d" % [erro, vez])


## A corda da cravelha errada ja comeca um pouco acima do tom dela: a conferencia vem igual.
func teste_confere_mesmo_comecando_acima_da_de_baixo(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, tocar(a, 0.0, 1.0, 62.9), 5.0, 63.07)
	c.igual(a.estado, Estado.PARECE_VIZINHA, "na beirada, ainda pergunta")
	a.confirmar()
	var nota := 63.07
	while a.estado != Estado.TOQUE_VIZINHA and nota < 66.0:
		nota += 0.005
		t = tocar(a, t, 0.0116, nota)
	c.certo(nota < 63.8, "pediu a Re em %.2f" % nota)


## Uma corda grave que nao e a do lado: pergunta, prova, e confere uma vez com cada uma que passar.
func teste_corda_grave_que_nao_e_a_do_lado(c: Conferidor) -> void:
	for caso in [[2, 55.0, ["Sol"]], [3, 62.0, ["Ré"]], [3, 55.0, ["Sol", "Ré"]]]:
		var a := Afinador.new()
		a.escolher_corda(caso[0])
		var nota: float = caso[1]
		var t := tocar(a, 0.0, 5.0, nota)
		c.igual([a.estado, a.nome_da_de_baixo()], [Estado.PARECE_VIZINHA, caso[2][0]], "%s" % [caso])
		t = tocar(a, t, 1.0, 0.0)
		c.igual([a.estado, a.nome_da_de_baixo()], [Estado.PARECE_ESPERA, caso[2][0]], "sem som, a pergunta fica")
		t = tocar(a, t, 1.0, nota)
		a.confirmar()
		var conferiu := []
		while a.estado != Estado.MUITO_GRAVE and nota < 76.0:
			nota += 0.005
			t = tocar(a, t, 0.0116, nota)
			if a.estado == Estado.TOQUE_VIZINHA:
				conferiu.append(a.nome_da_de_baixo())
				for vez in 2:
					t = uma_beliscada(a, t, Afinador.CORDAS[a.de_baixo].nota)
				c.igual([a.estado, a.nome_da_de_baixo()], [Estado.VIZINHA_OK, conferiu[-1]], "respondeu")
				t = tocar(a, tocar(a, t, 1.0, 0.0), 1.0, nota)
		c.igual(conferiu, caso[2], "%s: conferiu" % [caso])
		c.perto(nota, Afinador.CORDAS[caso[0]].nota - 12.98, 0.15, "%s: na faixa, nunca segue mandando apertar" % [caso])
		c.igual([a.estado, a.girar, a.confirmada()], [Estado.MUITO_GRAVE, Girar.NADA, false], "%s" % [caso])


## O som de uma corda parada balanca. Sem andar para o lado mandado, a corda que gira e outra.
func teste_parou_com_o_som_balancando(c: Conferidor) -> void:
	for balanca in [0.05, 0.1, 0.25]:
		for depressa in [0.3, 1.3, 5.5]:
			for nota in [66.0, 68.4, 69.6, 72.0]:
				var ja_andou: bool = depressa == 1.3
				var texto := "%.1f, balanca %.0f cents, %.1f vezes por s, ja andou %s" % [nota, balanca * 100.0, depressa, ja_andou]
				var a := Afinador.new()
				a.escolher_corda(2)
				a._confirmada = true
				a._ja_andou = ja_andou
				var parou_em := -1.0
				for k in 1035:
					var t := k * 0.0116
					a.ler(t, Notas.nota_para_hz(nota + balanca / 2.0 * sin(t * TAU * depressa)))
					if a.estado == Estado.PAROU and parou_em < 0.0:
						parou_em = t
				var espera := 6.0 if ja_andou or absf(nota - 69.0) <= 1.0 else 4.0
				c.certo(parou_em > espera - 0.5 and parou_em < espera + 1.5, "%s: avisou em %.1f s" % [texto, parou_em])
				# Girando a certa, com o mesmo balanco.
				var lado := signf(69.0 - nota)
				var b := Afinador.new()
				b.escolher_corda(2)
				b._confirmada = true
				var anda: float = nota - lado * 1.0
				for k in 1035:
					var t := k * 0.0116
					b.ler(t, Notas.nota_para_hz(anda + lado * 0.1 * t + balanca / 2.0 * sin(t * TAU * depressa)))
					c.certo(b.estado != Estado.PAROU, "%s: girando 10 cents por s, disse Parou em %.1f s" % [texto, t])


## Longe do tom, a corda que ainda nao andou tem 4 s. Andou 40 cents, tem 6. Salto para outro som
## volta aos 4, e a conferencia com a de baixo nao.
func teste_parou_mais_cedo_sem_prova(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 4.0, 65.0)
	c.igual(a.estado, Estado.LONGE, "ainda nao")
	t = tocar(a, t, 1.0, 65.0)
	c.igual(a.estado, Estado.PAROU, "4 s sem andar")
	for k in 60:
		t = tocar(a, t, 0.0116, 65.0 + k * 0.01)
	t = tocar(a, t, 5.0, 65.6)
	c.igual(a.estado, Estado.LONGE, "andou 60 cents: tem 6 s")
	t = tocar(a, t, 2.5, 65.6)
	c.igual(a.estado, Estado.PAROU, "e depois avisa")
	t = tocar(a, t, 4.0, 68.0 - 0.1)
	c.igual(a.estado, Estado.LONGE, "outro som")
	t = tocar(a, t, 2.5, 68.0 - 0.1)
	c.igual(a.estado, Estado.PAROU, "outro som: 4 s de novo")
	# Pulinho sem girar nao prova nada.
	var b := Afinador.new()
	b.escolher_corda(2)
	t = tocar(b, 0.0, 2.0, 65.0)
	t = tocar(b, t, 1.0, 66.2)
	c.certo(not b._ja_andou, "pulou 120 cents: nao e a corda andando")


## Na beira de duas regras a tela troca de aviso toda hora. Mesmo assim o "Parou" chega, e o
## silencio entre as arcadas nao conta nem zera.
func teste_parou_na_beira_de_duas_regras(c: Conferidor) -> void:
	for caso in [[67.94, 0.12, Estado.OUTRA, 1], [66.0, 0.0, Estado.DUAS, 2], [66.0, 0.0, Estado.SILENCIO, 2]]:
		var a := Afinador.new()
		a.escolher_corda(caso[3])
		var mandou_s := 0.0
		var viu := {}
		var parou_com := -1.0
		for k in 5000:
			var t := k * 0.0116
			var troca := fmod(t, 2.5) > 1.7
			var hz := Notas.nota_para_hz(caso[0] + caso[1] * sin(t * TAU * 0.4))
			a.ler(t, 0.0 if troca and caso[2] == Estado.SILENCIO else hz, troca and caso[2] == Estado.DUAS)
			viu[a.estado] = true
			if a.estado == Estado.LONGE:
				mandou_s += 0.0116
			if a.estado == Estado.PAROU:
				parou_com = mandou_s
				break
		var texto: String = "na beira com " + Estado.keys()[caso[2]]
		c.certo(caso[2] in viu, texto + ": o teste precisa da troca")
		c.certo(parou_com > 3.5 and parou_com < 6.0, "%s: Parou depois de mandar girar por %.1f s" % [texto, parou_com])


## A cravelha escorrega, e a pessoa volta a apertar: esta andando.
func teste_cravelha_que_escorrega(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 1.0, 66.0)
	for k in 260:
		t = tocar(a, t, 0.0116, 66.0 + k * 0.0077)
	t = tocar(a, t, 1.0, 65.0)
	for k in 300:
		t = tocar(a, t, 0.0116, 65.0 + k * 0.0077)
		c.certo(a.estado != Estado.PAROU or k < 90, "voltou a subir, em %.1f" % (65.0 + k * 0.0077))


func teste_parou_de_mudar(c: Conferidor) -> void:
	for nota in [66.0, 68.5]:
		var a := Afinador.new()
		a.escolher_corda(2)
		a._confirmada = true
		a._ja_andou = true
		var t := tocar(a, 0.0, 5.5, nota)
		c.igual(a.girar, Girar.SUBIR, "ainda manda girar")
		t = tocar(a, t, 1.5, nota)
		c.igual([a.estado, a.girar], [Estado.PAROU, Girar.NADA], "o numero nao mudou em 6 s")
		t = tocar(a, t, 1.8, nota + 0.2)
		c.igual(a.girar, Girar.SUBIR, "mudou: volta a mandar girar")
		for k in 12:
			t = tocar(a, t, 1.0, nota + 0.2 + k * 0.02)
			c.igual(a.girar, Girar.SUBIR, "girando devagar nao e parado")


## Quem gira tocando ve o aviso o tempo todo, sem voltar para "Toque".
func teste_girando_a_cravelha_tocando(c: Conferidor) -> void:
	for por_segundo in [0.3, 1.0, 2.0, 4.0]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 1.0, 65.0)
		var nota := 65.0
		while nota < 68.8:
			nota += por_segundo * 0.0116
			t = tocar(a, t, 0.0116, nota)
			c.certo(a.estado in [Estado.LONGE, Estado.PERTO], "%.1f meios-tons por s: %s em %.1f" % [por_segundo, Estado.keys()[a.estado], nota])
			c.certo(absf(a.hz - Notas.nota_para_hz(nota)) < 10.0 + 8.0 * por_segundo, "o numero acompanha")


## Aberto para voltar: "Afinada" fica no silencio, tambem com uma beliscada curta, que nao ganha o visto.
## Esbarrar em outra corda nao tira. A La errada, ou outra corda escolhida, tira.
func teste_a_certa_fica_no_silencio(c: Conferidor) -> void:
	for caso in [["arco", 2.0, 0.0, 0.0, Estado.CERTO], ["beliscada", 0.35, 0.0, 0.0, Estado.CERTO], ["esbarrou na Ré", 2.0, 62.0, 0.8, Estado.CERTO], ["um pouco fora", 0.35, 69.08, 0.8, Estado.CERTO],
			["a Lá errada", 2.0, 68.6, 0.8, Estado.SILENCIO], ["a Lá errada, curta", 2.0, 68.6, 0.35, Estado.SILENCIO], ["longe", 2.0, 66.0, 1.0, Estado.SILENCIO]]:
		var a := Afinador.new()
		a.segura_a_certa = true
		a.escolher_corda(2)
		var t := tocar(a, tocar(a, 0.0, caso[1], 69.0), 30.0, 0.0)
		c.igual([a.estado, a.numero_aceso(), a.prontas[2]], [Estado.CERTO, true, caso[1] >= 1.0], "%s: 30 s calada" % caso[0])
		if caso[2] > 0.0:
			t = tocar(a, t, caso[3], caso[2])
			c.certo(a.estado != Estado.CERTO or caso[4] == Estado.CERTO, "%s: soando" % caso[0])
			t = tocar(a, t, 5.0, 0.0)
		c.igual(a.estado, caso[4], "%s: no fim" % caso[0])
		c.certo(a.estado != Estado.CERTO or absf(a.cents) < 10.0, "%s: o numero e o da La" % caso[0])
		a.escolher_corda(1)
		tocar(a, t, 2.0, 0.0)
		c.igual(a.estado, Estado.SILENCIO, "outra corda")
	var do_menu := Afinador.new()
	do_menu.escolher_corda(2)
	tocar(do_menu, tocar(do_menu, 0.0, 2.0, 69.0), 1.0, 0.0)
	c.igual(do_menu.estado, Estado.SILENCIO, "aberto pelo menu, nada muda")


func teste_as_quatro_prontas(c: Conferidor) -> void:
	var a := Afinador.new()
	var t := 0.0
	for i in [2, 0, 3, 1]:
		a.escolher_corda(i)
		c.certo(a.estado != Estado.TUDO, "antes da ultima")
		t = tocar(a, t, 2.0, Afinador.CORDAS[i].nota + 0.02)
		t = tocar(a, t, 0.7, 0.0)
	c.igual(a.estado, Estado.TUDO, "a ultima ganhou o visto, e fica depois do som")
	t = tocar(a, t, 1.0, 61.0)
	c.igual(a.girar, Girar.SUBIR, "se a corda sai do lugar, diz")
	t = tocar(a, t, 1.0, 62.0)
	c.igual(a.estado, Estado.TUDO, "e volta quando acerta")
	a.escolher_corda(0)
	c.igual(a.estado, Estado.SILENCIO, "conferir outra")
	a.recomecar()
	c.igual([a.corda, a.hz], [-1, 0.0], "ao recomecar")


func teste_nao_treme_na_beirada(c: Conferidor) -> void:
	var a := Afinador.new()
	var trocas := 0
	a.escolher_corda(0)
	var antes := Estado.SILENCIO
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 5
	for i in 60:
		a.ler(i * 0.0116, Notas.nota_para_hz(55.0 + (Margens.AFINADO_CENTS + acaso.randf_range(-3.0, 2.0)) / 100.0))
		if a.estado != antes:
			trocas += 1
			antes = a.estado
	c.certo(trocas <= 2, "a situacao trocou %d vezes" % trocas)


## O som das cordas soltas a cada distancia, de 7 meios-tons abaixo a 7 acima.
func teste_duas_cordas_no_som(c: Conferidor) -> void:
	for par in [[55, 62], [62, 69], [69, 76]]:
		for desvio in [0.0, -2.0]:
			for vizinha in [0.0, 0.5, 1.0]:
				var a := Afinador.new()
				a.escolher_corda([55, 62, 69].find(par[0]))
				var v := Violino.new(44100.0, 1.4, 3)
				v.nota(0.1, 1.3, Notas.nota_para_hz(par[0] + desvio), {"forca": 0.15})
				if vizinha > 0.0:
					v.nota(0.1, 1.3, Notas.nota_para_hz(par[1]), {"forca": 0.15 * vizinha})
				v.chiado(0.001)
				var girou := _ouvir(a, v, Trocas.new())
				var texto := "%s %+.0f com a do lado a %.1f" % [a.nome_da_corda(), desvio, vizinha]
				c.igual(a.estado == Estado.DUAS, vizinha > 0.0, texto + ": " + Estado.keys()[a.estado])
				if vizinha > 0.0:
					c.certo(not girou, texto + ": mandou girar")


## Do som ate a resposta, passando pelo reconhecimento.
func _pelo_som(c: Conferidor, chiado: float, musica: float) -> void:
	var pior := 0.0
	for i in 4:
		for desvio in [-300.0, -50.0, -20.0, -10.0, 0.0, 10.0, 20.0, 50.0]:
			var a := Afinador.new()
			a.escolher_corda(i)
			var v := Violino.new(44100.0, 1.0, i + 1)
			v.nota(0.1, 0.9, Notas.nota_para_hz(a.CORDAS[i].nota + desvio / 100.0))
			v.chiado(chiado)
			if musica > 0.0:
				v.musica(musica)
			var r := Reconhecedor.new(44100.0, true)
			var k := 0
			while k < v.som.size():
				r.ouvir(v.som.slice(k, k + 512))
				k += 512
				a.ler(r.tempo, r.hz if r.nota >= 0 else 0.0, r.duas)
			var texto := "%s a %+d cents" % [a.nome_da_corda(), desvio]
			c.perto(a.cents, desvio, 3.0, texto)
			pior = maxf(pior, absf(a.cents - desvio))
			c.igual(a.mandou, Girar.NADA if desvio == 0.0 else (Girar.SUBIR if desvio < 0.0 else Girar.DESCER), texto)
	c.anotar("maior erro: %.1f cents" % pior)


func teste_som_limpo(c: Conferidor) -> void:
	_pelo_som(c, 0.001, 0.0)


func teste_som_com_chiado(c: Conferidor) -> void:
	_pelo_som(c, 0.01, 0.0)


func teste_som_com_musica_baixa(c: Conferidor) -> void:
	_pelo_som(c, 0.001, 0.15)


## Quantas vezes a tela muda, no pior segundo: o aviso ou o lado de girar.
class Trocas:
	var quando: Array[float] = []
	var _antes := 0

	func olhar(tempo: float, a: Afinador) -> void:
		var visto: int = a.estado * 10 + a.mandou
		if visto != _antes:
			quando.append(tempo)
			_antes = visto

	func no_pior_segundo() -> int:
		var pior := 0
		for t in quando:
			pior = maxi(pior, quando.filter(func(q): return q >= t and q < t + 1.0).size())
		return pior


## Cada som troca de um jeito: em volta da margem, com outra nota no meio e com falhas.
func teste_muda_no_maximo_tres_vezes_por_segundo(c: Conferidor) -> void:
	var sons := {
		"balanca na margem": func(t): return 55.0 + (8.0 + 20.0 * sin(t * TAU * 1.1)) / 100.0,
		"balanca depressa": func(t): return 55.0 + 0.25 * sin(t * TAU * 1.7),
		"outra nota no meio": func(t): return 54.7 if fmod(t, 0.7) < 0.45 else 36.0,
		"some e volta": func(t): return 54.7 if fmod(t, 1.3) < 0.5 else 0.0,
	}
	for som in sons:
		var a := Afinador.new()
		a.escolher_corda(0)
		var trocas := Trocas.new()
		for i in 900:
			var nota: float = sons[som].call(i * 0.0116)
			a.ler(i * 0.0116, Notas.nota_para_hz(nota) if nota > 0.0 else 0.0)
			trocas.olhar(i * 0.0116, a)
		c.certo(trocas.no_pior_segundo() <= 3, "%s: mudou %d vezes em 1 s" % [som, trocas.no_pior_segundo()])
		c.certo(trocas.quando.size() > 0, som + ": o teste precisa de mudancas")


func teste_musica_alta_nao_faz_piscar(c: Conferidor) -> void:
	for forca in [0.35, 0.5, 0.7]:
		for corda in 4:
			var a := Afinador.new()
			a.escolher_corda(corda)
			var v := Violino.new(44100.0, 5.0, corda + 1)
			v.nota(0.1, 4.8, a.hz_certo())
			v.musica(forca)
			var trocas := Trocas.new()
			_ouvir(a, v, trocas)
			var texto := "%s, musica a %.1f" % [Afinador.CORDAS[corda].nome, forca]
			c.certo(trocas.no_pior_segundo() <= 3, "%s: mudou %d vezes em 1 s" % [texto, trocas.no_pior_segundo()])
			if forca <= 0.35:
				c.certo(a.prontas[corda], texto + ": a corda certa devia passar")


## A voz tem altura, mas passeia. Uma corda fica parada.
func teste_fala_nao_e_corda(c: Conferidor) -> void:
	for corda in 2:
		var a := Afinador.new()
		a.escolher_corda(corda)
		var indicou := 0
		for i in 1000:
			var t := i * 0.0116
			var fala := 3.0 * sin(t * 5.0) + 1.5 * sin(t * 12.7)
			a.ler(t, Notas.nota_para_hz(Afinador.CORDAS[corda].nota + fala) if fmod(t, 0.9) < 0.7 else 0.0)
			if a.girar != Girar.NADA or a.estado == Estado.CERTO:
				indicou += 1
		c.certo(indicou < 50, "%s: a fala contou como corda por %.1f s" % [Afinador.CORDAS[corda].nome, indicou * 0.0116])


## Devolve se em algum momento mandou girar.
func _ouvir(a: Afinador, v: Violino, trocas: Trocas) -> bool:
	var r := Reconhecedor.new(v.taxa, true)
	var girou := false
	var k := 0
	while k < v.som.size():
		r.ouvir(v.som.slice(k, k + 512))
		k += 512
		a.ler(r.tempo, r.hz if r.nota >= 0 else 0.0, r.duas)
		trocas.olhar(r.tempo, a)
		girou = girou or a.girar != Girar.NADA
	return girou
