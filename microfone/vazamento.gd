extends Node
## Diz com que forca a musica do jogo volta pelo microfone.
##
## O jogo sabe o som que tocou e quando. O que o microfone ouviu e que combina com ele e a musica,
## e o resto e a sala ou o violino. Assim a medida vale tambem com a pessoa ja tocando. Uma batida
## sozinha e curta demais para isso, e ai so vale se nao houver outro som alto junto.

## A forca da musica no microfone, em dB, como o volume do reconhecedor. no_maximo_db: com outro som
## junto, uma musica baixa some no meio dele, e ela pode estar ate aqui.
signal mediu(musica_db: float, no_maximo_db: float)
## A musica baixou, nas ultimas batidas.
signal baixou

const Fourier := preload("res://microfone/fourier.gd")
const Margens := preload("res://ajustes/margens.gd")
const Microfone := preload("res://microfone/microfone.gd")
const TAXA := 11025.0
const TAMANHO := 512
## Os pedacos seguidos dividem metade do som, e a janela esconde as pontas: cada um traz so esta
## parte de som novo.
const NOVO_EM_CADA := 0.585
## Bem abaixo do violino, onde so ha ronco.
const PRIMEIRA_FAIXA := 2
## Menos musica que isto nao da para medir.
const MINIMO_S := 1.0
## O som chega em blocos: espera o ultimo por este tempo a mais.
const FOLGA_S := 0.15
const CALADO_DB := -120.0
## Onde a musica tem menos que esta parte da frequencia mais forte dela, nao da para comparar.
const TEM_MUSICA := 1e-5
## Quantas vezes o erro da conta, com outro som junto, a musica ainda pode passar do medido.
const ERRO_VEZES := 4.0
const TETO_DA_VOLTA := 0.75

const BATIDA_A_CADA_S := 2.0
const BATIDAS_BAIXAS := 2
## Com uma nota do violino soando, a proxima batida espera no maximo isto, para a nota ser ouvida.
const ESPERA_A_NOTA_S := 1.2
## Depois de tantas batidas sem saber, nao espera mais: nao e a pessoa tocando, e outra musica na sala.
const ESPERA_VEZES := 2
## Uma batida some no meio de outro som mais forte que o limite mais isto.
const OUTRO_SOM_DB := 6.0
## Uma batida com o erro da conta tao grande nao diz que a musica esta alta. Com outra musica bem alta
## na sala, algumas saem altas por acaso, e cada uma fazia comecar a contar de novo.
const DUVIDA_DB := 9.5
## Batidas com outro som alto junto, em que nao da para saber. Depois delas, segue assim mesmo.
const NAO_SEI_NO_MAXIMO := 4

enum Batida { BAIXA, ALTA, NAO_SEI }

var microfone: Microfone
var som: AudioStream
var limite_db := 0.0

var _tocador := AudioStreamPlayer.new()
var _conta: Thread
## O trecho da musica que esta sendo medido, em segundos dela.
var _trecho := Vector2.ZERO
var _medindo := false
var _esperando := false
var _batida := Vector2.ZERO
var _ate_a_batida := 0.0
var _zeros := PackedFloat64Array()
var _baixas := 0
var _nao_sei := 0
## A hora em que o jogo parou de tocar a musica, ou a ultima batida.
var _calou_em := 0.0


func _ready() -> void:
	_tocador.stream = som
	_tocador.volume_db = Margens.MUSICA_DB
	add_child(_tocador)


func _exit_tree() -> void:
	parar()


func parar() -> void:
	_medindo = false
	_esperando = false
	_tocador.stop()
	if _conta:
		_conta.wait_to_finish()
		_conta = null
	if microfone:
		microfone.guardar_som(0.0)


## A musica vai comecar: ouve este trecho dela.
func medir(trecho: Vector2, atraso: float) -> void:
	parar()
	_trecho = trecho
	_medindo = true
	microfone.guardar_som(trecho.y + atraso + 2.0 * FOLGA_S)


## Chame a cada quadro com a musica andando. comecou_em: a hora em que ela estava no zero, ja com
## o atraso do som.
func seguir(agora: float, comecou_em: float) -> void:
	if not _medindo:
		return
	if _conta:
		if not _conta.is_alive():
			_entregar_a_conta()
	elif agora > comecou_em + _trecho.y + FOLGA_S:
		var gravado := microfone.som_ate_agora()
		microfone.guardar_som(0.0)
		_medindo = _contar(gravado, comecou_em, _trecho, _trecho)


## A musica parou no meio do trecho: vale o que ja entrou, se der. Mesmos tempos de seguir.
func parou(comecou_em: float) -> void:
	if not _medindo or _conta:
		return
	var gravado := microfone.som_ate_agora()
	microfone.guardar_som(0.0)
	if gravado.is_empty():
		_medindo = false
		return
	var ate: float = gravado.hora + gravado.amostras.size() / gravado.taxa - comecou_em
	var ouvido := Vector2(_trecho.x, minf(_trecho.y, ate))
	_medindo = ouvido.y - ouvido.x >= MINIMO_S and _contar(gravado, comecou_em, ouvido, _trecho)


