extends Node2D
## A partitura que se desenrola: notas, rastros, compassos, trocas de corda e a nota da
## vez. As medidas sao as do design, num quadro de 844 x 474,75.

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Musica := preload("res://tocar/musica.gd")
const Estado := preload("res://tocar/juiz.gd").Estado

const PASTA := "res://tocar/desenho"
const K := 1920.0 / 844.0
## Linha de acerto, rolo, altura do meio e o quanto tudo encolhe ate o rolo.
const LINHA := 214.0
const ROLO := 638.0
const ATRAS_DO_ROLO := 630.0
const MEIO := 250.0
const ENCOLHE := 0.16
## Distancia de uma batida, da 1a linha da pauta e entre duas linhas.
const BATIDA := 116.0
const PRIMEIRA_LINHA := 332.0
const DEGRAU := 20.0
const NOTA := 1.1
## A nota aparece aos poucos neste comeco do caminho.
const APARECE := 41.0
## Onde as pecas de nota estao no arquivo do design.
const ORIGEM := Vector2(400, 200)
## Som agudo ou grave: a nota sai do lugar certo.
const DESVIA := 24.8

const NOMES: PackedStringArray = ["sol", "re", "la", "mi"]
const FUNDAS: Array[Color] = [Color("96582c"), Color("35756d"), Color("85702a"), Color("8e4767")]
const TINTA := Color("121212")
const MARFIM := Color("efece4")
const BRANCO := Color("fffcf2")
const APAGADO := Color("8b8986")

var musica: Musica
var estados: Array = []
## Batida da melodia que esta na linha de acerto. Negativa antes de comecar.
var batida := -4.0

var _imagens := {}
var _fogo: Node2D
var _luz_do_erro: Node2D
var _surgindo: CanvasGroup
var _discos := {}
var _desenhos: Array[Node2D] = []


func _ready() -> void:
	var dados := Pecas.dados(PASTA)
	for peca in dados:
		if peca.begins_with("nota_") or peca.begins_with("haste_") or peca.begins_with("bandeira_") or peca in ["trava", "erro_anel", "lugar_certo"]:
			var c: Dictionary = dados[peca][0]
			var imagem: Texture2D = load("%s/%s.png" % [PASTA, c.imagem])
			_imagens[peca] = [imagem, Rect2(Vector2(c.x, c.y) / K - ORIGEM, imagem.get_size() / K)]
	_peca("pergaminho")
	_desenho(_compassos)
	_peca("pauta")
	_desenho(_bandeiras)
	_peca("rolo")
	_desenho(_rastros)
	_peca("linha")
	_desenho(_hastes)
	_fogo = _peca("fogo")
	_luz_do_erro = _peca("erro_luz")
	_desenho(_nota_da_vez)
	_desenho(_notas)
	_surgindo = CanvasGroup.new()
	add_child(_surgindo)
	_desenho(_nota_surgindo, _surgindo)
	for d in ["certo", "errou", "agudo", "grave", "soltou"]:
		_discos[d] = _peca("disco_" + d)


func _peca(nome: String) -> Node2D:
	var no := Pecas.criar(PASTA, nome)
	add_child(no)
	return no


func _desenho(como: Callable, dentro_de: Node2D = self) -> void:
	var no := Node2D.new()
	no.scale = Vector2.ONE * K
	no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	no.draw.connect(como.bind(no))
	dentro_de.add_child(no)
	_desenhos.append(no)


func atualizar() -> void:
	var i := da_vez()
	var y := altura(i) if i >= 0 else 0.0
	var e: Estado = estados[i] if i >= 0 else Estado.VEM
	_fogo.visible = e == Estado.TOCANDO
	_luz_do_erro.visible = e == Estado.ERROU
	var disco: String = {Estado.ACERTOU: "certo", Estado.ERROU: "errou", Estado.AGUDO: "agudo", Estado.GRAVE: "grave", Estado.SOLTOU_CEDO: "soltou"}.get(e, "")
	for d in _discos:
		_discos[d].visible = d == disco
	for no in [_fogo, _luz_do_erro] + _discos.values():
		no.position = (Vector2(LINHA, y) - ORIGEM) * K
	for no in _desenhos:
		no.queue_redraw()


## A nota que esta na linha: fica nela ate a proxima chegar. -1 antes da primeira.
func da_vez() -> int:
	var qual := -1
	for i in musica.notas.size():
		if musica.notas[i].tempo > batida:
			break
		qual = i
	if qual >= 0 and batida > musica.notas[qual].tempo + musica.notas[qual].dura:
		return -1
	return qual


