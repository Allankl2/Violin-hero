extends RefCounted
## Acha a altura do som pelo metodo YIN: procura de quanto em quanto tempo a onda
## se repete.
##
## A conta completa e pesada demais para GDScript. Por isso ela e feita em duas
## partes: uma busca com um quarto das amostras e um ajuste fino so perto do achado.

const Margens := preload("res://ajustes/margens.gd")

## Trecho comparado, em segundos.
const TRECHO_S := 0.0233
## Taxa aproximada da busca rapida.
const TAXA_DA_BUSCA := 11025.0
## Acima do violino do jogo ainda e preciso procurar: senao um som muito agudo da
## musica seria lido como uma nota uma ou duas oitavas abaixo.
const PROCURA_ATE_HZ := 2700.0
## Folga da busca rapida, que enxerga a onda com menos detalhe.
const FOLGA_DA_BUSCA := 0.45

## Resultado da ultima leitura. hz = 0 quando nao ha nota.
var hz := 0.0
## De 0 a 1: quanto a onda se repete igual.
var certeza := 0.0

var _taxa: float
var _passo: int
var _maior: int
var _menor: int
var _trecho: int
var _d := PackedFloat64Array()
var _soma := PackedFloat64Array()


func _init(taxa: float, minima_hz := Margens.FREQ_MINIMA_HZ) -> void:
	_taxa = taxa
	_passo = maxi(1, roundi(taxa / TAXA_DA_BUSCA))
	_maior = ceili(taxa / minima_hz / _passo) + 2
	_menor = maxi(2, floori(taxa / PROCURA_ATE_HZ / _passo))
	_trecho = roundi(taxa * TRECHO_S / _passo) * _passo
	_d.resize(_maior + 1)
	_soma.resize(_maior + 1)


## Quantas amostras a leitura precisa ter disponiveis.
func amostras_necessarias() -> int:
	return _trecho + (_maior + 2) * _passo


## Le a altura no fim de x. Devolve verdadeiro se achou uma nota.
func medir(x: PackedFloat32Array) -> bool:
	hz = 0.0
	certeza = 0.0
	var o := x.size() - amostras_necessarias()
	if o < 0:
		return false
	var fim := o + _trecho
	var soma := 0.0
	for t in range(1, _maior + 1):
		var salto := t * _passo
		var s := 0.0
		for i in range(o, fim, _passo):
			var v := x[i] - x[i + salto]
			s += v * v
		soma += s
		_soma[t] = soma / t
		_d[t] = s * t / soma if soma > 0.0 else 1.0
	var vales: Array[Vector2] = []
	var menor_erro := 1.0
	for t in range(_menor, _maior):
		if _d[t] < Margens.ERRO_MAXIMO_DA_ONDA + FOLGA_DA_BUSCA and _d[t] <= _d[t - 1] and _d[t] < _d[t + 1]:
			var fino := _ajustar(x, o, t * _passo, _passo + 1, _soma[t])
			if fino.y < Margens.ERRO_MAXIMO_DA_ONDA:
				return _concluir(x, o, fino)
			vales.append(fino)
			menor_erro = minf(menor_erro, fino.y)
	# Nenhum vale limpo: outro som junto, como a corda ao lado ou a musica. Aceita o
	# primeiro que seja quase tao bom quanto o melhor.
	if menor_erro < Margens.ERRO_COM_OUTRO_SOM_JUNTO:
		for fino in vales:
			if fino.y < menor_erro + 0.05:
				return _concluir(x, o, fino)
	return false


