extends Control
## Menu do jogo, montado com as pecas do design. Mouse, setas e Enter.

signal escolheu(qual: String)

const Pecas := preload("res://desenho/pecas.gd")
const Violinista := preload("res://violinista/violinista.gd")
const PASTA := "res://menu/desenho"
const PE_DO_VIOLINISTA := Vector2(462.5, 974.8)
## Cada botao: peca, area em que o mouse conta (1920 x 1080) e o anel de escolhido.
const BOTOES: Array[Dictionary] = [
	{"nome": "jogar", "texto": "Jogar", "area": Rect2(1000, 77, 856, 355), "anel": "anel_grande"},
	{"nome": "afinador", "texto": "Afinador", "area": Rect2(1000, 487, 856, 215), "anel": "anel_medio"},
	{"nome": "opcoes", "texto": "Opções", "area": Rect2(1000, 746, 856, 214), "anel": "anel_medio"},
]

var _aneis: Array[Node2D] = []
var _areas: Array[Button] = []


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
		add_child(anel)
		_aneis.append(anel)
		var area := Button.new()
		area.flat = true
		area.position = b.area.position
		area.size = b.area.size
		area.accessibility_name = b.texto
		area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		area.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		area.focus_entered.connect(_mostrar_anel.bind(i))
		area.mouse_entered.connect(area.grab_focus)
		area.pressed.connect(func(): escolheu.emit(b.nome))
		add_child(area)
		_areas.append(area)
	for i in _areas.size():
		_areas[i].focus_neighbor_top = _areas[i].get_path_to(_areas[maxi(0, i - 1)])
		_areas[i].focus_neighbor_bottom = _areas[i].get_path_to(_areas[mini(2, i + 1)])
	_areas[0].grab_focus()


## Volta ao menu com o botao de onde a pessoa saiu escolhido.
func escolher(qual: String) -> void:
	for i in BOTOES.size():
		if BOTOES[i].nome == qual:
			_areas[i].grab_focus()


func _mostrar_anel(qual: int) -> void:
	for i in _aneis.size():
		_aneis[i].visible = i == qual
