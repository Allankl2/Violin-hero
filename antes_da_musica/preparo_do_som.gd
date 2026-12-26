extends Control
## Antes da primeira musica, mede quanto o som demora: seis bipes pelo fone encostado no microfone,
## ou pela caixa. Depois a pessoa toca a corda La, e a musica entra. Em Opcoes, so a medida.

## Esc, ou o botao Menu.
signal saiu
## Mediu e ouviu a corda La, ou a pessoa pulou.
signal pronto

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const BarraDeSom := preload("res://opcoes/barra_de_som.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Sessao := preload("res://microfone/sessao_de_atraso.gd")
const SemMicrofone := preload("res://pausa/sem_microfone.gd")
const Lista := preload("res://opcoes/tela_do_microfone.tscn")
const PASTA := "res://antes_da_musica/som"
const PASTA_DO_FUNDO := "res://opcoes/desenho"
## O fundo de Opcoes, mais escuro: somam os 62% do design.
const MAIS_ESCURO := Color(Color("070707"), 0.309)
const CENARIO := Rect2(-1920, 0, 5760, 1080)
const CLARA := Color("efece4")
const FORTE := Color("fffcf2")
const TINTA := Color("121212")
const ESCURA := Color("101010")
const APAGADA := Color("494948")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA
const MENU := Rect2(31, 54, 334, 120)
const PULAR := Rect2(1492, 54, 396, 120)
const MEDIR := Rect2(1028.2, 673.4, 341.3, 141.0)
const USO_CAIXA := Rect2(1405.9, 673.4, 477.8, 141.0)
const SO_UM := Rect2(1091.9, 673.4, 627.9, 141.0)
const BIPES := 6
const ENTRE_BIPES := 131.96
const DIREITA_X := 1405.9
const LA := 69
## A corda La pode estar um pouco desafinada, e precisa soar por este tempo.
const PERTO_DA_LA_CENTS := 100.0
const LA_FICA_S := 0.3
## Abrir o microfone pode congelar a tela. Um quadro comprido nao gasta a espera pelo motivo.
const QUADRO_NO_MAXIMO_S := 0.25
const NUMEROS: PackedStringArray = ["", "um", "dois", "três", "quatro", "cinco", "seis"]

enum Passo { FONE, CAIXA, MEDINDO, POUCOS, PRONTO }

## O titulo e a linha dele, e as duas da faixa: [o que e, tamanho, a linha, a faixa, embaixo].
const DIZ := {
	Passo.FONE: ["Fone no microfone", 104.6, "antes de pegar o violino", "Encoste o fone no microfone", "Seis bipes, uns 6 segundos. Só na primeira vez"],
	Passo.CAIXA: ["Som na caixa", 113.7, "deixe onde ela vai ficar", "Caixa mais baixa que o violino", "Seis bipes, uns 6 segundos. Só na primeira vez"],
	Passo.MEDINDO: ["Silêncio", 113.7, "", "Deixe o fone aí, sem falar", "Seis bipes, uns 6 segundos"],
	Passo.POUCOS: ["Não ouvi bem", 113.7, "", "Aumente o volume", "E encoste mais o fone no microfone"],
	Passo.PRONTO: ["", 113.7, "", "Já medi. Agora o fone no ouvido", "Toque a corda Lá e a música entra"],
}
## O que muda na faixa com a caixa.
const DIZ_DA_CAIXA := {
	Passo.MEDINDO: ["Fique quieto um instante", "Seis bipes, uns 6 segundos"],
	Passo.POUCOS: ["Aumente um pouco o volume", "Ou deixe a caixa mais perto do microfone"],
	Passo.PRONTO: ["Já medi. Pegue o violino", "Toque a corda Lá e a música entra"],
}

## Antes de entrar na arvore. so_medir: veio de Opcoes, e acaba depois dos bipes.
var so_medir := false
var microfone: Microfone
var passo := Passo.FONE
var usa_caixa := false
## A pessoa pediu para pular.
var pulado := false

var _sessao := Sessao.new()
var _ouvidos := 0
var _espera_abrir := false
## Ha quanto tempo o microfone falhou. Negativo: ele esta bom.
var _sem_ouvir_ha := -1.0
var _la_ha := 0.0
var _volumes := PackedFloat32Array()
var _nos := {}
var _bipes: Array[Array] = []
var _titulo: Letra
var _linha: Letra
var _na_faixa: Letra
var _embaixo: Letra
var _nome: Letra
var _dois := Escolhas.new()
var _um := Escolhas.new()
var _letras_dos_dois: Array[Letra] = []
var _letra_do_um: Letra
var _barra := BarraDeSom.criar(7, 1123.8, 52.32, 38.7, 832.6, Vector2(31.8, 91.0))
var _sem_microfone := SemMicrofone.new()
var _tinha_o_foco: Control
var _lista: Control
var _trava := TravaDeClique.new()


func _ready() -> void:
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
	_peca("topo")
	_escrever("Menu", 179.7, 136.5, 61.4)
	_escrever("Antes da primeira música", 928.2, 141.0, 75.1, CLARA, MEIO)
	_escrever("Pular", 1701.6, 136.5, 61.4)
	for peca in ["fone_no_microfone", "caixa_e_microfone", "ondas_fone", "ondas_caixa", "fantasminha", "fantasminha_de_fone", "medalha"]:
		_peca(peca)
	_nos.la = [_nos.medalha, _escrever("corda", 1310.3, 358.5, 61.1, TINTA, MEIO), _escrever("Lá", 1310.3, 504.1, 174.7, TINTA, MEIO),
		_escrever("solta", 1310.3, 579.8, 72.8, TINTA, MEIO), _escrever("O microfone está ouvindo", 1310.3, 728.0, 66.0, CLARA, MEIO, 9.1), _barra]
	_barra.cor_apagada = APAGADA
	add_child(_barra)
	_titulo = _escrever("", DIREITA_X, 341.2, 113.7, CLARA, MEIO, 9.1)
	_linha = _escrever("", DIREITA_X, 432.2, 66.0, CLARA, MEIO, 9.1)
	for i in BIPES:
		_bipes.append([_peca("bipe_falta", ENTRE_BIPES * i), _peca("bipe_ouvido", ENTRE_BIPES * i)])
	_por_os_botoes()
	_peca("faixa")
	# O anel passa por cima da beirada da faixa.
	for escolhas in [_dois, _um]:
		add_child(escolhas)
	for icone in ["icone_fone", "icone_caixa", "icone_ouvindo", "icone_de_novo"]:
		_peca(icone)
	_nome = _escrever("", 218.4, 989.6, 109.2, FORTE)
	_na_faixa = _escrever("", 664.3, 946.4, 86.4)
	_embaixo = _escrever("", 664.3, 1023.7, 61.4, FORTE)
	for b in [["Menu", MENU, saiu.emit], ["Pular", PULAR, _pular]]:
		var botao := Escolhas.botao(b[0], b[1])
		botao.focus_mode = FOCUS_NONE
		botao.pressed.connect(b[2])
		add_child(botao)
	_sem_microfone.saiu.connect(saiu.emit)
	_sem_microfone.pediu_a_lista.connect(_abrir_a_lista)
	_sem_microfone.pediu_o_windows.connect(_abrir_o_windows)
	add_child(_sem_microfone)
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	microfone.leu.connect(_leu)
	_sessao.microfone = microfone
	_sessao.procurou.connect(_procurou)
	_sessao.terminou.connect(_mediu)
	add_child(_sessao)
	# O segundo Enter ou Espaco de um duplo nao vale tambem no passo seguinte.
	_trava.segura_enter = true
	add_child(_trava)
	_ir(Passo.FONE)
	if so_medir and microfone.opcoes.usa_caixa():
		_dois.escolher(1)


## Dois lado a lado no primeiro passo, e um so nos outros.
func _por_os_botoes() -> void:
	_nos.dois = []
	_dois.deitado = true
	for b in [["Medir", "medir", MEDIR, 1198.9, 775.1, 86.4, _comecar_a_medir.bind(false)], ["Uso caixa", "uso_caixa", USO_CAIXA, 1644.7, 771.6, 77.3, _ir.bind(Passo.CAIXA)]]:
		var cartao := [_peca(b[1]), _peca(b[1] + "_marcado")]
		_nos.dois.append(cartao)
		var letra := _escrever(b[0], b[3], b[4], b[5], CLARA, MEIO)
		_letras_dos_dois.append(letra)
		var anel := Pecas.criar(PASTA, "anel_" + b[1])
		_dois.por(b[0], b[2], anel)
	_dois.apertou.connect(func(qual: int):
		if qual == 0:
			_comecar_a_medir(false)
		else:
			_ir(Passo.CAIXA))
	_peca("botao_so")
	_letra_do_um = _escrever("", DIREITA_X, 776.6, 91.0, TINTA, MEIO)
	_um.por("Medir", SO_UM, Pecas.criar(PASTA, "anel_so"))
	_um.apertou.connect(func(_qual: int): _comecar_a_medir(usa_caixa))


func _ir(novo: Passo) -> void:
	passo = novo
	_espera_abrir = false
	_la_ha = 0.0
	_trava.aberta_ha = 0.0
	if passo in [Passo.FONE, Passo.CAIXA]:
		usa_caixa = passo == Passo.CAIXA
		_ouvidos = 0
	var diz: Array = DIZ[passo]
	_titulo.tamanho = diz[1]
	_titulo.texto = diz[0]
	_linha.tamanho = 61.4 if usa_caixa else 66.0
	_linha.texto = diz[2]
	var faixa: Array = DIZ_DA_CAIXA[passo] if usa_caixa and DIZ_DA_CAIXA.has(passo) else diz.slice(3)
	_na_faixa.texto = faixa[0]
	_embaixo.texto = faixa[1]
	var icone: String = {Passo.MEDINDO: "icone_ouvindo", Passo.POUCOS: "icone_de_novo"}.get(passo, "icone_caixa" if usa_caixa else "icone_fone")
	for qual in ["icone_fone", "icone_caixa", "icone_ouvindo", "icone_de_novo"]:
		_nos[qual].visible = qual == icone
	_nome.texto = {Passo.MEDINDO: "Medindo", Passo.POUCOS: "Quase"}.get(passo, "Caixa" if usa_caixa else "Fone")
	var no_fim := passo == Passo.PRONTO
	_nos.fone_no_microfone.visible = not no_fim and not usa_caixa
	_nos.caixa_e_microfone.visible = not no_fim and usa_caixa
	_nos.ondas_fone.visible = passo == Passo.MEDINDO and not usa_caixa
	_nos.ondas_caixa.visible = passo == Passo.MEDINDO and usa_caixa
	_nos.fantasminha_de_fone.visible = no_fim and not usa_caixa
	_nos.fantasminha.visible = no_fim and usa_caixa
	for no in _nos.la:
		no.visible = no_fim
	var um := passo in [Passo.CAIXA, Passo.POUCOS]
	_nos.botao_so.visible = um
	_letra_do_um.visible = um
	_letra_do_um.texto = "Medir de novo" if passo == Passo.POUCOS else "Medir"
	_letra_do_um.tamanho = 81.9 if passo == Passo.POUCOS and usa_caixa else 91.0
	_dois.visible = passo == Passo.FONE
	_um.visible = um
	if _dois.visible:
		_dois.escolher(0)
	elif um:
		_um.escolher(0)
	_mostrar_os_bipes()
	_mostrar_os_dois()


func _mostrar_os_bipes() -> void:
	for i in BIPES:
		_bipes[i][0].visible = passo != Passo.PRONTO and i >= _ouvidos
		_bipes[i][1].visible = passo != Passo.PRONTO and i < _ouvidos
	if passo == Passo.MEDINDO:
		_linha.texto = "" if _ouvidos == 0 else "%s bipe%s já ouvido%s" % [NUMEROS[_ouvidos], "s" if _ouvidos > 1 else "", "s" if _ouvidos > 1 else ""]
	elif passo == Passo.POUCOS:
		_linha.texto = "nenhum bipe chegou" if _ouvidos == 0 else "só um bipe chegou" if _ouvidos == 1 else "só %s bipes chegaram" % NUMEROS[_ouvidos]


## O claro e o do anel.
func _mostrar_os_dois() -> void:
	for i in 2:
		var com_anel := _dois.escolhido() == i
		_nos.dois[i][0].visible = _dois.visible and not com_anel
		_nos.dois[i][1].visible = _dois.visible and com_anel
		_letras_dos_dois[i].visible = _dois.visible
		_letras_dos_dois[i].cor = TINTA if com_anel else CLARA


func _process(delta: float) -> void:
	if _lista:
		return
	_vigiar_o_microfone(delta)
	if passo == Passo.FONE:
		_mostrar_os_dois()
	if _espera_abrir and _sem_ouvir_ha < 0.0 and microfone.abriu():
		_comecar_a_medir(usa_caixa)
	_barra.mostrar(microfone.nivel(), delta)


## Os bipes param na hora, e o aviso espera o jogo descobrir o motivo.
func _vigiar_o_microfone(delta: float) -> void:
	# Sem permissao, o Windows abre o microfone e manda silencio.
	var falta := (microfone.estado in [Microfone.Estado.SEM_MICROFONE, Microfone.Estado.NEGADO, Microfone.Estado.DESCONECTADO]
			or microfone.motivo() == Microfone.Motivo.SEM_PERMISSAO)
	if falta and passo == Passo.MEDINDO:
		_sessao.parar()
		_ir(Passo.CAIXA if usa_caixa else Passo.FONE)
	if falta or _sem_ouvir_ha >= 0.0 and microfone.estado == Microfone.Estado.LIGANDO:
		_sem_ouvir_ha = maxf(_sem_ouvir_ha, 0.0) + minf(delta, QUADRO_NO_MAXIMO_S)
		_sem_microfone.dizer(microfone, _sem_ouvir_ha, true)
		if _sem_microfone.visible:
			_guardar_o_foco()
		return
	_sem_ouvir_ha = -1.0
	if _sem_microfone.visible:
		_sem_microfone.hide()
		_devolver_o_foco()
		_trava.aberta_ha = 0.0


## Com um aviso ou a lista por cima, as setas e o Tab nao chegam nos botoes de tras.
func _guardar_o_foco() -> void:
	var dono := get_viewport().gui_get_focus_owner()
	if dono:
		_tinha_o_foco = dono
	for escolhas in [_dois, _um]:
		escolhas.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED


func _devolver_o_foco() -> void:
	for escolhas in [_dois, _um]:
		escolhas.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	if _tinha_o_foco and _tinha_o_foco.is_visible_in_tree():
		_tinha_o_foco.grab_focus()
	_tinha_o_foco = null


## Enter antes de o microfone abrir espera ele.
func _comecar_a_medir(pela_caixa: bool) -> void:
	if _sem_microfone.visible:
		# O Enter e do botao do aviso.
		return
	usa_caixa = pela_caixa
	if not microfone.abriu() or _sem_ouvir_ha >= 0.0:
		_espera_abrir = true
		return
	_ouvidos = 0
	_ir(Passo.MEDINDO)
	_sessao.medir()


func _procurou(ouvidos: int) -> void:
	_ouvidos = ouvidos
	_mostrar_os_bipes()


func _mediu(resultado: Dictionary) -> void:
	_ouvidos = resultado.ouvidos
	if resultado.motivo == "microfone":
		# Ele parou ou trocou no meio dos bipes. Aumentar o volume nao resolve: volta para Medir, como
		# quando ele some.
		_ir(Passo.CAIXA if usa_caixa else Passo.FONE)
		return
	if not resultado.ok:
		_ir(Passo.POUCOS)
		return
	microfone.opcoes.guardar_usa_caixa(usa_caixa)
	if so_medir:
		pronto.emit()
	else:
		_ir(Passo.PRONTO)


func _leu(leitura: Dictionary) -> void:
	if passo != Passo.PRONTO or _sem_microfone.visible:
		return
	var na_la: bool = leitura.nota >= 0 and absf((leitura.nota - LA) * 100.0 + leitura.cents) <= PERTO_DA_LA_CENTS
	_la_ha = _la_ha + Microfone.ENTRE_LEITURAS_S if na_la else 0.0
	if na_la:
		_volumes.append(leitura.volume_db)
	else:
		_volumes.clear()
	if _la_ha >= LA_FICA_S:
		_la_ha = -INF
		_volumes.sort()
		microfone.opcoes.guardar_forca_do_violino(microfone.nome_atual(), _volumes[_volumes.size() / 2])
		pronto.emit()


## Quem pulou sem medir nao ve esta tela outra vez com os mesmos aparelhos.
func _pular() -> void:
	_sessao.parar()
	if not so_medir and passo != Passo.PRONTO:
		microfone.opcoes.guardar_que_pulou(microfone.chave_do_atraso())
		if passo != Passo.FONE:
			microfone.opcoes.guardar_usa_caixa(usa_caixa)
	pulado = true
	pronto.emit()


func _abrir_a_lista() -> void:
	_sem_microfone.hide()
	_guardar_o_foco()
	_lista = Lista.instantiate()
	_lista.microfone = microfone
	_lista.na_musica = true
	_lista.saiu.connect(_fechar_a_lista)
	add_child(_lista)


func _fechar_a_lista() -> void:
	# O Esc ou o Enter que fechou a lista nao vale tambem aqui.
	get_viewport().set_input_as_handled()
	remove_child(_lista)
	_lista.queue_free()
	_lista = null
	_devolver_o_foco()
	_trava.aberta_ha = 0.0
	if microfone.estado == Microfone.Estado.LIGANDO:
		# O que a pessoa acabou de escolher esta abrindo: ainda nao falhou.
		_sem_ouvir_ha = -1.0


func _abrir_o_windows(motivo: Microfone.Motivo) -> void:
	var abriu := microfone.abrir_permissoes_do_sistema() if motivo == Microfone.Motivo.SEM_PERMISSAO else microfone.abrir_som_do_sistema()
	if abriu != OK:
		_sem_microfone.abre_o_windows = false


## O Espaco tambem apertaria o botao escolhido: passa antes dele.
func _input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla == null or tecla.keycode != KEY_SPACE or _lista or _sem_microfone.visible:
		return
	get_viewport().set_input_as_handled()
	if tecla.pressed and not tecla.echo:
		_pular()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and not _lista:
		get_viewport().set_input_as_handled()
		_sessao.parar()
		saiu.emit()


func _peca(nome: String, x := 0.0) -> Node2D:
	var no := Pecas.criar(PASTA, nome)
	no.position.x = x
	add_child(no)
	_nos[nome] = no
	return no


func _escrever(frase: String, x: float, y: float, tamanho: float, cor := CLARA, lado := ESQUERDA, contorno := 0.0) -> Letra:
	var l: Letra = Letra.criar(Vector2(x, y), tamanho, cor, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = ESCURA
	add_child(l)
	return l
