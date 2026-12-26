extends RefCounted
## Compara o que o microfone ouviu com a nota pedida. Nao desenha nem conta pontos.
##
## Os tempos sao em segundos de musica, ja sem o atraso do computador.
##
## O jogo comeca a ouvir cada nota um pouco antes da linha, enquanto a anterior ainda
## soa. Esse resto nao pode valer para a nova, nem como certo nem como desafinado.
## Quando a nota se repete, o resto e igual a ela: entao so vale com um toque novo, ou
## com o som que parou de cair, como numa arcada so para as duas.

signal mudou(qual: int, estado: Estado)

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")

enum Estado { VEM, TOCANDO, ACERTOU, AGUDO, GRAVE, SOLTOU_CEDO, ERROU }

const MAX_NOTAS := 1 << 30

var estados: Array[Estado] = []
## A primeira nota ainda sem resultado. Igual ao total quando a musica acabou.
var atual := 0

## So julga antes desta. As outras esperam a volta de uma parada.
var _ate := MAX_NOTAS
var _comeca := PackedFloat32Array()
var _solta := PackedFloat32Array()
var _fim := PackedFloat32Array()
var _midi := PackedInt32Array()
var _antes := 0.0
var _afinado_s := 0.0
var _vizinhas := PackedFloat32Array()  # cents ouvidos perto da nota
var _vizinhas_s := 0.0
var _certo_em := 0.0
var _toque_em := -10.0  # ultimo toque ouvido na altura da nota da vez
var _horas := PackedFloat32Array()  # fim do som da nota, depois da linha
var _volumes := PackedFloat32Array()
var _toque_firme := false  # o toque na nota repetida foi mesmo do arco
var _ha_pouco := PackedVector2Array()  # (hora, volume) dos ultimos instantes desta nota
var _vivo_db := -INF  # volume de agora ha pouco, sem o que caiu de repente
var _corte_de := INF  # o microfone mandou zero desde esta hora
var _corte_ate := -INF
var _corte_acabou := true
var _voltou_em := -INF  # o som voltou de um silencio de verdade nesta hora
var _falhou_na_linha := -INF  # o microfone engasgou em cima da linha desta nota, e voltou nesta hora


## musica: veja musica.gd
func _init(musica: RefCounted) -> void:
	var b: float = musica.batida_s()
	for i in musica.notas.size():
		var n: Dictionary = musica.notas[i]
		_comeca.append(musica.comeco_s + n.tempo * b)
		_solta.append(musica.comeco_s + musica.solta_em(i) * b)
		_fim.append(musica.comeco_s + (n.tempo + n.dura) * b)
		_midi.append(n.midi)
		estados.append(Estado.VEM)


func acabou() -> bool:
	return atual >= estados.size()


## A musica parou no meio desta nota e vai voltar no comeco dela: o que ela ja tinha, ou as
## seguintes, some. As de antes ainda podem receber o som que esta a caminho.
func refazer(qual: int) -> void:
	for i in range(qual, estados.size()):
		estados[i] = Estado.VEM
	_ate = qual
	if atual >= qual:
		atual = qual
		_esquecer()


## A musica volta neste segundo, no comeco da nota refeita ou um pouco antes.
func retomar(tempo: float) -> void:
	avancar(tempo)
	_ate = MAX_NOTAS
	_antes = tempo
	_certo_em = 0.0
	_toque_em = -10.0
	_vivo_db = -INF
	_corte_de = INF
	_corte_ate = -INF
	_corte_acabou = true
	_voltou_em = -INF
	_falhou_na_linha = -INF


func _espera_a_volta() -> bool:
	return acabou() or atual >= _ate


## Uma leitura do microfone. hz = 0 quando nao ha nota. soando = falso depois que o arco
## parou, mesmo com a corda ainda ressoando. Chame sempre em ordem de tempo.
func ler(tempo: float, hz: float, volume_db := 0.0, soando := true) -> void:
	var passo := clampf(tempo - _antes, 0.0, 0.05)
	_antes = tempo
	avancar(tempo)
	if _cortado(tempo, volume_db):
		return
	if not _corte_acabou:
		_acabou_o_corte(tempo, volume_db)
	var subiu := _subiu(tempo, volume_db) or tempo - _voltou_em <= Margens.ARCADA_SOBE_S
	_vivo_db = maxf(volume_db, _vivo_db - Margens.VIVO_CAI_DB_POR_S * passo)
	if _espera_a_volta() or tempo < _comeca[atual] - _antes_da_linha():
		return
	var cents := Notas.cents(hz, Notas.nota_para_hz(_midi[atual])) if hz > 0.0 else INF
	if estados[atual] == Estado.TOCANDO or (_so_o_resto() and estados[atual - 1] == Estado.ACERTOU):
		cents = _sem_a_musica(cents)
	if absf(cents) > Margens.NOTA_VIZINHA_CENTS:
		return
	if subiu or _segurou_a_arcada(tempo):
		_toque_firme = true
	if _repete() and (tempo >= _comeca[atual] or _tem_toque()):
		_guardar_volume(tempo, volume_db)
	var resto := _so_o_resto()
	if estados[atual] == Estado.TOCANDO:
		if soando and not (resto and _so_cai()):
			_certo_em = tempo
		return
	var afinado := absf(cents) <= Margens.NOTA_CERTA_CENTS
	# O resto de uma nota desafinada e desafinado: som afinado depois dela e novo.
	if resto and not (afinado and estados[atual - 1] in [Estado.AGUDO, Estado.GRAVE]):
		if tempo < _comeca[atual] or not soando or _so_cai():
			return
	if afinado:
		_certo_em = tempo
		_afinado_s += passo
	elif tempo < _comeca[atual] + _folga(Margens.NOTA_RESTO_S, 0.2):
		return
	_vizinhas.append(cents)
	_vizinhas_s += passo
	if _afinado_s >= Margens.NOTA_CONFIRMA_S:
		_mudar(Estado.TOCANDO)
	elif _vizinhas_s - _afinado_s >= Margens.NOTA_DESAFINADA_S:
		_desafinou()


