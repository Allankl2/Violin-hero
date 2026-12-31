extends Node2D
## A partitura de baixo, como as impressas: quatro compassos, dois em cada metade, com o nome e o
## dedo embaixo de cada nota. Uma linha anda por ela com a musica, e a metade que passou da lugar
## aos compassos seguintes. O lugar de cada nota vem do design, em partitura.json, na pasta da musica.

const Carimbos := preload("res://desenho/carimbos.gd")
const Musica := preload("res://tocar/musica.gd")
const Cores := preload("res://tocar/esteira.gd")

const PASTA := "res://tocar/desenho/partitura"
const FONTE := preload("res://desenho/fonte/liberation_serif.ttf")
const LETRA := 38
## O design aperta a letra na largura e engrossa um pouco.
const APERTA := 0.92
const GROSSURA := 0.38
const LETRA_Y := 1048.0
## O quadro da nota de agora.
const QUADRO_Y := 1013.0
const QUADRO_ALTO := 50.0
## A pauta: a 1a linha, a de baixo, e a distancia entre duas.
const PAUTA_Y := 958.0
const ENTRE_LINHAS := 20.0
const FIM_X := 1894.0
const METADE := 8.0
const PASSOU := 0.34
const RISCO_A_MAIS := Vector2(46, 2.4)
const TINTA := Color("fffcf2")
const ESCURA := Color("121116")
## A metade que passou some e volta com os compassos seguintes: em que batida, dentro da metade de
## agora, comeca e acaba cada um.
const SOME := Vector2(1.0, 1.4)
const VOLTA := Vector2(1.45, 2.05)
## Da metade direita para a esquerda, a linha some de um lado e surge no outro.
const PULA := Vector2(7.4, 7.9)
## Uma nota acende e apaga este tantinho antes da hora: a conta das batidas tem sobra.
const FOLGA := 0.02

var musica: Musica
## Batida da melodia que esta na linha. Negativa antes de comecar.
var batida := -4.0

var _carimbos := Carimbos.new(PASTA)
var _letra := FontVariation.new()
var _metades: Array = []


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_letra.base_font = FONTE
	_letra.variation_embolden = GROSSURA


func _ready() -> void:
	_metades = musica.partitura.metades


func atualizar() -> void:
	queue_redraw()


## Em que metade a musica esta. Antes de comecar e a primeira, e depois de acabar, a ultima.
func _metade() -> int:
	return clampi(floori(batida / METADE + 1e-6), 0, _metades.size() - 1)


func _draw() -> void:
	var qual := _metade()
	var dentro := batida - qual * METADE
	_carimbos.por(self, musica.partitura.pauta)
	_barra(musica.partitura.barra_do_meio_x, 1.0)
	if qual > 0:
		var fica := 1.0 if qual + 1 >= _metades.size() else 1.0 - smoothstep(SOME.x, SOME.y, dentro)
		_notas(qual - 1, fica, true)
	if qual + 1 < _metades.size():
		_notas(qual + 1, 1.0 if qual == 0 else smoothstep(VOLTA.x, VOLTA.y, dentro), false)
	_notas(qual, 1.0, batida >= 0.0)
	for l in _linhas(qual, dentro):
		_carimbos.por(self, "ponto_atual", Vector2(l.x, 0), Vector2.ONE, Color(1, 1, 1, l.y))


## Onde esta a linha, e o quanto ela aparece. Sao duas quando ela passa de um lado para o outro.
func _linhas(qual: int, dentro: float) -> Array[Vector2]:
	if batida < 0.0:
		# Espera antes da primeira nota, e anda ate ela na ultima batida.
		return [Vector2(lerpf(musica.partitura.espera_x, _metades[0].linha[0][1], smoothstep(-1.0, 0.0, batida)), 1.0)]
	var x := _x_da_linha(_metades[qual].linha, dentro)
	if qual % 2 == 0 or qual + 1 >= _metades.size() or dentro < PULA.x:
		return [Vector2(x, 1.0)]
	var foi := smoothstep(PULA.x, PULA.y, dentro)
	return [Vector2(x, 1.0 - foi), Vector2(_metades[qual + 1].linha[0][1] - (METADE - dentro) * 26.0, foi)]


