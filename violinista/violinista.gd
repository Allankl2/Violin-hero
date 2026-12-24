extends Node2D
## O violinista tocando, em 50 camadas. O no fica no pe dele.
##
## violinista.json tem, para cada movimento, uma matriz por quadro, na ordem do
## Transform2D. Todas as camadas seguem o mesmo tempo: senao a mao solta do arco.

const Pecas := preload("res://desenho/pecas.gd")

const PASTA := "res://violinista/desenho"
## Os PNG tem o dobro do tamanho da tela de 1920 x 1080.
const ESCALA_DO_PNG := 0.5

static var _dados := {}  # lido uma vez so: camadas e matrizes por movimento

var _camadas: Array[Sprite2D] = []
var _tempo := 0.0


static func criar(pe: Vector2, tamanho := 1.0) -> Node2D:
	var no: Node2D = load("res://violinista/violinista.gd").new()
	no.position = pe
	no.scale = Vector2.ONE * tamanho
	return no


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido: Dictionary = (load(PASTA + "/violinista.json") as JSON).data
		var movimentos := {}
		for nome in lido.movimentos:
			var matrizes: Array[Transform2D] = []
			for m in lido.movimentos[nome]:
				matrizes.append(Transform2D(Vector2(m[0], m[1]), Vector2(m[2], m[3]), Vector2(m[4], m[5])))
			movimentos[nome] = matrizes
		_dados = {"camadas": lido.camadas, "movimentos": movimentos, "por_segundo": float(lido.quadros_por_segundo)}
	return _dados


func _ready() -> void:
	for c in dados().camadas:
		var s := Sprite2D.new()
		s.texture = load("%s/%s.png" % [PASTA, c.imagem])
		s.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.centered = false
		s.offset = -Vector2(c.ponto[0], c.ponto[1])
		add_child(s)
		_camadas.append(s)
	mostrar(0.0)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not Pecas.parado:
		_tempo += delta
		mostrar(_tempo)


## Poe todas as camadas no mesmo instante, em segundos. No fim volta ao comeco.
func mostrar(tempo: float) -> void:
	var d := dados()
	var agora := {}
	for nome in d.movimentos:
		agora[nome] = _entre(d.movimentos[nome], tempo * d.por_segundo).scaled_local(Vector2.ONE * ESCALA_DO_PNG)
	for i in _camadas.size():
		_camadas[i].transform = agora[d.camadas[i].movimento]


## O meio do caminho entre dois quadros, numero a numero.
static func _entre(matrizes: Array[Transform2D], quadro: float) -> Transform2D:
	var i := floori(quadro)
	var a := matrizes[posmod(i, matrizes.size())]
	var b := matrizes[posmod(i + 1, matrizes.size())]
	var quanto := quadro - i
	return Transform2D(a.x.lerp(b.x, quanto), a.y.lerp(b.y, quanto), a.origin.lerp(b.origin, quanto))
