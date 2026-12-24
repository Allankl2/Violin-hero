extends RefCounted
## Diz em que segundo da musica o jogo esta. Pausado, fica parado: a partitura, o
## julgamento e a musica param e voltam no mesmo ponto.
## "agora" e sempre o relogio do computador, em segundos.

## Diferenca para o som que se corrige de uma vez. Abaixo dela, aos poucos.
const PULO_S := 0.05

var pausado := false

var _zero := 0.0  # relogio do computador quando a musica estava no zero
var _parou_em := 0.0
var _voltou := -INF


func comecar(agora: float, segundo_do_som := 0.0) -> void:
	_zero = agora - segundo_do_som


## O relogio do computador anda liso; o do som corrige aos poucos.
func acertar(agora: float, segundo_do_som: float, passou: float) -> void:
	if pausado:
		return
	var erro := agora - segundo_do_som - _zero
	_zero += erro if absf(erro) > PULO_S else erro * minf(1.0, passou * 4.0)


func segundo(agora: float) -> float:
	return _parou_em if pausado else agora - _zero


func pausar(agora: float) -> void:
	if not pausado:
		_parou_em = segundo(agora)
		pausado = true


func continuar(agora: float) -> void:
	if pausado:
		pausado = false
		_zero = agora - _parou_em
		_voltou = agora


## Falso para o som que saiu do violino antes da volta da pausa.
func vale(hora: float) -> bool:
	return not pausado and hora >= _voltou
