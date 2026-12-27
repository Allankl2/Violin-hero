extends Control
## Opcoes: o que vai escrito na nota, quanto susto, e o som. Setas para cima e para baixo
## mudam de linha, para os lados escolhem, Enter marca ou abre, e Esc volta ao menu.

signal saiu
signal abriu_o_microfone
signal abriu_o_atraso

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const Barra := preload("res://opcoes/barra_de_som.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const Microfone := preload("res://microfone/microfone.gd")
const PASTA := "res://opcoes/desenho"
const CLARA := Color("efece4")
const MAIS_CLARA := Color("fffcf2")
const APAGADA := Color("b6b4af")
const TINTA := Color("121212")
const ESCURA := Color("101010")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA

## Na ordem dos botoes: as duas da nota, as tres do susto, o microfone e o atraso.
enum Botao { NUMERO, NOME, COMPLETO, LEVE, SEM_SUSTO, MICROFONE, ATRASO }

const NOTA := Rect2(386.7, 209.3, 718.9, 141.0)
const ENTRE_NOTAS := 778.0
const NOTAS: PackedStringArray = ["Número do dedo", "Nome da nota"]
const NOTAS_X: PackedFloat32Array = [746.2, 1524.2]
const SUSTO := Rect2(386.7, 386.7, 468.6, 414.0)
const ENTRE_SUSTOS := 514.2
const SUSTOS := [
	["Completo", "te pega e te engole"],
	["Leve", "chega perto, sem bote"],
	["Sem susto", "a plateia fica longe"],
]
const SUSTOS_X: PackedFloat32Array = [621.0, 1135.2, 1649.3]
const MICROFONE := Rect2(386.7, 828.1, 846.3, 154.7)
const ATRASO := Rect2(1264.8, 828.1, 618.8, 154.7)
## As teclas de baixo, com o lugar de cada uma, e o que elas dizem.
const TECLAS := [["cima", 324.4], ["baixo", 383.5], ["esquerda", 792.6], ["direita", 851.7], ["enter", 1142.0]]
const DICAS := [["mudar de linha", 456.3], ["escolher", 924.5], ["marcar ou abrir", 1299.0]]
## Com o anel no som, e o atraso ja medido, uma frase no lugar de parte delas.
const TROCOU := "Trocou de fone ou caixa? Meça de novo"
const TECLAS_DO_TROCOU := [["esquerda", 1278.9], ["direita", 1338.1], ["enter", 1628.4]]
const DICAS_DO_TROCOU := [["escolher", 1410.9], ["abrir", 1785.3]]
const BOTAO_MENU := Rect2(31, 54, 334, 120)
## Do comeco do nome ate um pouco antes da barrinha.
const NOME_DO_MICROFONE := 440.0

var opcoes: Opcoes
var microfone: Microfone
## Botao que vem escolhido.
var comeca_em := Botao.NUMERO

var _escolhas := Escolhas.new()
var _barra := Barra.criar(9, 982.7, 25.0, 15.9, 957.7, Vector2(30, 100))
var _nome_do_microfone: Letra
var _atraso: Letra
var _com_fone: Node2D
var _com_caixa: Node2D
## De cada botao de marcar: o cartao normal, o marcado e as letras.
var _cartoes: Array[Dictionary] = []
var _embaixo := Node2D.new()
var _embaixo_do_trocou := Node2D.new()
var _trava := TravaDeClique.new()


func _ready() -> void:
	if opcoes == null:
		opcoes = Opcoes.new()
	var fundo := Pecas.criar(PASTA, "fundo_opcoes")
	fundo.name = "fundo"
	add_child(fundo)
	for peca in ["nevoa_opcoes", "topo"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever("Menu", 179.7, 136.5, 61.4)
	_escrever("Opções", 1135.2, 143.3, 81.9, CLARA, MEIO)
	_escrever("Na nota", 68.2, 304.8, 75.1, CLARA, ESQUERDA, 9.1)
	_escrever("Susto", 68.2, 486.8, 75.1, CLARA, ESQUERDA, 9.1)
	_escrever("Som", 68.2, 923.6, 75.1, CLARA, ESQUERDA, 9.1)
	for i in NOTAS.size():
		_cartao("nota", ENTRE_NOTAS * i, [_escrever(NOTAS[i], NOTAS_X[i], 307.1, 77.3, CLARA, MEIO)])
		_escolhas.por(NOTAS[i], Rect2(NOTA.position + Vector2(ENTRE_NOTAS * i, 0), NOTA.size), _peca("anel_nota", ENTRE_NOTAS * i))
	for i in SUSTOS.size():
		var letras := [_escrever(SUSTOS[i][0], SUSTOS_X[i], 709.8, 75.1, CLARA, MEIO), _escrever(SUSTOS[i][1], SUSTOS_X[i], 773.5, 45.5, CLARA, MEIO)]
		_cartao("susto", ENTRE_SUSTOS * i, letras)
		add_child(_peca("retrato_" + ["completo", "leve", "sem_susto"][i]))
		_escolhas.por(SUSTOS[i][0], Rect2(SUSTO.position + Vector2(ENTRE_SUSTOS * i, 0), SUSTO.size), _peca("anel_susto", ENTRE_SUSTOS * i))
	add_child(_peca("microfone"))
	_escrever("Microfone", 523.2, 896.3, 70.5)
	_nome_do_microfone = _escrever("", 523.2, 955.5, 45.5, MAIS_CLARA)
	add_child(_barra)
	_escolhas.por("Microfone", MICROFONE, _peca("anel_microfone"))
	_com_fone = _peca("medir")
	_com_caixa = _peca("medir_caixa")
	add_child(_com_fone)
	add_child(_com_caixa)
	_escrever("Medir o atraso", 1405.9, 896.3, 61.4)
	_atraso = _escrever("", 1405.9, 955.5, 45.5, APAGADA)
	_escolhas.por("Medir o atraso", ATRASO, _peca("anel_medir"))
	for l in [[_embaixo, TECLAS, DICAS], [_embaixo_do_trocou, TECLAS_DO_TROCOU, DICAS_DO_TROCOU]]:
		add_child(l[0])
		for tecla in l[1]:
			l[0].add_child(_peca("tecla_" + tecla[0], tecla[1], 1012.3))
		for dica in l[2]:
			_escrever(dica[0], dica[1], 1051.0, 43.2, CLARA, ESQUERDA, 9.1).reparent(l[0], false)
	_escrever(TROCOU, 386.7, 1055.5, 54.6, MAIS_CLARA, ESQUERDA, 9.1).reparent(_embaixo_do_trocou, false)
	var menu := Escolhas.botao("Menu", BOTAO_MENU)
	menu.focus_mode = FOCUS_NONE
	menu.pressed.connect(saiu.emit)
	add_child(menu)
	add_child(_escolhas)
	_escolhas.apertou.connect(_apertou)
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	_marcar()
	_escolhas.escolher(comeca_em)
	add_child(_trava)


func _process(delta: float) -> void:
	_barra.mostrar(microfone.nivel(), delta)
	_escrever_o_som()


## O nome e sempre o de quem mexe a barrinha: se o escolhido foi desligado, o automatico ouve
## no lugar dele. A medida vale para estes aparelhos: ligar outro fone muda o texto.
func _escrever_o_som() -> void:
	var nome := Microfone.PADRAO if microfone.falta_o_escolhido() else microfone.escolhido()
	_nome_do_microfone.texto = "Automático" if nome == Microfone.PADRAO else Letra.caber(Microfone.partes_do_nome(nome)[0], 45.5, NOME_DO_MICROFONE)
	var atraso := microfone.opcoes.atraso(microfone.chave_do_atraso())
	var pela_caixa := atraso >= 0.0 and microfone.opcoes.usa_caixa()
	_com_fone.visible = not pela_caixa
	_com_caixa.visible = pela_caixa
	_atraso.texto = "ainda não medido" if atraso < 0.0 else "%s, %d ms" % ["caixa" if pela_caixa else "fone", roundi(atraso * 1000.0)]
	var trocou := atraso >= 0.0 and _escolhas.escolhido() >= Botao.MICROFONE
	_embaixo.visible = not trocou
	_embaixo_do_trocou.visible = trocou


func _apertou(qual: Botao) -> void:
	if qual <= Botao.NOME:
		opcoes.guardar_nota((qual - Botao.NUMERO) as Opcoes.Nota)
	elif qual <= Botao.SEM_SUSTO:
		opcoes.guardar_susto((qual - Botao.COMPLETO) as Opcoes.Susto)
	elif qual == Botao.MICROFONE:
		abriu_o_microfone.emit()
		return
	else:
		abriu_o_atraso.emit()
		return
	_marcar()


## Pinta os marcados. Ao mudar de linha, a seta cai no que esta marcado nela.
func _marcar() -> void:
	var nota: int = Botao.NUMERO + opcoes.nota()
	var susto: int = Botao.COMPLETO + opcoes.susto()
	for i in _cartoes.size():
		var marcado := i == nota or i == susto
		_cartoes[i].normal.visible = not marcado
		_cartoes[i].marcado.visible = marcado
		for letra in _cartoes[i].letras:
			letra.cor = TINTA if marcado else CLARA
	for i in [Botao.NUMERO, Botao.NOME]:
		_escolhas.vizinhos(i, i, susto, Botao.NUMERO, Botao.NOME)
	for i in [Botao.COMPLETO, Botao.LEVE, Botao.SEM_SUSTO]:
		_escolhas.vizinhos(i, nota, Botao.MICROFONE, maxi(i - 1, Botao.COMPLETO), mini(i + 1, Botao.SEM_SUSTO))
	for i in [Botao.MICROFONE, Botao.ATRASO]:
		_escolhas.vizinhos(i, susto, i, Botao.MICROFONE, Botao.ATRASO)


func _cartao(qual: String, x: float, letras: Array) -> void:
	var c := {"normal": _peca(qual + ("_normal"), x), "marcado": _peca(qual + ("_marcada" if qual == "nota" else "_marcado"), x), "letras": letras}
	for no in [c.normal, c.marcado]:
		add_child(no)
		# As letras ja estao na tela, e ficam por cima.
		move_child(no, letras[0].get_index())
	_cartoes.append(c)


func _peca(nome: String, x := 0.0, y := 0.0) -> Node2D:
	var no := Pecas.criar(PASTA, nome)
	no.position = Vector2(x, y)
	return no


func _escrever(frase: String, x: float, y: float, tamanho: float, cor := CLARA, lado := ESQUERDA, contorno := 0.0) -> Letra:
	var l: Letra = Letra.criar(Vector2(x, y), tamanho, cor, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = ESCURA
	add_child(l)
	return l


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		saiu.emit()