## O reconhecimento ouviu comecar uma nota: do silencio, vinda de outra ou com arco novo.
func ouviu_tocar(tempo: float, midi: int) -> void:
	if tempo > _corte_de - Margens.CORTE_BORDA_S and tempo < _corte_ate + Margens.CORTE_BORDA_S and _voltou_em < _corte_de:
		return
	if not _espera_a_volta() and absi(midi - _midi[atual]) <= 1:
		_toque_em = tempo
		_horas.clear()
		_volumes.clear()


## Anda o tempo mesmo sem som novo.
func avancar(tempo: float) -> void:
	while not _espera_a_volta():
		if estados[atual] == Estado.VEM:
			if tempo <= _comeca[atual] + _folga(Margens.NOTA_DEPOIS_S, 0.85):
				return
			if _vizinhas_s - _afinado_s >= Margens.NOTA_CONFIRMA_S:
				_desafinou()
			else:
				_terminar(Estado.ERROU)
		elif _segurou_pouco() and (tempo - _certo_em > Margens.NOTA_SOLTA_S or tempo >= _solta[atual]):
			_terminar(Estado.ERROU if _so_o_resto() else Estado.SOLTOU_CEDO)
		elif tempo >= _solta[atual]:
			_terminar(Estado.ACERTOU)
		else:
			return


## Com a musica alta junto, uma nota que ja estava certa passa a ser lida bem abaixo, na
## altura em que as duas se repetem: a metade, um terco ou um quarto dela.
func _sem_a_musica(cents: float) -> float:
	for abaixo in [1200.0, 1901.96, 2400.0]:
		if absf(cents + abaixo) <= Margens.NOTA_CERTA_CENTS:
			return cents + abaixo
	return cents


func _segurou_pouco() -> bool:
	return _certo_em < lerpf(_comeca[atual], _solta[atual], Margens.NOTA_SEGURA_PARTE)


## Verdadeiro enquanto o som pode ser so a nota anterior, que era igual e ainda ressoa.
func _so_o_resto() -> bool:
	return _repete() and not (_toque_firme or _tem_toque() and not _toque_falso())


func _repete() -> bool:
	return atual > 0 and _midi[atual] == _midi[atual - 1] and estados[atual - 1] != Estado.ERROU


func _tem_toque() -> bool:
	return _toque_em >= _comeca[atual] - _antes_da_linha()


## A corda ressoando pode parecer um toque: so se sabe pelo que o volume faz depois dele.
func _toque_falso() -> bool:
	if _horas.is_empty() or _horas[-1] - _horas[0] < Margens.RESTO_OLHA_MINIMO_S:
		return false
	return _inclinacao() < -Margens.TOQUE_CAI_DB_POR_S


func _guardar_volume(tempo: float, volume_db: float) -> void:
	_horas.append(tempo)
	_volumes.append(volume_db)
	if _tem_toque() and volume_db > _volumes[0] + Margens.TOQUE_SOBE_DB:
		_toque_firme = true
	while tempo - _horas[0] > Margens.RESTO_OLHA_S:
		_horas.remove_at(0)
		_volumes.remove_at(0)


## O som subiu de repente, desde o menor volume de ha pouco. Uma arcada curta depois de uma pausa
## sobe muito e logo cai: olhando so a queda, parecia a corda ressoando.
func _subiu(tempo: float, volume_db: float) -> bool:
	_ha_pouco.append(Vector2(tempo, volume_db))
	while tempo - _ha_pouco[0].x > Margens.ARCADA_SOBE_S:
		_ha_pouco.remove_at(0)
	for antes in _ha_pouco:
		if volume_db - antes.y >= Margens.ARCADA_SOBE_DB:
			return true
	return false


