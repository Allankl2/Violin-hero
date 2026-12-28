extends RefCounted
## Le o arquivo de notas de uma musica. Os tempos sao em batidas, contadas do comeco da
## melodia. O som tem uma introducao antes dela.

const LETRAS := "CDEFGAB"
const AQUECIMENTO := 4
## So nesta versao de teste: com isto na linha de comando, a Estrelinha toca o acompanhamento novo.
const PEDE_A_NOVA := "--estrelinha-nova"
## O Mi da 1a linha da pauta, contado em degraus.
const PRIMEIRA_LINHA := 4 * 7 + 2
## Soltar o arco esta parte de batida antes da proxima nota. Vem da trava do design, que
## fica mais perto da nota nas musicas com nota de meio tempo.
const SOLTA_ANTES := 55.0 / 116.0
const SOLTA_ANTES_COM_MEIO_TEMPO := 47.0 / 168.0

var titulo := ""
var no_trono := ""
## Comeco do nome das pecas de quem esta no trono.
var trono := "jane"
var bpm := 60.0
var compasso := 4
var comeco_s := 0.0
var duracao_s := 0.0
var som: AudioStream
## Cada nota: tempo, dura, nota, midi, corda (0 Sol a 3 Mi), dedo e degrau na pauta.
var notas: Array[Dictionary] = []
var solta_antes := SOLTA_ANTES
## Quantas das primeiras notas sao so aquecimento, e nao contam.
var aquece := 0


static func abrir(pasta: String) -> RefCounted:
	var m: RefCounted = load("res://tocar/musica.gd").new()
	var d: Dictionary = (load("%s/%s.json" % [pasta, pasta.get_file()]) as JSON).data
	m.titulo = d.titulo
	m.no_trono = d.no_trono
	m.trono = d.trono
	m.bpm = d.bpm
	m.compasso = d.tempos_por_compasso
	m.comeco_s = d.melodia_inicio_s
	m.duracao_s = d.duracao_s
	m.som = load("%s/%s" % [pasta, _qual_som(pasta, d.som, OS.get_cmdline_user_args())])
	for n in d.notas:
		m.notas.append(nota(n.tempo, n.dura, n.nota, n.midi, ["Sol", "Ré", "Lá", "Mi"].find(n.corda), n.dedo))
	if m.tem_meio_tempo():
		m.solta_antes = SOLTA_ANTES_COM_MEIO_TEMPO
	return m


static func _qual_som(pasta: String, som: String, pedidos: PackedStringArray) -> String:
	var nova := som.get_basename() + "_nova.ogg"
	return nova if PEDE_A_NOVA in pedidos and ResourceLoader.exists("%s/%s" % [pasta, nova]) else som


static func nota(tempo: float, dura: float, nome: String, midi: int, corda: int, dedo: int) -> Dictionary:
	var degrau := int(nome.right(1)) * 7 + LETRAS.find(nome[0]) - PRIMEIRA_LINHA
	return {"tempo": tempo, "dura": dura, "nota": nome, "midi": midi, "corda": corda, "dedo": dedo, "degrau": degrau}


## Na primeira vez, quatro notas na corda La antes da musica, em cima das batidas dela que contam
## 1, 2, 3, 4. A contagem passa para as quatro de antes, na introducao.
func aquecer() -> void:
	var primeira: float = notas[0].tempo
	for i in AQUECIMENTO:
		notas.insert(i, nota(primeira - AQUECIMENTO + i, 1.0, "A4", 69, 2, 0))
	aquece = AQUECIMENTO


func batida_s() -> float:
	return 60.0 / bpm


func tem_meio_tempo() -> bool:
	return notas.any(func(n): return n.dura < 1.0)


## Desce abaixo do Re solto: a pauta sobe na tela, para caber a corda Sol.
func desce_ao_sol() -> bool:
	return notas.any(func(n): return n.degrau < -1)


## Batida em que a pessoa solta a nota.
func solta_em(i: int) -> float:
	return notas[i].tempo + notas[i].dura - solta_antes
