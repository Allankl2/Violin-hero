extends Node
## Toca os assobios, escuta pelo microfone e guarda o atraso medido.
## O microfone precisa estar ligado, e a pessoa nao deve tocar durante a medida.

signal terminou(resultado: Dictionary)

const Medidor := preload("res://microfone/medidor_de_atraso.gd")
const Microfone := preload("res://microfone/microfone.gd")

var microfone: Microfone
var medindo := false

var _tocador := AudioStreamPlayer.new()
var _comecos := PackedFloat64Array()
var _chave := ""
var _espera := 0.0
var _conta: Thread


func _ready() -> void:
	add_child(_tocador)


func _exit_tree() -> void:
	if _conta:
		_conta.wait_to_finish()
		_conta = null


func medir() -> void:
	if medindo or microfone == null or microfone.estado != Microfone.Estado.OUVINDO:
		return
	medindo = true
	_espera = 0.0
	_comecos.clear()
	_chave = microfone.chave_do_atraso()
	_tocador.stream = Medidor.faixa(int(AudioServer.get_mix_rate()))
	# Guarda um pouco a mais, porque a faixa demora um instante para comecar.
	microfone.guardar_som(Medidor.duracao() + 0.6)
	_tocador.play()


## Fracao da medida que ja passou, de 0 a 1.
func andamento() -> float:
	return clampf(_espera / (Medidor.duracao() + 0.6), 0.0, 1.0) if medindo else 0.0


func _process(delta: float) -> void:
	if not medindo:
		return
	if _conta:
		if not _conta.is_alive():
			var resultado: Dictionary = _conta.wait_to_finish()
			_conta = null
			_acabou(resultado)
		return
	_espera += delta
	if _tocador.playing and _tocador.get_playback_position() > 0.0:
		_comecos.append(Time.get_ticks_usec() / 1e6 - posicao(_tocador))
	if microfone.estado != Microfone.Estado.OUVINDO or _espera > Medidor.duracao() + 4.0:
		_tocador.stop()
		_acabou({"ok": false, "atraso_s": 0.0, "ouvidos": 0, "motivo": "microfone"})
		return
	var som := microfone.pegar_som_guardado()
	if som.is_empty():
		return
	if _comecos.is_empty():
		_acabou({"ok": false, "atraso_s": 0.0, "ouvidos": 0, "motivo": "nao_tocou"})
		return
	_comecos.sort()
	var comeco := _comecos[_comecos.size() / 2] - float(som.hora)
	_conta = Thread.new()
	_conta.start(func() -> Dictionary: return Medidor.resumir(Medidor.procurar(som.amostras, som.taxa, comeco)))


func _acabou(resultado: Dictionary) -> void:
	medindo = false
	if resultado.ok:
		microfone.opcoes.guardar_atraso(_chave, resultado.atraso_s)
	terminou.emit(resultado)


## Ponto da musica que o Godot esta entregando agora. A musica do jogo precisa usar
## esta mesma conta, para o atraso medido aqui valer la.
static func posicao(tocador: AudioStreamPlayer) -> float:
	return tocador.get_playback_position() + AudioServer.get_time_since_last_mix()
