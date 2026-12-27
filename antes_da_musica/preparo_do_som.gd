extends Control
## Antes da primeira musica, mede quanto o som demora: seis bipes pelo fone encostado no microfone,
## ou pela caixa. Depois a pessoa toca a corda La, e a musica entra. Em Opcoes, so a medida.
## A La desafinada nao entra: a tela diz o que ouviu, e leva ao Afinador.

## Esc, ou o botao Menu, que por Opcoes diz Opções.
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
const OutroSom := preload("res://antes_da_musica/outro_som.gd")
const TelaDoAfinador := preload("res://afinador/tela_do_afinador.tscn")
const PASTA_DO_AFINADOR := "res://afinador/desenho"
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
## O botao do Afinador e o anel dele sao os do botao so, mais para a esquerda.
const ANDA_O_AFINADOR := -95.5
const BIPES := 6
const ENTRE_BIPES := 131.96
const DIREITA_X := 1405.9
const FAIXA_X := 664.3
## Com a palavra comprida do aviso.
const FAIXA_DO_AVISO_X := 796.2
const NOME_CABE := 1138.0
## A peca e a do Afinador, um pouco mais para cima.
const PERGUNTA := Vector2(-4.5, -18.2)
const LA := 69
## A corda La pode estar um pouco desafinada, e precisa soar por este tempo.
const PERTO_DA_LA_CENTS := 100.0
const LA_FICA_S := 0.3
## Na volta do Afinador, a corda que ainda soa nao conta: espera este silencio, ou um ataque novo.
const CALADO_S := 0.5
## Um ataque depois de menos silencio que isto pode ser a mesma corda, que o microfone ouve de novo.
const ATAQUE_CALADO_S := 0.15
## O cartao do microfone que cai nos bipes fica pelo menos isto.
const CARTAO_FICA_S := 1.5
## Abrir o microfone pode congelar a tela. Um quadro comprido nao gasta a espera pelo motivo.
const QUADRO_NO_MAXIMO_S := 0.25
const NUMEROS: PackedStringArray = ["", "um", "dois", "três", "quatro", "cinco", "seis"]

enum Passo { FONE, CAIXA, MEDINDO, POUCOS, MUDOU, PRONTO }

## O titulo e a linha dele, e as duas da faixa: [o que e, tamanho, a linha, a faixa, embaixo].
const DIZ := {
	Passo.FONE: ["Fone no microfone", 104.6, "antes de pegar o violino", "Encoste o fone no microfone", "Seis bipes, uns 6 segundos. Só na primeira vez"],
	Passo.CAIXA: ["Som na caixa", 113.7, "deixe onde ela vai ficar", "Caixa mais baixa que o violino", "Seis bipes, uns 6 segundos. Só na primeira vez"],
	Passo.MEDINDO: ["Silêncio", 113.7, "", "Deixe o fone aí, sem falar", "Seis bipes, uns 6 segundos"],
	Passo.POUCOS: ["Não ouvi bem", 113.7, "", "Aumente o volume", "E encoste mais o fone no microfone"],
	Passo.MUDOU: ["O microfone mudou", 104.6, "os bipes do outro não valem", "", "Encoste o fone nele. Os seis bipes recomeçam"],
	Passo.PRONTO: ["", 113.7, "", "Já medi. Agora o fone no ouvido", "Toque a corda Lá e a música entra"],
}
## O que muda na faixa com a caixa.
const DIZ_DA_CAIXA := {
	Passo.MEDINDO: ["Fique quieto um instante", "Seis bipes, uns 6 segundos"],
	Passo.POUCOS: ["Aumente um pouco o volume", "Ou deixe a caixa mais perto do microfone"],
	Passo.MUDOU: ["", "A caixa fica onde está. Os seis bipes recomeçam"],
	Passo.PRONTO: ["Já medi. Pegue o violino", "Toque a corda Lá e a música entra"],
}

