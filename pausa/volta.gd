extends "res://pausa/aviso.gd"
## Conta 3, 2, 1 antes de a musica voltar, com a nota esperando em cima da linha.

const NUMEROS := 3

var _numero: Letra


func _init() -> void:
	super()
	_escurecer(0.38)
	_peca("bola")
	_numero = _escrever("", 209.3, 668.8, 282.1, FORTE)
	_peca("faixa")
	_peca("microfone")
	_escrever("Voltei a ouvir", 1051.0, 1019.1, 91.0)


## falta: em tempos da musica, um por numero.
func mostrar(falta: float) -> void:
	_numero.texto = str(clampi(ceili(falta), 1, NUMEROS))
	show()
