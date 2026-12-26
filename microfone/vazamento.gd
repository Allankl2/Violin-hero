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
## A medida do atraso, ou o relogio do som, pode errar uns milesimos. Uma batida e um estalo, e com 15
## ms de erro ja parece bem mais fraca do que e: procura a hora certa ate este tanto, dos dois lados.
## Na introducao da tambem para quem pulou a medida. A batida parte do que a introducao achou, e procura
## menos: com a mesma musica tocando na sala fora de hora, procurar longe acha as batidas dela.
const FORA_DA_HORA_S := 0.09
const BATIDA_FORA_DA_HORA_S := 0.03
const TAMANHO_DA_BUSCA := 2048

const BATIDA_A_CADA_S := 2.0
const BATIDAS_BAIXAS := 2
## Com uma nota do violino soando, a proxima batida espera no maximo isto, para a nota ser ouvida.
const ESPERA_A_NOTA_S := 1.2
## Depois de tantas batidas sem saber, so espera a nota que ja soa por este tempo: outra musica na sala
## tambem parece nota, mas quase nunca fica tanto na mesma.
const ESPERA_VEZES := 2
const NOTA_QUE_FICA_S := 0.3
## Uma batida some no meio de outro som mais forte que o limite mais isto.
const OUTRO_SOM_DB := 6.0
## Uma batida com o erro da conta tao grande nao diz que a musica esta alta. Com outra musica bem alta
## na sala, algumas saem altas por acaso, e cada uma fazia comecar a contar de novo.
const DUVIDA_DB := 9.5
## Batidas com outro som alto junto, em que nao da para saber. Depois delas, segue assim mesmo.
const NAO_SEI_NO_MAXIMO := 4
## A batida alta, mas na duvida, nao conta para nenhum dos lados: com fala alta perto do microfone, quatro
## delas soltavam o aviso com a caixa ainda alta. So estas, sem nenhuma certa no meio, tambem soltam.
const DUVIDAS_NO_MAXIMO := 8

enum Batida { BAIXA, ALTA, NAO_SEI, DUVIDA }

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
var _duvidas := 0
## Quanto a musica chegou depois da hora esperada, na introducao.
var _fora_s := 0.0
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
	_fora_s = 0.0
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
		var gravado := microfone.pedacos_ate_agora()
		microfone.guardar_som(0.0)
		_medindo = _contar(gravado, comecou_em, _trecho, FORA_DA_HORA_S)


## A musica parou no meio do trecho: vale o que ja entrou, se der. Mesmos tempos de seguir.
func parou(comecou_em: float) -> void:
	if not _medindo or _conta:
		return
	var gravado := microfone.pedacos_ate_agora()
	microfone.guardar_som(0.0)
	_medindo = _contar(gravado, comecou_em, _trecho, FORA_DA_HORA_S)


## A medida do que entrou antes de a musica parar, agora.
func entregar() -> void:
	if _medindo and _conta:
		_entregar_a_conta()


func _entregar_a_conta() -> void:
	var r: Dictionary = _conta.wait_to_finish()
	_conta = null
	_medindo = false
	_fora_s = r.fora_s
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
	_duvidas = 0
	_ate_a_batida = BATIDA_A_CADA_S


## atraso: entre o jogo tocar e o microfone ouvir. nota_ha_s: ha quanto tempo se ouve a mesma nota, ou
## menos que zero.
func esperar(delta: float, agora: float, atraso: float, nota_ha_s := -1.0) -> void:
	if not _esperando:
		return
	_ate_a_batida -= delta
	if _conta:
		if not _conta.is_alive():
			var r: Dictionary = _conta.wait_to_finish()
			_conta = null
			_julgar(o_que_foi(r.musica_db, r.tudo_db, limite_db, r.no_maximo_db))
		return
	var espera := nota_ha_s >= (0.0 if _nao_sei + _duvidas < ESPERA_VEZES else NOTA_QUE_FICA_S)
	if _ate_a_batida <= (-ESPERA_A_NOTA_S if espera else 0.0) and _zeros.is_empty() and not _tocador.playing:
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
			var gravado := microfone.pedacos_ate_agora()
			microfone.guardar_som(0.0)
			if not _contar(gravado, zero + _fora_s, _batida, BATIDA_FORA_DA_HORA_S):
				_julgar(Batida.NAO_SEI)


func _julgar(foi: Batida) -> void:
	match foi:
		Batida.BAIXA:
			_baixas += 1
		Batida.NAO_SEI:
			_nao_sei += 1
		Batida.DUVIDA:
			_duvidas += 1
		Batida.ALTA:
			_baixas = 0
			_nao_sei = 0
			_duvidas = 0
	if _baixas >= BATIDAS_BAIXAS or _nao_sei >= NAO_SEI_NO_MAXIMO or _duvidas >= DUVIDAS_NO_MAXIMO:
		_esperando = false
		baixou.emit()


static func o_que_foi(musica_db: float, tudo_db: float, limite: float, no_maximo_db := -INF) -> Batida:
	if musica_db > limite:
		return Batida.ALTA if no_maximo_db - musica_db <= DUVIDA_DB else Batida.DUVIDA
	return Batida.BAIXA if tudo_db <= limite + OUTRO_SOM_DB else Batida.NAO_SEI


