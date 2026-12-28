extends RefCounted
## Mede o atraso do som com a pessoa de fone: ela ouve quatro batidas e toca uma nota em
## cada uma das oito seguintes, na corda La solta. O atraso e quanto cada nota chega no
## microfone depois da batida que o jogo tocou.
## Nao usa o aviso de nota nova: na corda solta, que segue ressoando, ele perde muitas.
## Usa a subida do volume perto de cada batida.
##
## A conta nao separa o computador da pessoa: quem toca sempre tarde sai como atraso.

const Margens := preload("res://ajustes/margens.gd")
const Filtro := preload("res://microfone/filtro.gd")

## Onde procurar a nota de cada batida: um pouco antes e o maior atraso que se espera.
const ANTES_S := 0.2
const DEPOIS_S := 0.5
## A subida acontece dentro deste tempo.
const SUBIDA_S := 0.04
## O volume e lido a cada passo, na media de alguns passos.
const PASSO_S := 0.005
const JANELA := 4

var _batida_s: float
var _escuta: int
var _toca: int
var _horas := PackedFloat32Array()
var _volumes := PackedFloat32Array()


## A batida 0 e a primeira das que a pessoa so escuta, na hora zero.
func _init(batida_s: float, escuta := 4, toca := 8) -> void:
	_batida_s = batida_s
	_escuta = escuta
	_toca = toca


## O som gravado no microfone. comeco_s = hora da batida 0 dentro dele.
func ouvir(amostras: PackedFloat32Array, taxa: float, comeco_s: float) -> void:
	var x := Filtro.new(taxa).passar(amostras)
	var passo := int(taxa * PASSO_S)
	var janela := passo * JANELA
	var partes := PackedFloat32Array()
	for i in x.size() / passo:
		var soma := 0.0
		for k in range(i * passo, (i + 1) * passo):
			soma += x[k] * x[k]
		partes.append(soma)
		if partes.size() >= JANELA:
			var tudo := 0.0
			for k in JANELA:
				tudo += partes[partes.size() - 1 - k]
			_horas.append((i + 1) * passo / taxa - comeco_s)
			_volumes.append(10.0 * log(tudo / janela + 1e-9) / log(10.0))


func duracao() -> float:
	return (_escuta + _toca - 1) * _batida_s + DEPOIS_S + SUBIDA_S


## ok, atraso_s, ouvidas (uma por batida tocada), espalha_s e motivo quando nao mediu:
## "ouviu_a_batida" (sem fone, ou fone alto), "nao_ouviu" ou "fora_do_ritmo".
func resultado() -> Dictionary:
	var antes := _atrasos(0, _escuta)
	var r := {"ok": false, "motivo": "", "atraso_s": 0.0, "espalha_s": 0.0, "ouvidas": []}
	var tocadas := _atrasos(_escuta, _toca)
	for a in tocadas:
		r.ouvidas.append(not is_nan(a))
	var foi := Array(tocadas).filter(func(a): return not is_nan(a))
	if _espalha(antes) <= Margens.JUNTO_BATIDA_ESPALHA_S and Array(antes).all(func(a): return not is_nan(a)):
		r.motivo = "ouviu_a_batida"
	elif foi.size() < Margens.JUNTO_MINIMO_DE_NOTAS:
		r.motivo = "nao_ouviu"
	else:
		r.espalha_s = _espalha(tocadas)
		if r.espalha_s > Margens.JUNTO_ESPALHA_S:
			r.motivo = "fora_do_ritmo"
		else:
			r.ok = true
			r.atraso_s = maxf(0.0, _meio(foi) - Margens.JUNTO_DEMORA_S)
	return r


## Para cada batida, quanto depois dela o volume subiu. NAN quando nao subiu.
func _atrasos(de: int, quantas: int) -> PackedFloat64Array:
	var r := PackedFloat64Array()
	for k in quantas:
		r.append(_subida((de + k) * _batida_s))
	return r


## A maior subida perto da batida, no instante em que passa da metade.
func _subida(batida: float) -> float:
	var maior := Margens.JUNTO_SOBE_DB
	var onde := NAN
	var i := _horas.bsearch(batida - ANTES_S)
	while i < _horas.size() and _horas[i] < batida + DEPOIS_S:
		var baixo := i
		var j := i
		while j > 0 and _horas[i] - _horas[j - 1] <= SUBIDA_S:
			j -= 1
			if _volumes[j] < _volumes[baixo]:
				baixo = j
		var alto := i
		j = i
		while j + 1 < _horas.size() and _horas[j + 1] - _horas[i] <= SUBIDA_S:
			j += 1
			if _volumes[j] > _volumes[alto]:
				alto = j
		var subiu := _volumes[alto] - _volumes[baixo]
		if subiu > maior:
			maior = subiu
			var metade := _volumes[baixo] + subiu * 0.5
			j = baixo
			while _volumes[j] < metade:
				j += 1
			onde = _horas[j] - batida
		i += 1
	return onde


static func _meio(valores: Array) -> float:
	var v := valores.duplicate()
	v.sort()
	return v[v.size() / 2] if v.size() % 2 == 1 else (v[v.size() / 2 - 1] + v[v.size() / 2]) * 0.5


## Distancia tipica ate o valor do meio, sem se abalar com uma ou outra nota perdida.
static func _espalha(atrasos: PackedFloat64Array) -> float:
	var v := Array(atrasos).filter(func(a): return not is_nan(a))
	if v.is_empty():
		return INF
	var m := _meio(v)
	return 1.48 * _meio(v.map(func(a): return absf(a - m)))
