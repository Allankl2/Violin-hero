extends Node2D
## O aviso da nota de meio tempo que saiu errada, aguda, grave ou solta cedo: ela aparece
## em cinza a esquerda da linha, com um simbolo ao lado, e nada acende na linha.
## Medidas do design, em unidades do quadro dele. Os tempos sao segundos da musica.

const Letra := preload("res://desenho/letra.gd")
const Estado := preload("res://tocar/juiz.gd").Estado

const K := 1920.0 / 844.0
const DURA_S := 0.45
const ENTRA_S := 0.06
const SAI_S := 0.08
## Quando outro aviso ou o visto da proxima chega antes da hora.
const SAI_LOGO_S := 0.05
const VEM_DE := 20.0
## O relogio da tela pode recuar uns milesimos. So mais que isto e a musica voltando.
const VOLTOU_S := 0.1
## Com a nota da vez ainda sem resultado, a palavra espera mais um pouco, para o "Acertou"
## nao aparecer e sumir num instante.
const ESPERA_S := 0.1
## Meio tempo de caminho antes da linha: onde a nota estaria se seguisse andando.
const NOTA_X := 130.0
const MARFIM := Color("efece4")
## Peca, lugar a partir da nota cinza, tamanho e giro.
const SIMBOLOS := {
	# O disco ja vem desenhado a esquerda da nota.
	Estado.ERROU: ["disco_errou", Vector2(-0.5, 0), 0.92, 0.0],
	Estado.AGUDO: ["rapida_triangulo", Vector2(0, -49), 1.0, 0.0],
	Estado.GRAVE: ["rapida_triangulo", Vector2(0, 49), 1.0, PI],
	Estado.SOLTOU_CEDO: ["rapida_solta_cedo", Vector2(-57, 0), 1.0, 0.0],
}

var tamanho_da_nota := 1.0
var peca_da_nota := ""
## A nota curta que esta na linha ainda nao teve resultado.
var indecisa := false
## Nome da peca -> [imagem, onde ela fica em volta do ponto].
var imagens := {}

## Cada nota cinza e cada simbolo: desde quando, ate quando e em quanto tempo some.
var _notas: Array[Dictionary] = []
var _simbolos: Array[Dictionary] = []
var _agora := 0.0
var _palavra := Estado.VEM
var _palavra_ate := 0.0
## Nota e numero surgem e somem como um desenho so. Sao no maximo duas ao mesmo tempo.
## Inteira, a nota sai do grupo, que deixa a borda serrilhada.
var _grupos: Array[CanvasGroup] = []
var _inteiros := Node2D.new()


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	for i in 2:
		var grupo := CanvasGroup.new()
		var no := Node2D.new()
		no.scale = Vector2.ONE * K
		no.draw.connect(_desenhar_nota.bind(no, i))
		grupo.add_child(no)
		add_child(grupo)
		_grupos.append(grupo)
	_inteiros.scale = Vector2.ONE * K
	_inteiros.draw.connect(_desenhar_inteiros)
	add_child(_inteiros)


## Com a proxima nota ja na linha, a cinza surge no lugar em vez de vir da linha.
func falhou(estado: Estado, y: float, texto: String, tamanho_do_texto: float, no_lugar: bool) -> void:
	var vem_de := 0.0 if no_lugar else VEM_DE
	var simbolo := {"estado": estado, "y": y, "y_antes": y, "vem_de": vem_de, "mudou": _agora, "desde": _agora, "ate": _agora + DURA_S, "sai": SAI_S}
	# Erradas seguidas: um disco so, que muda de altura sem apagar.
	if estado == Estado.ERROU and not _simbolos.is_empty() and _simbolos[-1].estado == estado:
		var antes: Dictionary = _simbolos.pop_back()
		simbolo.y_antes = _altura(antes)
		simbolo.desde = _agora - ENTRA_S * _forca(antes)
	tirar()
	_notas.append({"y": y, "vem_de": vem_de, "texto": texto, "tamanho_do_texto": tamanho_do_texto, "desde": _agora, "ate": _agora + DURA_S, "sai": SAI_S})
	_simbolos.append(simbolo)
	_palavra = estado
	_palavra_ate = _agora + DURA_S