## Por Opcoes, a linha do titulo no primeiro passo, e a de baixo nos dois primeiros.
const SO_MEDIR_LINHA := "sem o violino na mão"
const SO_MEDIR_EMBAIXO := "Seis bipes, uns 6 segundos. E volta para Opções"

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
## Ele falhou no meio dos bipes: a tela fica parada neles, e na volta mede do zero.
var _caiu := false
var _cartao_ha := 0.0
## Quem ouvia os bipes, e se a lista do computador mudou desde entao.
var _de_quem := ""
var _outra_lista := false
var _la_ha := 0.0
## Voltou do Afinador, e a La de la ainda pode estar soando.
var _espera_nova_la := false
var _calado_ha := 0.0
var _outro_som := OutroSom.new()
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
var _ao_afinador := Escolhas.new()
var _letras_dos_dois: Array[Letra] = []
var _letra_do_um: Letra
var _barra := BarraDeSom.criar(7, 1123.8, 52.32, 38.7, 832.6, Vector2(31.8, 91.0))
var _sem_microfone := SemMicrofone.new()
var _tinha_o_foco: Control
var _lista: Control
var _afinador: Control
var _ouvi: Letra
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
	if so_medir:
		add_child(Pecas.criar(PASTA_DO_FUNDO, "topo"))
		_escrever("Opções", 179.7, 136.5, 61.4)
		_escrever("Medir o atraso", 1135.2, 141.0, 75.1, CLARA, MEIO)
	else:
		_peca("topo")
		_escrever("Menu", 179.7, 136.5, 61.4)
		_escrever("Antes da primeira música", 928.2, 141.0, 75.1, CLARA, MEIO)
		_escrever("Pular", 1701.6, 136.5, 61.4)
	for peca in ["fone_no_microfone", "caixa_e_microfone", "ondas_fone", "ondas_caixa", "fantasminha", "fantasminha_de_fone", "fantasminha_ouve",
			"fantasminha_ouve_de_fone", "medalha", "medalha_menor"]:
		_peca(peca)
	_nos.la = [_nos.medalha, _escrever("corda", 1310.3, 358.5, 61.1, TINTA, MEIO), _escrever("Lá", 1310.3, 504.1, 174.7, TINTA, MEIO),
		_escrever("solta", 1310.3, 579.8, 72.8, TINTA, MEIO), _escrever("O microfone está ouvindo", 1310.3, 728.0, 66.0, CLARA, MEIO, 9.1), _barra]
	_barra.cor_apagada = APAGADA
	add_child(_barra)
	_ouvi = _escrever("", 1310.3, 623.3, 75.1, CLARA, MEIO, 9.1)
	_nos.aviso = [_nos.medalha_menor, _escrever("corda", 1310.3, 309.4, 47.8, TINTA, MEIO), _escrever("Lá", 1310.3, 423.1, 136.5, TINTA, MEIO),
		_escrever("solta", 1310.3, 482.3, 56.9, TINTA, MEIO), _ouvi, _ao_afinador]
	_titulo = _escrever("", DIREITA_X, 341.2, 113.7, CLARA, MEIO, 9.1)
	_linha = _escrever("", DIREITA_X, 432.2, 66.0, CLARA, MEIO, 9.1)
	for i in BIPES:
		_bipes.append([_peca("bipe_falta", ENTRE_BIPES * i), _peca("bipe_ouvido", ENTRE_BIPES * i)])
	_por_os_botoes()
	_peca("faixa")
	# O anel passa por cima da beirada da faixa.
	for escolhas in [_dois, _um, _ao_afinador]:
		add_child(escolhas)
	for icone in ["icone_fone", "icone_caixa", "icone_ouvindo", "icone_de_novo", "icone_microfone"]:
		_peca(icone)
	var pergunta := Pecas.criar(PASTA_DO_AFINADOR, "faixa_pergunta")
	pergunta.position = PERGUNTA
	add_child(pergunta)
	_nos.aviso.append_array([pergunta, _escrever("?", 127.4, 991.8, 109.2, TINTA, MEIO)])
	_nome = _escrever("", 218.4, 989.6, 109.2, FORTE)
	_na_faixa = _escrever("", FAIXA_X, 946.4, 86.4)
	_embaixo = _escrever("", FAIXA_X, 1023.7, 61.4, FORTE)
	for b in [["Opções", MENU, saiu.emit]] if so_medir else [["Menu", MENU, saiu.emit], ["Pular", PULAR, _pular]]:
		var botao := Escolhas.botao(b[0], b[1])
		botao.focus_mode = FOCUS_NONE
		botao.pressed.connect(b[2])
		add_child(botao)
	_sem_microfone.esc_leva = "Opções" if so_medir else "Menu"
	_sem_microfone.saiu.connect(saiu.emit)
	_sem_microfone.pediu_a_lista.connect(_abrir_a_lista)
	_sem_microfone.pediu_o_windows.connect(_abrir_o_windows)
	add_child(_sem_microfone)
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	microfone.leu.connect(_leu)
	microfone.aconteceu.connect(_aconteceu)
	microfone.lista_mudou.connect(func(_nomes: PackedStringArray) -> void: _outra_lista = true)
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
	var botao := Pecas.criar(PASTA, "botao_so")
	var anel_do_afinador := Pecas.criar(PASTA, "anel_so")
	for no in [botao, anel_do_afinador]:
		no.position.x = ANDA_O_AFINADOR
	add_child(botao)
	_nos.aviso.append_array([botao, _escrever("Afinador", 1310.3, 775.1, 86.4, TINTA, MEIO)])
	_ao_afinador.por("Afinador", Rect2(SO_UM.position + Vector2(ANDA_O_AFINADOR, 0), SO_UM.size), anel_do_afinador)
	_ao_afinador.apertou.connect(func(_qual: int): _abrir_o_afinador())


