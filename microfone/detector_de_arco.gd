extends RefCounted
## Percebe quando o arco troca de lado ou recomeca na MESMA nota.
##
## A altura nao muda e o som quase nunca chega a silenciar. O que muda e a onda:
## por alguns milesimos de segundo ela deixa de se repetir igual, e o volume cai um
## pouco. Este detector mede as duas coisas e compara com o normal daquela nota.

const Margens := preload("res://ajustes/margens.gd")

const CICLOS := 3.0
## Diferenca minima que conta, para nao reagir a uma onda quase perfeita.
const PISO := 0.004
const DIFERENCA_MINIMA := 0.015
const MEMORIA_DA_ONDA := 86
const MEMORIA_DO_VOLUME := 40
## Antes disso ainda nao se sabe o normal da nota.
const MEMORIA_MINIMA := 10

## O som ja vem sem agudos, entao nao precisa de todas as amostras.
var _pula: int

## Pontos da ultima leitura. Passou de Margens.ARCO_NOVO_PONTOS, e arco novo.
var pontos := 0.0

var _ondas := PackedFloat32Array()
var _volumes := PackedFloat32Array()


func _init(taxa: float) -> void:
	_pula = maxi(1, int(taxa / 14700.0))


## Esquece a nota anterior.
func zerar() -> void:
	pontos = 0.0
	_ondas.clear()
	_volumes.clear()


## Olha o fim de x. periodo e o tamanho de um ciclo da nota, em amostras.
## Devolve verdadeiro enquanto a onda estiver desmanchada.
func olhar(x: PackedFloat32Array, periodo: float, volume_db: float) -> bool:
	var diferenca := medir_diferenca(x, periodo, _pula)
	pontos = 0.0
	_guardar(_ondas, diferenca, MEMORIA_DA_ONDA)
	_guardar(_volumes, volume_db, MEMORIA_DO_VOLUME)
	if _ondas.size() < MEMORIA_MINIMA:
		return false
	var normal := maxf(_meio(_ondas), PISO)
	var queda := maxf(0.0, _meio(_volumes) - volume_db)
	pontos = log(maxf(diferenca, PISO) / normal) / log(2.0) + Margens.ARCO_NOVO_PESO_DO_VOLUME * queda
	return diferenca > DIFERENCA_MINIMA and pontos > Margens.ARCO_NOVO_PONTOS


## Atraso entre o que aconteceu e o fim do trecho olhado, em amostras.
func atraso(periodo: float) -> float:
	return periodo * (CICLOS + 1.0) / 2.0


## 0 = os ultimos ciclos sao iguais. 1 = nao tem nada a ver um com o outro.
static func medir_diferenca(x: PackedFloat32Array, periodo: float, pula := 3) -> float:
	var n := int(periodo * CICLOS)
	var de := maxi(1, int(periodo * 0.97) - 1)
	var ate := int(periodo * 1.03) + 2
	var o := x.size() - n
	if o - ate < 0:
		return 0.0
	var fim := x.size()
	var aa := 0.0
	for i in range(o, fim, pula):
		aa += x[i] * x[i]
	if aa <= 0.0:
		return 1.0
	var q := PackedFloat64Array()
	var m := 0
	for salto in range(de, ate + 1):
		var ab := 0.0
		var bb := 0.0
		for i in range(o, fim, pula):
			var b := x[i - salto]
			ab += x[i] * b
			bb += b * b
		q.append(ab / sqrt(aa * bb + 1e-18))
		if q[-1] > q[m]:
			m = q.size() - 1
	var alto := q[m]
	if m > 0 and m < q.size() - 1:
		var k := q[m - 1] + q[m + 1] - 2.0 * alto
		if k < 0.0:
			var desvio := (q[m - 1] - q[m + 1]) / (2.0 * k)
			alto -= k * desvio * desvio / 2.0
	return clampf(1.0 - alto, 0.0, 1.0)


static func _guardar(lista: PackedFloat32Array, valor: float, limite: int) -> void:
	lista.append(valor)
	if lista.size() > limite:
		lista.remove_at(0)


static func _meio(lista: PackedFloat32Array) -> float:
	var ordenada := lista.duplicate()
	ordenada.sort()
	return ordenada[ordenada.size() / 2]
