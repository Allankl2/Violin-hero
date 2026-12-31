extends "res://perder/cena.gd"
## Susto completo: quem esta no trono vem na cara da pessoa, engole a tela, e sobra a tela
## final preta. Durante o bote nenhuma tecla faz nada.

## Ainda no trono: fica atras da esteira, entao quem o poe na arvore e a tela de tocar.
var sorrindo: Node2D

var _camadas := {}
var _boca := CanvasGroup.new()
var _dentro := {}
var _preto := tampa(Rect2(-QUADRO, QUADRO * 3), Color.BLACK)


## quem: jane, beethoven ou jacques.
func _init(quem: String) -> void:
	super(quem)
	_camadas.vermelho = _solta("vermelho")
	sorrindo = Pecas.criar(PASTA, "sorrindo_" + quem)
	sorrindo.hide()
	_camadas.engole = _solta("engole", "engole_" + quem)
	_dentro.fundo_da_boca = _solta("fundo_da_boca", "boca")
	_dentro.partitura = _solta("partitura")
	_dentro.dentes_de_cima = _solta("dentes_de_cima", "dentes_de_cima_" + quem)
	_dentro.dentes_de_baixo = _solta("dentes_de_baixo")
	som.stream = preload("res://perder/som/bote.wav")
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
	if not _comecou:
		_surgir()
	for c in _camadas:
		_mover(_camadas[c], c, t)
	_mover(sorrindo, "sorrindo", t)
	_mover(_boca, "boca", t)
	for c in _dentro:
		_mover(_dentro[c], c, t)
	_mover(_preto, "preto", t)
	_mover(fim, "final", t)
