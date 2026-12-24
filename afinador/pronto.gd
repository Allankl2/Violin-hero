extends "res://afinador/quadro.gd"
## As quatro cordas estao certas: o violinista toca enquanto conta 3, 2, 1.

signal terminou

const Violinista := preload("res://violinista/violinista.gd")
## Este desenho usa um quadro de 844 pontos de largura.
const K := 1920.0 / 844.0
const NEUTRA := Color("cfcdc7")
## O violinista, menor que no menu: o arco nao pode encostar na ficha Sol.
const PE_DO_VIOLINISTA := Vector2(212.7, 784.8)
const TAMANHO_DO_VIOLINISTA := 0.6543
const CONTAGEM_S := 3.0

var contou := 0.0

var _numero: Letra


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	for peca in ["fundo", "nevoa", "pronto_sombra"]:
		_peca(peca)
	add_child(Violinista.criar(PE_DO_VIOLINISTA, TAMANHO_DO_VIOLINISTA))
	for peca in ["pronto_sol", "pronto_re", "pronto_la", "pronto_mi", "pronto_mascote", "faixa_neutra", "icone_certo", "pronto_numero"]:
		_peca(peca)
	_escrever("Afinado", 96 * K, 435 * K, 48 * K, FORTE)
	_escrever("As 4 cordas estão certas", 272 * K, 416 * K, 38 * K, NEUTRA)
	_escrever("O show já vai começar, prepare o arco", 272 * K, 450 * K, 27 * K, FORTE)
	_numero = _escrever("3", 782 * K, 435 * K, 50 * K, ESCURA, MEIO)


func _process(delta: float) -> void:
	var antes := contou
	contou += delta
	_numero.texto = str(clampi(ceili(CONTAGEM_S - contou), 1, 3))
	if antes < CONTAGEM_S and contou >= CONTAGEM_S:
		terminou.emit()
