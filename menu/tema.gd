extends AudioStreamPlayer
## O tema do jogo, "Baile eletrico". Toca no menu e nas telas paradas, e se repete sem emenda. O tema
## tem violino: cala em toda tela que ouve o microfone, e na volta segue de onde parou.

const Margens := preload("res://ajustes/margens.gd")
const Microfone := preload("res://microfone/microfone.gd")
const SOM := "res://menu/som/tema_do_jogo.ogg"


func _ready() -> void:
	stream = load(SOM)
	volume_db = Margens.MUSICA_DB


func tocar() -> void:
	stream_paused = false
	if not playing:
		play()


## Chame antes de abrir a tela que ouve. O som some em centesimos, mas o fim dele ainda esta saindo na
## caixa e soando na sala: o microfone espera por isso.
func calar() -> void:
	if playing and not stream_paused:
		stream_paused = true
		Microfone.o_jogo_calou()


func _exit_tree() -> void:
	Microfone.esquecer_que_calou()
