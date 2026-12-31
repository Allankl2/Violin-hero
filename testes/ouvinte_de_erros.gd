extends Logger
## Ouve os erros de codigo enquanto os testes rodam. O GDScript larga a funcao na linha do erro e segue
## em quem chamou: sem isto, um teste que quebrou no meio sai como se tivesse passado.
##
## Conta o erro de codigo, e o sinal, o grupo ou a chamada para depois que nao achou a funcao: esse o Godot
## da como erro comum. O aviso que o jogo da com push_error, e o que o Godot da de um arquivo estragado,
## alguns testes provocam de proposito.

const Conferidor := preload("res://testes/conferidor.gd")
const NAO_CHAMOU: Array[String] = ["Error calling ", "Could not call function '", "Can't emit non-existing signal "]

## Erros que nao sao de um teste so: numa linha de execucao que o jogo abriu, ou depois que o teste acabou.
var soltos := Conferidor.new()
## O teste de cada linha de execucao. Os erros chegam na linha em que aconteceram.
var _de_quem := {}
var _trava := Mutex.new()


func comecar(c: Conferidor) -> void:
	_trava.lock()
	_de_quem[OS.get_thread_caller_id()] = c
	_trava.unlock()


func acabar() -> void:
	_trava.lock()
	_de_quem.erase(OS.get_thread_caller_id())
	_trava.unlock()


func _log_error(_funcao: String, arquivo: String, linha: int, codigo: String, motivo: String, _no_editor: bool, tipo: int, _caminho: Array[ScriptBacktrace]) -> void:
	if tipo != ERROR_TYPE_SCRIPT and not (tipo == ERROR_TYPE_ERROR and NAO_CHAMOU.any(func(comeco: String) -> bool: return (codigo + motivo).contains(comeco))):
		return
	_trava.lock()
	var c: Conferidor = _de_quem.get(OS.get_thread_caller_id(), soltos)
	c.quebrou("%s:%d: %s" % [arquivo, linha, codigo if motivo.is_empty() else motivo])
	_trava.unlock()