func _ir(novo: Passo) -> void:
	passo = novo
	_espera_abrir = false
	_caiu = false
	_la_ha = 0.0
	_outro_som.limpar()
	_trava.aberta_ha = 0.0
	if passo in [Passo.FONE, Passo.CAIXA]:
		usa_caixa = passo == Passo.CAIXA
	if passo in [Passo.FONE, Passo.CAIXA, Passo.MUDOU]:
		_ouvidos = 0
	var diz: Array = DIZ[passo]
	_titulo.tamanho = diz[1]
	_titulo.texto = diz[0]
	_linha.tamanho = 61.4 if usa_caixa or passo == Passo.MUDOU else 66.0
	_linha.texto = SO_MEDIR_LINHA if so_medir and passo == Passo.FONE else diz[2]
	var faixa: Array = DIZ_DA_CAIXA[passo] if usa_caixa and DIZ_DA_CAIXA.has(passo) else diz.slice(3)
	_na_faixa.texto = faixa[0]
	_embaixo.texto = SO_MEDIR_EMBAIXO if so_medir and passo in [Passo.FONE, Passo.CAIXA] else faixa[1]
	if passo == Passo.MUDOU:
		_dizer_quem_ouve()
	var icone: String = {Passo.MEDINDO: "icone_ouvindo", Passo.POUCOS: "icone_de_novo", Passo.MUDOU: "icone_microfone"}.get(passo, "icone_caixa" if usa_caixa else "icone_fone")
	for qual in ["icone_fone", "icone_caixa", "icone_ouvindo", "icone_de_novo", "icone_microfone"]:
		_nos[qual].visible = qual == icone
	_nome.texto = {Passo.MEDINDO: "Medindo", Passo.POUCOS: "Quase" if _ouvidos > 0 else "De novo", Passo.MUDOU: "Agora"}.get(passo, "Caixa" if usa_caixa else "Fone")
	var no_fim := passo == Passo.PRONTO
	_nos.fone_no_microfone.visible = not no_fim and not usa_caixa
	_nos.caixa_e_microfone.visible = not no_fim and usa_caixa
	_nos.ondas_fone.visible = passo == Passo.MEDINDO and not usa_caixa
	_nos.ondas_caixa.visible = passo == Passo.MEDINDO and usa_caixa
	var um := passo in [Passo.CAIXA, Passo.POUCOS, Passo.MUDOU]
	_nos.botao_so.visible = um
	_letra_do_um.visible = um
	var menor := passo == Passo.POUCOS and usa_caixa or passo == Passo.MUDOU
	_letra_do_um.texto = "Medir" if passo == Passo.CAIXA else "Medir de novo"
	_letra_do_um.tamanho = 81.9 if menor else 91.0
	_letra_do_um.position.y = 773.5 if menor else 776.6
	_dois.visible = passo == Passo.FONE
	_um.visible = um
	if _dois.visible:
		_dois.escolher(0)
	elif um:
		_um.escolher(0)
	_mostrar_a_la()
	_mostrar_os_bipes()
	_mostrar_os_dois()


