extends Control
## Menu do jogo, montado com as pecas do design. Mouse, setas e Enter.

signal escolheu(qual: String)

const Pecas := preload("res://desenho/pecas.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const Violinista := preload("res://violinista/violinista.gd")
const PASTA := "res://menu/desenho"
const PE_DO_VIOLINISTA := Vector2(462.5, 974.8)
## Cada botao: peca, area em que o mouse conta (1920 x 1080) e o anel de escolhido.
const BOTOES: Array[Dictionary] = [
	{"nome": "jogar", "texto": "Jogar", "area": Rect2(1000, 77, 856, 355), "anel": "anel_grande"},
	{"nome": "afinador", "texto": "Afinador", "area": Rect2(1000, 487, 856, 215), "anel": "anel_medio"},
	{"nome": "opcoes", "texto": "Opções", "area": Rect2(1000, 746, 856, 214), "anel": "anel_medio"},
]

var _escolhas := Escolhas.new()


func _ready() -> void:
	add_child(Pecas.criar(PASTA, "fundo"))
	add_child(Violinista.criar(PE_DO_VIOLINISTA))
	for peca in ["nevoa", "letreiro", "botao_jogar", "botao_afinador", "botao_opcoes", "teclas"]:
		add_child(Pecas.criar(PASTA, peca))
	for i in BOTOES.size():
		var b := BOTOES[i]
		var anel := Pecas.criar(PASTA, b.anel)
		# O anel medio foi desenhado no Afinador. No Opcoes, desce ate o lugar dele.
		if b.nome == "opcoes":
			anel.position.y = BOTOES[2].area.position.y - BOTOES[1].area.position.y
		_escolhas.por(b.texto, b.area, anel)
	_escolhas.apertou.connect(func(qual: int): escolheu.emit(BOTOES[qual].nome))
	add_child(_escolhas)
	_escolhas.escolher(0)


## Volta ao menu com o botao de onde a pessoa saiu escolhido.
func escolher(qual: String) -> void:
	for i in BOTOES.size():
		if BOTOES[i].nome == qual:
			_escolhas.escolher(i)
