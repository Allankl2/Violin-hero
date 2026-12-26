extends Node2D
## O que os avisos por cima da musica parada tem em comum: um escurecido na tela toda, as
## pecas e os textos do design.

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const PASTA := "res://pausa/desenho"
const QUADRO := Vector2(1920, 1080)
const FORTE := Color("fffcf2")
const CLARA := Color("efece4")
const APAGADA := Color("b6b4af")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA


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
