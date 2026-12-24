extends RefCounted
## Gera som parecido com violino para os testes. Nao entra no jogo.
##
## A troca de arco copia o que foi visto em gravacoes de violino: o volume cai um
## pouco, a onda se desmancha por uns 30 ms e volta invertida.

var taxa: float
var som := PackedFloat32Array()
var _acaso := RandomNumberGenerator.new()


func _init(taxa_: float, segundos: float, semente := 1) -> void:
	taxa = taxa_
	som.resize(int(segundos * taxa))
	_acaso.seed = semente


## Uma nota. forma: "normal", "oitava" (segundo harmonico muito forte), "sem_grave"
## (quase sem o som fundamental, como num microfone pequeno) ou "puro".
func nota(inicio: float, dura: float, hz: float, opcoes := {}) -> void:
	var forca: float = opcoes.get("forca", 0.25)
	var ataque: float = opcoes.get("ataque", 0.04)
	var fim: float = opcoes.get("fim", 0.06)
	var vibrato: float = opcoes.get("vibrato_cents", 0.0)
	var pesos := _pesos(opcoes.get("forma", "normal"), hz)
	var sinal: float = opcoes.get("sinal", 1.0)
	var fases := PackedFloat64Array()
	for h in pesos.size():
		fases.append(_acaso.randf() * 0.8)
	var de := int(inicio * taxa)
	var n := int((dura + fim) * taxa)
	var fase := 0.0
	var norma := 0.0
	for p in pesos:
		norma += p * p
	norma = forca * sqrt(2.0 / norma) * sinal
	for i in n:
		if de + i >= som.size():
			break
		var t := i / taxa
		var f := hz * (1.0 + vibrato * 0.000577789 * sin(TAU * 5.5 * t))
		fase += TAU * f / taxa
		var v := 0.0
		for h in pesos.size():
			v += pesos[h] * sin(fase * (h + 1) + fases[h])
		var e := minf(1.0, t / ataque) * (exp(-(t - dura) / (fim / 4.0)) if t > dura else 1.0)
		som[de + i] += v * norma * e


## Mesma nota tocada varias vezes sem silencio no meio. queda_db diz quanto o volume
## cai na troca de arco. Devolve o tempo de cada toque.
func arcos(inicio: float, cada: float, vezes: int, hz: float, queda_db: float, opcoes := {}) -> PackedFloat64Array:
	var tempos := PackedFloat64Array()
	var sinal := 1.0
	var meia := 0.03
	var fundo := pow(10.0, -queda_db / 20.0)
	var de := int(inicio * taxa)
	var antes := som.duplicate()
	som.fill(0.0)
	for k in vezes:
		var op: Dictionary = opcoes.duplicate()
		op["sinal"] = sinal
		op["ataque"] = 0.04 if k == 0 else 0.012
		op["fim"] = 0.012 if k < vezes - 1 else 0.06
		nota(inicio + k * cada, cada, hz, op)
		tempos.append(inicio + k * cada)
		sinal = -sinal
	for k in range(1, vezes):
		var meio := de + int(k * cada * taxa)
		var raio := int(meia * taxa)
		for i in range(meio - raio, meio + raio):
			var d := absf(i - meio) / float(raio)
			som[i] *= lerpf(fundo, 1.0, d * d)
	for i in som.size():
		som[i] += antes[i]
	return tempos


func chiado(forca: float) -> void:
	for i in som.size():
		som[i] += _acaso.randfn(0.0, forca)


## Acordes, baixo e batida, para fazer o papel da musica vazando para o microfone.
## forca = quanto a musica tem da forca de um violino de volume 0,25.
func musica(forca: float) -> void:
	var m := PackedFloat32Array()
	m.resize(som.size())
	var acordes := [[45, 49, 52, 88], [38, 50, 54, 85], [42, 49, 54, 90], [40, 47, 52, 83]]
	var passo := int(0.43 * taxa)
	var k := 0
	while k * passo < m.size():
		var acorde: Array = acordes[(k / 4) % 4]
		var numero: int = acorde[k % 4]
		var hz := 440.0 * pow(2.0, (numero - 69) / 12.0)
		for i in mini(int(1.2 * taxa), m.size() - k * passo):
			var t := i / taxa
			var w := TAU * hz * t
			m[k * passo + i] += exp(-t * 3.0) * (sin(w) + 0.5 * sin(2.0 * w) + 0.25 * sin(3.0 * w) + 0.12 * sin(5.0 * w))
		k += 1
	var s := 0.0
	for v in m:
		s += v * v
	var ganho := 0.25 * forca / sqrt(s / m.size())
	for i in som.size():
		som[i] += m[i] * ganho


static func _pesos(forma: String, hz: float) -> PackedFloat64Array:
	var p := PackedFloat64Array()
	for h in range(1, 13):
		if hz * h > 7000.0:
			break
		p.append(pow(h, -1.1))
	match forma:
		"oitava":
			for h in p.size():
				p[h] *= 1.0 if (h + 1) % 2 == 0 else 0.22
		"sem_grave":
			p[0] *= 0.05
		"puro":
			p.resize(1)
	return p
