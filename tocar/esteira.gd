extends Node2D
## A esteira: as notas vem do fundo ate a linha onde se toca, cada uma na pista da corda dela, com
## os alvos, o fogo e os avisos do resultado. As medidas sao do design, numa tela de 1920 x 1080.
##
## O tempo e contado em batidas da melodia. "falta" e quanto falta para a nota chegar na linha:
## zero em cima dela, negativo depois. A pista encolhe com a distancia, pela conta de tamanho().

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Carimbos := preload("res://desenho/carimbos.gd")
const Musica := preload("res://tocar/musica.gd")
const Estado := preload("res://tocar/juiz.gd").Estado

const PASTA := "res://tocar/desenho/esteira"
const MEIO_X := 960.0
const FUGA_Y := 52.0
const LINHA_Y := 700.0
const AVISO_Y := 799.0
const PASSO := 252.0
const ENCOLHE := 0.6
## Meia largura da pista toda, na linha.
const MEIA_PISTA := PASSO * 2.0 + 22.0
## Quantas batidas aparecem antes da linha e depois dela.
const A_VISTA := 3.6
const DEPOIS := 0.32
## O rastro acaba esta parte de batida antes da proxima nota.
const VAO := 0.2
## A nota e o traco surgem aos poucos, nestas partes de batida.
const NOTA_SURGE := 0.43
const TRACO_SURGE := 0.54

## A bola muda de quem e a vez quando faltam estes 20% da nota.
const PASSA_A_VEZ := 0.8
const RASTRO := 30.0
const RASTRO_FORA := 37.0
## Em batidas. Na linha, da menos de um decimo de ponto de altura.
const FINO_DEMAIS := 0.0001
const FOGO_S := 0.34
## O fogo dos dois lados do alvo: onde, tamanho e o quanto um anda adiantado do outro.
const FOGOS := [[Vector2(-106.4, -8), 0.6, 0.0], [Vector2(110.2, -8), 0.56, 0.15]]

## Tudo daqui ate o fim dos avisos e em batidas.
const PULA := 0.16
const FOGO_APAGA := 0.18
const BOLA_SOME := 0.08
const VISTO := 0.55
const AVISO_NO_MINIMO := 1.0
const AVISO_NO_MAXIMO := 2.25
## O aviso da nota de menos de uma batida: o minimo, em segundos e em batidas, e o que aparece e some.
const RAPIDO_S := 0.45
const RAPIDO := 0.9
const RAPIDO_ENTRA_S := 0.06
const RAPIDO_SAI_S := 0.08
const RAPIDO_ENCOLHE_S := 0.1
## Duas falhas iguais, uma logo depois da outra, ficam num aviso so.
const EM_SEGUIDA := 1.01
## Os avisos nao saem da pista nem cobrem o painel dos pontos.
const AVISO_DE_X := 352.0

const CORDAS: PackedStringArray = ["sol", "re", "la", "mi"]
const NOMES: PackedStringArray = ["Sol", "Ré", "Lá", "Mi"]
const CORES: Array[Color] = [Color("b07a4e"), Color("5e9a92"), Color("b5a262"), Color("b0718c")]
const FUNDAS: Array[Color] = [Color("8a4f28"), Color("2f6d65"), Color("7a6418"), Color("87436a")]
const MARFIM := Color("fffcf2")
const MARFIM_DO_ALVO := Color("f2efe5")
const TINTA := Color("121116")
const PRETO := Color("08080a")
const VERMELHO := Color("e0322b")
const CINZA := Color("5f5e5c")
const CINZA_DA_BORDA := Color("8b8986")
const CINZA_DO_NUMERO := Color("1b1b1d")
const NOMES_DAS_NOTAS := {"C": "Dó", "D": "Ré", "E": "Mi", "F": "Fá", "G": "Sol", "A": "Lá", "B": "Si"}
## Tamanho do que vai escrito na bola: o numero, o nome de 2 letras e o de 3. Na Mi, o losango
## deixa menos lugar.
const LETRA_DO_NUMERO := 108.0
const LETRA_DO_NOME := {2: 84.0, 3: 74.0}
const LETRA_NA_MI := 0.9
const LETRA_ACHATA := 0.9
const DISCOS := {Estado.ERROU: ["disco_errou", "Errou"], Estado.AGUDO: ["disco_agudo", "Agudo"], Estado.GRAVE: ["disco_grave", "Grave"], Estado.SOLTOU_CEDO: ["disco_soltou", "Soltou cedo"]}

