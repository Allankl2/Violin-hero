extends "res://perder/cena.gd"
## Susto completo: quem esta no trono vem na cara da pessoa, engole a tela, e sobra a tela
## final preta. Durante o bote nenhuma tecla faz nada.

## Quando toca o som do bote, se houver um em som.stream.
const SOM_S := 0.9

var som := AudioStreamPlayer.new()

var _tocou := false
var _camadas := {}
var _boca := CanvasGroup.new()
var _dentro := {}
var _preto := tampa(Rect2(-QUADRO, QUADRO * 3), Color.BLACK)


## quem: jane, beethoven ou jacques.
func _init(quem: String) -> void:
	super(quem)
	_camadas.vermelho = _solta("vermelho")
	_camadas.sorrindo = Pecas.criar(PASTA, "sorrindo_" + quem)
	_camadas.engole = _solta("engole", "engole_" + quem)
	_dentro.fundo_da_boca = _solta("fundo_da_boca", "boca")
	_dentro.partitura = _solta("partitura")
	_dentro.dentes_de_cima = _solta("dentes_de_cima", "dentes_de_cima_" + quem)
	_dentro.dentes_de_baixo = _solta("dentes_de_baixo")
	fim = FimDaCena.new("Tentar novamente", true)


func _ready() -> void:
	add_child(som)
	for c in _camadas:
		add_child(_camadas[c])
	for c in _dentro:
		_boca.add_child(_dentro[c])
	add_child(_boca)
	_por_beiras()
	# Por cima de tudo, e dos lados escuros de uma tela larga tambem.
	for no in [_preto, fim]:
		no.z_index = 2
		add_child(no)


func mostrar(t: float) -> void:
	show()
	if not _tocou and t >= SOM_S:
		_tocou = true
		if som.stream:
			som.play()
	for c in _camadas:
		_mover(_camadas[c], c, t)
	_mover(_boca, "boca", t)
	for c in _dentro:
		_mover(_dentro[c], c, t)
	_mover(_preto, "preto", t)
	_mover(fim, "final", t)