static func _x_da_linha(pontos: Array, dentro: float) -> float:
	for i in range(1, pontos.size()):
		if dentro <= pontos[i][0]:
			return remap(dentro, pontos[i - 1][0], pontos[i][0], pontos[i - 1][1], pontos[i][1])
	return pontos[-1][1]


func _barra(x: float, opaco: float) -> void:
	draw_rect(Rect2(x - 1.5, PAUTA_Y - 4.0 * ENTRE_LINHAS, 3.0, 4.0 * ENTRE_LINHAS), Color(TINTA, opaco))


## Falso em ja_toca quando nenhuma nota dela acende nem apaga: ainda vai vir.
func _notas(metade: int, opaco: float, ja_toca: bool) -> void:
	if opaco <= 0.0:
		return
	_barra(_metades[metade].barra_x, opaco)
	var i := musica.aquece
	for m in metade:
		i += _metades[m].notas.size()
	for onde: Dictionary in _metades[metade].notas:
		var n: Dictionary = musica.notas[i]
		var passou: bool = ja_toca and batida >= n.tempo + n.dura - FOLGA
		var agora: bool = ja_toca and batida >= n.tempo - FOLGA and not passou
		_nota(onde, n, opaco * (PASSOU if passou else 1.0), agora)
		i += 1


func _nota(onde: Dictionary, n: Dictionary, opaco: float, agora: bool) -> void:
	var cor := Color(TINTA, opaco)
	for grau in range(-2, int(onde.grau) - 1, -2):
		draw_rect(Rect2(Vector2(onde.x, PAUTA_Y - grau * ENTRE_LINHAS / 2.0) - RISCO_A_MAIS / 2.0, RISCO_A_MAIS), cor)
	var figura := "colcheia" if n.dura < 1.0 else ("minima" if n.dura >= 2.0 else "seminima")
	_carimbos.por(self, figura + ("_haste_para_baixo" if onde.grau >= 4 else "_haste_para_cima"), Vector2(onde.x, onde.y), Vector2.ONE, Color(1, 1, 1, opaco))
	if n.dura == 1.5:
		# Em cima de uma linha, o ponto sobe para o espaco.
		draw_circle(Vector2(onde.x + 25.0, onde.y - (9.0 if int(onde.grau) % 2 == 0 else 0.0)), 3.8, cor, true, -1.0, true)
	if agora:
		var quadro := StyleBoxFlat.new()
		quadro.bg_color = TINTA
		quadro.border_color = Cores.CORES[n.corda]
		quadro.set_border_width_all(5)
		quadro.set_corner_radius_all(11)
		draw_style_box(quadro, Rect2(onde.x - onde.largura / 2.0 - 1.5, QUADRO_Y - 2.5, onde.largura + 3.0, QUADRO_ALTO + 5.0))
	var largura := FONTE.get_string_size(onde.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x * APERTA
	# Engrossar empurra a letra para cima e para a direita. Aqui ela volta.
	var volta := LETRA * GROSSURA / 32.0
	# As duas juntas: a que ja passou, meio transparente, fica mais clara no meio, como no design.
	draw_set_transform(Vector2(onde.x - largura / 2.0, LETRA_Y), 0.0, Vector2(APERTA, 1))
	draw_string(FONTE, Vector2.ZERO, onde.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(ESCURA, opaco) if agora else cor)
	draw_set_transform(Vector2(onde.x - largura / 2.0 - volta, LETRA_Y + volta), 0.0, Vector2(APERTA, 1))
	draw_string(_letra, Vector2.ZERO, onde.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(ESCURA, opaco) if agora else cor)
	draw_set_transform(Vector2.ZERO)
