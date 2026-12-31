extends "res://perder/cena.gd"
## Susto leve ou sem susto: a esteira e a partitura descem e saem, o palco esvazia, os panos fecham enquanto
## a musica some, e a porcentagem aparece em cima deles.

const PASTA_DO_PALCO := "res://tocar/desenho"
## Largura de duas dobras do pano, que sao tambem sete franjas.
const DUAS_DOBRAS := 237
## Ate onde o palco passa do quadro, para cada lado.
const PALCO_PASSA := 209.0

## O palco sem ninguem. Fica atras da esteira, entao quem o poe na arvore e a tela de tocar.
var vazio := CanvasGroup.new()

var _panos: Array[Node2D] = []


func _init() -> void:
	super("cortina")
	vazio.hide()
	som.stream = preload("res://perder/som/cortina.wav")
	fim = FimDaCena.new("Tentar de novo", false)


func _ready() -> void:
	add_child(som)
	for i in 2:
		_panos.append(Pecas.criar(PASTA, "pano"))
		# Numa tela larga o pano acabaria antes do palco. Repete duas dobras dele do lado de fora,
		# a partir da segunda, porque a primeira nao tem franja: a emenda nao aparece.
		var de_fora: Sprite2D = _panos[i].get_child(0).duplicate()
		de_fora.region_enabled = true
		de_fora.region_rect = Rect2(DUAS_DOBRAS / 2, 0, DUAS_DOBRAS, de_fora.texture.get_height())
		de_fora.position.x += DUAS_DOBRAS / 2 - DUAS_DOBRAS
		_panos[i].add_child(de_fora)
		add_child(_panos[i])
	add_child(Pecas.criar(PASTA, "sanefa"))
	_por_beiras()
	add_child(fim)


## nevoa: a do palco, para a do palco vazio seguir no mesmo ponto.
func mostrar(t: float, nevoa: Node2D) -> void:
	if not _comecou:
		_surgir()
		vazio.add_child(Pecas.criar(PASTA_DO_PALCO, "fundo"))
		var outra := Pecas.criar(PASTA_DO_PALCO, "nevoa")
		outra._tempo = nevoa._tempo
		vazio.add_child(outra)
	_mover(vazio, "vazio", t)
	_mover(_panos[0], "pano", t)
	# Aberto, o pano fica fora do quadro. Numa tela larga, tem de ficar mais longe ainda.
	var aberto := _panos[0].position.x / float(_quadros.pano[0][1])
	_panos[0].position.x -= clampf((get_viewport_rect().size.x - QUADRO.x) / 2.0, 0.0, PALCO_PASSA) * aberto
	# O da direita e o mesmo pano, virado.
	_panos[1].position.x = QUADRO.x - _panos[0].position.x
	_panos[1].scale.x = -1.0
	_mover(fim, "final", t)


## Quanto a esteira, os paineis e a partitura ja desceram.
func desceu(t: float) -> float:
	return em(_quadros.frente, t)[1]


## De 1 a 0.
func volume(t: float) -> float:
	return em(_quadros.musica, t)[3]
