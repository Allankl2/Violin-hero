extends "res://pausa/aviso.gd"
## A musica, ou a medida do atraso, parou porque o jogo nao tem microfone. Volta sozinha quando ele voltar.
## O botao resolve daqui mesmo: abre a pagina do Windows, ou a lista de microfones por cima da tela que
## tem este aviso. Quando a musica ou a medida segue, quem sabe e a tela.

signal saiu
## A lista saiu. O aviso segue escondido, ate a tela dizer.
signal fechou_a_lista

const Escolhas := preload("res://desenho/escolhas.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Lista := preload("res://opcoes/tela_do_microfone.tscn")
const Motivo := Microfone.Motivo
const TEXTO_X := 586.9
## Titulo, o que fazer e o botao que resolve, com a peca dele.
const POR_MOTIVO := {
	Motivo.SEM_PERMISSAO: ["O Windows não deixou", "O jogo está sem permissão.", "Permita e ele volta sozinho", "abrir_permissao", "Abrir a permissão"],
	Motivo.OCUPADO: ["Microfone ocupado", "Outro programa está usando ele.", "Feche e o jogo volta sozinho", ""],
	Motivo.NAO_ABRIU: ["O microfone não abriu", "Escolha outro como padrão no som", "do Windows e o jogo volta sozinho", "abrir_som", "Abrir o som do Windows"],
	Motivo.ESTE_OCUPADO: ["Microfone ocupado", "Outro programa está usando ele.", "Feche e o jogo volta sozinho", ""],
	Motivo.ESTE_NAO_ABRIU: ["O microfone não abriu", "Escolha outro na lista do jogo", "e a música volta desta nota", "escolher_outro", "Escolher outro"],
}
## Onde fica cada botao, onde comeca o texto dele, e quanto o Menu anda para o lado por causa dele.
const BOTOES := {
	"abrir_permissao": [Rect2(346.9, 900.9, 771.2, 136.5), 558.5, 401.6],
	"abrir_som": [Rect2(271.8, 900.9, 921.4, 136.5), 483.4, 476.6],
	"escolher_outro": [Rect2(391.3, 900.9, 682.5, 136.5), 602.8, 357.2],
}
const MENU := Rect2(687, 910, 546, 132)
const MENU_DO_MOTIVO := Rect2(748.4, 900.9, 423.2, 136.5)
const ESPERA := "A música espera. Nada conta como erro."
const ANTES := "A música só começa quando ele abrir."
## Antes da primeira nota, com outro na lista.
const COMECA := "e a música começa"
const ANTES_COM_OUTRO := "A música só começa com um que abra."
## Na medida do atraso: a musica ainda nao espera, e os bipes recomecam.
const VOLTE := "e volte para medir"
const DO_ZERO := "Depois é medir de novo, do zero."
## Um Enter ou clique que ja vinha a caminho nao abre o Windows: conta desde que o botao entrou, ou
## mudou de lugar, no lugar do Menu.
const TRAVA_S := 0.3
## O aviso espera o jogo descobrir o motivo, ate este tempo: aparece ja com o texto certo.
const DESCOBRE_S := 1.5
## Abrir o microfone pode congelar a tela. Um quadro comprido nao gasta a trava.
const QUADRO_NO_MAXIMO_S := 0.05

var microfone: Microfone
## O aviso e o da tela que mede o atraso: a lista volta para la, e nao para a musica.
var na_medida := false
## "Qual microfone?", aberta por cima da tela.
var lista: Control
## Se da para abrir as paginas do Windows daqui. Se uma nao abre, o botao sai.
var abre_o_windows := Microfone.tem_paginas_do_sistema()
## O jogo estava medindo o atraso.
var para_medir := false
## Para onde o Esc leva: Menu ou Opções.
var esc_leva := "Menu"

var _geral := Node2D.new()
var _cartao := Node2D.new()
var _menu: Button
var _abrir: Button
var _espera_do_geral := _escrever(ESPERA, 627.9, 741.6, 61.4, APAGADA, ESQUERDA)
var _menu_do_geral := {}
var _mostrando := []
var _motivo := Motivo.OUTRO
var _botao_ha := 0.0


func _init() -> void:
	super()
	_escurecer(0.66)
	_por(_geral, [_peca("sem_microfone"), _escrever("Sem microfone", 627.9, 373.1, 136.5, FORTE, ESQUERDA),
		_escrever("Ligue o microfone ou tire do mudo", 627.9, 500.5, 77.3, CLARA, ESQUERDA), _escrever("e o jogo volta sozinho", 627.9, 596.0, 77.3, CLARA, ESQUERDA),
		_espera_do_geral])
	for m in [["Menu", "menu", 907.7], ["Opções", "menu_opcoes", 880.4]]:
		_menu_do_geral[m[0]] = [_peca(m[1]), _escrever(m[0], m[2], 996.4, 63.7, CLARA, ESQUERDA)]
		_por(_geral, _menu_do_geral[m[0]])
	add_child(_geral)
	add_child(_cartao)
	_menu = _botao("Menu", saiu.emit)
	_abrir = _botao("Resolver", _resolver)


func _process(delta: float) -> void:
	_botao_ha = _botao_ha + minf(delta, QUADRO_NO_MAXIMO_S) if visible and _abrir.visible else 0.0


## sem_ouvir_ha: ha quanto tempo o microfone falhou. O motivo pode mudar no meio da espera. Abrindo de
## novo, ainda vale o de antes.
func dizer(sem_ouvir_ha: float, antes := false) -> void:
	if visible and microfone.estado == Microfone.Estado.LIGANDO:
		return
	var motivo := microfone.motivo()
	if not microfone.sabe_o_motivo():
		if sem_ouvir_ha < DESCOBRE_S:
			return
		motivo = Motivo.NAO_ABRIU if microfone.nome_atual() == Microfone.PADRAO else Motivo.ESTE_NAO_ABRIU
	mostrar(motivo, antes)


## antes: a primeira nota ainda nao passou. Pode chamar a cada quadro: so refaz o que mudou.
func mostrar(motivo: Motivo, antes := false) -> void:
	show()
	var agora := [motivo, antes, abre_o_windows, para_medir, esc_leva]
	if _mostrando == agora:
		return
	_mostrando = agora
	var onde_estava := _abrir.get_rect()
	_motivo = motivo
	_geral.visible = motivo == Motivo.OUTRO
	_espera_do_geral.texto = DO_ZERO if para_medir else ESPERA
	for qual in _menu_do_geral:
		for no in _menu_do_geral[qual]:
			no.visible = qual == esc_leva
	for filho in _cartao.get_children():
		_cartao.remove_child(filho)
		filho.queue_free()
	var anda := _por_o_cartao(POR_MOTIVO[motivo], antes) if not _geral.visible else 0.0
	_abrir.visible = anda > 0.0
	if _abrir.get_rect() != onde_estava:
		_botao_ha = 0.0
	_onde(_menu, MENU if _geral.visible else Rect2(MENU_DO_MOTIVO.position + Vector2(anda, 0), MENU_DO_MOTIVO.size))


## Devolve quanto o Menu andou para o lado, para caber o outro botao.
func _por_o_cartao(diz: Array, antes: bool) -> float:
	var na_lista := _motivo == Motivo.ESTE_NAO_ABRIU
	var volta: String = diz[2]
	var espera := ESPERA
	if para_medir:
		volta = VOLTE if na_lista else volta
		espera = DO_ZERO
	elif antes:
		volta = COMECA if na_lista else volta
		espera = ANTES_COM_OUTRO if na_lista else ANTES
	_por(_cartao, [_peca("cartao_do_motivo"), _escrever(diz[0], TEXTO_X, 345.8, 127.4, FORTE, ESQUERDA),
		_escrever(diz[1], TEXTO_X, 477.7, 79.6, CLARA, ESQUERDA), _escrever(volta, TEXTO_X, 577.8, 79.6, CLARA, ESQUERDA),
		_escrever(espera, TEXTO_X, 737.1, 66.0, CLARA, ESQUERDA)])
	var anda := 0.0
	if (abre_o_windows or na_lista) and not diz[3].is_empty():
		var botao: Array = BOTOES[diz[3]]
		anda = botao[2]
		_onde(_abrir, botao[0])
		_por(_cartao, [_peca(diz[3]), _escrever(diz[4], botao[1], 989.6, 63.7, CLARA, ESQUERDA)])
	var menu := _peca("menu_do_motivo")
	menu.position.x += anda
	_por(_cartao, [menu, _escrever(esc_leva, 946.4 + anda, 989.6, 63.7, CLARA, ESQUERDA)])
	return anda


func _resolver() -> void:
	if _botao_ha < TRAVA_S:
		return
	if _motivo == Motivo.ESTE_NAO_ABRIU:
		_abrir_a_lista()
	else:
		_abrir_o_windows()


func _abrir_o_windows() -> void:
	var abriu := microfone.abrir_permissoes_do_sistema() if _motivo == Motivo.SEM_PERMISSAO else microfone.abrir_som_do_sistema()
	if abriu != OK:
		abre_o_windows = false


func _abrir_a_lista() -> void:
	hide()
	lista = Lista.instantiate()
	lista.microfone = microfone
	lista.na_medida = na_medida
	lista.na_musica = not na_medida
	lista.saiu.connect(_fechar_a_lista)
	get_parent().add_child(lista)


func _fechar_a_lista() -> void:
	# O Esc ou o Enter que fechou a lista nao vale tambem na tela.
	get_viewport().set_input_as_handled()
	lista.get_parent().remove_child(lista)
	lista.queue_free()
	lista = null
	fechou_a_lista.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if visible and _abrir.visible and evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_resolver()


func _botao(nome: String, acao: Callable) -> Button:
	var b := Escolhas.botao(nome, MENU)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	add_child(b)
	return b


static func _onde(botao: Button, onde: Rect2) -> void:
	botao.position = onde.position
	botao.size = onde.size


static func _por(dentro_de: Node, nos: Array) -> void:
	for no in nos:
		if no.get_parent():
			no.get_parent().remove_child(no)
		dentro_de.add_child(no)
