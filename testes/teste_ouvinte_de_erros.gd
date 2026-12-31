extends RefCounted
## O teste que quebra no meio tem de sair como falha, e o erro que um teste provoca de proposito, nao.

const Conferidor := preload("res://testes/conferidor.gd")
const Ouvinte := preload("res://testes/ouvinte_de_erros.gd")


func teste_o_erro_de_codigo_vira_falha(c: Conferidor) -> void:
	var ouvinte := Ouvinte.new()
	var dele := Conferidor.new()
	ouvinte.comecar(dele)
	for i in 3:
		_errar(ouvinte, Logger.ERROR_TYPE_SCRIPT)
	_errar(ouvinte, Logger.ERROR_TYPE_ERROR)
	_errar(ouvinte, Logger.ERROR_TYPE_WARNING)
	c.igual(dele.falhas, PackedStringArray(["o codigo quebrou em res://jogo/x.gd:7: Parou."]), "uma vez so, com o lugar e o erro")
	c.igual(ouvinte.soltos.falhas.size(), 0, "tem dono")
	ouvinte.acabar()
	_errar(ouvinte, Logger.ERROR_TYPE_SCRIPT)
	c.igual([dele.falhas.size(), ouvinte.soltos.falhas.size()], [1, 1], "depois que o teste acabou, nao e dele")


func teste_cada_um_com_o_seu(c: Conferidor) -> void:
	var ouvinte := Ouvinte.new()
	var dele := Conferidor.new()
	var do_outro := Conferidor.new()
	ouvinte.comecar(dele)
	var outra := Thread.new()
	outra.start(func() -> void:
		ouvinte.comecar(do_outro)
		_errar(ouvinte, Logger.ERROR_TYPE_SCRIPT)
		ouvinte.acabar())
	outra.wait_to_finish()
	c.igual([dele.falhas.size(), do_outro.falhas.size()], [0, 1], "a falha e do teste que rodava naquela linha")


func teste_a_chamada_que_nao_achou_a_funcao_conta(c: Conferidor) -> void:
	var ouvinte := Ouvinte.new()
	var dele := Conferidor.new()
	ouvinte.comecar(dele)
	for erro in ["Error calling from signal 'foi': Method not found.", "Could not call function 'x' to start thread 1: 'x': Method expected 1 argument(s), but called with 0.", "Can't emit non-existing signal \"foi\"."]:
		dele.falhas.clear()
		ouvinte._log_error("f", "core/object/object.cpp", 7, erro, "", false, Logger.ERROR_TYPE_ERROR, [])
		c.igual(dele.falhas.size(), 1, "o Godot da como erro comum: " + erro)


static func _errar(ouvinte: Ouvinte, tipo: int) -> void:
	ouvinte._log_error("f", "res://jogo/x.gd", 7, "Parou.", "", false, tipo, [])