## A medida do que entrou antes de a musica parar, agora.
func entregar() -> void:
	if _medindo and _conta:
		_entregar_a_conta()


func _entregar_a_conta() -> void:
	var r: Dictionary = _conta.wait_to_finish()
	_conta = null
	_medindo = false
	mediu.emit(r.musica_db, r.no_maximo_db)


## Nada do que o jogo tocou chega mais ao microfone nesta hora.
func calado(hora: float, atraso: float) -> bool:
	return not _tocador.playing and hora > _calou_em + atraso + FOLGA_S


## Com a musica parada, toca uma batida da contagem de vez em quando, ate a musica baixar.
func esperar_baixar(trecho: Vector2, batida: Vector2, agora: float) -> void:
	parar()
	_calou_em = agora
	_trecho = trecho
	_batida = batida
	_esperando = true
	_baixas = 0
	_nao_sei = 0
	_ate_a_batida = BATIDA_A_CADA_S


## atraso: entre o jogo tocar e o microfone ouvir. ouvindo_nota: uma nota do violino esta soando.
func esperar(delta: float, agora: float, atraso: float, ouvindo_nota := false) -> void:
	if not _esperando:
		return
	_ate_a_batida -= delta
	if _conta:
		if not _conta.is_alive():
			var r: Dictionary = _conta.wait_to_finish()
			_conta = null
			_julgar(o_que_foi(r.musica_db, r.tudo_db, limite_db, r.no_maximo_db))
		return
	if _ate_a_batida <= (-ESPERA_A_NOTA_S if ouvindo_nota and _nao_sei < ESPERA_VEZES else 0.0) and _zeros.is_empty() and not _tocador.playing:
		_ate_a_batida = BATIDA_A_CADA_S
		microfone.guardar_som(_batida.y - _batida.x + atraso + 1.0)
		_tocador.play(_batida.x)
	elif _tocador.playing:
		var onde := _tocador.get_playback_position()
		if onde > _batida.x:
			_zeros.append(agora - onde - AudioServer.get_time_since_last_mix())
		if onde > _batida.y:
			_tocador.stop()
			_calou_em = agora
	elif not _zeros.is_empty():
		_zeros.sort()
		var zero := _zeros[_zeros.size() / 2] + atraso
		if agora > zero + _batida.y + FOLGA_S:
			_zeros.clear()
			var gravado := microfone.som_ate_agora()
			microfone.guardar_som(0.0)
			if not _contar(gravado, zero, _batida, _trecho):
				_julgar(Batida.NAO_SEI)


func _julgar(foi: Batida) -> void:
	match foi:
		Batida.BAIXA:
			_baixas += 1
		Batida.NAO_SEI:
			_nao_sei += 1
		Batida.ALTA:
			_baixas = 0
			_nao_sei = 0
	if _baixas >= BATIDAS_BAIXAS or _nao_sei >= NAO_SEI_NO_MAXIMO:
		_esperando = false
		baixou.emit()


static func o_que_foi(musica_db: float, tudo_db: float, limite: float, no_maximo_db := -INF) -> Batida:
	if musica_db > limite:
		return Batida.ALTA if no_maximo_db - musica_db <= DUVIDA_DB else Batida.NAO_SEI
	return Batida.BAIXA if tudo_db <= limite + OUTRO_SOM_DB else Batida.NAO_SEI


## Falso quando o microfone nao ouviu o trecho. A forca sai como a que a musica tem em vale_por.
func _contar(gravado: Dictionary, comecou_em: float, trecho: Vector2, vale_por: Vector2) -> bool:
	if gravado.is_empty():
		return false
	var de := maxf(trecho.x, gravado.hora - comecou_em)
	var ate := minf(trecho.y, gravado.hora + gravado.amostras.size() / gravado.taxa - comecou_em)
	if ate - de < minf(MINIMO_S, (trecho.y - trecho.x) * 0.9):
		return false
	var tocado := som
	_conta = Thread.new()
	_conta.start(func() -> Dictionary:
		var musica := da_musica(tocado, Vector2(de, ate))
		var r := comparar(reduzir(gravado.amostras, gravado.taxa, comecou_em + de - gravado.hora, musica.size()), musica)
		if trecho != vale_por:
			var a_mais := forca_db(da_musica(tocado, vale_por)) - forca_db(musica)
			for qual in r:
				r[qual] = maxf(CALADO_DB, r[qual] + a_mais)
		return r)
	return true


## O som deste trecho da musica, num canal so.
static func da_musica(tocado: AudioStream, trecho: Vector2) -> PackedFloat32Array:
	var toca := tocado.instantiate_playback()
	toca.start(trecho.x)
	var taxa := AudioServer.get_mix_rate()
	var dois := toca.mix_audio(1.0, int((trecho.y - trecho.x) * taxa))
	var um := PackedFloat32Array()
	um.resize(dois.size())
	for i in dois.size():
		um[i] = (dois[i].x + dois[i].y) * 0.5
	return reduzir(um, taxa, 0.0, int(um.size() / taxa * TAXA) - 1)


