extends Node2D
## Os dois paineis: a esquerda o multiplicador, os pontos e a sequencia, e a direita a barra da
## plateia. No aquecimento, o da esquerda diz o que fazer.

const Letra := preload("res://desenho/letra.gd")
const Carimbos := preload("res://desenho/carimbos.gd")
const Placar := preload("res://tocar/placar.gd")
const Plateia := Placar.Plateia
const Cores := preload("res://tocar/esteira.gd")

const PASTA := "res://tocar/desenho/painel"
const PONTOS := Vector2(18, 694)
const PLATEIA := Vector2(1582, 694)
const MARFIM := Color("fffcf2")
const VERMELHO := Color("e0322b")
const APAGADA := Color("4a494c")
const BARRAS := 8

var aquecendo := false

var _carimbos := Carimbos.new(PASTA)
var _vezes := _letra(PONTOS + Vector2(62, 96), 84)
var _pontos := _letra(PONTOS + Vector2(214, 57), 54)
var _seguidas := _letra(PONTOS + Vector2(214, 107), 36)
var _aqueca: Array[Letra] = [
	_letra(PONTOS + Vector2(160, 44), 40, Cores.CORES[2], "Aqueça: 4 notas"),
	_letra(PONTOS + Vector2(160, 84), 40, Cores.CORES[2], "na corda Lá"),
	_letra(PONTOS + Vector2(160, 118), 31, MARFIM, "ainda não conta"),
]
var _cheias := 0
var _perigo := false


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	for letra: Letra in [_vezes, _pontos, _seguidas, _letra(PLATEIA + Vector2(160, 42), 40, MARFIM, "plateia")] + _aqueca:
		add_child(letra)


static func _letra(onde: Vector2, tamanho: float, cor := MARFIM, texto := "") -> Letra:
	var l: Letra = Letra.criar(onde, tamanho, cor, Letra.Lado.MEIO)
	l.fina = true
	l.texto = texto
	return l


func mostrar(placar: Placar) -> void:
	_vezes.texto = "×%d" % placar.vezes()
	_pontos.texto = com_ponto(placar.pontos)
	_seguidas.texto = "%d seguida%s" % [placar.seguidas, "" if placar.seguidas == 1 else "s"]
	_cheias = ceili(placar.plateia * BARRAS / 100.0)
	_perigo = placar.perigo() == Plateia.QUASE
	for letra: Letra in [_vezes, _pontos, _seguidas]:
		letra.visible = not aquecendo
	for letra in _aqueca:
		letra.visible = aquecendo
	queue_redraw()


## 12400 vira "12.400".
static func com_ponto(n: int) -> String:
	return str(n) if n < 1000 else "%s.%03d" % [com_ponto(n / 1000), n % 1000]


func _draw() -> void:
	_carimbos.por(self, "painel_do_aquecimento" if aquecendo else "painel", PONTOS)
	_carimbos.por(self, "painel", PLATEIA)
	var barra := StyleBoxFlat.new()
	barra.set_corner_radius_all(3)
	for i in BARRAS:
		var alto := 18.0 + 5.4 * i
		barra.bg_color = APAGADA if i >= _cheias else (VERMELHO if _perigo else MARFIM)
		draw_style_box(barra, Rect2(PLATEIA + Vector2(25.0 + 34.5 * i, 112.0 - alto), Vector2(27.5, alto)))
