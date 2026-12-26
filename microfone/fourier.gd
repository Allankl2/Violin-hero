extends RefCounted
## Transformada rapida de Fourier. A que vem no Godot so ouve a saida de som.

var tamanho: int
var janela := PackedFloat32Array()

var _cos := PackedFloat32Array()
var _sen := PackedFloat32Array()
var _ordem := PackedInt32Array()


## tamanho_: uma potencia de 2.
func _init(tamanho_: int) -> void:
	tamanho = tamanho_
	var bits := roundi(log(tamanho) / log(2.0))
	for i in tamanho:
		janela.append(0.5 - 0.5 * cos(TAU * i / tamanho))
		var r := 0
		for b in bits:
			r |= ((i >> b) & 1) << (bits - 1 - b)
		_ordem.append(r)
	for i in tamanho / 2:
		_cos.append(cos(TAU * i / tamanho))
		_sen.append(-sin(TAU * i / tamanho))


## Passa o som pela janela e transforma. Um segundo som, que entra como parte imaginaria, sai
## junto na mesma conta. Devolve a parte real e a imaginaria.
func transformar(x: PackedFloat32Array, de := 0, outro := PackedFloat32Array()) -> Array[PackedFloat32Array]:
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(tamanho)
	im.resize(tamanho)
	for i in tamanho:
		re[_ordem[i]] = x[de + i] * janela[i]
	if not outro.is_empty():
		for i in tamanho:
			im[_ordem[i]] = outro[de + i] * janela[i]
	var largo := 2
	while largo <= tamanho:
		var meio := largo / 2
		var passo := tamanho / largo
		for k in meio:
			var c := _cos[k * passo]
			var s := _sen[k * passo]
			var i := k
			while i < tamanho:
				var j := i + meio
				var r := re[j] * c - im[j] * s
				var m := re[j] * s + im[j] * c
				re[j] = re[i] - r
				im[j] = im[i] - m
				re[i] += r
				im[i] += m
				i += largo
		largo *= 2
	return [re, im]
