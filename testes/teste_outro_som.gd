extends RefCounted
## O aviso da La desafinada: quanto som ele pede, e o que ele diz.

const Conferidor := preload("res://testes/conferidor.gd")
const OutroSom := preload("res://antes_da_musica/outro_som.gd")
const Notas := preload("res://microfone/notas.gd")
const PASSO := 0.01


func teste_dois_segundos_somados(c: Conferidor) -> void:
	var o := OutroSom.new()
	for vez in 3:
		_som(o, 67.0, 0.6)
		_som(o, -1.0, 1.2)
	c.igual(o.hz, 0.0, "1,8 s")
	_som(o, 67.3, 0.3)
	c.perto(o.hz, Notas.nota_para_hz(67.3), 0.01, "2 s, com pausas curtas")


func teste_silencio_comprido_zera(c: Conferidor) -> void:
	var o := OutroSom.new()
	_som(o, 67.0, 1.8)
	_som(o, -1.0, 1.6)
	_som(o, 67.0, 1.8)
	c.igual(o.hz, 0.0, "zerou no meio")


func teste_som_que_anda_nao_conta(c: Conferidor) -> void:
	var o := OutroSom.new()
	for i in 40:
		_som(o, 60.0 + i % 7, 0.3)
	c.igual(o.hz, 0.0, "quem fala, ou toca uma melodia")
	_som(o, 67.0, 1.0)
	_som(o, 50.0, 0.05)
	_som(o, 67.0, 1.1)
	c.certo(o.hz > 0.0, "uma leitura solta nao recomeca")


func teste_tres_toques(c: Conferidor) -> void:
	for caso in [[[67.0, 67.2, 67.0], true], [[67.0, 64.0, 67.0], false], [[67.0, 67.0], false]]:
		var o := OutroSom.new()
		for nota in caso[0]:
			o.tocou()
			_som(o, nota, 0.2)
			_som(o, -1.0, 3.0)
		c.igual(o.hz > 0.0, caso[1], str(caso[0]))


func teste_com_que_corda_parece(c: Conferidor) -> void:
	for caso in [[54.1, "Sol"], [56.0, "Sol"], [57.2, ""], [62.4, "Ré"], [67.0, ""], [75.1, "Mi"], [80.0, ""]]:
		var o := OutroSom.new()
		_som(o, caso[0], 2.1)
		c.igual(o.parece(), caso[1], str(caso[0]))


func teste_limpar(c: Conferidor) -> void:
	var o := OutroSom.new()
	_som(o, 67.0, 3.0)
	o.limpar()
	c.igual([o.hz, o.parece()], [0.0, ""], "sem aviso")
	_som(o, 67.0, 1.9)
	c.igual(o.hz, 0.0, "a conta recomeca")


func _som(o: OutroSom, nota: float, segundos: float) -> void:
	for i in roundi(segundos / PASSO):
		o.ouvir(nota, PASSO)
