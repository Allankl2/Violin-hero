extends Node2D
## As trinta pessoas da plateia, em tres fileiras de cada lado da esteira, com uma cadeira vazia em
## cada lado. Chegam mais perto quando a barra desce, e no fim levantam. As medidas sao do design.

const Pecas := preload("res://desenho/pecas.gd")
const Carimbos := preload("res://desenho/carimbos.gd")

const PASTA := "res://tocar/desenho/plateia"
const LARGO := 1920.0
const FUGA := Vector2(960, 52)
## Quanto passa do quadro para o lado de fora.
const BEIRA := -60.0
const NINGUEM := -1

enum Pose { BRACOS, PERNA_CRUZADA, MAO_NO_QUEIXO, MAOS_NO_COLO }

## Cada fileira, do fundo para a frente. Para longe, perto e quase: o chao, o tamanho, o x de cada
## um, da esteira para fora, a borda do degrau e o quanto ela fica escura. Depois, a mascara e a pose
## de cada um, dos dois lados. O lado direito e o espelho do esquerdo.
const FILEIRAS := [
	{
		"niveis": [
			[372.0, 0.41, [630, 546, 462, 378, 294, 210, 126, 42], 676.0, 0.6],
			[392.0, 0.54, [598, 490, 382, 274, 166, 58, -60, -170], 664.0, 0.5],
			[402.0, 0.70, [560, 435, 310, 185, 70, -72, -200, -330], 650.0, 0.42],
		],
		"mascaras": [[1, 3, 0, 2, NINGUEM, 3, 1, 2], [2, 0, 3, NINGUEM, 1, 0, 2, 3]],
		"poses": [[0, 3, 0, 1, 0, 2, 0, 3], [3, 0, 1, 0, 2, 0, 3, 0]],
		"cor": Color("17171a"),
	},
	{
		"niveis": [
			[506.0, 0.52, [498, 390, 282, 174, 66], 566.0, 0.34],
			[528.0, 0.76, [462, 286, 108, -80, -260], 548.0, 0.26],
			[540.0, 0.98, [440, 262, 84, -112, -300], 535.0, 0.2],
		],
		"mascaras": [[2, 0, 3, 1, 0], [1, 3, 2, 0, 3]],
		"poses": [[2, 0, 1, 3, 0], [0, 1, 0, 2, 3]],
		"cor": Color("1a1a1d"),
	},
	{
		"niveis": [
			[672.0, 0.64, [350, 218, 84], 428.0, 0.08],
			[688.0, 0.98, [300, 101, -140], 410.0, 0.0],
			[692.0, 1.17, [300, 104, -290], 410.0, 0.0],
		],
		"mascaras": [[0, 1, 3], [2, 0, 1]],
		"poses": [[1, 0, 2], [0, 2, 1]],
		"cor": Color("1d1d20"),
	},
]
const FRENTE_DO_DEGRAU := Color("0d0d0f")
const LINHA_DO_DEGRAU := Color("6e6c67")
const CANTO_DO_DEGRAU := Color("4b4a47")
const RISCO_DO_DEGRAU := Color("1d1d20")
const CORPOS: PackedStringArray = ["bracos", "perna_cruzada", "mao_no_queixo", "maos_no_colo"]
const LADOS: PackedStringArray = ["esquerda", "direita"]
const MASCARAS: PackedStringArray = ["cabeca_1_fenda", "cabeca_2_riso_cartola", "cabeca_3_nada", "cabeca_4_grito"]
## Quem fica sentado mexendo tem mais de um quadro.
const SENTADO := {Pose.PERNA_CRUZADA: 5, Pose.MAOS_NO_COLO: 4}
## Quanto ja levantou em cada um dos seis quadros.
const LEVANTA := [0.15, 0.3, 0.45, 0.6, 0.8, 1.0]
## Sai do lugar neste ponto entre perto e quase, cada um um pouco depois do outro, e leva isto.
const COMECA_A_LEVANTAR := 0.12
const ESPALHA := 0.3
const LEVANTA_EM := 0.5
## O centro de cada olho, a partir do pescoco, antes do tamanho da cabeca.
const OLHOS := [[Vector2(-64, -27), Vector2(54, -24)], [Vector2(-64, -20.8), Vector2(64, -28)], [Vector2(-70, -28.6), Vector2(67, -18.4)], [Vector2(-57, -17), Vector2(66, -17)]]
const PUPILA := 27.0
const PUPILA_SENTADO := Color8(58, 56, 54)
const PUPILA_DE_PE := Color8(120, 30, 28)
const BRILHO := Color("fffcf2")
const BRILHO_RAIO := Vector2(9, 11)
const OLHA_ATE := Vector2(11, 9)
const BRILHO_OLHA := 1.25

