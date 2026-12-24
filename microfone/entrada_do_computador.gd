extends RefCounted
## Unico lugar que fala com o microfone do Godot. Nos testes entra outro no lugar.


func listar() -> PackedStringArray:
	return AudioServer.get_input_device_list()


func escolhido() -> String:
	return AudioServer.input_device


func escolher(nome: String) -> void:
	AudioServer.input_device = nome


func ligar() -> Error:
	return AudioServer.set_input_device_active(true)


func desligar() -> void:
	AudioServer.set_input_device_active(false)


func taxa() -> float:
	return AudioServer.get_input_mix_rate()


func disponiveis() -> int:
	return AudioServer.get_input_frames_available()


## So o canal da esquerda: microfone de um canal vem repetido nos dois.
func ler(quantas: int) -> PackedFloat32Array:
	var estereo := AudioServer.get_input_frames(quantas)
	var mono := PackedFloat32Array()
	mono.resize(estereo.size())
	for i in estereo.size():
		mono[i] = estereo[i].x
	return mono


func agora_us() -> int:
	return Time.get_ticks_usec()


func saida() -> String:
	return AudioServer.output_device


func saidas() -> PackedStringArray:
	return AudioServer.get_output_device_list()
