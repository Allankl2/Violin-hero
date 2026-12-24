extends RefCounted
## Le o arquivo de notas de uma musica. Os tempos sao em batidas, contadas do comeco da
## melodia. O som tem uma introducao antes dela.

const LETRAS := "CDEFGAB"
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
	m.som = load("%s/%s" % [pasta, d.som])
	for n in d.notas:
		m.notas.append(nota(n.tempo, n.dura, n.nota, n.midi, ["Sol", "Ré", "Lá", "Mi"].find(n.corda), n.dedo))
	if m.tem_meio_tempo():
		m.solta_antes = SOLTA_ANTES_COM_MEIO_TEMPO
	return m


static func nota(tempo: float, dura: float, nome: String, midi: int, corda: int, dedo: int) -> Dictionary:
	var degrau := int(nome.right(1)) * 7 + LETRAS.find(nome[0]) - PRIMEIRA_LINHA
	return {"tempo": tempo, "dura": dura, "nota": nome, "midi": midi, "corda": corda, "dedo": dedo, "degrau": degrau}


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