var musica: Musica
var estados: Array = []
## Batida da melodia que esta na linha. Negativa antes de comecar.
var batida := -4.0
## Escreve o nome da nota no lugar do numero do dedo.
var com_nome := false

var _carimbos := Carimbos.new(PASTA)
## Em que batida o jogo ouviu cada nota comecar, e em que batida deu o resultado.
var _ouviu_em := PackedFloat64Array()
var _deu_em := PackedFloat64Array()
## A esteira parou de andar: o aviso que ainda surgia aparece todo.
var _parou := false
var _tempo := 0.0


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_ouviu_em.resize(musica.notas.size())
	_deu_em.resize(musica.notas.size())
	voltar_a(0)


func _process(delta: float) -> void:
	_tempo += 0.0 if Pecas.parado else delta


func atualizar() -> void:
	for i in estados.size():
		if estados[i] == Estado.VEM:
			_ouviu_em[i] = INF
			_deu_em[i] = INF
			continue
		if _ouviu_em[i] == INF:
			_ouviu_em[i] = batida
		if estados[i] != Estado.TOCANDO and _deu_em[i] == INF:
			_deu_em[i] = batida
	queue_redraw()


## A musica volta ao comeco desta nota: sem fogo e sem aviso, nem das de antes.
func voltar_a(qual: int) -> void:
	for i in _deu_em.size():
		_ouviu_em[i] = INF if i >= qual else -INF
		_deu_em[i] = _ouviu_em[i]


func mostrar_inteiro() -> void:
	_parou = true
	queue_redraw()


## A nota que esta na linha: fica nela ate a proxima chegar. -1 antes da primeira e nos silencios.
func da_vez() -> int:
	var qual := _ultima_que_chegou()
	if qual >= 0 and batida > musica.notas[qual].tempo + musica.notas[qual].dura:
		return -1
	return qual


func _ultima_que_chegou() -> int:
	var qual := -1
	for i in musica.notas.size():
		if musica.notas[i].tempo > batida:
			break
		qual = i
	return qual


## 1 na linha, e menor quanto mais longe.
static func tamanho(falta: float) -> float:
	return 1.0 / (1.0 + ENCOLHE * falta)


static func altura(falta: float) -> float:
	return FUGA_Y + (LINHA_Y - FUGA_Y) * tamanho(falta)


static func lugar(corda: int, falta: float) -> Vector2:
	return Vector2(MEIO_X + (corda - 1.5) * PASSO * tamanho(falta), altura(falta))


## Para onde a plateia olha: a proxima nota, passando de uma para a outra sem pular.
func para_olhar() -> Vector2:
	var antes := _ultima_que_chegou()
	if antes + 1 >= musica.notas.size():
		return Vector2(MEIO_X, 600)
	var proxima: Dictionary = musica.notas[antes + 1]
	var onde := lugar(proxima.corda, minf(proxima.tempo - batida, A_VISTA))
	if antes < 0:
		return onde
	var de: Dictionary = musica.notas[antes]
	return lugar(de.corda, 0.0).lerp(onde, smoothstep(0.0, 0.45, batida - de.tempo))


func _curta(i: int) -> bool:
	return musica.notas[i].dura < 1.0


func _falhou(i: int) -> bool:
	return DISCOS.has(estados[i])


func _draw() -> void:
	var vez := _de_quem_e_a_vez()
	_carimbos.por(self, "fundo")
	if vez >= 0:
		_carimbos.por(self, "faixa_" + CORDAS[musica.notas[vez].corda])
	_tracos()
	_carimbos.por(self, "linhas_e_bordas")
	if vez >= 0:
		_carimbos.por(self, "linha_" + CORDAS[musica.notas[vez].corda])
	_valendo()
	_carimbos.por(self, "linha_de_acerto")
	_alvos()
	var vista := _a_vista()
	for i in vista:
		_rastro(i)
	for i in vista:
		_fogo(i)
	var caixas := _aviso_rapido()
	# As que ja chegaram por tras das que ainda vem: a proxima passa na frente do que sobrou.
	for i in vista:
		if musica.notas[i].tempo < batida:
			_bola_na_linha(i)
	for i in vista:
		var falta: float = musica.notas[i].tempo - batida
		if falta >= 0.0:
			_bola(i, falta, _surge(falta, NOTA_SURGE))
	vista.reverse()
	for i in vista:
		var opaco := aviso(i)
		if opaco > 0.0:
			caixas.append([_quadro(i, 58.0, 78.0, opaco), opaco])
	for i in vista:
		_visto(i, caixas)


