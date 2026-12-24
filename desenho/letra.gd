extends Node2D
## Texto com a letra do design (Germania One, engrossada como no design), colocado pela
## linha de base, igual ao desenho. Medidas em pontos de uma tela de 1920 x 1080.

const FONTE := preload("res://desenho/fonte/germania_one.woff2")
## O design engrossa a letra em 1/32 do tamanho.
const GROSSURA := 0.5
## Tamanho em que as larguras sao medidas, grande para nao arredondar.
const MEDIDA := 1000

enum Lado { ESQUERDA, MEIO, DIREITA }

var texto := "":
	set(v):
		if v != texto:
			texto = v
			queue_redraw()
var cor := Color.WHITE:
	set(v):
		if v != cor:
			cor = v
			queue_redraw()
var tamanho := 40.0
var lado := Lado.ESQUERDA
## Contorno por fora da letra. Zero = sem contorno.
var contorno := 0
var cor_do_contorno := Color.BLACK

static var _fonte: FontVariation


static func criar(onde: Vector2, tamanho_: float, cor_: Color, lado_ := Lado.ESQUERDA) -> Node2D:
	var l: Node2D = load("res://desenho/letra.gd").new()
	l.position = onde
	l.tamanho = tamanho_
	l.cor = cor_
	l.lado = lado_
	return l


static func fonte() -> FontVariation:
	if _fonte == null:
		_fonte = FontVariation.new()
		_fonte.base_font = FONTE
		_fonte.variation_embolden = GROSSURA
	return _fonte


func largura() -> float:
	return _ate(texto.length())


## Largura do comeco do texto, com "quantas" letras. Medida na letra normal: engrossar
## no Godot tambem afasta as letras, e no design nao.
func _ate(quantas: int) -> float:
	return FONTE.get_string_size(texto.left(quantas), HORIZONTAL_ALIGNMENT_LEFT, -1, MEDIDA).x * tamanho / MEDIDA


func _draw() -> void:
	# Engrossar empurra a letra para cima e para a direita. Aqui ela volta.
	var volta := tamanho * GROSSURA / 32.0
	var x := -volta
	if lado == Lado.MEIO:
		x -= largura() / 2.0
	elif lado == Lado.DIREITA:
		x -= largura()
	var inteiro := maxi(1, roundi(tamanho))
	var escala := Vector2.ONE * tamanho / inteiro
	for vez in (["contorno", "letra"] if contorno > 0 else ["letra"]):
		for i in texto.length():
			draw_set_transform(Vector2(x + _ate(i), volta), 0.0, escala)
			if vez == "contorno":
				draw_char_outline(fonte(), Vector2.ZERO, texto[i], inteiro, contorno, cor_do_contorno)
			else:
				draw_char(fonte(), Vector2.ZERO, texto[i], inteiro, cor)
