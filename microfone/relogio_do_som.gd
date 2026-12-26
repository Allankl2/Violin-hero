extends RefCounted
## Liga o tempo do som (contado em amostras) ao relogio do computador.
##
## Os blocos chegam aos solavancos, sempre um pouco depois de o som acontecer. O bloco
## que chegou com menos demora e o melhor ponto de referencia, entao vale o menor
## valor dos ultimos segundos.
##
## Quando um pedaco do som se perde, a conta das amostras fica para tras de vez. Se nenhum
## bloco recente chegou tao cedo quanto antes, foi isso, e so os recentes valem.

const MEMORIA_S := 6.0
const RECENTE_S := 0.4
const PERDEU_S := 0.03

## Quantas vezes faltou som. Uma gravacao com um buraco no meio nao serve para medir.
var buracos := 0
## Ate que amostra tudo chegou antes do ultimo buraco. A falta so se percebe um pouco depois.
var inteiro_ate := 0

var _taxa: float
var _amostras := 0
var _pontos: Array[Vector2] = []  # (tempo do som, diferenca) em segundos
var _zero_us := 0
var _diferenca := 0.0


func _init(taxa: float) -> void:
	_taxa = taxa


## Avisa que chegaram mais amostras. agora_us e o relogio do computador.
func chegou(quantas: int, agora_us: int) -> void:
	if _amostras == 0:
		_zero_us = agora_us
	_amostras += quantas
	var som := _amostras / _taxa
	var diferenca := (agora_us - _zero_us) / 1e6 - som
	while not _pontos.is_empty() and _pontos[-1].y >= diferenca:
		_pontos.pop_back()
	_pontos.append(Vector2(som, diferenca))
	while _pontos[0].x < som - MEMORIA_S:
		_pontos.pop_front()
	# Cada ponto guardado e o menor dali em diante.
	var recente := 0
	while _pontos[recente].x < som - RECENTE_S:
		recente += 1
	if _pontos[recente].y > _pontos[0].y + PERDEU_S:
		inteiro_ate = roundi(_pontos[recente - 1].x * _taxa)
		_pontos = _pontos.slice(recente)
		buracos += 1
	_diferenca = _pontos[0].y


## Um pedaco do som se perdeu agora: o que chegou antes nao serve mais de referencia.
func faltou_som() -> void:
	_pontos.clear()
	inteiro_ate = _amostras
	buracos += 1


func amostras() -> int:
	return _amostras


## Hora do relogio do computador, em segundos, em que um ponto do som chegou.
func hora(tempo_do_som: float) -> float:
	return _zero_us / 1e6 + tempo_do_som + _diferenca
