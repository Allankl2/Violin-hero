extends Control
## O afinador: escolhe a corda, afina, e no fim comemora. As regras ficam em afinador.gd e o
## som vem do microfone.gd.

signal saiu
## As quatro cordas ficaram certas e a contagem acabou.
signal terminou

const QualCorda := preload("res://afinador/qual_corda.gd")
const Afinar := preload("res://afinador/afinar.gd")
const Pronto := preload("res://afinador/pronto.gd")
const Afinador := preload("res://afinador/afinador.gd")
const Microfone := preload("res://microfone/microfone.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Estado := Afinador.Estado

## O cenario e o das Opcoes, com mais este escuro por cima, ate a beirada dele.
const PASTA_DO_FUNDO := "res://opcoes/desenho"
const MAIS_ESCURO := Color(Color("070707"), 0.309)
const CENARIO := Rect2(-209, 0, 2338, 1080)

const PROBLEMAS := {
	Microfone.Estado.SEM_MICROFONE: "Nenhum microfone ligado",
	Microfone.Estado.MUDO: "O microfone está mudo",
	Microfone.Estado.DESCONECTADO: "O microfone parou de responder",
	Microfone.Estado.NEGADO: "O microfone não abriu",
}
## Quando da para saber por que, estes valem mais.
const POR_MOTIVO := {
	Microfone.Motivo.SEM_PERMISSAO: "O Windows não liberou o microfone",
	Microfone.Motivo.OCUPADO: "Microfone ocupado",
	Microfone.Motivo.ESTE_OCUPADO: "Microfone ocupado",
	Microfone.Motivo.ESTE_NAO_ABRIU: "O microfone não abriu",
}

## Nos passos da corda quase solta, para um toque so nao pular dois.
const PASSO_NOVO_S := 1.0
## Sem ouvir por isto, o aviso do microfone vale mais que o da corda.
const SURDO_S := Afinador.ESQUECE_S
## Aqui a pessoa sente com o dedo, ou poe a mao na cravelha, calada: um microfone que corta o ruido manda
## so silencio e parece mudo. Nenhum destes manda girar. No que manda, o aviso vem.
const CALADA := [Estado.PARECE_VIZINHA, Estado.PARECE_ESPERA, Estado.SINTA, Estado.PEGUE, Estado.NAO_SUBIU, Estado.PARE_AQUI]

## Aberta no meio da espera pela La: ja nesta corda, e Esc e Enter voltam para la, sem comemorar.
var volta_da_corda := -1
## Se vier de fora, ja esta ligado. Senao a tela liga um.
var microfone: Microfone
var regras := Afinador.new()

var _qual := QualCorda.new()
var _afinar := Afinar.new(regras)
var _pronto: Pronto
var _ultima_hora := -1.0
## Ha quanto tempo a tela esta neste aviso.
var _aviso := Estado.SILENCIO
var _aviso_ha := 0.0
var _agora := func() -> float: return Time.get_ticks_usec() / 1e6
## Ha quanto tempo nao chega leitura.
var _surdo_ha := 0.0


func _ready() -> void:
	_por_o_cenario()
	add_child(_qual)
	_afinar.hide()
	add_child(_afinar)
	_qual.escolheu.connect(_escolher)
	_afinar.trocou_de_corda.connect(_escolher)
	_afinar.apertou_a_faixa.connect(_responder)
	for tela in [_qual, _afinar]:
		tela.saiu.connect(saiu.emit)
	if microfone == null:
		microfone = Microfone.new()
		microfone.para_afinar = true
		add_child(microfone)
		microfone.ligar()
	microfone.leu.connect(_leu)
	add_child(TravaDeClique.new())
	if volta_da_corda >= 0:
		_afinar.para_voltar = true
		regras.segura_a_certa = true
		_escolher(volta_da_corda)
	_mostrar(0.0)


func _por_o_cenario() -> void:
	var fundo := Pecas.criar(PASTA_DO_FUNDO, "fundo_opcoes")
	fundo.name = "fundo"
	add_child(fundo)
	add_child(Pecas.criar(PASTA_DO_FUNDO, "nevoa_opcoes"))
	var escuro := ColorRect.new()
	escuro.color = MAIS_ESCURO
	escuro.position = CENARIO.position
	escuro.size = CENARIO.size
	escuro.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(escuro)


func _process(delta: float) -> void:
	if _pronto == null:
		_surdo_ha += minf(delta, 0.05)
		_ouvir()
		_contar_o_aviso(delta)
		_mostrar(delta)


## Cada leitura do microfone conta uma vez so, mesmo com a tela mais rapida que ele.
func _ouvir() -> void:
	if microfone.estado != Microfone.Estado.OUVINDO:
		regras.ler(_agora.call(), 0.0)
	else:
		_leu(microfone.leitura)


func _leu(leitura: Dictionary) -> void:
	if _pronto == null and microfone.estado == Microfone.Estado.OUVINDO and leitura.hora != _ultima_hora:
		_ultima_hora = leitura.hora
		_surdo_ha = 0.0
		regras.ler(_ultima_hora, leitura.hz, leitura.duas, leitura.get("volume_db", NAN))


func _mostrar(delta: float) -> void:
	var problema: String = POR_MOTIVO.get(microfone.motivo(), PROBLEMAS.get(microfone.estado, ""))
	if microfone.estado == Microfone.Estado.LIGANDO and _ultima_hora >= 0.0 and _surdo_ha >= SURDO_S:
		# Ja ouvia, e esta tentando voltar.
		problema = PROBLEMAS[Microfone.Estado.DESCONECTADO]
	regras.surdo = _surdo(problema)
	if _qual.visible:
		_qual.mostrar(regras.hz if regras.soando else 0.0, problema)
	else:
		_afinar.problema = problema
		_afinar.mostrar(delta)


func _surdo(problema: String) -> bool:
	if problema.is_empty() or _surdo_ha < SURDO_S or regras.estado == Estado.TUDO or regras.segura_a_certa and regras.estado == Estado.CERTO:
		return false
	return not (microfone.estado == Microfone.Estado.MUDO and regras.estado in CALADA)


## Clicar na corda ja escolhida so vale onde a tela pede para clicar nela. Recomecar apagaria a prova
## e o tempo.
func _escolher(corda: int) -> void:
	if corda == regras.corda:
		if regras.estado == Estado.NAO_SUBIU:
			_responder()
		return
	regras.escolher_corda(corda)
	if _qual.visible:
		_qual.hide()
		_afinar.show()
	_afinar.comecar()


func _contar_o_aviso(delta: float) -> void:
	# Num quadro travado, os cliques dele so chegam depois.
	_aviso_ha += minf(delta, 0.05)
	if regras.estado != _aviso or regras.surdo:
		_aviso = regras.estado
		_aviso_ha = 0.0


## Um clique que sobrou de antes do aviso nao e resposta a ele.
func _aviso_ja_apareceu() -> bool:
	return regras.estado == _aviso and _aviso_ha >= (PASSO_NOVO_S if _aviso in Afinador.NA_FAIXA else TravaDeClique.S)


## Enter, ou o clique na faixa que pede Enter. Um que sobrou de antes de o aviso aparecer nao
## vale: ele deixaria o jogo mandar apertar uma corda que ninguem confirmou.
func _responder() -> void:
	if regras.surdo or not _aviso_ja_apareceu():
		return
	if _afinar.para_voltar and regras.estado in [Estado.CERTO, Estado.TUDO]:
		saiu.emit()
	elif regras.estado == Estado.TUDO:
		_comemorar()
	else:
		regras.confirmar()


func _comemorar() -> void:
	_afinar.hide()
	_pronto = Pronto.new()
	_pronto.terminou.connect(terminou.emit)
	add_child(_pronto)


func _unhandled_input(evento: InputEvent) -> void:
	var fiz := true
	if evento.is_action_pressed("ui_cancel"):
		saiu.emit()
	elif _pronto != null:
		fiz = false
	elif _qual.visible:
		fiz = _qual.teclar(evento)
	elif evento.is_action_pressed("ui_accept"):
		_responder()
	else:
		fiz = _afinar.teclar(evento)
	if fiz and is_inside_tree():
		get_viewport().set_input_as_handled()
