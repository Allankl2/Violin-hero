extends Node2D
## A partitura que se desenrola: notas, rastros, compassos, trocas de corda e a nota da
## vez. As medidas sao as do design, num quadro de 844 x 474,75.

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Musica := preload("res://tocar/musica.gd")
const AvisoRapido := preload("res://tocar/aviso_rapido.gd")
const Estado := preload("res://tocar/juiz.gd").Estado

const PASTA := "res://tocar/desenho"
const K := 1920.0 / 844.0
## Linha de acerto, rolo, altura do meio e o quanto tudo encolhe ate o rolo.
const LINHA := 214.0
const ROLO := 638.0
const ATRAS_DO_ROLO := 630.0
## Pedaco do rastro mais fino que isto nao aparece, e o Godot reclama de desenhar.
const LASCA := 0.1
const MEIO := 250.0
const ENCOLHE := 0.16
const NOTA := 1.1
## Quanto encolhem a bola, com tudo que a cerca, e o que vai escrito nela. A pauta, o lugar
## das notas, os avisos e a velocidade nao mudam.
const BOLA := 0.74
const LETRA := 0.86
## Nas musicas com nota de meio tempo a nota e menor, e as luzes dela um pouco menos.
const NOTA_MENOR := 0.8545
const LUZ_MENOR := 0.8642
## Com o nome dentro, a nota e mais larga: nota e luz encolhem mais um pouco nas musicas
## com nota de meio tempo, e a haste nas que descem a corda Sol.
const COM_NOME := 0.8455 / NOTA_MENOR
const HASTE_COM_NOME := 0.9894
## Tamanho do que vai escrito na nota: o numero, o nome de 2 letras e o de 3.
const LETRA_DO_NUMERO := 36.0
const LETRA_DO_NOME := {2: 31.0, 3: 27.0}
## Do meio da nota ate a linha de base, em partes do tamanho da letra.
const BASE_DA_LETRA := 13.0 / 36.0
const NOMES_DAS_NOTAS := {"C": "Dó", "D": "Ré", "E": "Mi", "F": "Fá", "G": "Sol", "A": "Lá", "B": "Si"}
## A nota aparece aos poucos neste comeco do caminho.
const APARECE := 41.0
## A nota nova leva um instante para ser ouvida. Por esta parte de batida continua na
## tela o que valia na anterior, para nada piscar nos trechos rapidos.
const ESPERA_OUVIR := 0.35
## Quanto dura o fogo da nota de meio tempo, em batidas.
const FOGO_CURTO := 0.18
## Onde as pecas de nota estao no arquivo do design.
const ORIGEM := Vector2(400, 200)
## Som agudo ou grave: a nota sai do lugar certo, em degraus da pauta.
const DESVIA := 1.24
## Onde comeca a faixa de baixo da tela: a nota grave nao desce atras dela.
const FAIXA_DE_BAIXO := 402.0
## Linhas a mais, para as notas abaixo da pauta: metade da largura e da grossura.
const LINHA_A_MAIS := Vector2(43, 2)

## Riscos que passam na contagem, antes da primeira nota. No 1 nao ha.
const TEMPOS_ANTES := 3
## A bandeira "valendo", depois do aquecimento: quanto vem antes da nota, e quanto fica acima da
## bandeira da corda. Quando a corda troca na mesma nota, sobe outro tanto.
const VALENDO_ANTES := 46.0
const VALENDO_ACIMA := 22.0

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
## Escreve o nome da nota no lugar do numero do dedo.
var com_nome := false
## Aviso das notas de meio tempo que nao sairam certas.
var rapida := AvisoRapido.new()

## Distancia de uma batida, da 1a linha da pauta e entre duas notas vizinhas da pauta.
var _batida := 116.0
var _primeira_linha := 332.0
var _degrau := 20.0
var _tamanho := 1.0
## Topo do pergaminho, altura da bandeira e o quanto a troca de corda vem antes da nota.
var _topo := 106.0
var _bandeira := 89.0
var _troca_antes := 50.3
## Comeco do nome das pecas que mudam com a pauta.
var _pauta := ""
## Fim do nome das pecas que mudam com o que vai escrito na nota.
var _escrito := ""
var _tamanho_da_haste := 1.0

var _imagens := {}
var _fogo: Node2D
var _luz_do_erro: Node2D
var _surgindo: CanvasGroup
var _discos := {}
var _contadas := 0  # notas que ja tem resultado
var _ouvida := -1  # ultima nota que o jogo ouviu tocar, e em que batida
var _ouvida_em := 0.0
var _desenhos: Array[Node2D] = []


