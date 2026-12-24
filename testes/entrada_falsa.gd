extends "res://microfone/entrada_do_computador.gd"
## Faz o papel do microfone nos testes. O teste diz o que chega e que horas sao.

var nomes := PackedStringArray(["Default", "Webcam", "USB"])
var nome_saidas := PackedStringArray(["Default", "Caixa"])
var atual := "Default"
var deixa_ligar := true
var ligado := false
var vezes_que_ligou := 0
var taxa_de_agora := 44100.0
var relogio_us := 1_000_000
var fila := PackedFloat32Array()
var _trava := Mutex.new()


func listar() -> PackedStringArray:
	return nomes


func escolhido() -> String:
	return atual


func escolher(nome: String) -> void:
	atual = nome


func ligar() -> Error:
	ligado = deixa_ligar
	vezes_que_ligou += 1
	return OK if deixa_ligar else ERR_CANT_OPEN


func desligar() -> void:
	ligado = false


func taxa() -> float:
	return taxa_de_agora


func disponiveis() -> int:
	_trava.lock()
	var n := fila.size()
	_trava.unlock()
	return n


func ler(quantas: int) -> PackedFloat32Array:
	_trava.lock()
	var x := fila.slice(0, quantas)
	fila = fila.slice(quantas)
	_trava.unlock()
	return x


func agora_us() -> int:
	_trava.lock()
	var t := relogio_us
	_trava.unlock()
	return t


## Passa o tempo e, se houver som, entrega em pedacos de 10 ms ate tudo ser lido.
func passar(segundos: float, som := PackedFloat32Array()) -> void:
	var pedaco := int(taxa_de_agora / 100.0)
	for i in int(segundos * 100.0):
		_trava.lock()
		relogio_us += 10_000
		if not som.is_empty():
			fila.append_array(som.slice(i * pedaco, (i + 1) * pedaco))
		_trava.unlock()
		var volta := 0
		while disponiveis() > 0 and volta < 2000:
			OS.delay_usec(500)
			volta += 1
	OS.delay_msec(10)
