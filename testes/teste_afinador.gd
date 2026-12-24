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
				tocar(a, 0.0, 0.8, nota)
				var longe := absf(nota - solta)
				var de_outra := [55, 62, 69, 76].any(func(n): return n != solta and absf(n - nota) <= 1.0)
				var espera := Estado.LONGE
				if de_outra:
					espera = Estado.OUTRA
				elif longe >= 6.0:
					espera = Estado.CONFIRMA
				elif longe == 0.0:
					espera = Estado.CERTO
				elif longe <= 1.0:
					espera = Estado.PERTO
				var texto := "%s, som a %+.1f meios-tons" % [a.nome_da_corda(), nota - solta]
				c.igual(Estado.keys()[a.estado], Estado.keys()[espera], texto)
				var girar := Girar.NADA
				if espera in [Estado.PERTO, Estado.LONGE]:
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
		var t := tocar(a, 0.0, 1.0, 65.0)
		if enter:
			a.confirmar()
		for i in 60:
			a.ler(t + i * 0.0116, Notas.nota_para_hz(65.0), true)
		c.igual([a.estado, a.girar, a.soando], [Estado.DUAS, Girar.NADA, false], "Enter %s" % enter)


## A pergunta "E a La?" sai quando ele toca a vizinha: o numero pula.
func teste_a_vizinha_confirma_a_corda(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 1.0, 65.0)
	c.igual([a.estado, a.girar, a.confirmada()], [Estado.LONGE, Girar.SUBIR, false], "La em 350: aumente, com a pergunta")
	t = tocar(a, t, 0.5, 0.0)
	t = tocar(a, t, 2.0, 62.0)
	c.igual([a.estado, a.girar, a.confirmada()], [Estado.CONFIRMA, Girar.NADA, true], "tocando a Re para confirmar: sem dizer que parece a Re")
	var depois := tocar(a, t, 0.5, 0.0)
	depois = tocar(a, depois, 1.0, 65.0)
	c.igual([a.estado, a.girar, a.confirmada()], [Estado.LONGE, Girar.SUBIR, true], "de volta na La, sem a pergunta")
	tocar(a, depois, 5.0, 62.0)
	c.igual([a.estado, a.girar], [Estado.OUTRA, Girar.NADA], "se fica na Re, avisa")


## Tocou outra corda por engano e depois a certa: nao fica perguntando.
func teste_pulou_para_a_corda_certa(c: Conferidor) -> void:
	for caso in [[69.0, Estado.CERTO], [68.6, Estado.PERTO], [69.5, Estado.PERTO]]:
		var a := Afinador.new()
		a.escolher_corda(2)
		var t := tocar(a, 0.0, 1.0, 64.0)
		tocar(a, t, 0.9, caso[0])
		c.igual(a.estado, caso[1], "foi para %.1f" % caso[0])


func teste_a_vizinha_confirma_de_muito_longe(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(0)
	var t := tocar(a, 0.0, 1.0, 47.5)
	c.igual([a.estado, a.girar], [Estado.CONFIRMA, Girar.NADA], "Sol 7,5 meios-tons abaixo: pergunta")
	t = tocar(a, t, 2.0, 60.5)
	t = tocar(a, t, 1.0, 47.5)
	c.igual([a.estado, a.girar], [Estado.LONGE, Girar.SUBIR], "o numero mudou com a vizinha: e ela")
	t = tocar(a, t, 1.0, 44.0)
	c.igual([a.estado, a.girar], [Estado.CONFIRMA, Girar.NADA], "outro som muito longe: pergunta de novo")


func teste_enter_confirma_a_corda(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	var t := tocar(a, 0.0, 1.0, 59.0)
	c.igual([a.estado, a.girar], [Estado.CONFIRMA, Girar.NADA], "La a 10 meios-tons")
	a.confirmar()
	t = tocar(a, t, 0.8, 59.0)
	c.igual([a.estado, a.girar], [Estado.LONGE, Girar.SUBIR], "depois do Enter, manda girar de longe")
	for nota in [60.0, 60.5, 58.0, 60.2]:
		t = tocar(a, t, 0.5, 0.0)
		t = tocar(a, t, 1.0, nota)
		c.igual(a.girar, Girar.SUBIR, "nao pergunta de novo em %.1f" % nota)
	t = tocar(a, t, 1.0, 61.6)
	c.igual([a.estado, a.girar], [Estado.OUTRA, Girar.NADA], "mesmo com Enter, perto da Re nao gira")
	a.escolher_corda(3)
	tocar(a, t, 1.0, 66.5)
	c.igual([a.estado, a.girar], [Estado.CONFIRMA, Girar.NADA], "o Enter vale so para aquela corda")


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
						a._apertou_enter[i] = true
						a._confirmadas[i] = true
					var texto := "%s %+.1f, oitava %+d, Enter %s" % [a.nome_da_corda(), desvio, oitava, enter]
					var de := a.hz
					for k in 60:
						a.ler(t, Notas.nota_para_hz(solta + desvio + oitava))
						t += 0.0116
					c.igual(a.hz, de, texto + ": sem parar o som, e erro de leitura")
					for k in 200:
						a.ler(t, Notas.nota_para_hz(solta + desvio + oitava))
						t += 0.0116
						c.certo(a.girar == Girar.NADA or a.hz == de, texto + ": mandou girar")
					# E se ja comeca errado.
					t = tocar(a, t, 1.0, 0.0)
					tocar(a, t, 1.0, solta + desvio + oitava)
					c.igual(a.girar, Girar.NADA, texto + ", desde o comeco")


func teste_parou_de_mudar(c: Conferidor) -> void:
	for nota in [66.0, 68.5]:
		var a := Afinador.new()
		a.escolher_corda(2)
		a._apertou_enter[2] = true
		var t := tocar(a, 0.0, 5.5, nota)
		c.igual(a.girar, Girar.SUBIR, "ainda manda girar")
		t = tocar(a, t, 1.5, nota)
		c.igual([a.estado, a.girar], [Estado.PAROU, Girar.NADA], "o numero nao mudou em 6 s")
		t = tocar(a, t, 1.0, nota + 0.2)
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
	for forca in [0.25, 0.5, 0.7]:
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
			if forca <= 0.25:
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
