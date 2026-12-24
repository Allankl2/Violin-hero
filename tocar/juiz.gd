extends RefCounted
## Compara o que o microfone ouviu com a nota pedida. Nao desenha nem conta pontos.
##
## Os tempos sao em segundos de musica, ja sem o atraso do computador.
##
## O jogo comeca a ouvir cada nota um pouco antes da linha, enquanto a anterior ainda
## soa. Esse resto nao pode valer para a nova, nem como certo nem como desafinado.
## Quando a nota se repete, o resto e igual a ela: entao so vale com um toque novo, ou
## com o som seguindo na mesma forca, como numa arcada so para as duas.

signal mudou(qual: int, estado: Estado)

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")

enum Estado { VEM, TOCANDO, ACERTOU, AGUDO, GRAVE, SOLTOU_CEDO, ERROU }

var estados: Array[Estado] = []
## A primeira nota ainda sem resultado. Igual ao total quando a musica acabou.
var atual := 0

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
var _forca_db := -120.0  # volume da nota enquanto ela soa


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


## Uma leitura do microfone. hz = 0 quando nao ha nota. soando = falso depois que o arco
## parou, mesmo com a corda ainda ressoando. Chame sempre em ordem de tempo.
func ler(tempo: float, hz: float, volume_db := 0.0, soando := true) -> void:
	var passo := clampf(tempo - _antes, 0.0, 0.05)
	_antes = tempo
	avancar(tempo)
	if acabou() or tempo < _comeca[atual] - _antes_da_linha():
		return
	var cents := Notas.cents(hz, Notas.nota_para_hz(_midi[atual])) if hz > 0.0 else INF
	if estados[atual] == Estado.TOCANDO or (_so_o_resto() and estados[atual - 1] == Estado.ACERTOU):
		cents = _sem_a_musica(cents)
	if absf(cents) > Margens.NOTA_VIZINHA_CENTS:
		return
	if estados[atual] == Estado.TOCANDO:
		if soando and not (_so_o_resto() and _enfraqueceu(volume_db)):
			_certo_em = tempo
			# Desce devagar: senao acompanharia a corda que so ressoa.
			_forca_db = maxf(_forca_db - passo * 6.0, lerpf(_forca_db, volume_db, minf(1.0, passo / 0.05)))
		return
	if absf(cents) <= Margens.NOTA_CERTA_CENTS:
		if _so_o_resto() and (tempo < _comeca[atual] or not soando or _enfraqueceu(volume_db)):
			return
		_certo_em = tempo
		_afinado_s += passo
	elif tempo < _comeca[atual] + _folga(Margens.NOTA_RESTO_S, 0.2):
		return
	_vizinhas.append(cents)
	_vizinhas_s += passo
	if _afinado_s >= (Margens.NOTA_SEGUE_S if _so_o_resto() else Margens.NOTA_CONFIRMA_S):
		if not _so_o_resto():
			_forca_db = volume_db
		_mudar(Estado.TOCANDO)
	elif _vizinhas_s - _afinado_s >= Margens.NOTA_DESAFINADA_S:
		_desafinou()


## O reconhecimento ouviu comecar uma nota: do silencio, vinda de outra ou com arco novo.
func ouviu_tocar(tempo: float, midi: int) -> void:
	if not acabou() and absi(midi - _midi[atual]) <= 1:
		_toque_em = tempo


## Anda o tempo mesmo sem som novo.
func avancar(tempo: float) -> void:
	while not acabou():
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
	if atual == 0 or _midi[atual] != _midi[atual - 1]:
		return false
	return estados[atual - 1] in [Estado.ACERTOU, Estado.SOLTOU_CEDO] and _toque_em < _comeca[atual] - _antes_da_linha()


func _enfraqueceu(volume_db: float) -> bool:
	return volume_db < _forca_db - Margens.NOTA_ENFRAQUECE_DB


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
	_afinado_s = 0.0
	_vizinhas_s = 0.0
	_vizinhas.clear()


func _mudar(estado: Estado) -> void:
	estados[atual] = estado
	mudou.emit(atual, estado)
