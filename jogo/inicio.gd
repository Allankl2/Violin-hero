extends Control
## Troca entre as telas do jogo.
##
## As telas sao desenhadas em 1920 x 1080. Em outra proporcao, a cena fica inteira e no
## centro: numa tela mais larga o cenario passa para os lados, e numa mais alta sobra a
## cor do fundo em cima e embaixo. Onde o cenario acaba ele escurece ate essa cor.

const Menu := preload("res://menu/menu.tscn")
const EscolhaDaMusica := preload("res://escolha_da_musica/escolha_da_musica.tscn")
const EscolhaDaNota := preload("res://antes_da_musica/escolha_da_nota.tscn")
const PreparoDoSom := preload("res://antes_da_musica/preparo_do_som.tscn")
const TelaDoAfinador := preload("res://afinador/tela_do_afinador.tscn")
const TelaDeTocar := preload("res://tocar/tela_de_tocar.tscn")
const Tocar := preload("res://tocar/tela_de_tocar.gd")
const MusicaCompleta := preload("res://musica_completa/musica_completa.tscn")
const TelaDeOpcoes := preload("res://opcoes/tela_de_opcoes.tscn")
const TelaDoMicrofone := preload("res://opcoes/tela_do_microfone.tscn")
const Opcoes := preload("res://jogo/opcoes.gd")
const Tema := preload("res://menu/tema.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const Microfone := preload("res://microfone/microfone.gd")
const ProvaDoMicrofone := preload("res://microfone/prova.gd")

const QUADRO := Vector2(1920, 1080)

var _opcoes := Opcoes.new()
var _tela: Control
var _tema := Tema.new()
var _lados := Node2D.new()


func _ready() -> void:
	if not ProvaDoMicrofone.pedido().is_empty():
		add_child(ProvaDoMicrofone.new(ProvaDoMicrofone.pedido()))
		return
	_lados.z_index = 1
	_lados.draw.connect(_escurecer_os_lados)
	add_child(_lados)
	add_child(_tema)
	get_viewport().size_changed.connect(_centralizar)
	abrir_menu("jogar")


func abrir_menu(escolhido: String) -> void:
	var menu := Menu.instantiate()
	_trocar(menu, true)
	menu.escolher(escolhido)
	menu.escolheu.connect(_abrir)


## Quem sai da musica com dois Enter rapidos nao abre a escolha sem querer.
func _voltar_ao_menu() -> void:
	abrir_menu("jogar")
	var trava := TravaDeClique.new()
	trava.segura_enter = true
	_tela.add_child(trava)


func _abrir(qual: String) -> void:
	if qual == "afinador":
		var tela := TelaDoAfinador.instantiate()
		_trocar(tela)
		tela.saiu.connect(abrir_menu.bind("afinador"))
		tela.terminou.connect(abrir_menu.bind("jogar"))
	elif qual == "jogar":
		var tela := EscolhaDaMusica.instantiate()
		tela.ultima = _opcoes.ultima_musica()
		_trocar(tela, true)
		tela.saiu.connect(abrir_menu.bind("jogar"))
		tela.escolheu.connect(_antes_de_tocar)
	else:
		_abrir_opcoes(0)


## Volta do microfone com o botao dele escolhido.
func _abrir_opcoes(botao: int) -> void:
	var tela := TelaDeOpcoes.instantiate()
	tela.opcoes = _opcoes
	tela.comeca_em = botao
	_trocar(tela)
	tela.saiu.connect(abrir_menu.bind("opcoes"))
	tela.abriu_o_microfone.connect(_abrir_microfone)
	tela.abriu_o_atraso.connect(_medir_o_atraso)


func _abrir_microfone() -> void:
	var de_onde: int = _tela.Botao.MICROFONE
	var tela := TelaDoMicrofone.instantiate()
	_trocar(tela)
	tela.saiu.connect(_abrir_opcoes.bind(de_onde))


func _medir_o_atraso() -> void:
	var de_onde: int = _tela.Botao.ATRASO
	var tela := PreparoDoSom.instantiate()
	tela.so_medir = true
	_trocar(tela)
	tela.saiu.connect(_abrir_opcoes.bind(de_onde))
	tela.pronto.connect(_abrir_opcoes.bind(de_onde))


## Na primeira vez, pergunta o que ainda nao foi escolhido em Opcoes.
func _antes_de_tocar(pasta_da_musica: String) -> void:
	if _opcoes.escolheu_a_nota() and _opcoes.escolheu_o_susto():
		_preparar_o_som(pasta_da_musica)
		return
	var tela := EscolhaDaNota.instantiate()
	tela.opcoes = _opcoes
	_trocar(tela, true)
	tela.saiu.connect(_voltar_ao_menu)
	tela.tocar.connect(_preparar_o_som.bind(pasta_da_musica))


## Mede o atraso uma vez com estes aparelhos. Trocou o fone, a caixa ou o microfone: mede de novo.
func _preparar_o_som(pasta_da_musica: String) -> void:
	var microfone := Microfone.new()
	var falta := microfone.falta_medir()
	microfone.free()
	if not falta:
		_tocar(pasta_da_musica, _opcoes.falta_aquecer())
		return
	var tela := PreparoDoSom.instantiate()
	_trocar(tela)
	tela.saiu.connect(_voltar_ao_menu)
	tela.pronto.connect(func() -> void:
		_opcoes.guardar_falta_aquecer(not tela.pulado)
		_tocar(pasta_da_musica, true))


## aquecer: na primeira vez, quatro notas que nao contam antes da musica. Quem sai no meio delas faz
## na proxima.
func _tocar(pasta_da_musica: String, aquecer := false) -> void:
	_opcoes.guardar_ultima_musica(pasta_da_musica.get_file())
	var tela := TelaDeTocar.instantiate()
	tela.pasta_da_musica = pasta_da_musica
	tela.aquecer = aquecer
	tela.placar.susto = _opcoes.susto()
	tela.com_nome = _opcoes.nota() == Opcoes.Nota.NOME
	_trocar(tela)
	tela.saiu.connect(_voltar_ao_menu)
	tela.aqueceu.connect(_opcoes.guardar_falta_aquecer.bind(false))
	tela.de_novo.connect(func() -> void: _tocar(pasta_da_musica, _opcoes.falta_aquecer()))
	tela.acabou.connect(_acabou.bind(pasta_da_musica))
	tela.comecar()


## Chegou ao fim sem perder.
func _acabou(porcentagem: int, pasta_da_musica: String) -> void:
	var tela := MusicaCompleta.instantiate()
	tela.porcentagem = porcentagem
	_trocar(tela, true)
	tela.saiu.connect(_voltar_ao_menu)
	tela.de_novo.connect(_tocar.bind(pasta_da_musica))


## parada: a tela nao ouve o microfone, e o tema toca nela. Nas outras ele para antes de elas abrirem.
func _trocar(nova: Control, parada := false) -> void:
	if not parada:
		_tema.calar()
	if _tela:
		# Sai ja da arvore: ate o fim do quadro ela ainda ouviria outro Enter, e o microfone
		# dela desligaria o da tela nova.
		remove_child(_tela)
		_tela.queue_free()
	_tela = nova
	add_child(nova)
	if parada:
		_tema.tocar()
	_centralizar()


func _centralizar() -> void:
	_tela.set_anchors_preset(PRESET_TOP_LEFT)
	_tela.size = QUADRO
	_tela.position = (get_viewport_rect().size - QUADRO) / 2.0
	_lados.position = _tela.position
	_lados.queue_redraw()


## De que x a que x vai o cenario da tela aberta. O da tela de tocar acaba no quadro, e e ela que
## cobre os proprios lados.
func _cenario() -> Vector2:
	if _tela is Tocar:
		return Vector2(0, QUADRO.x)
	var fundo: Sprite2D = _tela.get_node("fundo").get_child(0)
	return Vector2(fundo.position.x, fundo.position.x + fundo.texture.get_width())


## Cobre o que passa do quadro: nada na beirada dele, tudo onde o cenario acaba.
func _escurecer_os_lados() -> void:
	var cenario := _cenario()
	if cenario == Vector2(0, QUADRO.x):
		return
	var cor: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	for lado in [[0.0, cenario.x], [QUADRO.x, cenario.y]]:
		var beira: float = lado[0]
		var fim: float = lado[1]
		var cores := PackedColorArray([Color(cor, 0.0), cor, cor, Color(cor, 0.0)])
		_lados.draw_polygon(PackedVector2Array([Vector2(beira, 0), Vector2(fim, 0), Vector2(fim, QUADRO.y), Vector2(beira, QUADRO.y)]), cores)
		var longe := fim + signf(fim - beira) * QUADRO.x
		_lados.draw_rect(Rect2(minf(fim, longe), 0, QUADRO.x, QUADRO.y), cor)