## Das mais longe para as mais perto. As que passaram ficam mais um pouco, pelos avisos.
func _a_vista() -> Array:
	var r := []
	for i in musica.notas.size():
		var n: Dictionary = musica.notas[i]
		if n.tempo - batida >= A_VISTA:
			break
		if n.tempo + n.dura > batida - AVISO_NO_MAXIMO:
			r.push_front(i)
	return r


## A corda acesa: a da proxima nota que ainda nao esta acabando. -1 depois da ultima.
func _de_quem_e_a_vez() -> int:
	for i in musica.notas.size():
		if musica.notas[i].tempo + musica.notas[i].dura * PASSA_A_VEZ > batida:
			return i
	return -1


static func _surge(falta: float, em: float) -> float:
	return clampf((A_VISTA - falta) / em, 0.0, 1.0)


func _tracos() -> void:
	var valendo := roundi(musica.notas[musica.aquece].tempo) if musica.aquece > 0 else -1000
	for b in range(ceili(batida - DEPOIS), floori(batida + A_VISTA) + 1):
		if b == valendo:
			continue
		var falta := b - batida
		var c := tamanho(falta)
		var compasso := posmod(b, musica.compasso) == 0
		var alto := (9.0 if compasso else 4.0) * c * c
		# O do compasso vem um pouco depois da nota, para nao ficar escondido atras dela.
		var onde := falta + (0.3 if compasso else 0.0)
		var meia := MEIA_PISTA * tamanho(onde)
		draw_rect(Rect2(MEIO_X - meia, altura(onde) - alto / 2.0, meia * 2.0, alto), Color(MARFIM, _surge(falta, TRACO_SURGE) * (0.62 if compasso else 0.2)))


## No aquecimento, a linha branca e a bandeira vem com a primeira nota que conta.
func _valendo() -> void:
	if musica.aquece == 0:
		return
	var falta: float = musica.notas[musica.aquece].tempo - batida
	if falta > A_VISTA or falta < -DEPOIS:
		return
	var c := tamanho(falta)
	var y := altura(falta)
	var cor := Color(MARFIM, _surge(falta, NOTA_SURGE))
	draw_rect(Rect2(MEIO_X - MEIA_PISTA * c, y - 6.0 * c * c, MEIA_PISTA * 2.0 * c, 12.0 * c * c), cor)
	_carimbos.por(self, "valendo", Vector2(MEIO_X + (MEIA_PISTA + 17.0) * c, y), Vector2.ONE * c, Color(1, 1, 1, cor.a))


func _alvos() -> void:
	for corda in 4:
		var onde := lugar(corda, 0.0)
		_carimbos.por(self, "alvo_" + CORDAS[corda], onde)
		# A bola cinza que some deixaria ver o nome por tras dela.
		if range(musica.notas.size()).any(func(i: int) -> bool: return musica.notas[i].corda == corda and estados[i] == Estado.ERROU and batida - _deu_em[i] < 0.5):
			continue
		if com_nome:
			_escrever("corda", onde + Vector2(0, -10), 32.0, MARFIM_DO_ALVO)
			_escrever(NOMES[corda], onde + Vector2(0, 36), 46.0, MARFIM_DO_ALVO)
		else:
			_escrever(NOMES[corda], onde + Vector2(0, 20), 56.0, MARFIM_DO_ALVO)


func _escrever(frase: String, onde: Vector2, letra: float, cor: Color, lado := Letra.Lado.MEIO) -> void:
	Letra.escrever(self, Transform2D(0.0, onde), frase, letra, cor, lado, 0.0, true)


## Ate quando, contado do comeco dela, a nota certa queima.
func _queima_ate(i: int) -> float:
	var n: Dictionary = musica.notas[i]
	var ouviu: float = _ouviu_em[i] - n.tempo + PULA
	if _curta(i):
		return maxf(ouviu, _deu_em[i] - n.tempo)
	return maxf(ouviu, n.dura - VAO)


