extends RefCounted
## Descobre se o microfone corta o ruido: manda zero enquanto ninguem toca, e so deixa passar o que e quase
## tao forte quanto o violino. O comum deixa passar a sala, e a corda morrendo.

const Margens := preload("res://ajustes/margens.gd")

var _ultimas := PackedVector2Array()  # (hora, volume) de ha pouco, sem zeros no meio
var _zeros_de := INF
var _manda_zeros := false  # ja mandou zero por mais tempo que uma falha
var _mais_fraco_db := INF  # o som mais fraco que ele ja deixou passar


## Todas as leituras, em ordem, tambem as da introducao e as de quando o jogo espera.
func ouvir(hora: float, volume_db: float) -> void:
	if volume_db <= Margens.SILENCIO_TOTAL_DB:
		_ultimas.clear()
		_zeros_de = minf(_zeros_de, hora)
		if hora - _zeros_de > Margens.PARADO_NO_MAXIMO_S:
			_manda_zeros = true
		return
	_zeros_de = INF
	_ultimas.append(Vector2(hora, volume_db))
	if hora - _ultimas[0].x < Margens.CORTA_DEPOIS_S:
		return
	while hora - _ultimas[0].x > Margens.CORTA_DEPOIS_S:
		_ultimas.remove_at(0)
	var topo := -INF
	for leitura in _ultimas:
		topo = maxf(topo, leitura.y)
	_mais_fraco_db = minf(_mais_fraco_db, topo)


## O som deste volume sumiu de repente: foi ele que cortou, e nao uma falha.
func cortou(volume_db: float) -> bool:
	return _manda_zeros and _mais_fraco_db > volume_db - Margens.CORTA_ATE_DB
