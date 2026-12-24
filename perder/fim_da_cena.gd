extends CanvasGroup
## A porcentagem, tentar de novo e Menu. Aparece aos poucos, e os botoes so valem depois.

signal saiu
signal de_novo

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const PASTA := "res://perder/desenho"
const CLARA := Color("efece4")
const MEIO := 960.0
const DE_NOVO := Rect2(436.8, 568.7, 1046.4, 191.1)
const MENU := Rect2(436.8, 809.9, 1046.4, 141.0)

## Os botoes ja valem.
var aberto := false

var _numero := Letra.criar(Vector2(MEIO, 409.5), 359.4, Color("fffcf2"), Letra.Lado.MEIO)
var _anel := Pecas.criar(PASTA, "anel_grande")
var _nome: String


## nome: o do primeiro botao. mancha: a tela final do susto completo.
func _init(nome: String, mancha: bool) -> void:
	_nome = nome
	hide()
	if mancha:
		add_child(Pecas.criar(PASTA, "mancha"))
	_numero.contorno = 13.6
	add_child(_numero)
	_escrever("da música", MEIO, 514.1, 86.4, CLARA, 9.1, Color.BLACK)
	for peca in ["botoes", "teclas"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever(nome, 1014.6, 702.0, 104.6, Color("121212"))
	_escrever("Menu", MEIO, 913.1, 91.0, CLARA)
	_escrever("escolher", 789.2, 1021.4, 43.2, CLARA, 9.1, Color("101010"), Letra.Lado.ESQUERDA)
	_escrever("abrir", 1163.6, 1021.4, 43.2, CLARA, 9.1, Color("101010"), Letra.Lado.ESQUERDA)
	add_child(_anel)


func dizer(porcentagem: int) -> void:
	_numero.texto = "%d%%" % porcentagem


## Todos os algarismos, para nenhum ser desenhado pela primeira vez no fim da cena.
func aquecer() -> void:
	show()
	_numero.texto = "0123456789%"


## Liga os botoes, com tentar de novo escolhido.
func abrir() -> void:
	aberto = true
	_anel.hide()
	var escolhas := Escolhas.new()
	add_child(escolhas)
	escolhas.por(_nome, DE_NOVO, Pecas.criar(PASTA, "anel_grande"))
	escolhas.por("Menu", MENU, Pecas.criar(PASTA, "anel_menor"))
	escolhas.apertou.connect(func(qual: int): (de_novo if qual == 0 else saiu).emit())
	escolhas.escolher(0)


func _escrever(frase: String, x: float, y: float, tamanho: float, cor: Color, contorno := 0.0, cor_do_contorno := Color.BLACK, lado := Letra.Lado.MEIO) -> void:
	var l := Letra.criar(Vector2(x, y), tamanho, cor, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = cor_do_contorno
	add_child(l)