func _concluir(x: PackedFloat32Array, o: int, achado: Vector2) -> bool:
	var periodo := achado.x
	var erro := achado.y
	var divide := _duas_cordas(x, periodo)
	if divide > 1:
		hz = _taxa / periodo * divide
		certeza = clampf(1.0 - erro, 0.0, 1.0)
		return true
	# Som com o segundo harmonico muito forte parece uma oitava acima. Se com o
	# dobro do periodo a onda se repete bem melhor, a nota de verdade e a de baixo.
	var dobro := roundi(periodo * 2.0 / _passo)
	if erro > 0.03 and dobro < _maior - 1:
		var fino := _ajustar(x, o, dobro * _passo, _passo + 1, _soma[dobro])
		if fino.y < erro * 0.3:
			periodo = fino.x
			erro = fino.y
	# Medir varios ciclos de uma vez deixa a afinacao mais precisa.
	var ciclos := floori((_maior - 2) * _passo / periodo)
	if ciclos > 1:
		var alvo := periodo * ciclos
		var varios := _ajustar(x, o, roundi(alvo), 2 + ciclos / 2, _soma[mini(_maior, roundi(alvo / _passo))])
		if varios.y < Margens.ERRO_MAXIMO_DA_ONDA * 2.0 and absf(varios.x / ciclos / periodo - 1.0) < 0.03:
			periodo = varios.x / ciclos
	certeza = clampf(1.0 - erro, 0.0, 1.0)
	hz = _taxa / periodo
	return true


## O La solto que ainda soa junto com o Mi (440 e 660 Hz) se repete como um La grave de
## 220 Hz que ninguem tocou. Num La grave de verdade aparecem tambem o 1o, o 5o e o 7o
## harmonicos. Se eles faltam, sao duas notas: devolve por quanto dividir o periodo
## para ficar com a mais forte. Devolve 1 quando a nota e uma so.
func _duas_cordas(x: PackedFloat32Array, periodo: float) -> int:
	if _taxa / periodo > 250.0:
		return 1
	var e := PackedFloat64Array([0.0])
	for h in range(1, 9):
		e.append(_forca_em(x, h / periodo))
	var so_da_grave := e[1] + e[5] + e[7]
	var da_oitava := e[2] + e[4] + e[8]
	var da_quinta := e[3]
	if so_da_grave > (da_oitava + da_quinta + e[6]) * 0.02:
		return 1
	return 3 if da_quinta > da_oitava else 2


## Energia do som numa frequencia, dada em ciclos por amostra.
func _forca_em(x: PackedFloat32Array, f: float) -> float:
	var n := mini(x.size(), _trecho * 2)
	var o := x.size() - n
	var c := 0.0
	var s := 0.0
	var pula := maxi(1, _passo / 2)
	for i in range(0, n, pula):
		var janela := 0.5 - 0.5 * cos(TAU * i / n)
		var v := x[o + i] * janela
		c += v * cos(TAU * f * i)
		s += v * sin(TAU * f * i)
	return c * c + s * s


## Procura o melhor periodo perto de um valor. Devolve (periodo, erro).
func _ajustar(x: PackedFloat32Array, o: int, centro: int, raio: int, media: float) -> Vector2:
	var fim := o + _trecho
	var pula := maxi(1, _passo / 2)
	var de := maxi(2, centro - raio)
	var ate := mini(x.size() - fim - 1, centro + raio)
	var v := PackedFloat64Array()
	var melhor := 0
	for salto in range(de, ate + 1):
		var s := 0.0
		for i in range(o, fim, pula):
			var e := x[i] - x[i + salto]
			s += e * e
		v.append(s)
		if s < v[melhor]:
			melhor = v.size() - 1
	if v.is_empty() or media <= 0.0:
		return Vector2(centro, 1.0)
	var periodo := float(de + melhor)
	var menor := v[melhor]
	if melhor > 0 and melhor < v.size() - 1:
		var a := v[melhor - 1]
		var c := v[melhor + 1]
		var q := a + c - 2.0 * menor
		if q > 0.0:
			var desvio := (a - c) / (2.0 * q)
			periodo += desvio
			menor = maxf(0.0, menor - q * desvio * desvio / 2.0)
	return Vector2(periodo, menor * pula / _passo / media)