func lugar(tempo: float) -> float:
	return LINHA + (tempo - batida) * BATIDA


func escala(x: float) -> float:
	return 1.0 - ENCOLHE * (x - LINHA) / (ROLO - LINHA)


func altura(i: int) -> float:
	return PRIMEIRA_LINHA - musica.notas[i].degrau * DEGRAU


## Leva um ponto da pauta reta para a pauta que encolhe ate o rolo.
func ponto(x: float, y: float) -> Vector2:
	return Vector2(x, MEIO + (y - MEIO) * escala(x))


func forca(x: float) -> float:
	return clampf((ROLO - x) / APARECE, 0.0, 1.0)


## As notas que ainda vem, da mais longe para a mais perto.
func _que_vem() -> Array:
	var r := []
	for i in musica.notas.size():
		var x := lugar(musica.notas[i].tempo)
		if x > LINHA and x < ROLO:
			r.push_front(i)
	return r


func _compassos(no: Node2D) -> void:
	var fim: float = musica.notas[-1].tempo + musica.notas[-1].dura
	for b in range(maxi(0, floori(batida)), ceili(batida + (ROLO - LINHA) / BATIDA) + 1):
		if b > fim:
			break
		if posmod(b, musica.compasso) == 0:
			_risco(no, lugar(b - 0.3), -15.0, 7.0, 1.0)
		else:
			_risco(no, lugar(b), -1.0, 2.0, 0.45)
	for i in _trocas():
		var x := _lugar_da_troca(i)
		_faixa(no, x, -6.0, 13.0, 102.0, 400.0, TINTA, 2.0)
		_faixa(no, x, -6.0, 13.0, 102.0, 400.0, FUNDAS[musica.notas[i].corda], -2.0)


func _risco(no: Node2D, x: float, de: float, largura: float, opaco: float) -> void:
	_faixa(no, x, de, largura, PRIMEIRA_LINHA - 160.0, PRIMEIRA_LINHA, Color(TINTA, opaco), 0.0)


## Faixa em pe, que so aparece entre a linha de acerto e o rolo.
func _faixa(no: Node2D, x: float, de: float, largura: float, alto: float, baixo: float, cor: Color, folga: float) -> void:
	var c := escala(x)
	var a := maxf(LINHA, x + (de - folga) * c)
	var b := minf(ROLO, x + (de + largura + folga) * c)
	if b <= a:
		return
	alto = maxf(alto, 106.0)
	baixo = minf(baixo, 396.0)
	no.draw_colored_polygon(PackedVector2Array([ponto(a, alto), ponto(b, alto), ponto(b, baixo), ponto(a, baixo)]), cor)


## Notas que mudam de corda e ja aparecem.
func _trocas() -> Array:
	var r := []
	for i in range(1, musica.notas.size()):
		var x := _lugar_da_troca(i)
		if musica.notas[i].corda != musica.notas[i - 1].corda and x > LINHA - 8.0 and x < ROLO:
			r.append(i)
	return r


func _lugar_da_troca(i: int) -> float:
	return lugar(musica.notas[i].tempo) - 50.3


func _bandeiras(no: Node2D) -> void:
	for i in _trocas():
		var x := _lugar_da_troca(i)
		var peca: Array = _imagens["bandeira_" + NOMES[musica.notas[i].corda]]
		var onde := ponto(x, 89.0)
		# A bandeira sai de tras do rolo.
		var cabe := clampf(((ATRAS_DO_ROLO - x) / escala(x) - peca[1].position.x) / peca[1].size.x, 0.0, 1.0)
		var parte := Vector2(cabe, 1.0)
		no.draw_set_transform(onde, 0.0, Vector2.ONE * escala(x))
		no.draw_texture_rect_region(peca[0], Rect2(peca[1].position, peca[1].size * parte), Rect2(Vector2.ZERO, peca[0].get_size() * parte), Color(1, 1, 1, forca(x)))
	no.draw_set_transform(Vector2.ZERO)


