extends Node
## Ve se um microfone abre, num outro processo do jogo, sem janela. Diz pelo codigo de saida.
##
## No Windows, o Godot 4.7.2 so passa de um microfone para outro com o de agora aberto. Se o
## novo nao abre, ele fica preso nele, e nenhum outro liga ate o jogo fechar. Aqui, quem
## fica preso e este processo, e nao o jogo.

const Entrada := preload("res://microfone/entrada_do_computador.gd")
const NO_MAXIMO_MS := 4000
## Logo depois da troca ainda pode sobrar som do microfone de antes.
const SOBRA_MS := 300

var entrada = Entrada.new()

var _nome: String
var _chegou_em := -1
var _comecou := Time.get_ticks_msec()


func _init(nome: String) -> void:
	_nome = nome


## O microfone pedido na linha de comando, ou vazio quando e o jogo de sempre.
static func pedido() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(Entrada.PEDIDO_DE_PROVA):
			return a.trim_prefix(Entrada.PEDIDO_DE_PROVA)
	return ""


func _ready() -> void:
	entrada.escolher(_nome)
	# Aqui o Godot ainda abre o padrao do Windows.
	if entrada.ligar() != OK:
		get_tree().quit(Entrada.SAIU_PADRAO_NAO_ABRE)


func _process(_delta: float) -> void:
	var saida := conferir(Time.get_ticks_msec() - _comecou)
	if saida != 0:
		entrada.desligar()
		get_tree().quit(saida)


## Abriu quando chega som deste microfone, mesmo que seja silencio. Zero: ainda nao sabe.
func conferir(agora_ms: int) -> int:
	var chegaram: int = entrada.disponiveis()
	entrada.ler(chegaram)
	if _chegou_em < 0:
		if entrada.escolhido() == _nome:
			_chegou_em = agora_ms
		else:
			# O Godot recem-aberto, no Linux, as vezes ignora a primeira troca.
			entrada.escolher(_nome)
	if _chegou_em >= 0 and agora_ms - _chegou_em > SOBRA_MS and chegaram > 0:
		return Entrada.SAIU_ABRE
	return Entrada.SAIU_NAO_ABRE if agora_ms > NO_MAXIMO_MS else 0
