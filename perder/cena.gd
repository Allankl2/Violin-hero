extends Node2D
## O que o bote e a cortina tem em comum: camadas que andam pelos tempos do design e, no fim,
## a porcentagem com os botoes. Os tempos estao em desenho/tempos.json, um quadro por linha:
## segundo, x, y, escala e opacidade, em linha reta de um para o outro.

const Pecas := preload("res://desenho/pecas.gd")
const FimDaCena := preload("res://perder/fim_da_cena.gd")
const PASTA := "res://perder/desenho"
const QUADRO := Vector2(1920, 1080)

var dura := 0.0
var fim: FimDaCena
var _quadros: Dictionary
var _pontos: Dictionary


func _init(qual: String) -> void:
	var tempos: Dictionary = (load(PASTA + "/tempos.json") as JSON).data
	_quadros = tempos[qual]
	_pontos = tempos.pontos
	dura = _quadros.dura
	hide()


## Uma peca que cresce na tela: o ponto de encaixe dela fica na origem do no, e a imagem tem o
## dobro do tamanho do desenho.
func _solta(nome: String, imagem := nome) -> Node2D:
	var no := Node2D.new()
	no.name = nome
	var s := Sprite2D.new()
	s.texture = load("%s/%s.png" % [PASTA, imagem])
	s.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.offset = -Vector2(_pontos[imagem][0], _pontos[imagem][1])
	s.scale = Vector2(0.5, 0.5)
	no.add_child(s)
	return no


## Numa tela mais alta que 16:9, esconde o que passa de cima e de baixo do quadro.
func _por_beiras() -> void:
	var cor: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	for y in [-QUADRO.y, QUADRO.y]:
		add_child(tampa(Rect2(-QUADRO.x, y, QUADRO.x * 3, QUADRO.y), cor))


static func tampa(onde: Rect2, cor: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = onde.position
	r.size = onde.size
	r.color = cor
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Poe a camada no lugar dela neste segundo.
func _mover(no: CanvasItem, camada: String, t: float) -> void:
	var q := em(_quadros[camada], t)
	no.visible = q[3] > 0.0
	# Num grupo a transparencia e do conjunto, e nao de cada peca.
	if no is CanvasGroup:
		no.self_modulate.a = q[3]
	else:
		no.modulate.a = q[3]
	if no is Node2D:
		no.position = Vector2(q[0], q[1])
		no.scale = Vector2.ONE * q[2]


## x, y, escala e opacidade no segundo t.
static func em(quadros: Array, t: float) -> Array:
	var antes: Array = quadros[0]
	for depois: Array in quadros:
		if t < depois[0]:
			var quanto: float = clampf((t - antes[0]) / (depois[0] - antes[0]), 0.0, 1.0) if depois != antes else 0.0
			return range(1, 5).map(func(i: int) -> float: return lerpf(antes[i], depois[i], quanto))
		antes = depois
	return antes.slice(1)
