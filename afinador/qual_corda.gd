extends "res://afinador/quadro.gd"
## Primeira tela do afinador: qual corda afinar. Embaixo, a frequencia do que esta soando.

signal escolheu(corda: int)
signal saiu

const ENTRE_CARTOES := 468.6
const CARTAO := Rect2(36.4, 209.3, 441.2, 523.0)
const MENU := Rect2(31, 54, 334, 120)
## Onde o teclado comeca, como no desenho.
const COMECA_EM := 2
## Teclas de baixo: onde fica cada uma, e a palavra ao lado.
const DICAS := [["esquerda", 500.5], ["direita", 559.6, 632.4, "escolher"], ["enter", 849.9, 1006.9, "afinar"], ["esc", 1184.8, 1300.8, "voltar"]]
const DICAS_Y := 1012.3
const PASTA_DAS_TECLAS := "res://opcoes/desenho"

var _marcada := COMECA_EM
var _cartoes: Array[Array] = []  # [normal, escolhido, nome, hz]
var _anel: Node2D
var _ouvindo: Letra
var _agora: Letra


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_peca("escolher_topo")
	_escrever("Menu", 179.7, 136.5, 61.4)
	_escrever("Qual corda tu quer afinar?", 1135.2, 143.3, 81.9, CLARA, MEIO)
	for i in 4:
		var x := 257.1 + ENTRE_CARTOES * i
		_cartoes.append([_peca("cartao_" + NOMES[i]), _peca("cartao_%s_escolhida" % NOMES[i]),
				_escrever(Afinador.CORDAS[i].nome, x, 541.4, 163.8, CLARA, MEIO),
				_escrever(numero(hz_da_corda(i)) + " Hz", x, 668.8, 91.0, CLARA, MEIO)])
	_peca("ouvindo_agora")
	_peca("fantasminha_escuta")
	_ouvindo = _escrever("", 268.4, 900.9, 81.9)
	_agora = _escrever("", 1819.9, 923.6, 145.6, FORTE, DIREITA)
	for d in DICAS:
		var tecla := Pecas.criar(PASTA_DAS_TECLAS, "tecla_" + d[0])
		tecla.position = Vector2(d[1], DICAS_Y)
		add_child(tecla)
		if d.size() > 2:
			var dica := _escrever(d[3], d[2], 1051.0, 43.2)
			dica.contorno = 9.1
			dica.cor_do_contorno = ESCURA
	_anel = _peca("anel_cartao")
	for i in 4:
		var area := _botao("Corda " + Afinador.CORDAS[i].nome, Rect2(CARTAO.position + Vector2(ENTRE_CARTOES * i, 0), CARTAO.size), escolheu.emit.bind(i))
		area.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseMotion:
				_marcar(i))
	_botao("Menu", MENU, saiu.emit)
	_marcar(COMECA_EM)
	mostrar(0.0, "")


func marcada() -> int:
	return _marcada


## hz = 0: nao soa nada. O problema do microfone entra no lugar da frase.
func mostrar(hz: float, problema: String) -> void:
	_ouvindo.texto = "O que estou ouvindo agora" if problema.is_empty() else problema
	_agora.texto = "%d Hz" % roundi(hz) if hz > 0.0 else "--"


func teclar(evento: InputEvent) -> bool:
	if evento.is_action_pressed("ui_accept"):
		escolheu.emit(_marcada)
	elif evento.is_action_pressed("ui_left", true):
		_marcar(maxi(0, _marcada - 1))
	elif evento.is_action_pressed("ui_right", true):
		_marcar(mini(3, _marcada + 1))
	else:
		return false
	return true


func _marcar(qual: int) -> void:
	_marcada = qual
	_anel.position.x = ENTRE_CARTOES * (qual - COMECA_EM)
	for i in 4:
		var esta := i == qual
		_cartoes[i][0].visible = not esta
		_cartoes[i][1].visible = esta
		for letra in [_cartoes[i][2], _cartoes[i][3]]:
			letra.cor = TINTA if esta else CLARA
