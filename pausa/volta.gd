extends "res://pausa/aviso.gd"
## Conta 3, 2, 1 antes de a musica voltar, com a nota esperando em cima da linha.

## O que diz a faixa: por que a musica parou, ou onde ela volta.
enum Diz { VOLTEI_A_OUVIR, DE_NOVO, PREPARE }

const NUMEROS := 3

var _numero: Letra
var _faixas := {}  # Diz: o que aparece em cada um


func _init() -> void:
	super()
	_escurecer(0.38)
	_peca("bola")
	_numero = _escrever("", 209.3, 668.8, 282.1, FORTE)
	_faixas = {
		Diz.VOLTEI_A_OUVIR: [_peca("faixa"), _peca("microfone"), _escrever("Voltei a ouvir", 1055.5, 987.3, 75.1), _escrever("de novo, do começo da nota", 1055.5, 1044.2, 50.0)],
		Diz.DE_NOVO: [_peca("faixa"), _escrever("De novo, do começo da nota", 1014.6, 987.3, 75.1), _escrever("ela vale outra vez", 1014.6, 1044.2, 50.0)],
		Diz.PREPARE: [_peca("faixa_curta"), _escrever("Prepare o arco", 960.0, 1014.6, 86.4)],
	}


func dizer(o_que: Diz) -> void:
	for diz in _faixas:
		for no in _faixas[diz]:
			no.visible = diz == o_que


## falta: em tempos da musica, um por numero.
func mostrar(falta: float) -> void:
	_numero.texto = str(clampi(ceili(falta), 1, NUMEROS))
	show()
