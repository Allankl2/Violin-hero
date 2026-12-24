extends Control
## O que as telas do afinador tem em comum: cores e como por peca e texto.

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const Afinador := preload("res://afinador/afinador.gd")

const PASTA := "res://afinador/desenho"
const NOMES: PackedStringArray = ["sol", "re", "la", "mi"]
const FORTE := Color("fffcf2")
const CLARA := Color("efece4")
const APAGADA := Color("b6b4af")
const TINTA := Color("121212")
const ESCURA := Color("101010")
const ESQUERDA := Letra.Lado.ESQUERDA
const MEIO := Letra.Lado.MEIO
const DIREITA := Letra.Lado.DIREITA


func _peca(peca: String, onde: Node = self) -> Node2D:
	var no := Pecas.criar(PASTA, peca)
	onde.add_child(no)
	return no


func _escrever(texto: String, x: float, y: float, tamanho: float, cor := CLARA, lado := ESQUERDA) -> Letra:
	var letra := Letra.criar(Vector2(x, y), tamanho, cor, lado)
	letra.texto = texto
	add_child(letra)
	return letra


## Sem anel e sem teclado: a tela cuida das teclas.
func _botao(nome: String, onde: Rect2, acao: Callable, troca_de_tela := true) -> Button:
	var b := Escolhas.botao(nome, onde, troca_de_tela)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	add_child(b)
	return b


## Com virgula, e sem casa quando e inteiro: 440 e 293,7.
static func numero(hz: float, sempre_com_casa := false) -> String:
	var texto := "%.1f" % hz
	return (texto if sempre_com_casa else texto.trim_suffix(".0")).replace(".", ",")


static func hz_da_corda(qual: int) -> float:
	return snappedf(Afinador.Notas.nota_para_hz(Afinador.CORDAS[qual].nota), 0.1)
