extends Node
## Ve se um microfone abre, num outro processo do jogo, sem janela. Diz pelo codigo de saida.
##
## No Windows, o Godot 4.7.2 so passa de um microfone para outro com o de agora aberto. Se o
## novo nao abre, ele fica preso nele, e nenhum outro liga ate o jogo fechar. Aqui, quem
## fica preso e este processo, e nao o jogo.

const Entrada := preload("res://microfone/entrada_do_computador.gd")
## So para o caso de o Godot nunca passar para o microfone. Nao diz nada sobre ele.
const NO_MAXIMO_MS := 10_000

var entrada = Entrada.new()

var _nome: String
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
		get_tree().quit(saida_do_padrao(entrada.causa()))


static func saida_do_padrao(causa: Entrada.Causa) -> int:
	return {
		Entrada.Causa.OCUPADO: Entrada.SAIU_PADRAO_OCUPADO, Entrada.Causa.SEM_PERMISSAO: Entrada.SAIU_PADRAO_SEM_PERMISSAO,
	}.get(causa, Entrada.SAIU_PADRAO_NAO_ABRE)


func _process(_delta: float) -> void:
	var saida := conferir(Time.get_ticks_msec() - _comecou)
	if saida != 0:
		entrada.desligar()
		get_tree().quit(saida)


## Zero: ainda nao sabe. Nao espera chegar som, porque num computador lento um microfone bom
## demora. Quando o Godot ja passou para este, abrir outra vez diz na hora se ele abre.
func conferir(agora_ms: int) -> int:
	if entrada.escolhido() == _nome:
		entrada.desligar()
		if entrada.ligar() == OK:
			return Entrada.SAIU_ABRE
		return {
			Entrada.Causa.OCUPADO: Entrada.SAIU_OCUPADO, Entrada.Causa.SEM_PERMISSAO: Entrada.SAIU_SEM_PERMISSAO,
		}.get(entrada.causa(), Entrada.SAIU_NAO_ABRE)
	# O Godot recem-aberto, no Linux, as vezes ignora a primeira troca.
	entrada.escolher(_nome)
	return Entrada.SAIU_SEM_SABER if agora_ms > NO_MAXIMO_MS else 0
