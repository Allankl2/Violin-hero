extends "res://perder/cena.gd"
## Susto leve ou sem susto: a partitura desce e sai, o palco esvazia, os panos fecham enquanto
## a musica some, e a porcentagem aparece em cima deles.

const PASTA_DO_PALCO := "res://tocar/desenho"
## Um pouco menos que o pano inteiro, para um ficar por baixo da beirada do outro.
const LARGURA_DO_PANO := 1000.0

## O palco sem ninguem. Fica atras da partitura, entao quem o poe na arvore e a tela de tocar.
var vazio := CanvasGroup.new()

var _panos: Array[Node2D] = []


func _init() -> void:
	super("cortina")
	vazio.hide()
	fim = FimDaCena.new("Tentar de novo", false)


func _ready() -> void:
	for i in 2:
		_panos.append(Pecas.criar(PASTA, "pano"))
		# Outro igual por tras, do lado de fora: numa tela larga, o palco nao aparece ali.
		var de_fora := Pecas.criar(PASTA, "pano")
		de_fora.position.x = -LARGURA_DO_PANO
		de_fora.show_behind_parent = true
		_panos[i].add_child(de_fora)
		add_child(_panos[i])
	add_child(Pecas.criar(PASTA, "sanefa"))
	_por_beiras()
	add_child(fim)


## nevoa: a do palco, para a do palco vazio seguir no mesmo ponto.
func mostrar(t: float, nevoa: Node2D) -> void:
	if not visible:
		show()
		vazio.add_child(Pecas.criar(PASTA_DO_PALCO, "fundo"))
		var outra := Pecas.criar(PASTA_DO_PALCO, "nevoa")
		outra._tempo = nevoa._tempo
		vazio.add_child(outra)
	_mover(vazio, "vazio", t)
	_mover(_panos[0], "pano", t)
	# O da direita e o mesmo pano, virado.
	_panos[1].position.x = QUADRO.x - _panos[0].position.x
	_panos[1].scale.x = -1.0
	_mover(fim, "final", t)


## Quanto a partitura e o painel ja desceram.
func desceu(t: float) -> float:
	return em(_quadros.frente, t)[1]


## De 1 a 0.
func volume(t: float) -> float:
	return em(_quadros.musica, t)[3]
