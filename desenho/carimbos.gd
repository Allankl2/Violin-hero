extends RefCounted
## Desenhos do design que se repetem ou mudam de lugar e de tamanho a cada quadro. Cada pasta tem
## as imagens e um carimbos.json: de cada uma, o canto e o tamanho em volta do ponto de encaixe,
## em pontos de uma tela de 1920 x 1080.

var _imagens := {}
var _onde := {}


func _init(pasta: String) -> void:
	var dados: Dictionary = (load(pasta + "/carimbos.json") as JSON).data
	for nome: String in dados:
		var d: Array = dados[nome]
		_imagens[nome] = load("%s/%s.png" % [pasta, nome])
		_onde[nome] = Rect2(d[0], d[1], d[2], d[3])


func tem(nome: String) -> bool:
	return _imagens.has(nome)


## Dentro do _draw de no. O ponto de encaixe do desenho cai em onde.
func por(no: CanvasItem, nome: String, onde := Vector2.ZERO, tamanho := Vector2.ONE, cor := Color.WHITE, giro := 0.0) -> void:
	por_em(no, nome, Transform2D(giro, tamanho, 0.0, onde), cor)


func por_em(no: CanvasItem, nome: String, forma: Transform2D, cor := Color.WHITE) -> void:
	no.draw_set_transform_matrix(forma)
	no.draw_texture_rect(_imagens[nome], _onde[nome], false, cor)
	no.draw_set_transform_matrix(Transform2D.IDENTITY)
