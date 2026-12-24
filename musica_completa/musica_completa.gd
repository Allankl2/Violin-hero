extends Control
## Fim da musica sem perder: a porcentagem, Tocar de novo e Menu.

signal saiu
signal de_novo

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const PASTA := "res://musica_completa/desenho"
const CLARA := Color("efece4")
const MAIS_CLARA := Color("fffcf2")
const ESCURA := Color("101010")
## Centro da coluna da direita.
const MEIO := 1342.2
const TOCAR_DE_NOVO := Rect2(887, 614, 910, 178)
const MENU := Rect2(887, 837, 910, 132)

var porcentagem := 0

var _escolhas := Escolhas.new()


func _ready() -> void:
	for peca in ["fundo", "nevoa"]:
		add_child(Pecas.criar(PASTA, peca))
	# A luz passa da borda de cima do cenario, e numa tela mais alta isso aparecia.
	var quadro := Control.new()
	quadro.size = Vector2(1920, 1080)
	quadro.clip_contents = true
	quadro.mouse_filter = MOUSE_FILTER_IGNORE
	quadro.add_child(Pecas.criar(PASTA, "luz"))
	add_child(quadro)
	add_child(Pecas.criar(PASTA, "fantasminha"))
	_escrever("Música completa", MEIO, 172.9, 104.6, CLARA, 9.1)
	_escrever("%d%%" % porcentagem, MEIO, 482.3, 345.8, MAIS_CLARA, 13.6, Color.BLACK)
	_escrever("da música", MEIO, 577.8, 77.3, CLARA, 9.1)
	for peca in ["botoes", "teclas"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever("Tocar de novo", MEIO, 740.7, 104.6, Color("121212"))
	_escrever("Menu", MEIO, 934.3, 86.4, CLARA)
	_escrever("escolher", 1171.3, 1044.2, 43.2, CLARA, 9.1, ESCURA, Letra.Lado.ESQUERDA)
	_escrever("abrir", 1545.8, 1044.2, 43.2, CLARA, 9.1, ESCURA, Letra.Lado.ESQUERDA)
	add_child(_escolhas)
	_escolhas.por("Tocar de novo", TOCAR_DE_NOVO, Pecas.criar(PASTA, "anel_grande"))
	_escolhas.por("Menu", MENU, Pecas.criar(PASTA, "anel_menor"))
	_escolhas.apertou.connect(func(qual: int): (de_novo if qual == 0 else saiu).emit())
	_escolhas.escolher(0)


func _escrever(frase: String, x: float, y: float, tamanho: float, cor: Color, contorno := 0.0, cor_do_contorno := ESCURA, lado := Letra.Lado.MEIO) -> void:
	var l := Letra.criar(Vector2(x, y), tamanho, cor, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = cor_do_contorno
	add_child(l)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		saiu.emit()