## Na espera pela La. Com o aviso, o que o jogo ouviu fica no lugar das barras.
func _mostrar_a_la() -> void:
	var no_fim := passo == Passo.PRONTO
	var aviso := no_fim and _outro_som.hz > 0.0
	_nos.fantasminha.visible = no_fim and usa_caixa and not aviso
	_nos.fantasminha_de_fone.visible = no_fim and not usa_caixa and not aviso
	_nos.fantasminha_ouve.visible = aviso and usa_caixa
	_nos.fantasminha_ouve_de_fone.visible = aviso and not usa_caixa
	for no in _nos.la:
		no.visible = no_fim and not aviso
	for no in _nos.aviso:
		no.visible = aviso
	for letra in [_na_faixa, _embaixo]:
		letra.position.x = FAIXA_DO_AVISO_X if aviso else FAIXA_X
	if not no_fim:
		return
	_nos.icone_fone.visible = not aviso and not usa_caixa
	_nos.icone_caixa.visible = not aviso and usa_caixa
	if aviso:
		var parece := _outro_som.parece()
		_nome.texto = "Longe da Lá" if parece.is_empty() else "Parece a " + parece
		_ouvi.texto = "Ouvi %d Hz. A Lá é 440" % roundi(_outro_som.hz)
		_na_faixa.texto = "Toque só a corda Lá, sem dedo"
		_embaixo.texto = "Já era ela? Está desafinada. Aperte Enter"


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
	if _lista or _afinador:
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
	if passo == Passo.MEDINDO:
		falta = not _sessao.ouve()
		if falta:
			_parar_os_bipes()
	delta = minf(delta, QUADRO_NO_MAXIMO_S)
	if falta or _sem_ouvir_ha >= 0.0 and microfone.estado == Microfone.Estado.LIGANDO:
		_sem_ouvir_ha = maxf(_sem_ouvir_ha, 0.0) + delta
		if not _abrindo_outro():
			_por_o_cartao(delta)
		return
	if _caiu and _sem_microfone.visible and _cartao_ha < CARTAO_FICA_S:
		_cartao_ha += delta
		return
	_sem_ouvir_ha = -1.0
	if _sem_microfone.visible:
		_sem_microfone.hide()
		_devolver_o_foco()
		_trava.aberta_ha = 0.0
	if _trocou():
		_sessao.parar()
		_ir(Passo.MUDOU)
	elif _caiu:
		_voltar_a_medir()
	elif passo == Passo.MUDOU:
		_dizer_quem_ouve()


## A tela fica nos bipes, parada, ate o microfone voltar.
func _parar_os_bipes() -> void:
	if _caiu:
		return
	_sessao.parar()
	_caiu = true
	_cartao_ha = 0.0
	_nos.ondas_fone.hide()
	_nos.ondas_caixa.hide()


## O escolhido saiu do computador, e o automatico esta abrindo no lugar dele: da um tempo antes do cartao.
func _abrindo_outro() -> bool:
	return (passo == Passo.MEDINDO and not _sem_microfone.visible and microfone.estado == Microfone.Estado.LIGANDO
			and microfone.nome_atual() != _de_quem and _sem_ouvir_ha < SemMicrofone.DESCOBRE_S)


func _por_o_cartao(delta: float) -> void:
	_sem_microfone.para_medir = so_medir or passo in [Passo.MEDINDO, Passo.MUDOU]
	_sem_microfone.dizer(microfone, _sem_ouvir_ha, true)
	if _sem_microfone.visible:
		_cartao_ha += delta
		_guardar_o_foco()
		# Os bipes nao comecam sozinhos na volta: quem mexeu no cabo precisa encostar o fone de novo.
		_espera_abrir = false


## O jogo ouve por outro, e os bipes nao valem para ele. Pelo padrao do Windows, o jogo so percebe
## quando a lista do computador muda. Depois dos bipes, um que ja foi medido serve.
func _trocou() -> bool:
	if not passo in [Passo.MEDINDO, Passo.PRONTO]:
		return false
	if microfone.nome_atual() == _de_quem and not (_outra_lista and _de_quem == Microfone.PADRAO):
		return false
	return passo == Passo.MEDINDO or microfone.opcoes.atraso(microfone.chave_do_atraso()) < 0.0


func _voltar_a_medir() -> void:
	_ir(Passo.CAIXA if usa_caixa else Passo.FONE)


func _dizer_quem_ouve() -> void:
	var nome := microfone.nome_atual()
	_na_faixa.texto = "O padrão do Windows" if nome == Microfone.PADRAO else Letra.caber(Microfone.partes_do_nome(nome)[0], _na_faixa.tamanho, NOME_CABE)


## Com um aviso ou a lista por cima, as setas e o Tab nao chegam nos botoes de tras.
func _guardar_o_foco() -> void:
	var dono := get_viewport().gui_get_focus_owner()
	if dono:
		_tinha_o_foco = dono
	for escolhas in [_dois, _um, _ao_afinador]:
		escolhas.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED


func _devolver_o_foco() -> void:
	for escolhas in [_dois, _um, _ao_afinador]:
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
	_de_quem = microfone.nome_atual()
	_outra_lista = false
	_ir(Passo.MEDINDO)
	_sessao.medir()


func _procurou(ouvidos: int) -> void:
	_ouvidos = ouvidos
	_mostrar_os_bipes()


