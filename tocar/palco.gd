extends Node2D
## O teatro atras da esteira: o palco, os candelabros, quem esta no trono e a plateia. Fica mais
## escuro e vermelho quando a barra da plateia desce.

const Pecas := preload("res://desenho/pecas.gd")
const Plateia := preload("res://tocar/plateia.gd")

const PASTA := "res://tocar/desenho"
const QUADRO := Vector2(1920, 1080)
const CARAS: PackedStringArray = ["trono_ouvindo", "trono_gostou", "trono_nao_gostou", "trono_quase"]
## Para longe, perto e quase: o escuro no palco, a luz vermelha e as velas acesas em cada candelabro.
const ESCURO := [0.1, 0.42, 0.66]
const VERMELHO := [0.0, 0.4, 1.0]
const VELAS := [3, 2, 0]
## A luz baixa uma vez no meio da troca de nivel, e volta. Nao pisca.
const BAIXA_NA_TROCA := 0.62
const NEGRO := Color("070707")
const NA_VOLTA := 0.5
const PERIGO_X := [330.0, 1590.0]
const PERIGO_Y := 430.0
const PERIGO_RAIO := 760.0
const PERIGO := [Color(179 / 255.0, 19 / 255.0, 27 / 255.0, 0.8), Color(92 / 255.0, 10 / 255.0, 16 / 255.0, 0.55), Color(92 / 255.0, 10 / 255.0, 16 / 255.0, 0.0)]

## A do palco vazio, quando a cortina fecha, segue no mesmo ponto desta.
var nevoa: Node2D
var plateia := Plateia.new()
var cara := "trono_ouvindo":
	set(v):
		cara = v
		for c in _caras:
			_caras[c].visible = c == v
## Na contagem para voltar, so o teatro escurece: a esteira e a partitura ficam acesas.
var apagado := false:
	set(v):
		apagado = v
		_sombra.visible = v

var _escuro := _tampa(NEGRO)
var _perigo: Array[TextureRect] = []
var _velas: Array[Node2D] = []
var _fumacas: Array[Node2D] = []
var _caras := {}
var _baixa := _tampa(Color("050506"))
var _sombra := _tampa(Color(NEGRO, NA_VOLTA))


## trono: comeco do nome das pecas de quem esta nele.
func _init(trono: String) -> void:
	add_child(Pecas.criar(PASTA, "fundo"))
	nevoa = Pecas.criar(PASTA, "nevoa")
	add_child(nevoa)
	add_child(_escuro)
	var luz := _luz_do_perigo()
	for x in PERIGO_X:
		var no := TextureRect.new()
		no.texture = luz
		no.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		no.position = Vector2(x, PERIGO_Y) - Vector2.ONE * PERIGO_RAIO
		no.size = Vector2.ONE * PERIGO_RAIO * 2.0
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(no)
		_perigo.append(no)
	add_child(Pecas.criar(PASTA, "candelabros"))
	for i in VELAS[0]:
		_velas.append(Pecas.criar(PASTA, "vela_%d" % i))
		_fumacas.append(Pecas.criar(PASTA, "fumaca_%d" % i))
		add_child(_velas[i])
		add_child(_fumacas[i])
	add_child(Pecas.criar(PASTA, "fumaca_%d" % VELAS[0]))
	for c in CARAS:
		_caras[c] = Pecas.criar(PASTA, c.replace("trono_", "trono_%s_" % trono))
		add_child(_caras[c])
	for no in [plateia, _baixa, _sombra]:
		add_child(no)
	cara = "trono_ouvindo"
	apagado = false


static func _tampa(cor: Color) -> ColorRect:
	var r := ColorRect.new()
	r.size = QUADRO
	r.color = cor
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _luz_do_perigo() -> Texture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.5, 1.0]
	g.colors = PERIGO
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 512
	t.height = 512
	return t


## nivel: 0 longe, 1 perto e 2 quase, ou entre dois deles.
func mostrar(nivel: float, olham: Vector2) -> void:
	var de := mini(floori(nivel), 1)
	var quanto := smoothstep(0.0, 1.0, nivel - de)
	plateia.nivel = de + quanto
	plateia.olham = olham
	_escuro.color.a = lerpf(ESCURO[de], ESCURO[de + 1], quanto)
	for no in _perigo:
		no.modulate.a = lerpf(VERMELHO[de], VERMELHO[de + 1], quanto)
	_baixa.modulate.a = sin(PI * quanto) * BAIXA_NA_TROCA
	for i in _velas.size():
		_velas[i].visible = i >= VELAS[0] - VELAS[roundi(nivel)]
		_fumacas[i].visible = not _velas[i].visible


## Quem estava no trono foi para o bote.
func esvaziar_o_trono() -> void:
	cara = "trono_quase"
	for i in range(1, _caras.trono_quase.get_child_count()):
		_caras.trono_quase.get_child(i).hide()
