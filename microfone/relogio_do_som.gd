extends RefCounted
## Liga o tempo do som (contado em amostras) ao relogio do computador.
##
## Os blocos chegam aos solavancos, sempre um pouco depois de o som acontecer. O bloco
## que chegou com menos demora e o melhor ponto de referencia, entao vale o menor
## valor dos ultimos segundos.

const MEMORIA_S := 6.0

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
	_diferenca = _pontos[0].y


func amostras() -> int:
	return _amostras


## Hora do relogio do computador, em segundos, em que um ponto do som chegou.
func hora(tempo_do_som: float) -> float:
	return _zero_us / 1e6 + tempo_do_som + _diferenca
