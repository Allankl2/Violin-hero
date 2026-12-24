extends RefCounted
## Regras do afinador, com leituras prontas e com som gerado.

const Conferidor := preload("res://testes/conferidor.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Notas := preload("res://microfone/notas.gd")
const Margens := preload("res://ajustes/margens.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const Afinador := preload("res://afinador/afinador.gd")
const Estado := Afinador.Estado


## Manda leituras iguais por um tempo. Devolve o tempo em que parou.
static func tocar(a: Afinador, de: float, dura: float, nota: float) -> float:
	var t := de
	while t < de + dura:
		a.ler(t, Notas.nota_para_hz(nota) if nota > 0.0 else 0.0)
		t += 0.0116
	return t


func teste_grave_agudo_e_certo_nas_quatro(c: Conferidor) -> void:
	for i in 4:
		var solta: int = Afinador.CORDAS[i].nota
		for desvio in [-300, -200, -100, -50, -20, -10, 0, 10, 20, 50, 100, 200, 300]:
			var a := Afinador.new()
			a.escolher_corda(i)
			tocar(a, 0.0, 0.5, solta + desvio / 100.0)
			var texto := "%s a %+d cents" % [a.nome_da_corda(), desvio]
			c.perto(a.cents, desvio, 0.1, texto)
			if desvio == 0:
				c.igual(a.estado, Estado.CERTO, texto)
				c.igual(a.girar, Afinador.Girar.NADA, texto + ", girar")
			else:
				c.igual(a.estado, Estado.GRAVE if desvio < 0 else Estado.AGUDO, texto)
				c.igual(a.girar, Afinador.Girar.SUBIR if desvio < 0 else Afinador.Girar.DESCER, texto + ", girar")


func teste_nunca_manda_apertar_de_longe(c: Conferidor) -> void:
	for i in 4:
		for nota in range(40, 96):
			var a := Afinador.new()
			a.escolher_corda(i)
			tocar(a, 0.0, 0.6, nota)
			var longe := absf(nota - Afinador.CORDAS[i].nota) * 100.0 > Margens.AFINADOR_LONGE_CENTS
			if longe:
				c.igual(a.estado, Estado.LONGE, "corda %d, nota %d" % [i, nota])
				c.igual(a.girar, Afinador.Girar.NADA, "corda %d, nota %d, girar" % [i, nota])


func teste_avisa_qual_corda_parece(c: Conferidor) -> void:
	var a := Afinador.new()
	a.escolher_corda(2)
	tocar(a, 0.0, 0.5, 62.3)
	c.igual(a.parece_a_corda, 1, "tocou Re com o La pedido")


func teste_passa_pelas_quatro_e_termina(c: Conferidor) -> void:
	var a := Afinador.new()
	var t := 0.0
	for solta in [55, 62, 69, 76]:
		t = tocar(a, t, 2.0, solta + 0.02)
		t = tocar(a, t, 0.7, 0.0)
	c.igual(a.prontas, [true, true, true, true] as Array[bool], "cordas prontas")
	c.igual(a.estado, Estado.TUDO_AFINADO, "situacao no fim")
	a.recomecar()
	c.igual(a.estado, Estado.OUVINDO, "situacao ao recomecar")


func teste_pular_volta_para_a_que_faltou(c: Conferidor) -> void:
	var a := Afinador.new()
	a.pular()
	var t := 0.0
	for solta in [62, 69, 76]:
		t = tocar(a, t, 2.0, solta)
		t = tocar(a, t, 0.7, 0.0)
	c.igual(a.corda, 0, "corda pedida depois das outras tres")


func teste_corda_anterior_soando_nao_assusta(c: Conferidor) -> void:
	var a := Afinador.new()
	var t := 0.0
	while a.corda == 0 and t < 3.0:
		t = tocar(a, t, 0.05, 55.0)
	tocar(a, t, 0.8, 55.0)
	c.igual(a.estado, Estado.OUVINDO, "logo depois de trocar de corda")


func teste_nao_treme_na_beirada(c: Conferidor) -> void:
	var a := Afinador.new()
	var trocas := 0
	var antes := Estado.OUVINDO
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 5
	for i in 60:
		a.ler(i * 0.0116, Notas.nota_para_hz(55.0 + (Margens.AFINADO_CENTS + acaso.randf_range(-3.0, 2.0)) / 100.0))
		if a.estado != antes:
			trocas += 1
			antes = a.estado
	c.certo(trocas <= 2, "a situacao trocou %d vezes" % trocas)


func teste_silencio_volta_a_ouvir(c: Conferidor) -> void:
	var a := Afinador.new()
	var t := tocar(a, 0.0, 0.5, 54.0)
	c.igual(a.estado, Estado.GRAVE, "antes")
	tocar(a, t, 1.2, 0.0)
	c.igual(a.estado, Estado.OUVINDO, "depois do silencio")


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
			var r := Reconhecedor.new(44100.0)
			var k := 0
			while k < v.som.size():
				r.ouvir(v.som.slice(k, k + 512))
				k += 512
				a.ler(r.tempo, r.hz if r.nota >= 0 else 0.0)
			var texto := "%s a %+d cents" % [a.nome_da_corda(), desvio]
			c.perto(a.cents, desvio, 3.0, texto)
			pior = maxf(pior, absf(a.cents - desvio))
			var certo := Estado.CERTO if desvio == 0.0 else (Estado.GRAVE if desvio < 0.0 else Estado.AGUDO)
			c.igual(a.estado, certo, texto)
	c.anotar("maior erro: %.1f cents" % pior)


func teste_som_limpo(c: Conferidor) -> void:
	_pelo_som(c, 0.001, 0.0)


func teste_som_com_chiado(c: Conferidor) -> void:
	_pelo_som(c, 0.01, 0.0)


func teste_som_com_musica_baixa(c: Conferidor) -> void:
	_pelo_som(c, 0.001, 0.15)


## Quantas vezes a tela muda, no pior segundo. OUVINDO e LONGE tem o mesmo desenho.
class Trocas:
	var quando: Array[float] = []
	var _antes := Estado.OUVINDO

	func olhar(tempo: float, estado: int) -> void:
		var visto := Estado.OUVINDO if estado == Estado.LONGE else estado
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
		var trocas := Trocas.new()
		for i in 900:
			var nota: float = sons[som].call(i * 0.0116)
			a.ler(i * 0.0116, Notas.nota_para_hz(nota) if nota > 0.0 else 0.0)
			if a.corda != 0:
				break
			trocas.olhar(i * 0.0116, a.estado)
		c.certo(trocas.no_pior_segundo() <= 3, "%s: mudou %d vezes em 1 s" % [som, trocas.no_pior_segundo()])
		c.certo(trocas.quando.size() > 0, som + ": o teste precisa de mudancas")


func teste_musica_alta_nao_faz_piscar(c: Conferidor) -> void:
	for forca in [0.5, 0.7]:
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
			if forca <= 0.5:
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
			if a.estado in [Estado.GRAVE, Estado.AGUDO, Estado.CERTO]:
				indicou += 1
		c.certo(indicou < 50, "%s: a fala contou como corda por %.1f s" % [Afinador.CORDAS[corda].nome, indicou * 0.0116])


func _ouvir(a: Afinador, v: Violino, trocas: Trocas) -> void:
	var r := Reconhecedor.new(v.taxa)
	var corda := a.corda
	var k := 0
	while k < v.som.size():
		r.ouvir(v.som.slice(k, k + 512))
		k += 512
		a.ler(r.tempo, r.hz if r.nota >= 0 else 0.0)
		if a.corda != corda or a.estado == Estado.TUDO_AFINADO:
			return
		trocas.olhar(r.tempo, a.estado)