## Outro aviso, ou o visto da proxima nota, tomou o lugar deste. A palavra na faixa de baixo
## fica ate o fim do tempo dela.
func tirar() -> void:
	for a in _notas + _simbolos:
		if a.ate > _agora + SAI_LOGO_S:
			# Quem ja estava sumindo segue de onde esta, sem clarear de novo.
			a.ate = _agora + SAI_LOGO_S * _falta(a)
			a.sai = SAI_LOGO_S


## A palavra tambem sai: outra falha vai dizer a sua na faixa.
func calar() -> void:
	_palavra = Estado.VEM


## O que a faixa de baixo diz. VEM quando nao ha aviso.
func palavra() -> Estado:
	return _palavra if _agora < _palavra_ate + (ESPERA_S if indecisa else 0.0) else Estado.VEM


## A partitura vai parar de andar: o aviso que ainda estava surgindo aparece todo.
func mostrar_inteiro() -> void:
	atualizar(_agora + ENTRA_S)


func atualizar(agora: float) -> void:
	# A musica voltou no tempo: os avisos eram de uma nota que ainda vai ser tocada.
	if agora < _agora - VOLTOU_S:
		_notas.clear()
		_simbolos.clear()
		_palavra = Estado.VEM
	_agora = agora
	_notas = _notas.filter(_aparece).slice(-2)
	_simbolos = _simbolos.filter(_aparece)
	for i in 2:
		_grupos[i].visible = i < _notas.size() and _forca(_notas[i]) < 1.0
		if _grupos[i].visible:
			_grupos[i].self_modulate.a = _forca(_notas[i])
			_grupos[i].get_child(0).queue_redraw()
	_inteiros.queue_redraw()


func _aparece(a: Dictionary) -> bool:
	return a.ate > _agora


func _forca(a: Dictionary) -> float:
	return minf(_entrou(a), _falta(a))


func _falta(a: Dictionary) -> float:
	return clampf((a.ate - _agora) / a.sai, 0.0, 1.0)


func _entrou(a: Dictionary) -> float:
	return clampf((_agora - a.desde) / ENTRA_S, 0.0, 1.0)


func _altura(simbolo: Dictionary) -> float:
	return lerpf(simbolo.y_antes, simbolo.y, clampf((_agora - simbolo.mudou) / ENTRA_S, 0.0, 1.0))


func _lugar(a: Dictionary, y: float) -> Vector2:
	return Vector2(NOTA_X + a.vem_de * (1.0 - _entrou(a)), y)


func _desenhar_nota(no: Node2D, qual: int) -> void:
	if qual >= _notas.size():
		return
	var n := _notas[qual]
	var onde := _lugar(n, n.y)
	_carimbo(no, peca_da_nota, onde, tamanho_da_nota, 0.0, 1.0)
	var base := Transform2D(0.0, Vector2.ONE / K, 0.0, onde + Vector2(0, n.tamanho_do_texto * 13.0 / 36.0))
	Letra.escrever(no, base, n.texto, n.tamanho_do_texto * K, MARFIM)


func _desenhar_inteiros() -> void:
	for i in _notas.size():
		if _forca(_notas[i]) >= 1.0:
			_desenhar_nota(_inteiros, i)
	for s in _simbolos:
		var peca: Array = SIMBOLOS[s.estado]
		_carimbo(_inteiros, peca[0], _lugar(s, _altura(s)) + peca[1], peca[2], peca[3], _forca(s))


func _carimbo(no: Node2D, peca: String, onde: Vector2, tamanho: float, giro: float, opaco: float) -> void:
	no.draw_set_transform(onde, giro, Vector2.ONE * tamanho)
	no.draw_texture_rect(imagens[peca][0], imagens[peca][1], false, Color(1, 1, 1, opaco))
	no.draw_set_transform(Vector2.ZERO)
