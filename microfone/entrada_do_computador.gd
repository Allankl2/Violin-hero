extends RefCounted
## Unico lugar que fala com o microfone do Godot. Nos testes entra outro no lugar.

const Canais := preload("res://microfone/canais.gd")
## Como cada prova termina, e o pedido na linha de comando. Veja prova.gd.
const PEDIDO_DE_PROVA := "--provar-microfone="
const SAIU_ABRE := 10
const SAIU_NAO_ABRE := 11

enum Prova { ESPERANDO, ABRE, NAO_ABRE }

## Tempo para o outro processo responder. Ele mesmo desiste antes.
const PROVA_NO_MAXIMO_MS := 12_000

var canais := Canais.new()

var _prova := -1
var _prova_desde := 0


func listar() -> PackedStringArray:
	return AudioServer.get_input_device_list()


func escolhido() -> String:
	return AudioServer.input_device


func escolher(nome: String) -> void:
	AudioServer.input_device = nome


## No Windows, trocar para um microfone que nao abre deixa o Godot preso nele. Veja prova.gd.
func precisa_provar(nome: String) -> bool:
	return OS.get_name() == "Windows" and nome != escolhido()


func provar(nome: String) -> void:
	parar_a_prova()
	var args := ["--path", ProjectSettings.globalize_path("res://")] if OS.has_feature("editor") else []
	args.append_array(["--display-driver", "headless", "--audio-driver", AudioServer.get_driver_name(), "--", PEDIDO_DE_PROVA + nome])
	_prova = OS.create_process(OS.get_executable_path(), args)
	_prova_desde = Time.get_ticks_msec()


## Sem resposta clara, por exemplo se o computador nao deixou abrir o outro processo, vale
## tentar: era assim antes da prova.
func como_foi_a_prova() -> Prova:
	if _prova > 0 and OS.is_process_running(_prova):
		if Time.get_ticks_msec() - _prova_desde < PROVA_NO_MAXIMO_MS:
			return Prova.ESPERANDO
		parar_a_prova()
		return Prova.ABRE
	var saida := OS.get_process_exit_code(_prova) if _prova > 0 else -1
	_prova = -1
	return Prova.NAO_ABRE if saida == SAIU_NAO_ABRE else Prova.ABRE


func parar_a_prova() -> void:
	if _prova > 0 and OS.is_process_running(_prova):
		OS.kill(_prova)
	_prova = -1


func ligar() -> Error:
	canais = Canais.new()
	return AudioServer.set_input_device_active(true)


func desligar() -> void:
	AudioServer.set_input_device_active(false)


func taxa() -> float:
	return AudioServer.get_input_mix_rate()


func disponiveis() -> int:
	return AudioServer.get_input_frames_available()


func ler(quantas: int) -> PackedFloat32Array:
	return canais.juntar(AudioServer.get_input_frames(quantas))


func agora_us() -> int:
	return Time.get_ticks_usec()


func saida() -> String:
	return AudioServer.output_device


func saidas() -> PackedStringArray:
	return AudioServer.get_output_device_list()
