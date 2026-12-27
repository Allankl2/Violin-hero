extends Node
## Toca os assobios, escuta pelo microfone e guarda o atraso medido.
## O microfone precisa estar aberto, e a pessoa nao deve tocar durante a medida.

## Cada assobio, depois de procurado: quantos ja foram ouvidos.
signal procurou(ouvidos: int)
signal terminou(resultado: Dictionary)

const Medidor := preload("res://microfone/medidor_de_atraso.gd")
const Microfone := preload("res://microfone/microfone.gd")
## O som chega em blocos: espera o ultimo de cada assobio por este tempo a mais.
const FOLGA_S := 0.1
## Se o som nao chega ate aqui, desiste.
const ESPERA_S := 4.0
## Silencio total por este tempo no fim da medida: pode ser a permissao que tiraram. Espera o
## microfone saber, porque os bipes que faltaram nao sao de volume baixo.
const CALADO_S := 0.2

var microfone: Microfone
var medindo := false

var _tocador := AudioStreamPlayer.new()
var _comecos := PackedFloat64Array()
## A hora em que cada assobio chegou, ou NAN.
var _chegadas := PackedFloat64Array()
var _chave := ""
var _espera := 0.0
var _conta: Thread


func _ready() -> void:
	add_child(_tocador)


func _exit_tree() -> void:
	parar()


func medir() -> void:
	if medindo or not ouve():
		return
	medindo = true
	_espera = 0.0
	_comecos.clear()
	_chegadas.clear()
	_chave = microfone.chave_do_atraso()
	_tocador.stream = Medidor.faixa(int(AudioServer.get_mix_rate()))
	microfone.guardar_som(Medidor.duracao() + ESPERA_S)
	_tocador.play()


## Desiste, sem guardar nada.
func parar() -> void:
	medindo = false
	_tocador.stop()
	if _conta:
		_conta.wait_to_finish()
		_conta = null
	if microfone:
		microfone.guardar_som(0.0)


## Fracao da medida que ja passou, de 0 a 1.
func andamento() -> float:
	return clampf(_espera / (Medidor.duracao() + FOLGA_S), 0.0, 1.0) if medindo else 0.0


## O microfone serve para medir agora.
func ouve() -> bool:
	return (microfone != null and microfone.estado in [Microfone.Estado.LIGANDO, Microfone.Estado.OUVINDO, Microfone.Estado.MUDO]
			and microfone.abriu() and microfone.motivo() != Microfone.Motivo.SEM_PERMISSAO)


func _calou_agora() -> bool:
	return microfone.estado != Microfone.Estado.MUDO and microfone.entrada.agora_us() / 1e6 - microfone.ultimo_som_vivo() > CALADO_S


func _process(delta: float) -> void:
	if not medindo:
		return
	_espera += delta
	if _tocador.playing and _tocador.get_playback_position() > 0.0:
		_comecos.append(Time.get_ticks_usec() / 1e6 - posicao(_tocador))
	if _conta:
		if not _conta.is_alive():
			_chegadas.append(_conta.wait_to_finish())
			_conta = null
			procurou.emit(_ouvidos())
		return
	if not ouve():
		_acabou({"ok": false, "atraso_s": 0.0, "ouvidos": 0, "motivo": "microfone"})
	elif _chegadas.size() == Medidor.QUANTOS:
		if not _calou_agora():
			_acabou(Medidor.resumir(_atrasos()) if microfone.chave_do_atraso() == _chave else _sem_som("microfone"))
	elif _espera > Medidor.duracao() + ESPERA_S:
		_acabou(_sem_som("nao_tocou" if _comecos.is_empty() else "microfone"))
	elif not _comecos.is_empty():
		_procurar_o_proximo()


func _procurar_o_proximo() -> void:
	var saiu: float = _comeco() + Medidor.instantes()[_chegadas.size()]
	var ate := saiu + Medidor.MAIOR_ATRASO_S + Medidor.DURA_S
	if Time.get_ticks_usec() / 1e6 < ate + FOLGA_S:
		return
	var som := microfone.som_ate_agora()
	if som.is_empty() or som.hora + som.amostras.size() / som.taxa < ate:
		return
	_conta = Thread.new()
	_conta.start(func() -> float: return saiu + Medidor.procurar_um(som.amostras, som.taxa, saiu - som.hora))


## Quando a faixa comecou a tocar. Cada quadro ve com um erro, e o do meio e o melhor.
func _comeco() -> float:
	var vistos := _comecos.duplicate()
	vistos.sort()
	return vistos[vistos.size() / 2]


func _atrasos() -> PackedFloat64Array:
	var r := PackedFloat64Array()
	for i in _chegadas.size():
		r.append(_chegadas[i] - _comeco() - Medidor.instantes()[i])
	return r


func _sem_som(motivo: String) -> Dictionary:
	return {"ok": false, "atraso_s": 0.0, "ouvidos": _ouvidos(), "motivo": motivo}


func _ouvidos() -> int:
	return Array(_chegadas).filter(func(t: float) -> bool: return not is_nan(t)).size()


func _acabou(resultado: Dictionary) -> void:
	parar()
	if resultado.ok:
		microfone.opcoes.guardar_atraso(_chave, resultado.atraso_s)
	terminou.emit(resultado)


## Ponto da musica que o Godot esta entregando agora. A musica do jogo precisa usar
## esta mesma conta, para o atraso medido aqui valer la.
static func posicao(tocador: AudioStreamPlayer) -> float:
	return tocador.get_playback_position() + AudioServer.get_time_since_last_mix()
