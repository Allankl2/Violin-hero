extends Control
## Tela do afinador, com as pecas do design. As regras ficam em afinador.gd e o som
## vem do microfone.gd. Esc volta e Espaco pula a corda.

signal saiu
## As quatro cordas ficaram certas e a contagem acabou.
signal terminou

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Violinista := preload("res://violinista/violinista.gd")
const Afinador := preload("res://afinador/afinador.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Margens := preload("res://ajustes/margens.gd")
const Estado := Afinador.Estado

const PASTA := "res://afinador/desenho"
## O design usa um quadro de 844 pontos de largura.
const K := 1920.0 / 844.0
const NOMES: PackedStringArray = ["sol", "re", "la", "mi"]
const CORES: Array[Color] = [Color("b07a4e"), Color("5e9a92"), Color("b5a262"), Color("b0718c")]
const CLARA := Color("fffcf2")
const NEUTRA := Color("cfcdc7")
const ESCURA := Color("101010")
## Quanto o ponteiro anda por cent, nos pontos do design. No fim do medidor, 100 cents.
const PONTEIRO_POR_CENT := 83.0 / 72.0
const PONTEIRO_ATE := 100.0
## O violinista do fim, menor que no menu: o arco nao pode encostar na ficha Sol.
const PE_DO_VIOLINISTA := Vector2(212.7, 784.8)
const TAMANHO_DO_VIOLINISTA := 0.6543
## A contagem do fim: 3, 2, 1.
const CONTAGEM_S := 3.0

## Se vier de fora, ja esta ligado. Senao a tela liga um.
var microfone: Microfone
var regras := Afinador.new()

var _pecas := {}
var _estado := Letra.criar(Vector2(96, 435) * K, 48 * K, CLARA)
var _ordem := Letra.criar(Vector2(272, 416) * K, 38 * K, NEUTRA)
var _dica := Letra.criar(Vector2(272, 450) * K, 27 * K, CLARA)
var _hz := Letra.criar(Vector2(534, 346) * K, 26 * K, CLARA, Letra.Lado.MEIO)
var _numero := Letra.criar(Vector2(782, 435) * K, 50 * K, ESCURA, Letra.Lado.MEIO)
var _ponteiro := 0.0
var _contagem := 0.0
var _mostrado := ""
var _ultima_hora := -1.0


func _ready() -> void:
	for peca in Pecas.dados(PASTA):
		if peca == "pronto_sol":  # as pecas do fim ficam na frente dele
			_pecas["pronto_violinista"] = Violinista.criar(PE_DO_VIOLINISTA, TAMANHO_DO_VIOLINISTA)
			_pecas.pronto_violinista.visible = false
		var no := Pecas.criar(PASTA, peca)
		no.visible = false
		_pecas[peca] = no
	# A ordem no arquivo ja e de tras para a frente. O texto entra depois da faixa.
	for peca in _pecas:
		add_child(_pecas[peca])
	for letra in [_estado, _ordem, _dica, _hz, _numero]:
		add_child(letra)
	_botao(Rect2(16, 26, 142, 48), "Menu", func(): saiu.emit())
	_botao(Rect2(658, 26, 170, 48), "Pular", _pular)
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	atualizar()


func _process(delta: float) -> void:
	if regras.estado == Estado.TUDO_AFINADO:
		var antes := _contagem
		_contagem += delta
		if antes < CONTAGEM_S and _contagem >= CONTAGEM_S:
			terminou.emit()
	else:
		_contagem = 0.0
		_ouvir()
	_ponteiro = lerpf(_ponteiro, clampf(regras.cents, -PONTEIRO_ATE, PONTEIRO_ATE), 1.0 - exp(-delta * 14.0))
	atualizar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		saiu.emit()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_pular()


## Cada leitura do microfone conta uma vez so, mesmo com a tela mais rapida que ele.
func _ouvir() -> void:
	if microfone.estado != Microfone.Estado.OUVINDO:
		regras.ler(Time.get_ticks_usec() / 1e6, 0.0)
	elif microfone.leitura.hora != _ultima_hora:
		_ultima_hora = microfone.leitura.hora
		regras.ler(_ultima_hora, microfone.leitura.hz)


func _pular() -> void:
	if regras.estado != Estado.TUDO_AFINADO:
		regras.pular()


## Mostra na tela o que as regras dizem.
func atualizar() -> void:
	var r := regras
	var pronto := r.estado == Estado.TUDO_AFINADO
	var y := (0.0 if r.estado == Estado.CERTO else -_ponteiro * PONTEIRO_POR_CENT) * K
	for p in ["ponteiro_grave", "ponteiro_agudo"]:
		_pecas[p].position.y = y
	_hz.texto = ("%.1f Hz" % r.hz).replace(".", ",")
	_numero.texto = str(clampi(ceili(CONTAGEM_S - _contagem), 1, 3))
	var agora := "%s %s %s %s" % [r.estado, r.corda, r.prontas, microfone.estado]
	if agora == _mostrado:
		return
	_mostrado = agora
	var ver := PackedStringArray(["fundo", "nevoa"])
	ver.append_array(_do_fim() if pronto else _da_corda())
	for peca in _pecas:
		_pecas[peca].visible = peca in ver
	# Na corda certa, a sombra da corda vibrando some.
	for no in _pecas["violino_" + NOMES[r.corda]].get_children():
		if no.get_index() == 1:
			no.visible = r.estado != Estado.CERTO
	_hz.visible = "ouvida" in ver or "ouvida_certo" in ver
	_numero.visible = pronto


func _da_corda() -> PackedStringArray:
	var r := regras
	var c := NOMES[r.corda]
	var ver := PackedStringArray(["placa_" + c, "violino_" + c, "mostrador", "botao_menu", "botao_pular"])
	for i in 4:
		var como := "feita" if r.prontas[i] else "pendente"
		if i == r.corda:
			como = "certa" if r.estado == Estado.CERTO else "atual"
		ver.append("ficha_%s_%s" % [NOMES[i], como])
	_dica.cor = CLARA
	match r.estado:
		Estado.GRAVE, Estado.AGUDO:
			var grave := r.estado == Estado.GRAVE
			var qual := "grave" if grave else "agudo"
			ver.append_array(["ouvida", "ponteiro_" + qual, "icone_" + qual, "mascote_aflito", "faixa_" + c, "seta_%s_%s" % ["sobe" if grave else "desce", c]])
			if r.corda < 3:
				ver.append("rotulo_caracol" if grave else ("rotulo_corpo_baixo" if r.corda == 0 else "rotulo_corpo"))
			_falar("Grave" if grave else "Agudo", CORES[r.corda], _o_que_girar(grave),
					"Bem devagar: a corda Mi arrebenta fácil" if r.corda == 3 else "Só um pouquinho, e toque de novo")
		Estado.CERTO:
			ver.append_array(["ouvida_certo", "ponteiro_certo", "mostrador_certo", "icone_certo", "mascote_feliz", "faixa_neutra"])
			var proxima := r.proxima()
			_falar("Certo", NEUTRA, "Segure só mais um pouco" if proxima < 0 else "Agora vem a corda " + r.CORDAS[proxima].nome,
					"Passa sozinho, sem soltar o violino")
		_:
			# Som longe demais ainda nao tem tela: volta a ouvir, sem mandar girar nada.
			ver.append_array(["icone_ouvindo", "mascote_ouvindo", "faixa_neutra"])
			_falar("Ouvindo", NEUTRA, "Toque só a corda %s, solta" % r.nome_da_corda(), "Violino em pé, de frente para você")
			_sem_microfone()
	return ver


func _do_fim() -> PackedStringArray:
	_falar("Afinado", NEUTRA, "As 4 cordas estão certas", "O show já vai começar, prepare o arco")
	var ver := PackedStringArray(["pronto_sombra", "pronto_violinista", "pronto_mascote", "pronto_numero", "faixa_neutra", "icone_certo"])
	for c in NOMES:
		ver.append("pronto_" + c)
	return ver


func _o_que_girar(grave: bool) -> String:
	if regras.corda == 3:
		return "Gire o parafusinho como o relógio" if grave else "Gire ao contrário do relógio"
	return "Gire para cima, rumo ao caracol" if grave else "Gire para baixo, rumo ao corpo"


func _falar(estado: String, cor: Color, ordem: String, dica: String) -> void:
	_estado.texto = estado
	_ordem.cor = cor
	_ordem.texto = ordem
	_dica.texto = dica


## Se o microfone nao estiver ouvindo, a faixa diz isso no lugar da dica.
func _sem_microfone() -> void:
	var curto: String = {
		Microfone.Estado.SEM_MICROFONE: "Nenhum microfone ligado",
		Microfone.Estado.NEGADO: "O Windows não liberou o microfone",
		Microfone.Estado.MUDO: "O microfone está mudo",
		Microfone.Estado.DESCONECTADO: "O microfone parou de responder",
	}.get(microfone.estado, "")
	if not curto.is_empty():
		_ordem.texto = curto
		_dica.texto = "Confira o microfone e tente de novo"


func _botao(area: Rect2, nome: String, acao: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.position = area.position * K
	b.size = area.size * K
	b.focus_mode = Control.FOCUS_NONE
	b.accessibility_name = nome
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(acao)
	add_child(b)
