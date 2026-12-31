extends Node2D
## O que os avisos por cima da musica parada tem em comum: um escurecido na tela toda, as
## pecas e os textos do design. E o que as duas contagens tem: a bola do numero, fora da
## esteira, e o recado embaixo da linha.

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const PASTA := "res://pausa/desenho"
const QUADRO := Vector2(1920, 1080)
const FORTE := Color("fffcf2")
const CLARA := Color("efece4")
const APAGADA := Color("b6b4af")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA
## O recado: o meio dele, e o que vai de cada lado do texto.
const RECADO := Vector2(960, 799)
const RECADO_ALTO := 70.0
const BEIRA := 30.0
const LUGAR_DO_ICONE := 58.0
const ENTRE_AS_PARTES := 26.0


func _init() -> void:
	hide()


func _escurecer(quanto: float) -> void:
	var r := ColorRect.new()
	# Passa dos lados, para uma tela larga.
	r.position = -QUADRO
	r.size = QUADRO * 3.0
	r.color = Color(Color("070707"), quanto)
	# Segura o clique: senao ele acertaria, sem a pessoa ver, um botao da tela de tras.
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(r)


func _peca(nome: String) -> Node2D:
	var no := Pecas.criar(PASTA, nome)
	add_child(no)
	return no


func _escrever(frase: String, x: float, y: float, tamanho: float, cor := CLARA, lado := MEIO) -> Letra:
	var l: Letra = Letra.criar(Vector2(x, y), tamanho, cor, lado)
	l.texto = frase
	add_child(l)
	return l


func _contador() -> Letra:
	_peca("bola")
	return _escrever("", 392.0, 627.0, 190.0, FORTE)


## Um quadro no meio, do tamanho do texto. Devolve ele com tudo dentro.
func _recado(frase: String, segunda := "", icone := "") -> Node2D:
	var no := Node2D.new()
	add_child(no)
	var largo := BEIRA * 2.0 + Letra.largura(frase, 52.0) + (LUGAR_DO_ICONE if icone else 0.0)
	if segunda:
		largo += ENTRE_AS_PARTES + Letra.largura(segunda, 38.0)
	var x := RECADO.x - largo / 2.0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("121116")
	estilo.border_color = FORTE
	estilo.set_border_width_all(5)
	estilo.set_corner_radius_all(18)
	var quadro := Panel.new()
	quadro.add_theme_stylebox_override("panel", estilo)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A borda vai metade para dentro e metade para fora da medida do design.
	quadro.position = Vector2(x - 2.5, RECADO.y - 38.5)
	quadro.size = Vector2(largo + 5.0, RECADO_ALTO + 5.0)
	no.add_child(quadro)
	var texto_x := x + BEIRA
	if icone:
		var peca := Pecas.criar(PASTA, icone)
		peca.position = Vector2(x + 52.0, RECADO.y)
		no.add_child(peca)
		texto_x += LUGAR_DO_ICONE
	for parte in [[frase, texto_x, 17.0, 52.0, FORTE], [segunda, texto_x + Letra.largura(frase, 52.0) + ENTRE_AS_PARTES, 14.0, 38.0, APAGADA]]:
		var letra: Letra = Letra.criar(Vector2(parte[1], RECADO.y + parte[2]), parte[3], parte[4], ESQUERDA)
		letra.fina = true
		letra.texto = parte[0]
		no.add_child(letra)
	return no