func _ready() -> void:
	if musica.desce_ao_sol():
		_pauta = "com_sol_"
		_primeira_linha = 286.0
		_degrau = 18.5
		_topo = 100.0
		_bandeira = 83.0
	if musica.tem_meio_tempo():
		_batida = 168.0
		_tamanho = NOTA_MENOR
		_troca_antes = 45.0
	if com_nome:
		_escrito = "_nome"
		_troca_antes = 45.3 if musica.tem_meio_tempo() else 58.0
		_tamanho *= COM_NOME if musica.tem_meio_tempo() else 1.0
		_tamanho_da_haste = HASTE_COM_NOME if musica.desce_ao_sol() else 1.0
	var dados := Pecas.dados(PASTA)
	for peca in dados:
		if peca.begins_with("nota_") or "haste_" in peca or peca.begins_with("bandeira_") or peca == "valendo" or peca.begins_with("rapida_") or peca.begins_with("erro_anel") or peca.begins_with("lugar_certo") or peca in ["trava", "disco_errou"]:
			var c: Dictionary = dados[peca][0]
			var imagem: Texture2D = load("%s/%s.png" % [PASTA, c.imagem])
			_imagens[peca] = [imagem, Rect2(Vector2(c.x, c.y) / K - ORIGEM, imagem.get_size() / K)]
	_peca(_pauta + "pergaminho")
	_desenho(_compassos)
	_peca(_pauta + "pauta")
	_desenho(_bandeiras)
	_peca(_pauta + "rolo")
	_desenho(_rastros)
	_peca(_pauta + "linha")
	_desenho(_hastes)
	_fogo = _peca("fogo_menor" if musica.tem_meio_tempo() else "fogo")
	_luz_do_erro = _peca("erro_luz")
	_fogo.scale *= BOLA
	_luz_do_erro.scale *= BOLA
	if musica.tem_meio_tempo():
		_luz_do_erro.scale *= LUZ_MENOR
		if com_nome:
			_fogo.scale *= COM_NOME
	_desenho(_nota_da_vez)
	_desenho(_notas)
	_surgindo = CanvasGroup.new()
	add_child(_surgindo)
	_desenho(_nota_surgindo, _surgindo)
	for d in ["certo", "errou", "agudo", "grave", "soltou"]:
		_discos[d] = _peca("disco_" + d)
	rapida.imagens = _imagens
	rapida.peca_da_nota = "rapida_nota_cinza" + (_escrito if com_nome else "_numero")
	rapida.tamanho_da_nota = _tamanho * BOLA
	add_child(rapida)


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
	_contar_resultados()
	var i := da_vez()
	if i > _ouvida and estados[i] in [Estado.TOCANDO, Estado.ACERTOU]:
		_ouvida = i
		_ouvida_em = batida
	i = _de_quem_e_o_aviso(i)
	var y := altura(i) if i >= 0 else 0.0
	var e: Estado = estados[i] if i >= 0 and not falhou_rapido(i) else Estado.VEM
	_fogo.visible = _pega_fogo(i)
	_luz_do_erro.visible = e == Estado.ERROU
	var disco: String = {Estado.ACERTOU: "certo", Estado.ERROU: "errou", Estado.AGUDO: "agudo", Estado.GRAVE: "grave", Estado.SOLTOU_CEDO: "soltou"}.get(e, "")
	for d in _discos:
		_discos[d].visible = d == disco and not _pega_fogo(i)
	if _discos.certo.visible and i == _contadas - 1:
		rapida.tirar()
	for no in [_fogo, _luz_do_erro] + _discos.values():
		no.position = (Vector2(LINHA, y) - ORIGEM * no.scale) * K
	for no in _desenhos:
		no.queue_redraw()


## A musica volta ao comeco desta nota: sem fogo e sem aviso.
func voltar_a(qual: int) -> void:
	_contadas = mini(_contadas, qual)
	_ouvida = mini(_ouvida, qual - 1)
	rapida.limpar()


func _curta(i: int) -> bool:
	return musica.notas[i].dura < 1.0


## Depois da palavra de uma falha, a faixa fica vazia ate a nota curta da vez ter o
## resultado dela. Um "Acertou" ali apareceria e sumiria num instante.
func faixa_vazia(i: int) -> bool:
	return _curta(i) and estados[i] in [Estado.VEM, Estado.TOCANDO] and rapida.falou_depois_de(musica.notas[i].tempo * musica.batida_s())


## Nota de meio tempo que saiu errada, aguda, grave ou solta cedo: nada acende na linha, e
## o aviso vai para a esquerda dela.
func falhou_rapido(i: int) -> bool:
	return i >= 0 and _curta(i) and estados[i] in [Estado.ERROU, Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO]