func _rastro(i: int) -> void:
	if _curta(i):
		return
	var n: Dictionary = musica.notas[i]
	var falta: float = n.tempo - batida
	var fim: float = falta + n.dura - VAO
	if fim <= 0.0:
		return
	var estado: Estado = estados[i]
	if falta >= 0.0:
		_tira(n.corda, falta, fim, FUNDAS[n.corda], CORES[n.corda], _surge(falta, NOTA_SURGE), "fim_da_nota")
	elif estado == Estado.VEM or estado == Estado.AGUDO or estado == Estado.GRAVE:
		_tira(n.corda, 0.0, fim, FUNDAS[n.corda], CORES[n.corda], 1.0, "fim_da_nota")
	elif estado == Estado.ERROU or estado == Estado.SOLTOU_CEDO:
		var opaco := 1.0 - clampf((batida - _deu_em[i] - 0.38) / 0.3, 0.0, 1.0) if estado == Estado.ERROU else 1.0
		_tira(n.corda, 0.17, fim, CINZA, CINZA_DA_BORDA, opaco, "fim_da_nota_cinza")
	else:
		_tira(n.corda, 0.0, fim, MARFIM, MARFIM, 1.0, "fim_da_nota")


## O rastro deitado na pista. Os lados sao retos: tudo encolhe para o mesmo ponto.
func _tira(corda: int, de: float, ate: float, cor: Color, borda: Color, opaco: float, ponta: String) -> void:
	var acaba := minf(ate, A_VISTA)
	if cantos(corda, de, acaba, RASTRO).is_empty() or opaco <= 0.0:
		return
	for faixa in [[RASTRO_FORA, PRETO], [RASTRO, cor]]:
		var quatro := cantos(corda, de, acaba, faixa[0])
		draw_colored_polygon(quatro, Color(faixa[1], opaco))
		if faixa[0] == RASTRO:
			quatro.append(quatro[0])
			draw_polyline(quatro, Color(borda, opaco), 3.0, true)
	if ate < A_VISTA:
		var c := tamanho(ate)
		_carimbos.por(self, ponta, lugar(corda, acaba), Vector2(c, maxf(c * c, 0.12)), Color(1, 1, 1, opaco))


## Os cantos do pedaco da pista entre duas distancias, com esta meia largura na linha. Vazio quando ele
## e tao fino que nem se ve: o Godot nao desenha um assim, e reclama no registro.
static func cantos(corda: int, de: float, ate: float, meia: float) -> PackedVector2Array:
	if ate - de < FINO_DEMAIS:
		return []
	var a := lugar(corda, de)
	var b := lugar(corda, ate)
	var largo_a := Vector2(meia * tamanho(de), 0)
	var largo_b := Vector2(meia * tamanho(ate), 0)
	return [a - largo_a, b - largo_b, b + largo_b, a + largo_a]


## O quanto a luz atras do alvo aparece, de 0 a 1.
func fogo(i: int) -> float:
	var n: Dictionary = musica.notas[i]
	var ha: float = batida - n.tempo
	var estado: Estado = estados[i]
	if ha <= 0.0 or not (estado == Estado.TOCANDO or estado == Estado.ACERTOU or _desafinada(i) and not _curta(i)):
		return 0.0
	var fim: float = n.dura - VAO if _desafinada(i) else _queima_ate(i)
	return 1.0 if estado == Estado.TOCANDO else 1.0 - clampf((ha - fim) / FOGO_APAGA, 0.0, 1.0)


func _desafinada(i: int) -> bool:
	return estados[i] == Estado.AGUDO or estados[i] == Estado.GRAVE


## A luz atras do alvo e as duas chamas. Agudo e grave so tem um pouco da luz.
func _fogo(i: int) -> void:
	var opaco := fogo(i)
	if opaco <= 0.0:
		return
	var desafinada := _desafinada(i)
	var onde := lugar(musica.notas[i].corda, 0.0)
	_carimbos.por(self, "luz_do_acerto", onde, Vector2.ONE * (0.8 + 0.25 * _pulo(i)), Color(1, 1, 1, opaco * (0.3 if desafinada else 0.75)))
	if desafinada:
		return
	for f in FOGOS:
		var alto := lerpf(0.92, 1.12, _vai_e_vem(_tempo + f[2], FOGO_S))
		_carimbos.por(self, "chama", onde + f[0], Vector2(f[1], f[1] * alto), Color(1, 1, 1, opaco * 0.95))


## De 1 a 0 logo depois de o jogo ouvir a nota.
func _pulo(i: int) -> float:
	return 1.0 - clampf((batida - _ouviu_em[i]) / PULA, 0.0, 1.0)


static func _vai_e_vem(tempo: float, dura: float) -> float:
	return 0.5 - cos(tempo / dura * PI) / 2.0


func _texto(i: int) -> String:
	var n: Dictionary = musica.notas[i]
	return NOMES_DAS_NOTAS[n.nota[0]] + ("#" if "#" in n.nota else "") if com_nome else str(n.dedo)