## O som a partir deste segundo, com menos amostras: cada uma e a media das que ela cobre.
static func reduzir(x: PackedFloat32Array, taxa: float, de_s: float, quantas: int) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(quantas)
	var passo := taxa / TAXA
	for i in quantas:
		var de := maxi(0, int(de_s * taxa + i * passo))
		var ate := mini(x.size(), int(de_s * taxa + (i + 1) * passo))
		var soma := 0.0
		for j in range(de, ate):
			soma += x[j]
		r[i] = soma / maxi(1, ate - de)
	return r


static func forca_db(x: PackedFloat32Array) -> float:
	var soma := 0.0
	for v in x:
		soma += v * v
	return 10.0 * log(soma / maxi(1, x.size()) + 1e-12) / log(10.0)


## Quanto do som ouvido e a musica, em dB, e quanto e tudo. Em cada frequencia, a parte que muda
## junto com a musica de um pedaco para o outro diz quanto dela voltou. Uma corda parada na mesma
## nota da musica tambem parece mudar junto, e ali a volta parece enorme. Uma nota so ocupa poucas
## frequencias: a volta de cada uma, para mais ou para menos, conta no maximo a que tres quartos
## delas nao passam. A soma de todas acha tambem a caixinha sem graves, em que mais da metade das
## frequencias quase nao volta.
static func comparar(ouvido: PackedFloat32Array, musica: PackedFloat32Array) -> Dictionary:
	var fourier := Fourier.new(TAMANHO)
	var meio := TAMANHO / 2
	var junto_re := PackedFloat64Array()
	var junto_im := PackedFloat64Array()
	var da_musica_ := PackedFloat64Array()
	var ouvida := PackedFloat64Array()
	for soma in [junto_re, junto_im, da_musica_, ouvida]:
		soma.resize(meio)
	var pedacos := 0
	for de in range(0, mini(ouvido.size(), musica.size()) - TAMANHO + 1, meio):
		var partes := fourier.transformar(musica, de, ouvido)
		var re := partes[0]
		var im := partes[1]
		pedacos += 1
		for k in range(PRIMEIRA_FAIXA, meio):
			# Os dois sons foram juntos na mesma conta: aqui se separam.
			var o := TAMANHO - k
			var mr := (re[k] + re[o]) * 0.5
			var mi := (im[k] - im[o]) * 0.5
			var our := (im[k] + im[o]) * 0.5
			var oui := (re[o] - re[k]) * 0.5
			junto_re[k] += our * mr + oui * mi
			junto_im[k] += oui * mr - our * mi
			da_musica_[k] += mr * mr + mi * mi
			ouvida[k] += our * our + oui * oui
	var novos := pedacos * NOVO_EM_CADA
	if novos <= 1.0:
		return {"musica_db": CALADO_DB, "tudo_db": CALADO_DB, "no_maximo_db": CALADO_DB}
	var mais_forte := 0.0
	for k in range(PRIMEIRA_FAIXA, meio):
		mais_forte = maxf(mais_forte, da_musica_[k])
	var tudo := 0.0
	var toda := 0.0
	var voltas: Array[Vector2] = []  # (quanto voltou, quanto conta)
	var erros: Array[Vector2] = []
	for k in range(PRIMEIRA_FAIXA, meio):
		tudo += ouvida[k]
		toda += da_musica_[k]
		if da_musica_[k] <= mais_forte * TEM_MUSICA:
			continue
		var combina := (junto_re[k] * junto_re[k] + junto_im[k] * junto_im[k]) / da_musica_[k]
		var conta := sqrt(da_musica_[k])
		# Dois sons sem relacao combinam um pouco por acaso: desconta.
		voltas.append(Vector2((novos * combina - ouvida[k]) / (novos - 1.0) / da_musica_[k], conta))
		erros.append(Vector2(ouvida[k] / novos / da_musica_[k], conta))
	var teto := maxf(0.0, _ate_esta_parte(voltas, TETO_DA_VOLTA))
	var volta := 0.0
	for v in voltas:
		volta += clampf(v.x, -teto, teto) * v.y * v.y / toda
	volta = maxf(0.0, volta)
	var janela := 0.0
	for v in fourier.janela:
		janela += v * v
	var escala := 2.0 / (TAMANHO * janela * pedacos)
	return {
		"musica_db": _db(volta * toda * escala),
		"no_maximo_db": _db((volta + ERRO_VEZES * _ate_esta_parte(erros, 0.5)) * toda * escala),
		"tudo_db": _db(tudo * escala),
	}


## O valor que esta parte deles nao passa, contando cada um tantas vezes quanto diz o y dele.
static func _ate_esta_parte(valores: Array[Vector2], parte: float) -> float:
	var falta := 0.0
	for v in valores:
		falta += v.y * parte
	valores.sort()
	for v in valores:
		falta -= v.y
		if falta <= 0.0:
			return v.x
	return 0.0


static func _db(energia: float) -> float:
	return maxf(CALADO_DB, 10.0 * log(maxf(energia, 1e-12)) / log(10.0))
