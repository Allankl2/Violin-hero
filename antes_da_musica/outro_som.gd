extends RefCounted
## Na espera pela corda La: percebe o som que se repete e nao e ela, para a tela dizer o que ouviu.
## Os tempos sao sugestao do design, e ninguem mediu ainda com violino.

const Afinador := preload("res://afinador/afinador.gd")
const Notas := preload("res://microfone/notas.gd")
## O som somado que faz o aviso entrar. Silencio ate SILENCIO_S nao zera.
const ENTRA_S := 2.0
const SILENCIO_S := 1.5
## Tres toques seguidos do mesmo som tambem.
const TOQUES := 3
const TOQUE_S := 0.1
const O_MESMO_CENTS := 50.0
## Outro som que dura isto muda o numero e a palavra.
const TROCA_S := 0.5
## Antes do aviso, uma leitura solta de outro som nao recomeca a conta.
const FIRME_S := 0.1
## O mesmo limite com que o jogo aceita a La.
const PERTO_CENTS := 100.0
const LA := 2

## O que o aviso mostra. Zero: sem aviso.
var hz := 0.0

var _nota := NAN
var _soma := 0.0
var _outra := NAN
var _outra_soma := 0.0
var _calado := 0.0
## O toque de agora, ate ele durar TOQUE_S, e os iguais seguidos.
var _tocou := false
var _no_toque := NAN
var _toque_soma := 0.0
var _toques := 0


func limpar() -> void:
	hz = 0.0
	_nota = NAN
	_outra = NAN
	_no_toque = NAN
	_soma = 0.0
	_outra_soma = 0.0
	_calado = 0.0
	_tocou = false
	_toques = 0


## O violino atacou uma nota.
func tocou() -> void:
	_tocou = true
	_toque_soma = 0.0


## Cada leitura do som que nao e a La. nota vem com a parte quebrada, ou negativa no silencio.
func ouvir(nota: float, delta: float) -> void:
	if nota < 0.0:
		_calado += delta
		if _calado > SILENCIO_S:
			_soma = 0.0
			_outra_soma = 0.0
		return
	_calado = 0.0
	if _o_mesmo(nota, _nota):
		_soma += delta
		_outra_soma = 0.0
	else:
		if not _o_mesmo(nota, _outra):
			_outra = nota
			_outra_soma = 0.0
		_outra_soma += delta
		if _outra_soma >= (TROCA_S if hz > 0.0 else FIRME_S):
			_nota = nota
			_soma = _outra_soma
			_outra_soma = 0.0
			if hz > 0.0:
				hz = Notas.nota_para_hz(nota)
	_contar_o_toque(nota, delta)
	if hz <= 0.0 and (_soma >= ENTRA_S or _toques >= TOQUES):
		_nota = nota
		hz = Notas.nota_para_hz(nota)


func _contar_o_toque(nota: float, delta: float) -> void:
	if not _tocou:
		return
	_toque_soma += delta
	if _toque_soma < TOQUE_S:
		return
	_tocou = false
	_toques = _toques + 1 if _o_mesmo(nota, _no_toque) else 1
	_no_toque = nota


## A outra corda solta que soa como o aviso, ou vazio.
func parece() -> String:
	for i in Afinador.CORDAS.size():
		if i != LA and hz > 0.0 and absf(Notas.hz_para_nota(hz) - Afinador.CORDAS[i].nota) * 100.0 <= PERTO_CENTS:
			return Afinador.CORDAS[i].nome
	return ""


static func _o_mesmo(a: float, b: float) -> bool:
	return absf(a - b) * 100.0 <= O_MESMO_CENTS
