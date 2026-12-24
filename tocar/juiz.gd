extends RefCounted
## Compara o que o microfone ouviu com a nota pedida. Nao desenha nem conta pontos.
##
## Os tempos sao em segundos de musica, ja sem o atraso do computador.
## Ainda nao cobra uma arcada nova quando a nota se repete: se o som segue certo, a nota
## repetida vale. Isso espera o reconhecimento do arco ficar confiavel.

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
var _hz := PackedFloat32Array()
var _antes := 0.0
var _afinado_s := 0.0
var _vizinhas := PackedFloat32Array()  # cents ouvidos perto da nota
var _vizinhas_s := 0.0
var _certo_em := 0.0


## musica: veja musica.gd
func _init(musica: RefCounted) -> void:
	var b: float = musica.batida_s()
	for i in musica.notas.size():
		var n: Dictionary = musica.notas[i]
		_comeca.append(musica.comeco_s + n.tempo * b)
		_solta.append(musica.comeco_s + musica.solta_em(i) * b)
		_fim.append(musica.comeco_s + (n.tempo + n.dura) * b)
		_hz.append(Notas.nota_para_hz(n.midi))
		estados.append(Estado.VEM)


func acabou() -> bool:
	return atual >= estados.size()


## Uma leitura do microfone. hz = 0 quando nao ha nota. Chame sempre em ordem de tempo.
func ler(tempo: float, hz: float) -> void:
	var passo := clampf(tempo - _antes, 0.0, 0.05)
	_antes = tempo
	avancar(tempo)
	if acabou() or tempo < _comeca[atual] - _folga(Margens.NOTA_ANTES_S, 0.25):
		return
	var cents := Notas.cents(hz, _hz[atual]) if hz > 0.0 else INF
	if absf(cents) > Margens.NOTA_VIZINHA_CENTS:
		return
	_certo_em = tempo
	if estados[atual] == Estado.TOCANDO:
		return
	_vizinhas.append(cents)
	_vizinhas_s += passo
	if absf(cents) <= Margens.NOTA_CERTA_CENTS:
		_afinado_s += passo
	if _afinado_s >= Margens.NOTA_CONFIRMA_S:
		_mudar(Estado.TOCANDO)
	elif _vizinhas_s >= Margens.NOTA_DESAFINADA_S:
		_desafinou()


## Anda o tempo mesmo sem som novo.
func avancar(tempo: float) -> void:
	while not acabou():
		if estados[atual] == Estado.VEM:
			if tempo <= _comeca[atual] + _folga(Margens.NOTA_DEPOIS_S, 0.6):
				return
			if _vizinhas_s >= Margens.NOTA_CONFIRMA_S:
				_desafinou()
			else:
				_terminar(Estado.ERROU)
		elif _segurou_pouco() and (tempo - _certo_em > Margens.NOTA_SOLTA_S or tempo >= _solta[atual]):
			_terminar(Estado.SOLTOU_CEDO)
		elif tempo >= _solta[atual]:
			_terminar(Estado.ACERTOU)
		else:
			return


func _segurou_pouco() -> bool:
	return _certo_em < lerpf(_comeca[atual], _solta[atual], Margens.NOTA_SEGURA_PARTE)


## Em nota curta a margem encolhe, para nao entrar na nota vizinha.
func _folga(margem: float, parte: float) -> float:
	return minf(margem, (_fim[atual] - _comeca[atual]) * parte)


func _desafinou() -> void:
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
