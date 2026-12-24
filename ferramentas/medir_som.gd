extends SceneTree
## Passa um arquivo de som pelo reconhecimento e diz quanto ele acertou.
##
##   godot --headless --path . --script res://ferramentas/medir_som.gd -- \
##       violino.wav notas.json [acompanhamento.wav forca]
##
## notas.json usa o formato das musicas do jogo (inicio_s, duracao_s, midi). forca diz
## quanto o acompanhamento tem da forca do violino: 0.25 e um quarto. As duas forcas
## sao medidas depois de tirar o grave que o jogo ignora.

const Filtro := preload("res://microfone/filtro.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const FOLGA_S := 0.12


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() != 2 and a.size() != 4:
		printerr("Uso: violino.wav notas.json [acompanhamento.wav forca]")
		quit(2)
		return
	var taxa := 44100.0
	var x := _abrir(a[0])
	if a.size() == 4:
		var m := _abrir(a[2])
		var ganho := float(a[3]) * _forca(x, taxa) / _forca(m, taxa)
		for i in x.size():
			x[i] += m[i % m.size()] * ganho
	var notas: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1])).notas
	var r := Reconhecedor.new(taxa)
	var toques: Array[Dictionary] = []
	var certas := 0
	var instantes := 0
	var n := 0
	var comeco := Time.get_ticks_usec()
	for i in range(0, x.size(), 512):
		for e in r.ouvir(x.slice(i, i + 512)):
			if e.tipo == "tocou":
				toques.append(e)
		while n < notas.size() - 1 and r.tempo >= notas[n + 1].inicio_s:
			n += 1
		var dentro: float = r.tempo - notas[n].inicio_s
		if dentro > 0.1 and dentro < notas[n].duracao_s - 0.05:
			instantes += 1
			certas += 1 if r.nota == int(notas[n].midi) else 0
	var gasto := (Time.get_ticks_usec() - comeco) / 1e6
	var repetidas := 0
	var repetidas_certas := 0
	var ouvidas := 0
	var livres := toques.duplicate()
	var erros := PackedFloat32Array()
	for i in notas.size():
		var repete: bool = i > 0 and notas[i].midi == notas[i - 1].midi
		repetidas += 1 if repete else 0
		for e in livres:
			if e.nota == int(notas[i].midi) and absf(e.tempo - notas[i].inicio_s) < FOLGA_S:
				ouvidas += 1
				repetidas_certas += 1 if repete else 0
				erros.append(e.tempo - notas[i].inicio_s)
				livres.erase(e)
				break
	erros.sort()
	print("nota certa em %.0f%% do tempo | toques %d de %d | repetidas %d de %d | toques a mais %d | erro de tempo no meio %+.0f ms | %.1f%% de um nucleo" % [
		100.0 * certas / maxi(1, instantes), ouvidas, notas.size(), repetidas_certas, repetidas, livres.size(),
		(erros[erros.size() / 2] if erros.size() > 0 else 0.0) * 1000.0, 100.0 * gasto / (x.size() / taxa)])
	quit()


func _abrir(caminho: String) -> PackedFloat32Array:
	var som := AudioStreamWAV.load_from_file(caminho)
	assert(som and som.format == AudioStreamWAV.FORMAT_16_BITS and som.mix_rate == 44100, "preciso de WAV de 16 bits e 44100 Hz")
	var canais := 2 if som.stereo else 1
	var x := PackedFloat32Array()
	var dados := som.data
	x.resize(dados.size() / 2 / canais)
	for i in x.size():
		x[i] = dados.decode_s16(i * 2 * canais) / 32768.0
	return x


static func _forca(x: PackedFloat32Array, taxa: float) -> float:
	var s := 0.0
	for v in Filtro.new(taxa).passar(x):
		s += v * v
	return sqrt(s / x.size())
