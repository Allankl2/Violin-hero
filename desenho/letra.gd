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


func _draw() -> void:
	escrever(self, Transform2D.IDENTITY, texto, tamanho, cor, lado)


## Escreve dentro do _draw de outro desenho. "onde" leva a linha de base para o lugar.
static func escrever(alvo: CanvasItem, onde: Transform2D, frase: String, tamanho_: float, cor_: Color, lado_ := Lado.MEIO) -> void:
	# Engrossar empurra a letra para cima e para a direita. Aqui ela volta.
	var volta := tamanho_ * GROSSURA / 32.0
	var x := -volta
	if lado_ == Lado.MEIO:
		x -= _largura(frase, tamanho_) / 2.0
	elif lado_ == Lado.DIREITA:
		x -= _largura(frase, tamanho_)
	var inteiro := maxi(1, roundi(tamanho_))
	for i in frase.length():
		var letra := Transform2D(0.0, Vector2.ONE * tamanho_ / inteiro, 0.0, Vector2(x + _largura(frase.left(i), tamanho_), volta))
		alvo.draw_set_transform_matrix(onde * letra)
		alvo.draw_char(fonte(), Vector2.ZERO, frase[i], inteiro, cor_)
	alvo.draw_set_transform_matrix(Transform2D.IDENTITY)


## Largura medida na letra normal: engrossar no Godot tambem afasta as letras, e no
## design nao.
static func _largura(frase: String, tamanho_: float) -> float:
	return FONTE.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, MEDIDA).x * tamanho_ / MEDIDA