func _mediu(resultado: Dictionary) -> void:
	if resultado.motivo == "microfone":
		# Ele parou ou trocou no meio dos bipes, ou os aparelhos mudaram. Aumentar o volume nao resolve.
		if not _sessao.ouve():
			_parar_os_bipes()
		elif _trocou():
			_ir(Passo.MUDOU)
		else:
			_voltar_a_medir()
		return
	_ouvidos = resultado.ouvidos
	if not resultado.ok:
		_ir(Passo.POUCOS)
		return
	microfone.opcoes.guardar_usa_caixa(usa_caixa)
	if so_medir:
		pronto.emit()
	else:
		_ir(Passo.PRONTO)


func _leu(leitura: Dictionary) -> void:
	if passo != Passo.PRONTO or _afinador or _sem_microfone.visible:
		return
	var nota: float = leitura.nota + leitura.cents / 100.0 if leitura.nota >= 0 else -1.0
	_calado_ha = _calado_ha + Microfone.ENTRE_LEITURAS_S if nota < 0.0 else 0.0
	if _calado_ha >= CALADO_S:
		_espera_nova_la = false
	var na_la := nota >= 0.0 and absf(nota - LA) * 100.0 <= PERTO_DA_LA_CENTS
	if na_la and _espera_nova_la:
		return
	_la_ha = _la_ha + Microfone.ENTRE_LEITURAS_S if na_la else 0.0
	if na_la:
		_volumes.append(leitura.volume_db)
	else:
		_volumes.clear()
		_ouvir_outro_som(nota)
	if _la_ha >= LA_FICA_S:
		_la_ha = -INF
		_volumes.sort()
		microfone.opcoes.guardar_forca_do_violino(microfone.nome_atual(), _volumes[_volumes.size() / 2])
		pronto.emit()


func _aconteceu(evento: Dictionary) -> void:
	if passo != Passo.PRONTO or _afinador or evento.tipo != "tocou":
		return
	_outro_som.tocou()
	if evento.motivo != "silencio" or _calado_ha >= ATAQUE_CALADO_S:
		_espera_nova_la = false


## O mesmo som, longe da La: diz o que ouviu.
func _ouvir_outro_som(nota: float) -> void:
	var antes := _outro_som.hz
	_outro_som.ouvir(nota, Microfone.ENTRE_LEITURAS_S)
	if _outro_som.hz == antes:
		return
	_mostrar_a_la()
	if antes <= 0.0:
		_trava.aberta_ha = 0.0
		_ao_afinador.escolher(0)


## O Afinador ouve pelo mesmo microfone, com o ouvido dele. A medida do atraso ja esta guardada.
func _abrir_o_afinador() -> void:
	if _sem_microfone.visible:
		return
	_guardar_o_foco()
	_ouvir_para_afinar(true)
	_afinador = TelaDoAfinador.instantiate()
	_afinador.microfone = microfone
	_afinador.volta_da_corda = OutroSom.LA
	_afinador.saiu.connect(_fechar_o_afinador)
	add_child(_afinador)


func _fechar_o_afinador() -> void:
	get_viewport().set_input_as_handled()
	remove_child(_afinador)
	_afinador.queue_free()
	_afinador = null
	_tinha_o_foco = null
	_devolver_o_foco()
	_ouvir_para_afinar(false)
	_ir(Passo.PRONTO)
	_volumes.clear()
	_calado_ha = 0.0
	_espera_nova_la = true


func _ouvir_para_afinar(sim: bool) -> void:
	microfone.para_afinar = sim
	microfone.ligar()


## Quem pulou sem medir nao ve esta tela outra vez com os mesmos aparelhos.
func _pular() -> void:
	_sessao.parar()
	if passo != Passo.PRONTO:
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
	_lista.na_medida = true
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
	elif _sessao.ouve() and (_caiu or passo == Passo.MUDOU or _trocou()):
		# Quem escolheu outro ja sabe que ele mudou.
		_sem_ouvir_ha = -1.0
		_voltar_a_medir()


func _abrir_o_windows(motivo: Microfone.Motivo) -> void:
	var abriu := microfone.abrir_permissoes_do_sistema() if motivo == Microfone.Motivo.SEM_PERMISSAO else microfone.abrir_som_do_sistema()
	if abriu != OK:
		_sem_microfone.abre_o_windows = false


## O Espaco tambem apertaria o botao escolhido: passa antes dele.
func _input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla == null or tecla.keycode != KEY_SPACE or _lista or _afinador or _sem_microfone.visible:
		return
	get_viewport().set_input_as_handled()
	if tecla.pressed and not tecla.echo and not so_medir:
		_pular()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and not _lista and not _afinador:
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