## 0 longe, 1 perto, 2 quase, ou entre dois deles.
var nivel := 0.0
## O ponto da tela que todos olham.
var olham := Vector2(960, 600)
## Quanto dura uma batida: o pe acompanha.
var batida_s := 0.667

var _carimbos := Carimbos.new(PASTA)
var _cabecas: Dictionary = (load(PASTA + "/cabecas.json") as JSON).data
var _bola: Texture2D = _bola_branca()
var _tempo := 20.0


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Para as pupilas: um circulo de borda macia, que cresce sem serrilhar.
static func _bola_branca() -> Texture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.94, 1.0]
	g.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_tempo += 0.0 if Pecas.parado else delta
	queue_redraw()


static func _vai_e_vem(tempo: float, dura: float) -> float:
	return 0.5 - cos(tempo / dura * PI) / 2.0


func _draw() -> void:
	var de := mini(floori(nivel), 1)
	var quanto := nivel - de
	for r in FILEIRAS.size():
		var a: Array = FILEIRAS[r].niveis[de]
		var b: Array = FILEIRAS[r].niveis[de + 1]
		var chao := lerpf(a[0], b[0], quanto)
		var tamanho := lerpf(a[1], b[1], quanto)
		var claro := 1.0 - lerpf(a[4], b[4], quanto)
		for lado in 2:
			_degrau(r, lado, chao, tamanho, lerpf(a[3], b[3], quanto), claro)
			for j in range(a[2].size() - 1, -1, -1):
				var x := lerpf(a[2][j], b[2][j], quanto)
				if x >= -150.0 * tamanho:
					_alguem(r, lado, j, Vector2(x if lado == 0 else LARGO - x, chao), tamanho, claro)


## O topo, a frente e o lado, com o mesmo ponto de fuga da esteira.
func _degrau(r: int, lado: int, chao: float, tamanho: float, borda: float, claro: float) -> void:
	var y := chao + 16.0 * tamanho
	var fundo := chao - 62.0 * tamanho
	var alto := 120.0 if r == 0 else (74.0 * tamanho / 0.56 * 1.5 if r == 1 else 200.0)
	var borda_no_fundo := FUGA.x + (borda - FUGA.x) * (fundo - FUGA.y) / (y - FUGA.y)
	var vira := func(x: float, y_: float) -> Vector2: return Vector2(x if lado == 0 else LARGO - x, y_)
	var escuro := Color(claro, claro, claro)
	draw_colored_polygon(PackedVector2Array([vira.call(BEIRA, fundo), vira.call(borda_no_fundo, fundo), vira.call(borda, y), vira.call(BEIRA, y)]), FILEIRAS[r].cor * escuro)
	draw_rect(Rect2(BEIRA if lado == 0 else LARGO - borda, y, borda - BEIRA, alto), FRENTE_DO_DEGRAU * escuro)
	var riscos := [[BEIRA, y, borda, y, LINHA_DO_DEGRAU, 4.5], [borda, y, borda_no_fundo, fundo, CANTO_DO_DEGRAU, 3.0], [borda, y, borda, y + alto, CANTO_DO_DEGRAU, 3.0]]
	var x := borda - 70.0 * tamanho
	while x > BEIRA:
		riscos.append([x, y + 10.0 * tamanho, x, y + alto, RISCO_DO_DEGRAU, 3.0])
		x -= 150.0 * tamanho
	for l in riscos:
		draw_line(vira.call(l[0], l[1]), vira.call(l[2], l[3]), l[4] * escuro, l[5], true)


