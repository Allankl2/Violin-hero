extends RefCounted
## Transforma o som do microfone em acontecimentos do violino:
##   "tocou"  comecou uma nota. motivo: "silencio", "outra_nota" ou "arco"
##   "soltou" a pessoa parou de tocar
##
## Recebe blocos de amostras de qualquer tamanho. Os tempos sao em segundos,
## contados da primeira amostra, e ja descontam a demora do proprio reconhecimento.
## Nao usa microfone nem relogio: por isso da para testar com som gerado.

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")
const Filtro := preload("res://microfone/filtro.gd")
const DetectorDeAltura := preload("res://microfone/detector_de_altura.gd")
const DetectorDeArco := preload("res://microfone/detector_de_arco.gd")
const DuasCordas := preload("res://microfone/duas_cordas.gd")

## Passo curto: volume e arco. A altura e lida a cada dois passos.
const PASSO_S := 0.0058
const TRECHO_DO_VOLUME_S := 0.0116
## A demora para achar uma nota nova usa no maximo este passado.
const PASSADO_S := 0.4
## Volume, abaixo do ponto mais forte, que marca o comeco de uma nota.
const COMECO_ABAIXO_DB := 12.0

## Leitura mais recente. nota = -1 quando nao ha som de violino.
var nota := -1
var hz := 0.0
var desvio_cents := 0.0
var volume_db := -120.0
var barulho_db := -70.0
var certeza := 0.0
## Verdadeiro entre "tocou" e "soltou".
var tocando := false
## Soam duas cordas juntas. So o afinador procura isso.
var duas := false
## Tempo do som ja analisado.
var tempo := 0.0

var _taxa: float
var _passo: int
var _filtro: Filtro
var _altura: DetectorDeAltura
var _arco: DetectorDeArco
var _duas_cordas: DuasCordas
var _x := PackedFloat32Array()
var _espera := PackedFloat32Array()
var _guarda: int
var _lidas := 0
var _vez := 0
var _volumes := PackedFloat32Array()  # um por passo, ate PASSADO_S
var _nota_atual := -1
var _hz_da_nota := 0.0  # altura da nota atual, sem as leituras de outro som
var _mexeu_de := -10.0  # de quando ate quando os harmonicos da nota atual mudaram
var _mexeu_ate := -10.0
var _candidata := -1
var _repeticoes := 0
var _comeco_da_candidata := 0.0
var _forte_db := -120.0
var _vale_db := -120.0
var _caiu_em := -1.0
var _ultimo_toque := -10.0
var _pico_pontos := 0.0
var _pico_tempo := -1.0
var _cents := PackedFloat32Array()


## O afinador ouve cordas bem mais frouxas que a tela de tocar, e procura duas juntas.
func _init(taxa: float, para_afinar := false) -> void:
	_taxa = taxa
	_passo = roundi(taxa * PASSO_S)
	_filtro = Filtro.new(taxa)
	var minima := Margens.AFINADOR_FREQ_MINIMA_HZ if para_afinar else Margens.FREQ_MINIMA_HZ
	_altura = DetectorDeAltura.new(taxa, minima)
	if para_afinar:
		_duas_cordas = DuasCordas.new(taxa)
	_arco = DetectorDeArco.new(taxa)
	_guarda = maxi(_altura.amostras_necessarias(), int(taxa / minima * 4.2) + 8)


## Afinacao da nota que esta soando: o valor do meio das leituras desde o comeco.
func afinacao_da_nota() -> float:
	if _cents.is_empty():
		return 0.0
	var o := _cents.duplicate()
	o.sort()
	return o[o.size() / 2]


## Analisa mais um bloco e devolve o que aconteceu nele.
func ouvir(bloco: PackedFloat32Array) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var limpo := _filtro.passar(bloco)
	_espera.append_array(limpo)
	var i := 0
	while _espera.size() - i >= _passo:
		_x.append_array(_espera.slice(i, i + _passo))
		i += _passo
		_lidas += _passo
		if _x.size() > _guarda + _passo * 16:
			_x = _x.slice(_x.size() - _guarda)
		_um_passo(saida)
	_espera = _espera.slice(i)
	if _duas_cordas:
		_duas_cordas.ouvir(limpo, _tem_som())
		duas = _duas_cordas.duas
	return saida


func _um_passo(saida: Array[Dictionary]) -> void:
	tempo = _lidas / _taxa
	_medir_volume()
	if _x.size() < _guarda:
		return
	_seguir_arco()
	_vez = 1 - _vez
	if _vez == 0:
		_ler_altura(saida)
	_ver_se_soltou(saida)


func _medir_volume() -> void:
	var n := mini(_x.size(), roundi(_taxa * TRECHO_DO_VOLUME_S))
	var s := 0.0
	for i in range(_x.size() - n, _x.size()):
		s += _x[i] * _x[i]
	volume_db = 10.0 * log(s / n + 1e-12) / log(10.0)
	# O barulho desce rapido e sobe devagar, e so quando ninguem esta tocando: senao
	# ele aprenderia o proprio violino.
	if volume_db < barulho_db:
		barulho_db = lerpf(barulho_db, volume_db, 0.1)
	elif not tocando:
		barulho_db = minf(barulho_db + PASSO_S * 3.0, Margens.BARULHO_MAXIMO_DB)
	_volumes.append(volume_db)
	if _volumes.size() > int(PASSADO_S / PASSO_S):
		_volumes.remove_at(0)


