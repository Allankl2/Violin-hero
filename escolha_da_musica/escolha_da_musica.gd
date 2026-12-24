extends Control
## Escolha da musica: tres cartazes com a cara de quem ouve do trono. Setas para os lados
## escolhem, Enter ou um clique no cartaz toca, e Esc volta ao menu.

signal saiu
signal escolheu(pasta_da_musica: String)

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const PASTA := "res://escolha_da_musica/desenho"
const CLARA := Color("efece4")
const ESCURA := Color("101010")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA

## A pasta em res://musicas e o nome em duas linhas, na ordem dos cartazes.
const MUSICAS: Array[Dictionary] = [
	{"pasta": "estrelinha", "nome": ["Brilha, Brilha,", "Estrelinha"]},
	{"pasta": "ode_a_alegria", "nome": ["Ode à", "Alegria"]},
	{"pasta": "frere_jacques", "nome": ["Frère", "Jacques"]},
]
const CARTAZ := Rect2(86, 209, 555, 760)
const ENTRE_CARTAZES := 596.0
## Janela do retrato, dentro do cartaz.
const RETRATO := Rect2(21, 21, 514, 427)
const BOTAO_MENU := Rect2(31, 54, 334, 120)

## Pasta da musica que vem escolhida. Sem ela, a primeira.
var ultima := ""
var _escolhas := Escolhas.new()


func _ready() -> void:
	for peca in ["fundo", "nevoa", "topo", "chama"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever("Menu", Vector2(179.7, 136.5), 61.4, ESQUERDA)
	_escrever("Escolha a música", Vector2(978.2, 143.3), 81.9, MEIO)
	# As tres de agora sao de iniciante.
	_escrever("Iniciante", Vector2(1642.5, 136.5), 56.9, ESQUERDA)
	_escolhas.deitado = true
	for i in MUSICAS.size():
		_cartaz(i)
	add_child(Pecas.criar(PASTA, "teclas"))
	_escrever("escolher", Vector2(789.2, 1044.2), 43.2, ESQUERDA, 9.1)
	_escrever("tocar", Vector2(1163.6, 1044.2), 43.2, ESQUERDA, 9.1)
	var menu := Escolhas.botao("Menu", BOTAO_MENU)
	menu.focus_mode = FOCUS_NONE
	menu.pressed.connect(saiu.emit)
	add_child(menu)
	add_child(_escolhas)
	_escolhas.apertou.connect(func(qual: int): escolheu.emit("res://musicas/" + MUSICAS[qual].pasta))
	_escolhas.escolher(maxi(0, MUSICAS.find_custom(func(m): return m.pasta == ultima)))


func _cartaz(qual: int) -> void:
	var m := MUSICAS[qual]
	var lugar := Rect2(CARTAZ.position + Vector2(ENTRE_CARTAZES * qual, 0), CARTAZ.size)
	add_child(Pecas.criar(PASTA, "cartaz_" + m.pasta))
	var janela := Control.new()
	janela.position = lugar.position + RETRATO.position
	janela.size = RETRATO.size
	janela.clip_contents = true
	janela.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(janela)
	var retrato := Pecas.criar(PASTA, "retrato_" + m.pasta)
	retrato.position = -janela.position
	janela.add_child(retrato)
	_por_no_cartaz("cantos", qual)
	for linha in 2:
		_escrever(m.nome[linha], Vector2(364.0 + ENTRE_CARTAZES * qual, [737.1, 816.7][linha]), 81.9, MEIO)
	_por_no_cartaz("icone_tocar", qual)
	var anel := Pecas.criar(PASTA, "anel")
	anel.position.x = ENTRE_CARTAZES * qual
	_escolhas.por(" ".join(m.nome), lugar, anel)


## Peca igual nos tres, desenhada no lugar do primeiro.
func _por_no_cartaz(peca: String, qual: int) -> void:
	var no := Pecas.criar(PASTA, peca)
	no.position.x = ENTRE_CARTAZES * qual
	add_child(no)


func _escrever(frase: String, onde: Vector2, tamanho: float, lado: Letra.Lado, contorno := 0.0) -> void:
	var l := Letra.criar(onde, tamanho, CLARA, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = ESCURA
	add_child(l)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		saiu.emit()