func _alguem(r: int, lado: int, j: int, chao: Vector2, tamanho: float, claro: float) -> void:
	var cor := Color(claro, claro, claro)
	var mascara: int = FILEIRAS[r].mascaras[lado][j]
	if mascara == NINGUEM:
		_carimbos.por(self, "cadeira_vazia_" + LADOS[lado], chao, Vector2.ONE * tamanho, cor)
		return
	var pose: Pose = FILEIRAS[r].poses[lado][j]
	var k := r * 9 + j + 30 * lado
	var de_pe := smoothstep(0.0, 1.0, (nivel - 1.0 - COMECA_A_LEVANTAR - (k * 7 % 10) / 10.0 * ESPALHA) / LEVANTA_EM)
	var corpo := _corpo(pose, lado, k, de_pe)
	_carimbos.por(self, corpo, chao, Vector2.ONE * tamanho, cor)
	var cabeca: Array = _cabecas[corpo]
	var pescoco := chao + Vector2(cabeca[0], cabeca[1]) * tamanho
	var para_dentro := 1.0 if lado == 0 else -1.0
	var giro := lerpf(-2.2, 2.6, _vai_e_vem(_tempo + k * 1.3, 2.9 + k % 7 * 0.19)) + de_pe * para_dentro * 7.0
	if pose == Pose.MAO_NO_QUEIXO:
		giro += para_dentro * (1.0 - de_pe) * 5.0
	var forma := Transform2D(deg_to_rad(giro), Vector2.ONE * tamanho * cabeca[2], 0.0, pescoco)
	_carimbos.por_em(self, MASCARAS[mascara], forma, cor)
	var olha := (olham - pescoco).normalized() * OLHA_ATE
	draw_set_transform_matrix(forma)
	for olho: Vector2 in OLHOS[mascara]:
		_circulo(olho + olha, PUPILA, PUPILA_SENTADO.lerp(PUPILA_DE_PE, de_pe) * cor)
		_circulo(olho + olha * BRILHO_OLHA, lerpf(BRILHO_RAIO.x, BRILHO_RAIO.y, de_pe), BRILHO * cor)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _carimbos.tem(corpo + "_mao_na_frente"):
		_carimbos.por(self, corpo + "_mao_na_frente", chao, Vector2.ONE * tamanho, cor)


func _circulo(onde: Vector2, raio: float, cor: Color) -> void:
	draw_texture_rect(_bola, Rect2(onde - Vector2.ONE * raio, Vector2.ONE * raio * 2.0), false, cor)


## O quadro do corpo, ja com a cadeira.
func _corpo(pose: Pose, lado: int, k: int, de_pe: float) -> String:
	var nome := "%s_%s" % [CORPOS[pose], LADOS[lado]]
	if de_pe > LEVANTA[0] / 2.0:
		var qual := 0
		while qual + 1 < LEVANTA.size() and de_pe > (LEVANTA[qual] + LEVANTA[qual + 1]) / 2.0:
			qual += 1
		return "%s_levanta_%d" % [nome, qual + 1]
	if not SENTADO.has(pose):
		return nome
	var anda := _vai_e_vem(_tempo + k * 1.37, 2.1 + k % 5 * 0.23) if pose == Pose.PERNA_CRUZADA else _vai_e_vem(_tempo + k * 0.71, batida_s)
	return "%s_%d" % [nome, roundi(anda * (SENTADO[pose] - 1)) + 1]