## O arco trocou perto da linha e o volume se segurou: uma arcada, mesmo curta. Quando so a corda
## ressoa, o volume ja cai desde o comeco.
func _segurou_a_arcada(tempo: float) -> bool:
	# O microfone engasgou na linha, e a troca de arco se perdeu ali: olha o que veio logo depois.
	if _segurou(tempo - Margens.ENGASGO_SEGURA_S, _falhou_na_linha, Margens.ENGASGO_CAI_DB):
		return true
	return _toque_em >= _comeca[atual] - Margens.ARCADA_PERTO_S and _segurou(tempo - Margens.ARCADA_SEGURA_S, _toque_em, Margens.ARCADA_CAI_DB)


## O volume caiu menos que isto desde esta hora, logo depois de comecar.
func _segurou(de: float, comecou: float, cai: float) -> bool:
	if de < comecou or de > comecou + Margens.ARCADA_PERTO_S:
		return false
	if _ha_pouco[0].x > de:
		return false
	var topo := -INF
	for leitura in _ha_pouco:
		if leitura.x >= de:
			topo = maxf(topo, leitura.y)
			if leitura.y < topo - cai:
				return false
	return true


## O microfone mandou zero, ou acabou de voltar: o volume dali nao diz nada do arco.
func _cortado(tempo: float, volume_db: float) -> bool:
	if volume_db <= Margens.SILENCIO_TOTAL_DB:
		if tempo > _corte_ate:
			_corte_de = tempo - Margens.CORTE_BORDA_S
			while not _ha_pouco.is_empty() and _ha_pouco[-1].x > _corte_de:
				_ha_pouco.remove_at(_ha_pouco.size() - 1)
			while not _horas.is_empty() and _horas[-1] > _corte_de:
				_horas.remove_at(_horas.size() - 1)
				_volumes.remove_at(_volumes.size() - 1)
		_corte_ate = tempo + Margens.CORTE_BORDA_S
		_corte_acabou = false
		return true
	# Depois de um silencio longo, o som novo vale desde o comeco.
	return tempo <= _corte_ate and _corte_ate - _corte_de < Margens.ENGASGO_S


## Se o corte foi curto e o volume voltou como estava, o microfone engasgou, e nada mudou. Senao, o
## som veio do silencio: arcada nova.
func _acabou_o_corte(tempo: float, volume_db: float) -> void:
	_corte_acabou = true
	if _corte_ate - _corte_de >= Margens.ENGASGO_S or volume_db >= _vivo_db + Margens.ARCADA_SOBE_DB:
		_voltou_em = tempo
	elif not acabou() and _corte_de <= _comeca[atual] + Margens.ARCADA_PERTO_S and _corte_ate >= _comeca[atual] - Margens.ARCADA_PERTO_S:
		_falhou_na_linha = tempo


## O som so cai, como a corda que ressoa. Enquanto ha pouco som para medir, tambem diz que sim.
func _so_cai() -> bool:
	if _horas.size() < 3 or _horas[-1] - _horas[0] < Margens.RESTO_OLHA_MINIMO_S:
		return true
	return _inclinacao() < -Margens.RESTO_CAI_DB_POR_S


## Quanto o volume sobe ou cai, em dB por segundo: a reta que passa pelos volumes guardados.
func _inclinacao() -> float:
	var n := _horas.size()
	var hora := 0.0
	var volume := 0.0
	for i in n:
		hora += _horas[i] / n
		volume += _volumes[i] / n
	var cima := 0.0
	var baixo := 0.0
	for i in n:
		cima += (_horas[i] - hora) * (_volumes[i] - volume)
		baixo += (_horas[i] - hora) * (_horas[i] - hora)
	return cima / baixo


func _antes_da_linha() -> float:
	return _folga(Margens.NOTA_ANTES_S, 0.25)


## Em nota curta a margem encolhe, para nao entrar na nota vizinha.
func _folga(margem: float, parte: float) -> float:
	return minf(margem, (_fim[atual] - _comeca[atual]) * parte)


func _desafinou() -> void:
	_vizinhas = PackedFloat32Array(Array(_vizinhas).filter(func(c): return absf(c) > Margens.NOTA_CERTA_CENTS))
	_vizinhas.sort()
	_terminar(Estado.AGUDO if _vizinhas[_vizinhas.size() / 2] > 0.0 else Estado.GRAVE)


func _terminar(estado: Estado) -> void:
	_mudar(estado)
	atual += 1
	_esquecer()


func _esquecer() -> void:
	_afinado_s = 0.0
	_vizinhas_s = 0.0
	_vizinhas.clear()
	_horas.clear()
	_volumes.clear()
	_toque_firme = false
	_ha_pouco.clear()
	_voltou_em = -INF
	_falhou_na_linha = -INF


func _mudar(estado: Estado) -> void:
	estados[atual] = estado
	mudou.emit(atual, estado)