func _rastros(no: Node2D) -> void:
	var vez := da_vez()
	for i in range(musica.notas.size() - 1, -1, -1):
		var n: Dictionary = musica.notas[i]
		if n.dura < 1.0:
			continue
		var de := maxf(LINHA, lugar(n.tempo))
		var trava := lugar(musica.solta_em(i))
		# Enquanto a nota surge, o rastro ainda esta todo atras dela.
		if de > ROLO - APARECE or trava < LINHA - 6.0:
			continue
		var cor := FUNDAS[n.corda]
		if i == vez:
			cor = {Estado.TOCANDO: BRANCO, Estado.ERROU: APAGADO, Estado.SOLTOU_CEDO: APAGADO}.get(estados[i], cor)
		var y := altura(i)
		_tira(no, de, minf(ROLO, trava), y, 15.0, TINTA)
		_tira(no, de, minf(ROLO, trava), y, 10.0, cor)
		if trava > LINHA and trava < ROLO:
			_carimbo(no, "trava", ponto(trava, y), escala(trava), forca(trava))


## Pedaco de rastro deitado na pauta, sumindo perto do rolo.
func _tira(no: Node2D, de: float, ate: float, y: float, meia: float, cor: Color) -> void:
	var marcas := [de, ate]
	if de < ROLO - APARECE and ate > ROLO - APARECE:
		marcas = [de, ROLO - APARECE, ate]
	for k in marcas.size() - 1:
		var a: float = marcas[k]
		var b: float = marcas[k + 1]
		if b - a < 0.1:
			continue
		var ca := Color(cor, forca(a))
		var cb := Color(cor, forca(b))
		no.draw_polygon(PackedVector2Array([ponto(a, y - meia), ponto(b, y - meia), ponto(b, y + meia), ponto(a, y + meia)]), PackedColorArray([ca, cb, cb, ca]))


func _hastes(no: Node2D) -> void:
	for i in _que_vem():
		var x := lugar(musica.notas[i].tempo)
		_carimbo(no, _haste(i), ponto(x, altura(i)), escala(x), forca(x))


func _haste(i: int) -> String:
	return "haste_baixo" if musica.notas[i].degrau >= 4 else "haste_cima"


func _notas(no: Node2D) -> void:
	for i in _que_vem():
		var x := lugar(musica.notas[i].tempo)
		if forca(x) >= 1.0:
			_cabeca(no, i, ponto(x, altura(i)), escala(x), 1.0)


## Nota e numero surgem juntos, como um desenho so. Nunca ha duas notas surgindo.
func _nota_surgindo(no: Node2D) -> void:
	for i in _que_vem():
		var x := lugar(musica.notas[i].tempo)
		if forca(x) < 1.0:
			_surgindo.self_modulate.a = forca(x)
			_cabeca(no, i, ponto(x, altura(i)), escala(x), 1.0)
			return


func _nota_da_vez(no: Node2D) -> void:
	var i := da_vez()
	if i < 0 or estados[i] in [Estado.ACERTOU, Estado.SOLTOU_CEDO]:
		return
	var onde := Vector2(LINHA, altura(i))
	if estados[i] in [Estado.AGUDO, Estado.GRAVE]:
		_carimbo(no, "lugar_certo", onde, 1.0, 1.0)
		onde.y += DESVIA if estados[i] == Estado.GRAVE else -DESVIA
	var opaco := 0.92 if estados[i] == Estado.ERROU else 1.0
	_carimbo(no, _haste(i), onde, 1.0, opaco)
	_cabeca(no, i, onde, 1.0, opaco)
	if estados[i] == Estado.ERROU:
		_carimbo(no, "erro_anel", onde, 1.0, 1.0)


func _cabeca(no: Node2D, i: int, onde: Vector2, tamanho: float, opaco: float) -> void:
	var n: Dictionary = musica.notas[i]
	var aberta: bool = n.dura >= 2.0
	_carimbo(no, "nota_%s_%s" % [NOMES[n.corda], "aberta" if aberta else "cheia"], onde, tamanho, opaco)
	# A letra e escrita no tamanho final da tela, para nao sair borrada.
	var t := Transform2D(0.0, Vector2.ONE / K, 0.0, onde + Vector2(0, 13.0 * NOTA * tamanho))
	Letra.escrever(no, t, str(n.dedo), 36.0 * NOTA * tamanho * K, Color(TINTA if aberta else MARFIM, opaco))


func _carimbo(no: Node2D, peca: String, onde: Vector2, tamanho: float, opaco: float) -> void:
	no.draw_set_transform(onde, 0.0, Vector2.ONE * tamanho)
	no.draw_texture_rect(_imagens[peca][0], _imagens[peca][1], false, Color(1, 1, 1, opaco))
	no.draw_set_transform(Vector2.ZERO)
