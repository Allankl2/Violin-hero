extends "res://pausa/aviso.gd"
## Conta 3, 2, 1 antes de a musica voltar, com a nota esperando em cima da linha. Quem escurece o
## teatro e a tela de tocar.

## O que diz o recado: por que a musica parou, ou onde ela volta.
enum Diz { VOLTEI_A_OUVIR, DE_NOVO, PREPARE }

const NUMEROS := 3

var _numero: Letra
var _recados := {}  # Diz: o quadro de cada um


func _init() -> void:
	super()
	# Transparente: so segura o clique.
	_escurecer(0.0)
	_numero = _contador()
	_recados = {
		Diz.VOLTEI_A_OUVIR: _recado("Voltei a ouvir", "de novo, do começo da nota", "microfone"),
		Diz.DE_NOVO: _recado("De novo, do começo da nota", "ela vale outra vez"),
		Diz.PREPARE: _recado("Prepare o arco"),
	}


func dizer(o_que: Diz) -> void:
	for diz in _recados:
		_recados[diz].visible = diz == o_que


## falta: em tempos da musica, um por numero.
func mostrar(falta: float) -> void:
	_numero.texto = str(clampi(ceili(falta), 1, NUMEROS))
	show()