## Falso quando o microfone nao ouviu o trecho. A forca sai como a que a musica tem na introducao. Se o
## microfone falhou no meio, vale o que ele ouviu antes e depois. fora_da_hora_s: ate onde procurar.
func _contar(gravado: Dictionary, comecou_em: float, trecho: Vector2, fora_da_hora_s: float) -> bool:
	if gravado.is_empty():
		return false
	var partes: Array[Vector2] = []
	var sons: Array[Dictionary] = []
	var ouviu := 0.0
	for pedaco: Dictionary in gravado.pedacos:
		var de := maxf(trecho.x if partes.is_empty() else partes[-1].y, pedaco.hora - comecou_em)
		var ate := minf(trecho.y, pedaco.hora + pedaco.amostras.size() / gravado.taxa - comecou_em)
		if ate - de >= TAMANHO / TAXA:
			partes.append(Vector2(de, ate))
			sons.append(pedaco)
			ouviu += ate - de
	if ouviu < minf(MINIMO_S, (trecho.y - trecho.x) * 0.9):
		return false
	var tocado := som
	var vale_por := _trecho
	_conta = Thread.new()
	_conta.start(func() -> Dictionary:
		var folga := int(fora_da_hora_s * TAXA)
		var musica := PackedFloat32Array()
		var ouvido := PackedFloat32Array()
		for i in partes.size():
			var parte := da_musica(tocado, partes[i])
			# So as pontas tem sobra. No meio, a musica e o som pulam juntos o que faltou.
			var antes := folga if i == 0 else 0
			var depois := folga if i == partes.size() - 1 else 0
			ouvido.append_array(reduzir(sons[i].amostras, gravado.taxa, comecou_em + partes[i].x - sons[i].hora - antes / TAXA, antes + parte.size() + depois))
			musica.append_array(parte)
		var r := comparar_na_hora(ouvido, musica)
		var a_mais := forca_db(da_musica(tocado, vale_por)) - forca_db(musica)
		for qual in ["musica_db", "no_maximo_db", "tudo_db"]:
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


## Como comparar, com a musica fora da hora esperada. ouvido tem a mesma sobra antes e depois dela.
static func comparar_na_hora(ouvido: PackedFloat32Array, musica: PackedFloat32Array) -> Dictionary:
	var folga := (ouvido.size() - musica.size()) / 2
	var r := comparar(ouvido.slice(folga, folga + musica.size()), musica)
	r.fora_s = 0.0
	var fora := fora_da_hora(ouvido, musica)
	if fora != 0:
		var outro := comparar(ouvido.slice(folga + fora, folga + fora + musica.size()), musica)
		if outro.musica_db > r.musica_db:
			outro.fora_s = fora / TAXA
			return outro
	return r


## Quantas amostras depois da hora esperada a musica chegou. Todas as frequencias contam igual: assim
## vale o instante em que o som comeca, e nao a nota mais forte.
static func fora_da_hora(ouvido: PackedFloat32Array, musica: PackedFloat32Array) -> int:
	var folga := (ouvido.size() - musica.size()) / 2
	var com_sobra := PackedFloat32Array()
	com_sobra.resize(folga)
	com_sobra.append_array(musica)
	com_sobra.resize(ouvido.size())
	var fourier := Fourier.new(TAMANHO_DA_BUSCA)
	var meio := TAMANHO_DA_BUSCA / 2
	var junto_re := PackedFloat32Array()
	var junto_im := PackedFloat32Array()
	var da_musica_ := PackedFloat32Array()
	var ouvida := PackedFloat32Array()
	for soma in [junto_re, junto_im]:
		soma.resize(TAMANHO_DA_BUSCA)
	for soma in [da_musica_, ouvida]:
		soma.resize(meio)
	for de in range(0, ouvido.size() - TAMANHO_DA_BUSCA + 1, meio):
		var partes := fourier.transformar(com_sobra, de, ouvido)
		_somar(partes[0], partes[1], junto_re, junto_im, da_musica_, ouvida)
	for k in range(PRIMEIRA_FAIXA * TAMANHO_DA_BUSCA / TAMANHO, meio):
		var forca := sqrt(da_musica_[k] * ouvida[k]) + 1e-12
		junto_re[k] /= forca
		junto_im[k] /= forca
	fourier.janela.fill(1.0)
	var volta := fourier.transformar(junto_re, 0, junto_im)[0]
	var melhor := 0
	var maior := -INF
	for d in range(-folga, folga + 1):
		# Quanto mais longe, menos os dois sons dividem o mesmo pedaco.
		var u := absf(d) / TAMANHO_DA_BUSCA
		var valor := volta[posmod(-d, TAMANHO_DA_BUSCA)] / sqrt((1.0 - u) * (2.0 + cos(TAU * u)) / 3.0 + sin(TAU * u) / TAU)
		if valor > maior:
			maior = valor
			melhor = d
	return melhor


## Os dois sons foram juntos na mesma conta: aqui se separam, e cada frequencia vai para a sua soma.
static func _somar(re: PackedFloat32Array, im: PackedFloat32Array, junto_re, junto_im, da_musica_, ouvida) -> void:
	var tamanho := re.size()
	for k in range(PRIMEIRA_FAIXA * tamanho / TAMANHO, tamanho / 2):
		var o := tamanho - k
		var mr := (re[k] + re[o]) * 0.5
		var mi := (im[k] - im[o]) * 0.5
		var our := (im[k] + im[o]) * 0.5
		var oui := (re[o] - re[k]) * 0.5
		junto_re[k] += our * mr + oui * mi
		junto_im[k] += oui * mr - our * mi
		da_musica_[k] += mr * mr + mi * mi
		ouvida[k] += our * our + oui * oui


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
		_somar(partes[0], partes[1], junto_re, junto_im, da_musica_, ouvida)
		pedacos += 1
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
