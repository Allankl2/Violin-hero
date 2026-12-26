extends RefCounted
## Unico lugar que fala com o microfone do Godot. Nos testes entra outro no lugar.

const Canais := preload("res://microfone/canais.gd")
## Como cada prova termina, e o pedido na linha de comando. Veja prova.gd.
const PEDIDO_DE_PROVA := "--provar-microfone="
const SAIU_ABRE := 10
const SAIU_NAO_ABRE := 11
const SAIU_PADRAO_NAO_ABRE := 12
const SAIU_SEM_SABER := 13
const SAIU_OCUPADO := 14
const SAIU_SEM_PERMISSAO := 15
const SAIU_PADRAO_OCUPADO := 16
const SAIU_PADRAO_SEM_PERMISSAO := 17

enum Prova { ESPERANDO, ABRE, NAO_ABRE, OCUPADO, SEM_PERMISSAO, PADRAO_NAO_ABRE, PADRAO_OCUPADO, PADRAO_SEM_PERMISSAO }
enum Causa { NAO_SEI, SEM_PERMISSAO, OCUPADO }

## Onde o Windows guarda as chaves de Privacidade e seguranca, Microfone. Basta uma negada.
const PERMISSOES := "\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\ConsentStore\\microphone"
## Outro programa abriu o microfone so para ele (AUDCLNT_E_DEVICE_IN_USE). O Godot escreve o codigo
## com sinal, "0xffffffff8889000a": procura so o fim.
const ERRO_OCUPADO := "8889000a"
## E_ACCESSDENIED.
const ERRO_SEM_PERMISSAO := "80070005"

## Tempo para o outro processo abrir e responder.
const PROVA_NO_MAXIMO_MS := 20_000
const PADRAO := "Default"
## Passar para o padrao leva o tempo de abrir ele. Mais que isto, nao vai passar.
const SOLTA_NO_MAXIMO_MS := 300

## O Windows manda som a cada 10 ms. Sem nada por este tempo, o microfone parou.
const SOM_CHEGA_MS := 300

## Um so para o jogo todo, como o microfone do Godot.
static var _aberto := false

var canais := Canais.new()

## Falso nos testes: la a pagina do Windows nao abre na tela de quem roda.
static var abre_paginas := true

var _erro := ""
var _prova := -1
var _prova_desde := 0


func listar() -> PackedStringArray:
	return AudioServer.get_input_device_list()


func abrir_pagina(endereco: String) -> Error:
	return OS.shell_open(endereco) if abre_paginas and OS.get_name() == "Windows" else ERR_UNAVAILABLE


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
	return resposta(saida)


static func resposta(saida: int) -> Prova:
	return {
		SAIU_NAO_ABRE: Prova.NAO_ABRE, SAIU_OCUPADO: Prova.OCUPADO, SAIU_SEM_PERMISSAO: Prova.SEM_PERMISSAO,
		SAIU_PADRAO_NAO_ABRE: Prova.PADRAO_NAO_ABRE, SAIU_PADRAO_OCUPADO: Prova.PADRAO_OCUPADO,
		SAIU_PADRAO_SEM_PERMISSAO: Prova.PADRAO_SEM_PERMISSAO,
	}.get(saida, Prova.ABRE)


func parar_a_prova() -> void:
	if _prova > 0 and OS.is_process_running(_prova):
		OS.kill(_prova)
	_prova = -1


## No Windows, o Godot so sai de um microfone com ele aberto. Se o jogo fechasse a cada tela, um que
## parasse de abrir no menu prenderia o jogo: fica aberto de uma tela para a outra. Ninguem le o som.
func fica_aberto() -> bool:
	return OS.get_name() == "Windows"


func aberto() -> bool:
	return _aberto


## O que ficou aberto nao manda mais som. Sem ler: o que chegou enquanto ninguem ouvia nao serve.
func parou() -> bool:
	if not _aberto:
		return false
	var antes := disponiveis()
	var ate := Time.get_ticks_msec() + SOM_CHEGA_MS
	while disponiveis() == antes:
		if Time.get_ticks_msec() >= ate:
			return true
		OS.delay_msec(2)
	return false


## O microfone em uso parou. No Windows, o Godot so troca com um aberto: fechar este agora prenderia
## o jogo nele, se ele nao abrir mais. Passa para o padrao antes de fechar.
func soltar() -> void:
	if OS.get_name() != "Windows":
		return
	escolher(PADRAO)
	esperar_a_troca(PADRAO)


## O Godot troca de microfone em outra linha de execucao, um instante depois de escolher.
func esperar_a_troca(nome: String) -> void:
	var ate := Time.get_ticks_msec() + SOLTA_NO_MAXIMO_MS
	while escolhido() != nome and Time.get_ticks_msec() < ate:
		OS.delay_msec(2)


func ligar() -> Error:
	canais = Canais.new()
	# O Godot so diz que nao abriu. O codigo do Windows sai na mensagem de erro.
	var ouvido := _Erros.new()
	OS.add_logger(ouvido)
	var deu := AudioServer.set_input_device_active(true)
	OS.remove_logger(ouvido)
	_erro = ouvido.texto
	_aberto = deu == OK
	return deu


## Por que o microfone nao abriu, ou por que so manda silencio, ate onde da para saber.
func causa() -> Causa:
	var do_erro := causa_do_erro(_erro)
	return Causa.SEM_PERMISSAO if do_erro != Causa.SEM_PERMISSAO and _proibido() else do_erro


static func causa_do_erro(texto: String) -> Causa:
	texto = texto.to_lower()
	if ERRO_SEM_PERMISSAO in texto:
		return Causa.SEM_PERMISSAO
	return Causa.OCUPADO if ERRO_OCUPADO in texto else Causa.NAO_SEI


func _proibido() -> bool:
	if OS.get_name() != "Windows":
		return false
	for raiz in ["HKLM", "HKCU"]:
		for qual in ["", "\\NonPackaged"]:
			var saida := []
			OS.execute("reg", ["query", raiz + PERMISSOES + qual, "/v", "Value"], saida)
			if negado(saida):
				return true
	return false


## A resposta do "reg query" termina com Allow ou Deny.
static func negado(resposta: Array) -> bool:
	return not resposta.is_empty() and str(resposta[0]).strip_edges().ends_with("Deny")


func desligar() -> void:
	_aberto = false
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


class _Erros extends Logger:
	var texto := ""

	func _log_error(_funcao: String, _arquivo: String, _linha: int, codigo: String, porque: String, _editor: bool, _tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		texto += codigo + " " + porque + "\n"
