extends RefCounted
## Faz um som so dos dois canais do aparelho. Microfone comum vem repetido nos dois, e
## vale o da esquerda. Numa interface de audio ele pode estar so no da direita.
## Usa um canal de cada vez, porque a media dos dois deixaria o som pela metade.

## Quanto um canal precisa ser mais forte que o outro para o jogo mudar para ele.
const MAIS_FORTE := 10.0  # dez vezes a energia: 10 dB
const MEMORIA_S := 0.3
const TAXA := 44100.0  # basta ser perto da de verdade

## O maior som de cada canal no ultimo pedaco.
var pico := Vector2.ZERO
var _energia := Vector2.ZERO
var _direita := false


func juntar(estereo: PackedVector2Array) -> PackedFloat32Array:
	var mono := PackedFloat32Array()
	if estereo.is_empty():
		return mono
	pico = Vector2.ZERO
	var soma := Vector2.ZERO
	for v in estereo:
		soma += v * v
		pico = pico.max(v.abs())
	_energia = (soma / estereo.size()).lerp(_energia, exp(-estereo.size() / (MEMORIA_S * TAXA)))
	if _direita:
		_direita = _energia.x <= _energia.y * MAIS_FORTE
	else:
		_direita = _energia.y > _energia.x * MAIS_FORTE
	mono.resize(estereo.size())
	for i in estereo.size():
		mono[i] = estereo[i].y if _direita else estereo[i].x
	return mono
