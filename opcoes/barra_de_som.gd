extends Node2D
## A barrinha de entrada do microfone, de -60 a -6 decibeis. Sobe na hora e desce em 0,2 s.

const APAGADA := Color("3d3d3c")
const ACESA := Color("efece4")
const DESCE_S := 0.2
## Segura o ponto mais alto por este tempo, para nenhuma barra piscar mais de 3 vezes por
## segundo.
const SEGURA_S := 1.0 / 3.0

var quantas := 10
var cor_apagada := APAGADA
var primeira_x := 0.0
var passo := 0.0
var largura := 0.0
var pe := 0.0
## Da primeira e da ultima.
var alturas := Vector2.ZERO
var acesas := 0

var _valor := 0.0
var _segura := 0.0
var _estilo := StyleBoxFlat.new()


static func criar(quantas_: int, primeira_x_: float, passo_: float, largura_: float, pe_: float, alturas_: Vector2) -> Node2D:
	var b: Node2D = load("res://opcoes/barra_de_som.gd").new()
	b.quantas = quantas_
	b.primeira_x = primeira_x_
	b.passo = passo_
	b.largura = largura_
	b.pe = pe_
	b.alturas = alturas_
	b._estilo.set_corner_radius_all(roundi(minf(6.8, largura_ / 4.0)))
	return b


## nivel vai de 0 a 1. Veja nivel() em microfone.gd.
func mostrar(nivel: float, delta: float) -> void:
	if nivel >= _valor:
		_valor = nivel
		_segura = SEGURA_S
	elif _segura > 0.0:
		_segura -= delta
	else:
		_valor = maxf(nivel, _valor - delta / DESCE_S)
	var novas := 0 if _valor <= 0.0 else mini(quantas, 1 + floori(_valor * (quantas - 1) + 1e-6))
	if novas != acesas:
		acesas = novas
		queue_redraw()


func zerar() -> void:
	_valor = 0.0
	_segura = 0.0
	mostrar(0.0, 0.0)


func _draw() -> void:
	for i in quantas:
		var alto := lerpf(alturas.x, alturas.y, i / (quantas - 1.0))
		_estilo.bg_color = ACESA if i < acesas else cor_apagada
		draw_style_box(_estilo, Rect2(primeira_x + passo * i, pe - alto, largura, alto))
