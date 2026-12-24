extends Node2D
## Monta na tela as pecas recortadas do design, com o mesmo lugar, ordem e movimento.
##
## Cada tela tem uma pasta com as imagens e um pecas.json. No arquivo, cada peca tem
## suas camadas, de tras para a frente. "anima" copia os movimentos do design: girar,
## andar, crescer, entortar e mudar de transparencia.
## Os lugares sao em pontos de uma tela de 1920 x 1080.

## Para o movimento em todas as telas. Serve para comparar a tela com o design.
static var parado := false

var _camadas: Array[Dictionary] = []
var _tempo := 0.0


## Monta uma peca de pecas.json. pasta e, por exemplo, "res://menu/desenho".
static func criar(pasta: String, peca: String) -> Node2D:
	var no: Node2D = load("res://desenho/pecas.gd").new()
	no.name = peca
	for camada in dados(pasta)[peca]:
		no._camada(pasta, camada)
	no._mover(0.0)
	return no


static func dados(pasta: String) -> Dictionary:
	return (load(pasta + "/pecas.json") as JSON).data


func _camada(pasta: String, c: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = load("%s/%s.png" % [pasta, c.imagem])
	s.centered = false
	s.position = Vector2(c.x, c.y)
	add_child(s)
	if c.has("anima"):
		_camadas.append({"no": s, "lugar": Transform2D(0.0, s.position), "anima": c.anima})


func _process(delta: float) -> void:
	if _camadas.is_empty() or not is_visible_in_tree():
		return
	_tempo += 0.0 if parado else delta
	_mover(_tempo)


func _mover(tempo: float) -> void:
	for c in _camadas:
		var forma := Transform2D.IDENTITY
		var opacidade := 1.0
		for a in c.anima:
			var p := _ponto(a, tempo)
			if a.has("formas"):
				var m: Array = a.matriz
				var base := Transform2D(Vector2(m[0], m[1]), Vector2(m[2], m[3]), Vector2(m[4], m[5]))
				base = base.translated_local(Vector2(a.origem[0], a.origem[1]))
				forma = forma * base * _forma(a.formas, a.curva, p) * base.affine_inverse()
			if a.has("opacidades"):
				opacidade *= _valor(a.opacidades, a.curva, p)
		c.no.transform = forma * c.lugar
		c.no.modulate.a = opacidade


## Em que ponto do movimento esta, de 0 a 1.
static func _ponto(a: Dictionary, tempo: float) -> float:
	var voltas: float = (tempo - a.espera) / a.dura
	if voltas < 0.0:
		return 0.0
	if not a.sempre and voltas >= 1.0:
		return 1.0
	var p := fposmod(voltas, 1.0)
	return 1.0 - p if a.vai_e_volta and int(voltas) % 2 == 1 else p


## Acha entre quais marcas esta e quanto ja andou entre elas.
static func _trecho(marcas: Array, curva: String, p: float) -> Array:
	for i in range(1, marcas.size()):
		if p <= marcas[i][0]:
			var antes: Array = marcas[i - 1]
			var largura: float = marcas[i][0] - antes[0]
			return [antes[1], marcas[i][1], _curva(curva, (p - antes[0]) / largura if largura > 0.0 else 1.0)]
	return [marcas[-1][1], marcas[-1][1], 0.0]


static func _valor(marcas: Array, curva: String, p: float) -> float:
	var t := _trecho(marcas, curva, p)
	return lerpf(t[0], t[1], t[2])


static func _forma(marcas: Array, curva: String, p: float) -> Transform2D:
	var t := _trecho(marcas, curva, p)
	var r := Transform2D.IDENTITY
	for i in t[0].size():
		var de: Array = t[0][i]
		var ate: Array = t[1][i]
		var x := lerpf(de[1], ate[1], t[2])
		match de[0]:
			"translate":
				r = r * Transform2D(0.0, Vector2(x, lerpf(de[2], ate[2], t[2])))
			"rotate":
				r = r * Transform2D(deg_to_rad(x), Vector2.ZERO)
			"scale":
				r = r * Transform2D(0.0, Vector2(x, lerpf(de[2], ate[2], t[2])), 0.0, Vector2.ZERO)
			"skewX":
				r = r * Transform2D(Vector2.RIGHT, Vector2(tan(deg_to_rad(x)), 1.0), Vector2.ZERO)
	return r


static func _curva(qual: String, x: float) -> float:
	var c := [0.25, 0.1, 0.25, 1.0]
	match qual:
		"linear":
			return x
		"ease-in-out":
			c = [0.42, 0.0, 0.58, 1.0]
		"ease-in":
			c = [0.42, 0.0, 1.0, 1.0]
		"ease-out":
			c = [0.0, 0.0, 0.58, 1.0]
	# Curva de Bezier: acha o ponto cujo x e o pedido e devolve o y.
	var de := 0.0
	var ate := 1.0
	for i in 16:
		var t := (de + ate) / 2.0
		if bezier_interpolate(0.0, c[0], c[2], 1.0, t) < x:
			de = t
		else:
			ate = t
	return bezier_interpolate(0.0, c[1], c[3], 1.0, de)
