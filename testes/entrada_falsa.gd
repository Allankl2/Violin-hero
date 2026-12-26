extends "res://microfone/entrada_do_computador.gd"
## Faz o papel do microfone nos testes. O teste diz o que chega e que horas sao.

var nomes := PackedStringArray(["Default", "Webcam", "USB"])
var nome_saidas := PackedStringArray(["Default", "Caixa"])
var atual := "Default"
## Em que microfone o Godot esta de verdade. Como no Windows, ele so passa para o escolhido
## com o de agora aberto, e fica preso no que nao abre.
var de_verdade := "Default"
var nao_abrem := PackedStringArray()
## Aberto, segue mandando som. Fechado, nao abre mais: outro programa pegou, ou tiraram a permissao.
var nao_reabrem := PackedStringArray()
## O Godot demora a passar para este.
var nome_que_nao_troca := ""
## Prova cada microfone antes de trocar, como no Windows.
var prova := false
var provados := PackedStringArray()
var por_que := Causa.NAO_SEI
var deixa_ligar := true
var pagina_abre := false
var paginas := PackedStringArray()
var ligado := false
var vezes_que_ligou := 0
var taxa_de_agora := 44100.0
var relogio_us := 1_000_000
var fila := PackedFloat32Array()
var _trava := Mutex.new()


func listar() -> PackedStringArray:
	return nomes


func saidas() -> PackedStringArray:
	return nome_saidas


func escolhido() -> String:
	return de_verdade


func escolher(nome: String) -> void:
	atual = nome
	_passar_para_o_escolhido()


func fica_aberto() -> bool:
	return prova


func aberto() -> bool:
	return ligado


func parou() -> bool:
	return prova and ligado and de_verdade in nao_abrem


func ligar() -> Error:
	if ligado and prova:
		return OK
	# Ao abrir, o Godot joga fora o que ninguem leu. Ao trocar com ele aberto, nao.
	_trava.lock()
	fila.clear()
	_trava.unlock()
	ligado = deixa_ligar and not de_verdade in nao_abrem and not de_verdade in nao_reabrem
	vezes_que_ligou += 1
	var deu := OK if ligado else ERR_CANT_OPEN
	_passar_para_o_escolhido()
	return deu


func _passar_para_o_escolhido() -> void:
	if ligado and atual != nome_que_nao_troca:
		de_verdade = atual
		ligado = not atual in nao_abrem


func precisa_provar(nome: String) -> bool:
	return prova and nome != escolhido()


func provar(nome: String) -> void:
	provados.append(nome)


func como_foi_a_prova() -> Prova:
	# O outro processo tambem comeca pelo padrao.
	if "Default" in nao_abrem or "Default" in nao_reabrem:
		return {Causa.OCUPADO: Prova.PADRAO_OCUPADO, Causa.SEM_PERMISSAO: Prova.PADRAO_SEM_PERMISSAO}.get(por_que, Prova.PADRAO_NAO_ABRE)
	if not provados[-1] in nao_abrem and not provados[-1] in nao_reabrem:
		return Prova.ABRE
	return {Causa.OCUPADO: Prova.OCUPADO, Causa.SEM_PERMISSAO: Prova.SEM_PERMISSAO}.get(por_que, Prova.NAO_ABRE)


func parar_a_prova() -> void:
	pass


func esperar_a_troca(_nome: String) -> void:
	pass


func soltar() -> void:
	if prova:
		escolher(PADRAO)


func causa() -> Causa:
	return por_que


func abrir_pagina(endereco: String) -> Error:
	paginas.append(endereco)
	return OK if pagina_abre else ERR_UNAVAILABLE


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
		if ligado and not som.is_empty():
			fila.append_array(som.slice(i * pedaco, (i + 1) * pedaco))
		_trava.unlock()
		var volta := 0
		while disponiveis() > 0 and volta < 2000:
			OS.delay_usec(500)
			volta += 1
	OS.delay_msec(10)
