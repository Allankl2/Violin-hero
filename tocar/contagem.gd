extends "res://pausa/aviso.gd"
## 1, 2, 3, 4 antes da primeira nota, um por tempo, junto com as batidas da musica.

const NUMEROS := 4

var _numero: Letra


func _init() -> void:
	super()
	_peca("bola_da_contagem")
	_numero = _escrever("", 241.1, 675.6, 309.4, FORTE)
	_peca("faixa")
	_escrever("Prepare o arco", 1014.6, 1019.1, 91.0)


## batida: em tempos, contada da primeira nota.
func mostrar(batida: float) -> void:
	visible = batida >= -NUMEROS and batida < 0.0
	if visible:
		_numero.texto = str(NUMEROS + 1 + floori(batida))