func _bola(i: int, falta: float, opaco: float, estica := 1.0) -> void:
	var c := tamanho(falta)
	_bola_em(i, Transform2D(0.0, Vector2(c, maxf(c * c, c * 0.42) * estica), 0.0, lugar(musica.notas[i].corda, falta)), opaco, false)


func _bola_em(i: int, forma: Transform2D, opaco: float, cinza: bool) -> void:
	if opaco <= 0.0:
		return
	var corda: int = musica.notas[i].corda
	_carimbos.por_em(self, "bola_%s%s" % [CORDAS[corda], "_cinza" if cinza else ""], forma, Color(1, 1, 1, opaco))
	var texto := _texto(i)
	var letra: float = (LETRA_DO_NOME[texto.length()] if com_nome else LETRA_DO_NUMERO) * (LETRA_NA_MI if corda == 3 else 1.0)
	# Escrita ja no tamanho em que aparece, para nao sair borrada.
	var c := forma.x.x
	var onde := forma * Transform2D(0.0, Vector2(1.0 / c, LETRA_ACHATA / c), 0.0, Vector2(0, letra * 0.36 * LETRA_ACHATA))
	Letra.escrever(self, onde, texto, letra * c, Color(CINZA_DO_NUMERO if cinza else TINTA, opaco), Letra.Lado.MEIO, 0.0, true)


## A nota que chegou espera em cima da linha, na cor dela, ate o jogo dar o resultado.
func _bola_na_linha(i: int) -> void:
	var ha: float = batida - musica.notas[i].tempo
	match estados[i]:
		Estado.VEM:
			_bola(i, 0.0, 1.0)
		Estado.TOCANDO:
			_bola(i, 0.0, 1.0, 1.0 + 0.12 * _pulo(i))
		Estado.ACERTOU:
			_bola(i, 0.0, 1.0 - clampf((ha - _queima_ate(i)) / BOLA_SOME, 0.0, 1.0), 1.0 + 0.12 * _pulo(i))
		Estado.AGUDO, Estado.GRAVE:
			if not _curta(i):
				_bola(i, 0.0, 1.0 - clampf((ha - musica.notas[i].dura + VAO) / BOLA_SOME, 0.0, 1.0))
		Estado.SOLTOU_CEDO:
			if not _curta(i):
				_bola(i, 0.0, 1.0 - clampf((batida - _deu_em[i]) / BOLA_SOME, 0.0, 1.0))
		Estado.ERROU:
			var deu := batida - _deu_em[i]
			if not _curta(i) and deu < 0.8:
				var opaco := 1.0 - smoothstep(0.5, 0.8, deu)
				var onde := lugar(musica.notas[i].corda, 0.0)
				_carimbos.por(self, "luz_do_erro", onde, Vector2.ONE, Color(1, 1, 1, opaco * 0.55 * (1.0 - clampf(deu / 0.5, 0.0, 1.0))))
				_bola_em(i, Transform2D(0.0, onde), opaco * (1.0 - clampf((deu - 0.25) / 0.25, 0.0, 1.0)), true)


## O quadro com o disco e a palavra, embaixo do alvo. Devolve de onde ate onde ele vai.
func _quadro(i: int, letra: float, texto_x: float, opaco: float) -> Vector2:
	var disco: Array = DISCOS[estados[i]]
	var largo := Letra.largura(disco[1], letra) + texto_x + 18.0
	var c := tamanho(-DEPOIS)
	var x := clampf(lugar(musica.notas[i].corda, -DEPOIS * 0.62).x - largo / 2.0, maxf(AVISO_DE_X, MEIO_X - MEIA_PISTA * c + 30.0), MEIO_X + MEIA_PISTA * c - largo - 8.0)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(TINTA, opaco)
	caixa.border_color = Color(VERMELHO if estados[i] == Estado.ERROU else MARFIM, opaco)
	caixa.set_border_width_all(5)
	caixa.set_corner_radius_all(16)
	draw_style_box(caixa, Rect2(x - 2.5, AVISO_Y - 37.5, largo + 5.0, 71.0))
	var mexe := -5.0 * _vai_e_vem(_tempo, 0.3) if estados[i] == Estado.AGUDO or estados[i] == Estado.GRAVE else 0.0
	_carimbos.por(self, disco[0], Vector2(x + 40.0, AVISO_Y - 2.0 + mexe), Vector2.ONE * 0.45, Color(1, 1, 1, opaco))
	_escrever(disco[1], Vector2(x + texto_x, AVISO_Y + (18.0 if letra > 56.0 else 16.0)), letra, Color(MARFIM, opaco), Letra.Lado.ESQUERDA)
	return Vector2(x, x + largo)


