extends Node2D
## Texto com a letra do design (Germania One, engrossada como no design), colocado pela
## linha de base, igual ao desenho. Medidas em pontos de uma tela de 1920 x 1080.

const FONTE := preload("res://desenho/fonte/germania_one.woff2")
## O design engrossa a letra em 1/32 do tamanho.
const GROSSURA := 0.5
## Tamanho em que as larguras sao medidas, grande para nao arredondar.
const MEDIDA := 1000
## O tamanho do contorno no Godot conta quartos de ponto.
const CONTORNO_DO_GODOT := 4.0

enum Lado { ESQUERDA, MEIO, DIREITA }

var texto := "":
	set(v):
		if v != texto:
			texto = v
			queue_redraw()
var cor := Color.WHITE:
	set(v):
		if v != cor:
			cor = v
			queue_redraw()
var tamanho := 40.0:
	set(v):
		if v != tamanho:
			tamanho = v
			queue_redraw()
## Quanto o contorno cresce para fora da letra. Zero: sem contorno.
var contorno := 0.0
var cor_do_contorno := Color.BLACK
var lado := Lado.ESQUERDA
## Sem engrossar, como o design escreve na tela de tocar.
var fina := false:
	set(v):
		if v != fina:
			fina = v
			queue_redraw()

static var _fonte: FontVariation
## Largura de cada letra e de cada par de letras vizinhas, no tamanho MEDIDA.
static var _larguras := {}
static var _vai_limpar := false
## Medir de uma linha de execucao e limpar de outra derruba o Godot.
static var _trava := Mutex.new()


static func criar(onde: Vector2, tamanho_: float, cor_: Color, lado_ := Lado.ESQUERDA) -> Node2D:
	var l: Node2D = load("res://desenho/letra.gd").new()
	l.position = onde
	l.tamanho = tamanho_
	l.cor = cor_
	l.lado = lado_
	return l


static func fonte() -> FontVariation:
	if _fonte == null:
		_fonte = FontVariation.new()
		_fonte.base_font = FONTE
		_fonte.variation_embolden = GROSSURA
	return _fonte


func _draw() -> void:
	# O contorno de todas as letras fica atras de todas elas, como no design.
	if contorno > 0.0:
		escrever(self, Transform2D.IDENTITY, texto, tamanho, cor_do_contorno, lado, contorno, fina)
	escrever(self, Transform2D.IDENTITY, texto, tamanho, cor, lado, 0.0, fina)


## Escreve dentro do _draw de outro desenho. "onde" leva a linha de base para o lugar.
## Com contorno_, escreve so o contorno, crescendo isso para fora da letra.
static func escrever(alvo: CanvasItem, onde: Transform2D, frase: String, tamanho_: float, cor_: Color, lado_ := Lado.MEIO, contorno_ := 0.0, fina_ := false) -> void:
	# Engrossar empurra a letra para cima e para a direita. Aqui ela volta.
	var volta := 0.0 if fina_ else tamanho_ * GROSSURA / 32.0
	var fonte_: Font = FONTE if fina_ else fonte()
	var x := -volta
	if lado_ == Lado.MEIO:
		x -= largura(frase, tamanho_) / 2.0
	elif lado_ == Lado.DIREITA:
		x -= largura(frase, tamanho_)
	var inteiro := maxi(1, roundi(tamanho_))
	for i in frase.length():
		var letra := Transform2D(0.0, Vector2.ONE * tamanho_ / inteiro, 0.0, Vector2(x + largura(frase.left(i), tamanho_), volta))
		alvo.draw_set_transform_matrix(onde * letra)
		if not FONTE.has_char(frase.unicode_at(i)):
			_de_outra_fonte(alvo, frase[i], inteiro, cor_, contorno_)
		elif contorno_ > 0.0:
			alvo.draw_char_outline(fonte_, Vector2.ZERO, frase[i], inteiro, roundi(contorno_ * CONTORNO_DO_GODOT), cor_)
		else:
			alvo.draw_char(fonte_, Vector2.ZERO, frase[i], inteiro, cor_)
	alvo.draw_set_transform_matrix(Transform2D.IDENTITY)


## Russo, japones e outros, como em nomes de microfone: a letra vem de uma fonte do computador.
static func _de_outra_fonte(alvo: CanvasItem, letra: String, tamanho_: int, cor_: Color, contorno_: float) -> void:
	if contorno_ > 0.0:
		alvo.draw_string_outline(FONTE, Vector2.ZERO, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_, roundi(contorno_ * CONTORNO_DO_GODOT), cor_)
	else:
		alvo.draw_string(FONTE, Vector2.ZERO, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_, cor_)


## Largura medida na letra normal: engrossar no Godot tambem afasta as letras, e no
## design nao.
static func largura(frase: String, tamanho_: float) -> float:
	if frase.length() < 2:
		return _medir(frase) * tamanho_ / MEDIDA
	# Duas letras vizinhas podem ficar mais juntas: conta os pares, e tira as letras contadas em dois.
	var soma := 0.0
	for i in frase.length() - 1:
		soma += _medir(frase.substr(i, 2)) - (_medir(frase[i]) if i > 0 else 0.0)
	return soma * tamanho_ / MEDIDA


## Deixa medidos todos os pares de algarismos, para o placar nao medir no meio da musica.
static func decorar_os_numeros() -> void:
	for a in 10:
		for b in 10:
			_medir(str(a))
			_medir("%d%d" % [a, b])


## Para medir, o Godot desenha cada letra neste tamanho, meio milissegundo cada, e guarda as imagens:
## 34 MB no jogo inteiro. Aqui fica so a largura, e as imagens saem de uma vez no fim do quadro.
static func _medir(pedaco: String) -> float:
	_trava.lock()
	if not _larguras.has(pedaco):
		_larguras[pedaco] = FONTE.get_string_size(pedaco, HORIZONTAL_ALIGNMENT_LEFT, -1, MEDIDA).x
		if not _vai_limpar:
			_vai_limpar = true
			_limpar.call_deferred()
	var medida: float = _larguras[pedaco]
	_trava.unlock()
	return medida


static func _limpar() -> void:
	_trava.lock()
	_vai_limpar = false
	FONTE.remove_size_cache(0, Vector2i(MEDIDA, 0))
	_trava.unlock()


## A frase inteira ou, se ela nao couber, o comeco com tres pontos. A fonte nao tem o sinal
## de reticencias.
static func caber(frase: String, tamanho_: float, ate: float) -> String:
	if largura(frase, tamanho_) <= ate:
		return frase
	while not frase.is_empty() and largura(frase + "...", tamanho_) > ate:
		frase = frase.left(-1).strip_edges(false)
	return frase + "..."