func _tem_som() -> bool:
	return volume_db > maxf(Margens.NIVEL_MINIMO_DB, barulho_db + Margens.ACIMA_DO_BARULHO_DB)


func _seguir_arco() -> void:
	if not tocando or _hz_da_nota <= 0.0:
		return
	var periodo := _taxa / _hz_da_nota
	var desmanchou := _arco.olhar(_x, periodo, volume_db, _passo)
	if _arco.mexeu > Margens.NOTA_MEXEU:
		var quando := tempo - _arco.atraso(periodo) / _taxa
		if quando - _mexeu_ate > 0.05:
			_mexeu_de = quando
		_mexeu_ate = quando
	if desmanchou:
		if _arco.pontos > _pico_pontos:
			_pico_pontos = _arco.pontos
			_pico_tempo = tempo - _arco.atraso(periodo) / _taxa


func _ler_altura(saida: Array[Dictionary]) -> void:
	var achou := _tem_som() and _altura.medir(_x) and _altura.hz < Margens.FREQ_MAXIMA_HZ
	if not achou:
		certeza = 0.0
		nota = -1
		_repeticoes = 0
		_candidata = -1
		return
	hz = _altura.hz
	certeza = _altura.certeza
	var valor := Notas.hz_para_nota(hz)
	var perto := roundi(valor)
	if tocando and absf(valor - _nota_atual) * 100.0 < Margens.SEGURA_A_NOTA_CENTS:
		perto = _nota_atual
	elif _candidata >= 0 and absf(valor - _candidata) * 100.0 < Margens.SEGURA_A_NOTA_CENTS:
		perto = _candidata
	nota = perto
	desvio_cents = (valor - perto) * 100.0
	if perto == _nota_atual:
		_hz_da_nota = hz
	if perto == _candidata:
		_repeticoes += 1
	else:
		_candidata = perto
		_repeticoes = 1
		_comeco_da_candidata = tempo - DetectorDeAltura.TRECHO_S / 2.0
	if _repeticoes < Margens.LEITURAS_PARA_VALER:
		return
	if not tocando:
		if volume_db > _vale_db + 6.0 or perto != _nota_atual:
			_tocou(saida, perto, _comeco_do_volume(), "silencio")
	elif perto != _nota_atual and _repeticoes < Margens.LEITURAS_PARA_TROCAR:
		return
	elif perto != _nota_atual and not _e_da_musica():
		var quando := _comeco_da_candidata
		if absf(_mexeu_de - quando) < 0.1:
			quando = _mexeu_de  # a hora em que a nota anterior se desmanchou
		_tocou(saida, perto, quando, "outra_nota")
	elif _pico_tempo > 0.0 and tempo - _pico_tempo > Margens.ARCO_CONFIRMA_S:
		if _pico_tempo - _ultimo_toque > Margens.ENTRE_TOQUES_S:
			_tocou(saida, _nota_atual, _pico_tempo, "arco")
		_pico_tempo = -1.0
		_pico_pontos = 0.0
	if tocando and nota == _nota_atual and tempo - _ultimo_toque > 0.06:
		_cents.append(desvio_cents)


## A altura mudou, mas os harmonicos da nota atual nao mudaram na mesma hora: ela segue
## soando igual, e a altura nova e de outro som. Se durar demais, vale assim mesmo.
func _e_da_musica() -> bool:
	var mexeu_junto := _mexeu_de < _comeco_da_candidata + 0.1 and _mexeu_ate > _comeco_da_candidata - 0.1
	return not mexeu_junto and tempo - _comeco_da_candidata < Margens.OUTRA_NOTA_CONFIRMA_S


func _tocou(saida: Array[Dictionary], qual: int, quando: float, motivo: String) -> void:
	if motivo != "arco":
		_arco.zerar()
	tocando = true
	_nota_atual = qual
	_hz_da_nota = hz
	_ultimo_toque = quando
	_forte_db = volume_db
	_caiu_em = -1.0
	_pico_tempo = -1.0
	_pico_pontos = 0.0
	_cents.clear()
	saida.append({"tipo": "tocou", "tempo": quando, "nota": qual, "motivo": motivo})


func _ver_se_soltou(saida: Array[Dictionary]) -> void:
	if not tocando:
		_vale_db = minf(_vale_db, volume_db)
		return
	# O forte acompanha a nota e desce devagar, para aceitar quem toca cada vez mais fraco.
	_forte_db = maxf(_forte_db - PASSO_S * 12.0, volume_db)
	if volume_db > _forte_db - Margens.SOLTOU_QUEDA_DB and _tem_som():
		_caiu_em = -1.0
		return
	if _caiu_em < 0.0:
		_caiu_em = tempo - TRECHO_DO_VOLUME_S / 2.0
	if tempo - _caiu_em < Margens.SOLTOU_CONFIRMA_S:
		return
	tocando = false
	_vale_db = volume_db
	_candidata = -1
	_repeticoes = 0
	_pico_tempo = -1.0
	_pico_pontos = 0.0
	saida.append({"tipo": "soltou", "tempo": _caiu_em, "nota": _nota_atual, "cents": afinacao_da_nota()})


## Volta no tempo ate o ponto em que o volume comecou a subir.
func _comeco_do_volume() -> float:
	var topo := volume_db
	var i := _volumes.size() - 1
	while i > 0:
		topo = maxf(topo, _volumes[i])
		if _volumes[i - 1] < topo - COMECO_ABAIXO_DB:
			break
		i -= 1
	return tempo - (_volumes.size() - 1 - i) * PASSO_S - TRECHO_DO_VOLUME_S / 2.0
