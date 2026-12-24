extends RefCounted
## Diz em que segundo da musica o jogo esta. Pausado, fica parado: a partitura, o
## julgamento e a musica param e voltam no mesmo ponto.
## "agora" e sempre o relogio do computador, em segundos.
##
## O som do violino chega atrasado. O que foi tocado antes de uma pausa ainda vale, e no
## segundo em que foi tocado, mesmo que so chegue com o jogo ja parado ou de volta.

## Diferenca para o som que se corrige de uma vez. Abaixo dela, aos poucos.
const PULO_S := 0.05
## Por quanto tempo uma pausa ainda importa. Nenhum som demora tanto a chegar.
const LEMBRA_S := 3.0

var pausado := false

var _zero := 0.0  # relogio do computador quando a musica estava no zero
var _parou_em := 0.0
var _parou_agora := 0.0
## As ultimas pausas: quando parou, quando voltou e o zero que valia ate parar.
var _pausas: Array[Array] = []


func comecar(agora: float, segundo_do_som := 0.0) -> void:
	_zero = agora - segundo_do_som


## O relogio do computador anda liso; o do som corrige aos poucos.
func acertar(agora: float, segundo_do_som: float, passou: float) -> void:
	if pausado:
		return
	var erro := agora - segundo_do_som - _zero
	_zero += erro if absf(erro) > PULO_S else erro * minf(1.0, passou * 4.0)


func segundo(agora: float) -> float:
	for p in _pausas:
		if agora < p[1]:
			return minf(agora, p[0]) - p[2]
	return minf(agora, _parou_agora) - _zero if pausado else agora - _zero


func pausar(agora: float) -> void:
	if not pausado:
		_parou_em = segundo(agora)
		_parou_agora = agora
		pausado = true


func continuar(agora: float) -> void:
	if pausado:
		pausado = false
		_pausas = _pausas.filter(func(p: Array) -> bool: return agora - p[1] < LEMBRA_S)
		_pausas.append([_parou_agora, agora, _zero])
		_zero = agora - _parou_em


## Parado, muda o ponto de onde a musica volta. O que ja foi tocado segue valendo no segundo
## em que foi tocado.
func voltar_de(segundo_: float) -> void:
	_parou_em = segundo_


## Falso para o som que saiu do violino com o jogo parado.
func vale(hora: float) -> bool:
	for p in _pausas:
		if hora >= p[0] and hora < p[1]:
			return false
	return not pausado or hora < _parou_agora