## O quanto aparece o aviso de uma nota de uma batida ou mais, de 0 a 1. Fica uma batida, ou mais
## se a proxima demora.
func aviso(i: int) -> float:
	if _curta(i) or not _falhou(i):
		return 0.0
	var ha := batida - _deu_em[i]
	var dura := AVISO_NO_MAXIMO
	if i + 1 < musica.notas.size():
		dura = clampf(musica.notas[i + 1].tempo - _deu_em[i] + 0.05, AVISO_NO_MINIMO, AVISO_NO_MAXIMO)
	if ha < 0.0 or ha >= dura:
		return 0.0
	return (1.0 if _parou else clampf(ha / 0.1, 0.0, 1.0)) * (1.0 - smoothstep(dura - 0.25, dura, ha))


## Qual nota de menos de uma batida esta no aviso, e o quanto ele aparece: a ultima que falhou. Outra
## falha toma o lugar; a do mesmo jeito, logo em seguida, so troca a bola. -1 sem aviso.
func aviso_rapido() -> Array:
	var qual := -1
	for i in musica.notas.size():
		if _curta(i) and _falhou(i) and _deu_em[i] <= batida and _deu_em[i] > -INF:
			qual = i
	if qual < 0:
		return [-1, 0.0]
	var desde := _deu_em[qual]
	var some := desde + maxf(RAPIDO_S / musica.batida_s(), RAPIDO)
	for i in range(qual - 1, -1, -1):
		if not _curta(i) or not _falhou(i):
			continue
		if estados[i] != estados[qual] or _deu_em[qual] - _deu_em[i] >= EM_SEGUIDA:
			break
		desde = _deu_em[i]
	# O aviso de uma nota maior toma o lugar.
	for i in range(qual + 1, musica.notas.size()):
		if not _curta(i) and _falhou(i):
			some = minf(some, _deu_em[i])
			break
	if batida >= some:
		return [-1, 0.0]
	var b := musica.batida_s()
	var entra := 1.0 if _parou else clampf((batida - desde) * b / RAPIDO_ENTRA_S, 0.0, 1.0)
	return [qual, entra * (1.0 - smoothstep(some - RAPIDO_SAI_S / b, some, batida))]


## A bola fica cinza, encolhe e entra no aviso.
func _aviso_rapido() -> Array:
	var qual: int = aviso_rapido()[0]
	var opaco: float = aviso_rapido()[1]
	if qual < 0:
		return []
	var caixa := _quadro(qual, 54.0, 168.0, opaco)
	var encolheu := smoothstep(0.0, RAPIDO_ENCOLHE_S / musica.batida_s(), batida - _deu_em[qual])
	var onde := lugar(musica.notas[qual].corda, 0.0).lerp(Vector2(caixa.x + 118.0, AVISO_Y - 2.0), encolheu)
	_bola_em(qual, Transform2D(0.0, Vector2.ONE * lerpf(1.0, 0.42, encolheu), 0.0, onde), maxf(opaco, 1.0 - encolheu), true)
	return [[caixa, opaco]]


## O quanto aparece o visto da nota certa, de 0 a 1.
func visto(i: int) -> float:
	if estados[i] != Estado.ACERTOU or _deu_em[i] == -INF:
		return 0.0
	var ha: float = batida - musica.notas[i].tempo - _queima_ate(i)
	return clampf(ha / 0.08, 0.0, 1.0) * (1.0 - smoothstep(VISTO - 0.17, VISTO, ha))


## Nao entra em cima de um aviso: ali o fogo ja disse que acertou.
func visto_na_tela(i: int, caixas: Array) -> float:
	var x := lugar(musica.notas[i].corda, -DEPOIS * 0.62).x
	var opaco := visto(i)
	for caixa in caixas:
		if x + 32.0 > caixa[0].x and x - 32.0 < caixa[0].y:
			opaco *= 1.0 - caixa[1]
	return opaco


func _visto(i: int, caixas: Array) -> void:
	var opaco := visto_na_tela(i, caixas)
	if opaco > 0.0:
		_carimbos.por(self, "disco_certo", Vector2(lugar(musica.notas[i].corda, -DEPOIS * 0.62).x, AVISO_Y), Vector2.ONE * 0.5, Color(1, 1, 1, opaco))
