extends Control
## Tela de tocar: a partitura corre com a musica, o microfone julga cada nota, e a
## plateia e quem esta no trono reagem. Esc volta ao menu. Quando a barra da plateia chega a
## zero, a musica acaba ali: o bote ou a cortina, e depois a porcentagem com os botoes.

signal saiu
## A musica chegou ao fim.
signal acabou(porcentagem: int)
## A barra da plateia chegou a zero. fim = bote ou cortina, pelo susto escolhido.
signal perdeu(fim: Placar.Fim, porcentagem: int)
## Pediu a mesma musica outra vez, depois de perder.
signal de_novo

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Musica := preload("res://tocar/musica.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Placar := preload("res://tocar/placar.gd")
const Partitura := preload("res://tocar/partitura.gd")
const RelogioDaMusica := preload("res://tocar/relogio_da_musica.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Bote := preload("res://perder/bote.gd")
const Cortina := preload("res://perder/cortina.gd")
const Margens := preload("res://ajustes/margens.gd")
const Susto := Placar.Susto
const Estado := Juiz.Estado
const Plateia := Placar.Plateia

const PASTA := Partitura.PASTA
const K := Partitura.K
const NOMES := Partitura.NOMES
const CLARA := Color("fffcf2")
const VERMELHA := Color("ff4b3e")
## O palco e desenhado noutro tamanho dentro do quadro.
const PALCO := Transform2D(Vector2(1.21731, 0), Vector2(0, 1.21731), Vector2(-91.7, 0))
const MASCARA := Vector2(340, 190)
const MASCARA_ESCALA := 0.62
## Cada cabeca da plateia, de tras para a frente. Para longe, perto e quase:
## x, y, tamanho e transparencia.
const CABECAS := [
	["a", [219.9, 72, 0.090, 0.80], [203.5, 46, 0.29, 1.0], [219.9, 36, 0.54, 1.0]],
	["b", [564.9, 74, 0.090, 0.80], [571.5, 50, 0.29, 1.0], [583.0, 54, 0.52, 1.0]],
	["c", [154.2, 72, 0.090, 0.80], [119.7, 50, 0.29, 1.0], [118.1, 38, 0.55, 1.0]],
	["a", [505.8, 72, 0.085, 0.75], [518.9, 50, 0.27, 1.0], [514.0, 40, 0.54, 1.0]],
	["c", [346.4, 74, 0.080, 0.70], [346.4, 54, 0.24, 1.0], [415.4, 42, 0.55, 1.0]],
	["d", [290.6, 73, 0.095, 0.85], [287.3, 48, 0.32, 1.0], [316.8, 36, 0.62, 1.0]],
	["b", [535.4, 76, 0.080, 0.70], [633.9, 104, 0.20, 1.0], [620.8, 96, 0.40, 1.0]],
	["c", [436.8, 76, 0.075, 0.60], [750.6, 106, 0.20, 1.0], [760.5, 92, 0.42, 1.0]],
]
const CARAS: PackedStringArray = ["trono_ouvindo", "trono_gostou", "trono_nao_gostou", "trono_quase"]
## Luz vermelha do palco em cada nivel.
const LUZ_A := [0.10, 0.42, 0.66]
const LUZ_B := [0.0, 0.40, 1.0]
const VELAS := [3, 2, 0]
const TROCA_DE_NIVEL_S := 0.6
## Nas musicas que descem a corda Sol a pauta e mais alta, e a plateia sobe junto.
const SOBE_COM_A_PAUTA := Vector2(0, -38.5)
## Quem esta no trono reage por este tempo. Para gostar de novo precisa do descanso; o
## erro nao espera, e tira o sorriso na hora.
const RECUO_S := 0.1
const REACAO_S := 1.5
const ENTRE_REACOES_S := 3.0
const BOLINHAS := [[], [[294, 362]], [[294, 362], [314, 362]], [[294, 350], [314, 350], [294, 368]], [[294, 350], [314, 350], [294, 368], [314, 368]]]
## A faixa de baixo desce isto em relacao ao quadro antigo do design.
const FAIXA := Vector2(0, 84)

## Escreve o nome da nota no lugar do numero do dedo.
var com_nome := false
var pasta_da_musica := "res://musicas/estrelinha"
var musica: Musica
var microfone: Microfone
var juiz: Juiz
var placar := Placar.new()
## A barra ja chegou a zero nesta musica.
var ja_perdeu := false

var _pecas := {}
var _cabecas: Array[Node2D] = []
## A partitura e o painel, que saem juntos quando a cortina fecha.
var _frente := Node2D.new()
var _partitura := Partitura.new()
var _bolinhas: Array[Node2D] = []
var _barras := Node2D.new()
var _vezes := _letra(378, 370, 52)
var _pontos := _letra(466, 346, 25)
var _seguidas := _letra(466, 373, 21)
var _som := AudioStreamPlayer.new()
## O som do resultado de uma nota. Aguda, grave e solta cedo nao tem som.
var _sons := {
	Estado.ACERTOU: _som_da_nota(preload("res://tocar/som/acerto.wav")),
	Estado.ERROU: _som_da_nota(preload("res://tocar/som/erro.wav")),
}
var _nivel := 0.0
var _sobe := Vector2.ZERO
var _relogio := RelogioDaMusica.new()
var _comecou := false
var _ultima_leitura := -1.0
var _cara := ""
var _cara_ate := -10.0
var _cara_desde := -10.0
var _erros_seguidos := 0
var _fim := false
var _na_tela := -INF
## Um dos dois, pelo susto escolhido. Fica pronto antes da musica, para nao travar na hora.
var _bote: Bote
var _cortina: Cortina
var _perdeu_ha := 0.0


## Feito para soar junto com a musica no volume dela: mais alto, entraria no microfone.
static func _som_da_nota(som: AudioStream) -> AudioStreamPlayer:
	var no := AudioStreamPlayer.new()
	no.stream = som
	no.volume_db = Margens.MUSICA_DB
	no.max_polyphony = 2
	return no


static func _letra(x: float, y: float, tamanho: float) -> Node2D:
	return Letra.criar((Vector2(x, y) + FAIXA) * K, tamanho * K, CLARA, Letra.Lado.MEIO)


func _ready() -> void:
	if musica == null:
		musica = Musica.abrir(pasta_da_musica)
	if musica.desce_ao_sol():
		_sobe = SOBE_COM_A_PAUTA
	juiz = Juiz.new(musica)
	juiz.mudou.connect(_julgou)
	for p in ["fundo", "nevoa", "sombras", "olhos", "luz_a", "luz_b", "lustre", "vela_0", "fumaca_0", "vela_1", "fumaca_1", "vela_2", "fumaca_2"]:
		_por(p)
	for c in CABECAS:
		var no := Pecas.criar(PASTA, "mascara_" + c[0])
		no.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		no._tempo = _cabecas.size() * 0.7  # cada cabeca balanca num tempo
		add_child(no)
		_cabecas.append(no)
	for p in ["ouvindo", "gostou", "nao_gostou", "quase", "placa"]:
		_por("trono_" + p, "trono_%s_%s" % [musica.trono, p])
	_partitura.musica = musica
	_partitura.estados = juiz.estados
	_partitura.com_nome = com_nome
	_preparar_o_fim()
	_frente.add_child(_partitura)
	for c in NOMES:
		for p in ["agora_", "depois_", "seta_"]:
			_por(p + c, p + c, _frente)
	for p in ["depois_nenhuma", "caixas", "aviso_acertou", "aviso_errou", "aviso_segure", "aviso_agudo", "aviso_grave", "aviso_soltou"]:
		_por(p, p, _frente)
	for i in 4:
		_bolinhas.append(Pecas.criar(PASTA, "bolinha"))
		_frente.add_child(_bolinhas[i])
	for no in [_vezes, _pontos, _seguidas, _barras]:
		_frente.add_child(no)
	_barras.draw.connect(_desenhar_barras)
	_nivel = placar.perto()
	_som.stream = musica.som
	_som.volume_db = Margens.MUSICA_DB
	add_child(_som)
	for estado in _sons:
		add_child(_sons[estado])
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	microfone.aconteceu.connect(_aconteceu)
	mostrar(0.0)


## Comeca a musica. A pessoa ouve a introducao e quatro cliques antes da melodia.
func comecar() -> void:
	_som.play()
	_comecou = true
	_relogio.comecar(_agora(), _hora_do_som())


## Congela a musica, a partitura e o julgamento. Nao tem tecla ate a tela de pausa existir.
func pausar() -> void:
	if _comecou and not _fim:
		_relogio.pausar(_agora())
		_som.stream_paused = true


func continuar() -> void:
	_som.stream_paused = false
	_relogio.continuar(_agora())
	# O ultimo erro pode ter chegado com o jogo parado.
	if placar.perdeu() and not ja_perdeu:
		_perder()


func _process(delta: float) -> void:
	if ja_perdeu:
		_seguir_o_fim(delta)
		return
	if _fim:
		return
	if _relogio.pausado:
		# Ainda chega o que foi tocado antes de parar.
		_ouvir()
		mostrar(_na_tela)
		return
	if not _som.playing:
		if _comecou:
			_fim = true
			acabou.emit(placar.porcentagem(musica.notas.size()))
		return
	_relogio.acertar(_agora(), _hora_do_som(), delta)
	_ouvir()
	if ja_perdeu:
		return
	_nivel = move_toward(_nivel, placar.perto(), delta / TROCA_DE_NIVEL_S)
	# O que sai na caixa agora saiu do jogo um pouco antes. Esse tempo oscila, e a tela espera
	# em vez de recuar.
	var segundo := _relogio.segundo(_agora()) - AudioServer.get_output_latency()
	_na_tela = sem_recuar(_na_tela, segundo)
	mostrar(_na_tela)


## Um recuo grande e a musica voltando de proposito.
static func sem_recuar(antes: float, agora: float) -> float:
	return antes if agora < antes and antes - agora < RECUO_S else agora


static func _agora() -> float:
	return Time.get_ticks_usec() / 1e6


func _hora_do_som() -> float:
	return _som.get_playback_position() + AudioServer.get_time_since_last_mix()


func _ouvir() -> void:
	var leitura := microfone.leitura
	if microfone.estado == Microfone.Estado.OUVINDO:
		if leitura.hora != _ultima_leitura:
			_ultima_leitura = leitura.hora
			var hora: float = leitura.hora - _atraso()
			if _relogio.vale(hora):
				juiz.ler(_relogio.segundo(hora), leitura.hz, leitura.volume_db, leitura.tocando)
	else:
		var hora := _agora() - _atraso()
		if _relogio.vale(hora):
			juiz.avancar(_relogio.segundo(hora))


func _aconteceu(evento: Dictionary) -> void:
	var hora: float = evento.hora - _atraso()
	if evento.tipo == "tocou" and _comecou and not _fim and _relogio.vale(hora):
		juiz.ouviu_tocar(_relogio.segundo(hora), evento.nota)


## Tempo entre o jogo tocar algo e ouvir a resposta pelo microfone.
func _atraso() -> float:
	var medido: float = microfone.opcoes.atraso(microfone.chave_do_atraso())
	return medido if medido >= 0.0 else AudioServer.get_output_latency() + Margens.ATRASO_SEM_MEDIR_S


func _julgou(qual: int, estado: Estado) -> void:
	if estado == Estado.TOCANDO or _fim:
		return
	if estado in _sons:
		_sons[estado].play()
	placar.contar(estado)
	var longa: bool = musica.notas[qual].dura >= 2.0
	_erros_seguidos = _erros_seguidos + 1 if estado == Estado.ERROU else 0
	if estado == Estado.ERROU:
		# Em musica rapida um erro so tira o sorriso; dois seguidos trazem a cara feia.
		if _erros_seguidos >= (2 if musica.tem_meio_tempo() else 1):
			_reagir("trono_nao_gostou")
		elif _cara == "trono_gostou":
			_cara_ate = -10.0
	elif estado == Estado.ACERTOU and (longa or placar.seguidas == 4 or (placar.seguidas > 4 and (placar.seguidas - 4) % 8 == 0)):
		_reagir("trono_gostou")
	if placar.perdeu() and not ja_perdeu and not _relogio.pausado:
		_perder()


## O fim de quem perde, escondido, por cima do que ja esta na tela.
func _preparar_o_fim() -> void:
	if placar.susto == Susto.COMPLETO:
		_bote = Bote.new(musica.trono)
	else:
		_cortina = Cortina.new()
		add_child(_cortina.vazio)
	add_child(_frente)
	var cena: Node2D = _bote if _bote else _cortina
	add_child(cena)
	cena.aquecer()
	cena.fim.saiu.connect(saiu.emit)
	cena.fim.de_novo.connect(de_novo.emit)


func _perder() -> void:
	ja_perdeu = true
	_fim = true
	var porcentagem := placar.porcentagem(musica.notas.size())
	# O erro que acabou com a musica tambem aparece no painel.
	mostrar(musica.comeco_s + _partitura.batida * musica.batida_s())
	_partitura.rapida.mostrar_inteiro()
	if _bote:
		_som.stop()
		_esvaziar_o_trono()
		_bote.fim.dizer(porcentagem)
	else:
		_cortina.fim.dizer(porcentagem)
	_seguir_o_fim(0.0)
	perdeu.emit(placar.fim(), porcentagem)


func _seguir_o_fim(delta: float) -> void:
	_perdeu_ha += delta
	var cena: Node2D = _bote if _bote else _cortina
	if _bote:
		_bote.mostrar(_perdeu_ha)
	else:
		_fechar_a_cortina()
	if _perdeu_ha >= cena.dura and not cena.fim.aberto:
		cena.fim.abrir()
		microfone.desligar()


## A partitura sai parada como estava no ultimo erro. So a musica segue, ate sumir.
func _fechar_a_cortina() -> void:
	_cortina.mostrar(_perdeu_ha, _pecas.nevoa)
	_frente.position.y = _cortina.desceu(_perdeu_ha)
	var volume := _cortina.volume(_perdeu_ha)
	if volume <= 0.0:
		_som.stop()
	else:
		_som.volume_db = Margens.MUSICA_DB + linear_to_db(volume)


func _esvaziar_o_trono() -> void:
	for c in CARAS:
		_pecas[c].visible = c == "trono_quase"
	for i in range(1, _pecas.trono_quase.get_child_count()):
		_pecas.trono_quase.get_child(i).hide()


func _reagir(cara: String) -> void:
	var agora := _partitura.batida * musica.batida_s()
	if cara == "trono_gostou" and agora - _cara_desde < ENTRE_REACOES_S:
		return
	_cara = cara
	_cara_desde = agora
	_cara_ate = agora + REACAO_S


func _unhandled_input(evento: InputEvent) -> void:
	if ja_perdeu and _perdeu_ha < (_bote if _bote else _cortina).dura:
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		saiu.emit()


## Poe a tela no segundo pedido da musica.
func mostrar(segundo: float) -> void:
	_partitura.batida = (segundo - musica.comeco_s) / musica.batida_s()
	_partitura.atualizar()
	_mostrar_plateia()
	_mostrar_trono()
	_mostrar_faixa()


func _mostrar_plateia() -> void:
	var de := floori(_nivel)
	var ate := mini(de + 1, 2)
	var quanto := smoothstep(0.0, 1.0, _nivel - de)
	for i in CABECAS.size():
		var a: Array = CABECAS[i][de + 1]
		var b: Array = CABECAS[i][ate + 1]
		var tamanho := lerpf(a[2], b[2], quanto) / MASCARA_ESCALA
		var onde := Vector2(lerpf(a[0], b[0], quanto), lerpf(a[1], b[1], quanto))
		_cabecas[i].scale = Vector2.ONE * tamanho
		_cabecas[i].position = (PALCO * onde - PALCO * MASCARA * tamanho) * K + _sobe
		_cabecas[i].modulate.a = lerpf(a[3], b[3], quanto)
	_pecas.luz_a.modulate.a = lerpf(LUZ_A[de], LUZ_A[ate], quanto)
	_pecas.luz_b.modulate.a = lerpf(LUZ_B[de], LUZ_B[ate], quanto)
	for i in 3:
		var acesa: bool = i >= 3 - VELAS[roundi(_nivel)]
		_pecas["vela_%d" % i].visible = acesa
		_pecas["fumaca_%d" % i].visible = not acesa


func _mostrar_trono() -> void:
	var cara := "trono_ouvindo"
	if _partitura.batida * musica.batida_s() < _cara_ate:
		cara = _cara
	elif placar.perto() == Plateia.QUASE:
		cara = "trono_quase"
	for c in CARAS:
		_pecas[c].visible = c == cara


func _mostrar_faixa() -> void:
	var notas := musica.notas
	var vez := _partitura.da_vez()
	# Antes da primeira nota, a faixa ja mostra a corda dela.
	var i := vez if vez >= 0 else (0 if _partitura.batida < 0.0 else notas.size() - 1)
	var corda: int = notas[i].corda
	var troca := i
	while troca < notas.size() and notas[troca].corda == corda:
		troca += 1
	var faltam := mini(4, troca - i - (1 if vez >= 0 else 0))
	var depois: int = notas[troca].corda if troca < notas.size() else -1
	for c in 4:
		_pecas["agora_" + NOMES[c]].visible = c == corda
		_pecas["depois_" + NOMES[c]].visible = c == depois
		_pecas["seta_" + NOMES[c]].visible = c == depois and faltam == 0
	_pecas.depois_nenhuma.visible = depois < 0
	for b in 4:
		_bolinhas[b].visible = depois >= 0 and b < faltam
		if _bolinhas[b].visible:
			var onde: Array = BOLINHAS[faltam][b]
			_bolinhas[b].position = (Vector2(onde[0], onde[1]) + FAIXA - Partitura.ORIGEM) * K
	var aviso := ""
	var estado := _partitura.rapida.palavra()
	if estado == Estado.VEM and vez >= 0 and not _partitura.faixa_vazia(vez):
		var mostra := vez - 1 if _partitura.espera_ouvir(vez) else vez
		if not _partitura.falhou_rapido(mostra):
			estado = juiz.estados[mostra]
			if estado == Estado.TOCANDO:
				aviso = "segure" if notas[mostra].dura > 1.0 else "acertou"
	aviso = {Estado.ACERTOU: "acertou", Estado.AGUDO: "agudo", Estado.GRAVE: "grave", Estado.SOLTOU_CEDO: "soltou", Estado.ERROU: "errou"}.get(estado, aviso)
	for a in ["acertou", "errou", "segure", "agudo", "grave", "soltou"]:
		_pecas["aviso_" + a].visible = a == aviso
	_vezes.texto = "×%d" % placar.vezes()
	_pontos.texto = _com_ponto(placar.pontos)
	_seguidas.texto = "%d seguida%s" % [placar.seguidas, "" if placar.seguidas == 1 else "s"]
	_barras.queue_redraw()


## 12400 vira "12.400".
static func _com_ponto(n: int) -> String:
	return str(n) if n < 1000 else "%s.%03d" % [_com_ponto(n / 1000), n % 1000]


func _desenhar_barras() -> void:
	var cheias := ceili(placar.plateia / 12.5)
	var cor := VERMELHA if placar.perigo() == Plateia.QUASE else CLARA
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(roundi(2 * K))
	for i in 8:
		var alto := 8.0 + 2.7 * i
		caixa.bg_color = cor if i < cheias else Color(CLARA, 0.25)
		_barras.draw_style_box(caixa, Rect2((Vector2(727.0 + 12.6 * i, 376.0 - alto) + FAIXA) * K, Vector2(9, alto) * K))


func _por(peca: String, desenho := peca, onde: Node = self) -> void:
	_pecas[peca] = Pecas.criar(PASTA, desenho)
	onde.add_child(_pecas[peca])