func _contar_resultados() -> void:
	rapida.atualizar(batida * musica.batida_s())
	while _contadas < estados.size() and not estados[_contadas] in [Estado.VEM, Estado.TOCANDO]:
		if falhou_rapido(_contadas):
			rapida.falhou(estados[_contadas], altura(_contadas), _texto(_contadas), _letra(_contadas) * _tamanho * LETRA, da_vez() > _contadas)
		elif estados[_contadas] != Estado.ACERTOU:
			rapida.tirar()
			rapida.calar()
		_contadas += 1


## O visto da nota curta segue na linha pelo instante em que a proxima ainda nao foi ouvida.
func _de_quem_e_o_aviso(i: int) -> int:
	if espera_ouvir(i) and _curta(i - 1) and estados[i - 1] == Estado.ACERTOU:
		return i - 1
	return i


## A nota curta nao tem rastro nem hora marcada de soltar: pega fogo por um instante, e
## depois vem o visto.
func _pega_fogo(i: int) -> bool:
	if i < 0 or not estados[i] in [Estado.TOCANDO, Estado.ACERTOU]:
		return false
	if _curta(i):
		return i == _ouvida and batida - _ouvida_em < FOGO_CURTO
	return estados[i] == Estado.TOCANDO


## A nota acabou de chegar na linha e o jogo ainda nao teve tempo de ouvir.
func espera_ouvir(i: int) -> bool:
	return i > 0 and estados[i] == Estado.VEM and batida - musica.notas[i].tempo < ESPERA_OUVIR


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
	return LINHA + (tempo - batida) * _batida


func escala(x: float) -> float:
	return 1.0 - ENCOLHE * (x - LINHA) / (ROLO - LINHA)


func altura(i: int) -> float:
	return _na_pauta(musica.notas[i].degrau)


func _na_pauta(degrau: int) -> float:
	return _primeira_linha - degrau * _degrau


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
	for b in range(maxi(floori(musica.notas[0].tempo) - TEMPOS_ANTES, floori(batida)), ceili(batida + (ROLO - LINHA) / _batida) + 1):
		if b > fim:
			break
		if posmod(b, musica.compasso) == 0:
			_risco(no, lugar(b - 0.3), -15.0, 7.0, 1.0)
		else:
			_risco(no, lugar(b), -1.0, 2.0, 0.45)
	for i in _trocas():
		var x := _lugar_da_troca(i)
		_faixa(no, x, -6.0, 13.0, _topo, 400.0, TINTA, 2.0)
		_faixa(no, x, -6.0, 13.0, _topo, 400.0, FUNDAS[musica.notas[i].corda], -2.0)


func _risco(no: Node2D, x: float, de: float, largura: float, opaco: float) -> void:
	_faixa(no, x, de, largura, _na_pauta(8), _primeira_linha, Color(TINTA, opaco), 0.0)


## Faixa em pe, que so aparece entre a linha de acerto e o rolo.
func _faixa(no: Node2D, x: float, de: float, largura: float, alto: float, baixo: float, cor: Color, folga: float) -> void:
	var c := escala(x)
	var a := maxf(LINHA, x + (de - folga) * c)
	var b := minf(ROLO, x + (de + largura + folga) * c)
	if b <= a:
		return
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
	return lugar(musica.notas[i].tempo) - _troca_antes


func _bandeiras(no: Node2D) -> void:
	var trocas := _trocas()
	for i in trocas:
		_bandeira_em(no, "bandeira_" + NOMES[musica.notas[i].corda], _lugar_da_troca(i), _bandeira)
	if musica.aquece == 0:
		return
	var x := lugar(musica.notas[musica.aquece].tempo) - VALENDO_ANTES
	if x > LINHA - 8.0 and x < ROLO:
		var y := _bandeira - VALENDO_ACIMA * (2.0 if musica.aquece in trocas else 1.0)
		_faixa(no, x, -6.0, 6.0, y + 18.0, _topo, Color(TINTA, forca(x)), 0.0)
		_bandeira_em(no, "valendo", x, y)


## A bandeira sai de tras do rolo.
func _bandeira_em(no: Node2D, qual: String, x: float, y: float) -> void:
	var peca: Array = _imagens[qual]
	var cabe := clampf(((ATRAS_DO_ROLO - x) / escala(x) - peca[1].position.x) / peca[1].size.x, 0.0, 1.0)
	var parte := Vector2(cabe, 1.0)
	no.draw_set_transform(ponto(x, y), 0.0, Vector2.ONE * escala(x))
	no.draw_texture_rect_region(peca[0], Rect2(peca[1].position, peca[1].size * parte), Rect2(Vector2.ZERO, peca[0].get_size() * parte), Color(1, 1, 1, forca(x)))
	no.draw_set_transform(Vector2.ZERO)


func _rastros(no: Node2D) -> void:
	var vez := da_vez()
	for i in range(musica.notas.size() - 1, -1, -1):
		var n: Dictionary = musica.notas[i]
		if _curta(i):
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
		_tira(no, de, trava, y, 15.0 * BOLA, TINTA)
		_tira(no, de, trava, y, 10.0 * BOLA, cor)
		if trava > LINHA and trava < ROLO:
			_carimbo(no, "trava", ponto(trava, y), escala(trava) * BOLA, forca(trava))


## Rastro deitado na pauta, em pedacos de 29 contados do fim. Cada pedaco so aparece quando sai
## inteiro do rolo, e surge por igual, como a nota. Uma lasca fina demais nao da para desenhar.
func _tira(no: Node2D, de: float, ate: float, y: float, meia: float, cor: Color) -> void:
	while ate - de > LASCA:
		var a := maxf(de, ate - 29.0)
		if ate < ROLO:
			no.draw_colored_polygon(PackedVector2Array([ponto(a, y - meia), ponto(ate, y - meia), ponto(ate, y + meia), ponto(a, y + meia)]), Color(cor, forca(ate)))
		ate = a


func _hastes(no: Node2D) -> void:
	for i in _que_vem():
		var x := lugar(musica.notas[i].tempo)
		_linhas_a_mais(no, i, x)
		_carimbo(no, _haste(i), ponto(x, altura(i)), escala(x) * _tamanho_da_haste * BOLA, forca(x))


func _haste(i: int) -> String:
	var n: Dictionary = musica.notas[i]
	var baixo: bool = n.degrau > 4 or (n.degrau == 4 and not _curta(i))
	return _pauta + ("haste_baixo" if baixo else "haste_cima") + ("_bandeirinha" if _curta(i) else "") + _escrito


func _linhas_a_mais(no: Node2D, i: int, x: float) -> void:
	for degrau in range(-2, musica.notas[i].degrau - 1, -2):
		var meia := LINHA_A_MAIS * Vector2(BOLA, 1.0) * escala(x)
		no.draw_rect(Rect2(ponto(x, _na_pauta(degrau)) - meia, meia * 2.0), Color(TINTA, forca(x)))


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
	if i < 0 or falhou_rapido(i) or (estados[i] in [Estado.TOCANDO, Estado.ACERTOU, Estado.SOLTOU_CEDO] and not _pega_fogo(i)):
		return
	var onde := Vector2(LINHA, altura(i))
	_linhas_a_mais(no, i, LINHA)
	if estados[i] in [Estado.AGUDO, Estado.GRAVE]:
		_carimbo(no, "lugar_certo" + _escrito, onde, _tamanho * BOLA, 1.0)
		onde.y += DESVIA * _degrau * (1.0 if estados[i] == Estado.GRAVE else -1.0)
		onde.y = minf(onde.y, FAIXA_DE_BAIXO - 32.0 * _tamanho)
	var opaco := 0.92 if estados[i] == Estado.ERROU else 1.0
	_carimbo(no, _haste(i), onde, _tamanho_da_haste * BOLA, opaco)
	_cabeca(no, i, onde, 1.0, opaco)
	if estados[i] == Estado.ERROU:
		_carimbo(no, "erro_anel" + _escrito, onde, _tamanho * BOLA, 1.0)


func _cabeca(no: Node2D, i: int, onde: Vector2, tamanho: float, opaco: float) -> void:
	var n: Dictionary = musica.notas[i]
	var aberta: bool = n.dura >= 2.0
	tamanho *= _tamanho
	_carimbo(no, "nota_%s_%s" % [NOMES[n.corda], "aberta" if aberta else ("ponto" if n.dura == 1.5 else "cheia")] + _escrito, onde, tamanho * BOLA, opaco)
	# A letra e escrita no tamanho final da tela, para nao sair borrada.
	var letra := _letra(i) * tamanho * LETRA
	var t := Transform2D(0.0, Vector2.ONE / K, 0.0, onde + Vector2(0, BASE_DA_LETRA * letra))
	Letra.escrever(no, t, _texto(i), letra * K, Color(TINTA if aberta else MARFIM, opaco))


func _texto(i: int) -> String:
	var n: Dictionary = musica.notas[i]
	return NOMES_DAS_NOTAS[n.nota[0]] + ("#" if "#" in n.nota else "") if com_nome else str(n.dedo)


func _letra(i: int) -> float:
	return NOTA * (LETRA_DO_NOME[_texto(i).length()] if com_nome else LETRA_DO_NUMERO)


func _carimbo(no: Node2D, peca: String, onde: Vector2, tamanho: float, opaco: float) -> void:
	no.draw_set_transform(onde, 0.0, Vector2.ONE * tamanho)
	no.draw_texture_rect(_imagens[peca][0], _imagens[peca][1], false, Color(1, 1, 1, opaco))
	no.draw_set_transform(Vector2.ZERO)
