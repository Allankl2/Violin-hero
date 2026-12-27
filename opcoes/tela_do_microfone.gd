extends Control
## Qual microfone? Seta para cima e para baixo vai para outro microfone e ja testa ele,
## Enter usa e volta, e Esc volta sem trocar. A barra e sempre do que esta em teste.

signal saiu

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const Barra := preload("res://opcoes/barra_de_som.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Entrada := preload("res://microfone/entrada_do_computador.gd")
const PASTA := "res://opcoes/desenho"
const CLARA := Color("efece4")
const MAIS_CLARA := Color("fffcf2")
const APAGADA := Color("b6b4af")
const TINTA := Color("121212")
const TINTA_APAGADA := Color("494948")
const ESCURA := Color("101010")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA

enum Painel { LIGANDO, OUVINDO, TOQUE, SEM_SOM, BLOQUEADO, NENHUM, SAIU, OCUPADO, NAO_ABRIU, ESTE_OCUPADO, ESTE_NAO_ABRIU }

## O que o painel diz: fantasminha, titulo, paragrafos e, se tiver, o botao que abre o Windows.
const DIZ := {
	Painel.LIGANDO: ["ouve", "Ligando o microfone", [["Um instante. Alguns levam", "até 3 segundos."]], ""],
	Painel.OUVINDO: ["feliz", "Estou te ouvindo", [["Toque mais forte e mais fraco:", "a barra acompanha o violino."], ["É este? Aperte Enter."]], ""],
	Painel.TOQUE: ["ouve", "Toque uma nota", [["A barra mexe se este microfone", "ouvir o violino."]], ""],
	Painel.SEM_SOM: ["dorme", "Nenhum som chegando", [["1. Toque e tente outro da lista."], ["2. Nenhum mexeu? Olhe o som de", "entrada no Windows: ele pode estar", "mudo ou com o volume no zero."]], "Abrir o som do Windows"],
	Painel.BLOQUEADO: ["triste", "O Windows não deixou", [["O jogo está sem permissão para", "usar o microfone."], ["Permita no Windows e o jogo", "volta sozinho."]], "Abrir a permissão"],
	Painel.NENHUM: ["triste", "Ligue um microfone", [["Assim que o computador achar,", "ele aparece aqui sozinho."], ["Já está ligado? Tire e ponha", "de novo, ou troque de entrada."]], "Abrir o som do Windows"],
	Painel.SAIU: ["triste", "Este microfone saiu", [["Ligue ele de novo ou escolha", "outro da lista."], ["Se voltar, o jogo volta a usar", "sozinho."]], ""],
	Painel.OCUPADO: ["triste", "Microfone ocupado", [["Outro programa está usando o", "microfone principal do Windows."], ["Feche ele (chamada de vídeo,", "gravador) e o jogo volta", "sozinho."]], ""],
	Painel.NAO_ABRIU: ["triste", "O microfone não abriu", [["É o principal do Windows."], ["Escolha outro como padrão no som", "do Windows e o jogo volta sozinho."]], "Abrir o som do Windows"],
	Painel.ESTE_OCUPADO: ["triste", "Microfone ocupado", [["Outro programa está usando este."], ["Feche o programa (chamada de", "vídeo, gravador) ou escolha", "outro da lista."]], ""],
	Painel.ESTE_NAO_ABRIU: ["triste", "O microfone não abriu", [["O Windows não disse o motivo."], ["Escolha outro da lista."], ["É de cabo? Tire e ponha de novo."]], ""],
}
## Nestes, Enter nao usa: o apontado nao abre.
const ESTE_NAO_ABRE := [Painel.ESTE_OCUPADO, Painel.ESTE_NAO_ABRIU]
## O que falha e o principal do Windows: a lista apaga, porque trocar nela nao resolve.
const LISTA_APAGADA := [Painel.OCUPADO, Painel.NAO_ABRIU]
const APAGA := Rect2(22.7, 195.6, 1055.6, 13.7)
const APAGA_QUANTO := 0.55
## As teclas embaixo e onde cada uma comeca, como no desenho.
const DICAS := [["cima", 431.3], ["baixo", 490.5, "testar outro"], ["enter", 859.7, "usar este"], ["esc", 1253.9, "voltar"]]
const DICAS_COM_BOTAO := {
	Painel.SEM_SOM: [["cima", 226.6], ["baixo", 285.7, "testar outro"], ["enter", 655.2, "usar este"], ["direita", 1049.4, "som do Windows"], ["esc", 1458.4, "voltar"]],
	Painel.BLOQUEADO: [["cima", 276.2], ["baixo", 335.3, "testar outro"], ["enter", 704.8, "usar este"], ["direita", 1099.0, "permissão"], ["esc", 1409.1, "voltar"]],
	Painel.NENHUM: [["enter", 516.9, "abrir o som do Windows"], ["esc", 1168.4, "voltar"]],
	Painel.NAO_ABRIU: [["enter", 516.9, "abrir o som do Windows"], ["esc", 1168.4, "voltar"]],
}
const SO_VOLTAR_COM_A_LISTA := [["esc", 842.6, "voltar"]]
const SO_VOLTAR := [["esc", 852.0, "voltar"]]
const SEM_USAR := [["cima", 628.3], ["baixo", 687.5, "testar outro"], ["esc", 1056.9, "voltar"]]
## As mesmas, com a musica parada embaixo.
const DICAS_NA_MUSICA := [["cima", 352.2], ["baixo", 411.3, "testar outro"], ["enter", 780.5, "usar este e tocar"], ["esc", 1333.1, "voltar"]]
const SEM_USAR_NA_MUSICA := [["cima", 539.4], ["baixo", 598.5, "testar outro"], ["esc", 967.7, "voltar à música"]]
## Aberta pela medida do atraso: depois dela vem os bipes.
const DICAS_NA_MEDIDA := [["cima", 352.2], ["baixo", 411.3, "testar outro"], ["enter", 780.5, "usar este e medir"], ["esc", 1333.1, "voltar"]]
## Da tecla ate a palavra ao lado dela.
const TECLA_ATE_A_PALAVRA := {"cima": 72.8, "baixo": 72.8, "direita": 72.8, "enter": 156.9, "esc": 116.0}

const POR_VEZ := 5
const CARTAO := Rect2(36.4, 209.3, 1028.0, 132.0)
const ENTRE_CARTOES := 150.1
const NOME_CABE := 800.0
const ROLAGEM := Rect2(1044.2, 209.3, 20.4, 732.5)
const BOTAO := Rect2(1137.4, 837.2, 709.8, 104.6)
const BOTAO_OPCOES := Rect2(31, 54, 334, 120)
const PAINEL_X := 1146.5
const PAINEL_CABE := 690.0
const LINHA := 56.9
const ENTRE_PARAGRAFOS := 79.6
## Ate este tempo depois da troca, silencio total ainda e o microfone abrindo.
const LIGANDO_S := 3.0
## "Estou te ouvindo" fica ate tanto depois do ultimo som.
const OUVI_S := 2.0
## Um Enter ou clique que ja vinha a caminho quando o painel muda sozinho nao abre o Windows.
const TRAVA_S := 0.3

var microfone: Microfone
## Aberta por cima da musica parada: usar um microfone faz ela voltar.
var na_musica := false
## Por cima da medida do atraso, com a mesma regra.
var na_medida := false
## Se da para abrir as paginas do Windows daqui. Se uma nao abre, o botao sai.
var abre_o_windows := Microfone.tem_paginas_do_sistema()

## Os nomes da lista. O primeiro e o automatico.
var _itens := PackedStringArray()
var _no_computador := PackedStringArray()
var _testando := Microfone.PADRAO
var _no_botao := false
var _outra_lista := false
## O que as teclas de baixo dizem.
var _podia_usar := false
var _painel := Painel.LIGANDO
var _agora := 0.0
var _trocou := 0.0
## Ao abrir a tela tambem: ela pode nascer com o botao do Windows escolhido.
var _mudou_o_painel := 0.0
## O ultimo clicado aqui. O clique duplo usa este, mesmo que a lista tenha andado.
var _clicado := ""
var _ouviu := -INF
var _lista := Node2D.new()
var _texto := Node2D.new()
var _aneis := Node2D.new()
var _conta: Letra
var _barra := Barra.criar(10, 1346.7, 52.3, 38.7, 414.0, Vector2(47.7, 159.2))
var _fantasminhas := {}
var _areas: Array[Button] = []
var _area_do_botao: Button
var _trava := TravaDeClique.new()


func _ready() -> void:
	var fundo := Pecas.criar(PASTA, "fundo_microfone")
	fundo.name = "fundo"
	add_child(fundo)
	for peca in ["nevoa_microfone", "topo"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever(self, "Voltar" if na_musica or na_medida else "Opções", Vector2(179.7, 136.5), 61.4)
	_escrever(self, "Qual microfone?", Vector2(1135.2, 143.3), 81.9, CLARA, MEIO)
	_conta = _escrever(self, "", Vector2(1847.2, 138.8), 52.3, APAGADA, Letra.Lado.DIREITA)
	add_child(_lista)
	add_child(Pecas.criar(PASTA, "painel"))
	for cara in ["feliz", "ouve", "dorme", "triste"]:
		_fantasminhas[cara] = Pecas.criar(PASTA, "fantasminha_" + cara)
		add_child(_fantasminhas[cara])
	for no in [_barra, _texto, _aneis]:
		add_child(no)
	for i in POR_VEZ:
		_areas.append(_botao("Microfone", Rect2(CARTAO.position + Vector2(0, ENTRE_CARTOES * i), CARTAO.size), _clicou.bind(i)))
		_areas[i].gui_input.connect(_clicou_duas_vezes)
	_area_do_botao = _botao("Abrir o Windows", BOTAO, _abrir_o_windows)
	_botao("Voltar", BOTAO_OPCOES, _voltar)
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	_no_computador = microfone.listar()
	_testando = microfone.escolhido()
	microfone.lista_mudou.connect(_mudou_a_lista)
	_por_a_lista()
	_painel = _qual_painel()
	_mostrar()
	add_child(_trava)


func _process(delta: float) -> void:
	_agora += delta
	_barra.mostrar(0.0 if _saiu(_testando) else microfone.nivel(), delta)
	if _barra.acesas > 0:
		_ouviu = _agora
	var novo := _qual_painel()
	if novo != _painel or _outra_lista or _pode_usar() != _podia_usar:
		_outra_lista = false
		if novo != _painel:
			_mudou_o_painel = _agora
		_painel = novo
		_mostrar()


func _qual_painel() -> Painel:
	var e := microfone.estado
	if e == Microfone.Estado.SEM_MICROFONE:
		return Painel.NENHUM
	match microfone.motivo():
		Microfone.Motivo.OCUPADO:
			return Painel.OCUPADO
		Microfone.Motivo.NAO_ABRIU:
			return Painel.NAO_ABRIU
		Microfone.Motivo.ESTE_OCUPADO:
			return Painel.ESTE_OCUPADO
		Microfone.Motivo.ESTE_NAO_ABRIU:
			return Painel.ESTE_NAO_ABRIU
	if _saiu(_testando):
		return Painel.SAIU
	if microfone.motivo() == Microfone.Motivo.SEM_PERMISSAO:
		return Painel.BLOQUEADO
	if e == Microfone.Estado.NEGADO:
		return Painel.SEM_SOM
	if e == Microfone.Estado.OUVINDO:
		return Painel.OUVINDO if _agora - _ouviu < OUVI_S else Painel.TOQUE
	if e == Microfone.Estado.DESCONECTADO or (e == Microfone.Estado.MUDO and _agora - _trocou >= LIGANDO_S):
		return Painel.SEM_SOM
	# Ja ouvia, e emudeceu.
	if e == Microfone.Estado.MUDO and _ouviu > _trocou:
		return Painel.SEM_SOM
	return Painel.LIGANDO


func _saiu(nome: String) -> bool:
	return nome != Microfone.PADRAO and not nome in _no_computador


## O microfone avisa antes de decidir por onde vai ouvir. A tela muda no quadro seguinte.
func _mudou_a_lista(nomes: PackedStringArray) -> void:
	_no_computador = nomes
	_trocou = _agora
	_por_a_lista()
	_outra_lista = true


## Quem saiu do computador segue na lista, no lugar em que estava, se e o escolhido ou se
## esta em teste.
func _por_a_lista() -> void:
	var antes := _itens
	_itens = PackedStringArray([Microfone.PADRAO])
	for nome in _no_computador:
		if nome != Microfone.PADRAO:
			_itens.append(nome)
	for nome in [microfone.escolhido(), _testando]:
		if not nome in _itens:
			_itens.insert(clampi(antes.find(nome), 1, _itens.size()), nome)


func _testar(nome: String) -> void:
	_no_botao = false
	if nome != _testando:
		_testando = nome
		_trocou = _agora
		_ouviu = -INF
		_barra.zerar()
		microfone.experimentar(nome)
		_por_a_lista()
		_painel = _qual_painel()
	_mostrar()


func _andar(quanto: int) -> void:
	_testar(_itens[clampi(_itens.find(_testando) + quanto, 0, _itens.size() - 1)])


## No meio da musica ou da medida, so um que ja abriu: ela volta na hora.
func _pode_usar() -> bool:
	if na_musica or na_medida:
		return microfone.estado in [Microfone.Estado.OUVINDO, Microfone.Estado.MUDO]
	return not _painel in ESTE_NAO_ABRE and not (_saiu(_testando) and _testando != microfone.escolhido())


func _usar() -> void:
	if not _pode_usar():
		return
	if _testando != microfone.escolhido():
		microfone.escolher(_testando)
	saiu.emit()


func _voltar() -> void:
	microfone.voltar_ao_guardado()
	saiu.emit()


## O primeiro clique testa. Outro clique nele usa, e o clique duplo tambem.
func _clicou(lugar: int) -> void:
	if _sem_lista() or _primeiro() + lugar >= _itens.size():
		return
	var nome := _itens[_primeiro() + lugar]
	_clicado = nome
	if nome == _testando and not _no_botao:
		_usar()
	else:
		_testar(nome)


## So vale se o primeiro clique tambem foi num microfone, e nao na tela de antes.
func _clicou_duas_vezes(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.double_click and evento.button_index == MOUSE_BUTTON_LEFT and _clicado == _testando and not _no_botao:
		_usar()


## So tem o botao do Windows e o Esc. A lista nao responde.
func _sem_lista() -> bool:
	return _painel == Painel.NENHUM or _painel in LISTA_APAGADA


func _tem_botao() -> bool:
	return abre_o_windows and not DIZ[_painel][3].is_empty()


func _abrir_o_windows() -> void:
	if _agora - _mudou_o_painel < TRAVA_S:
		return
	var abriu := microfone.abrir_permissoes_do_sistema() if _painel == Painel.BLOQUEADO else microfone.abrir_som_do_sistema()
	if abriu != OK:
		abre_o_windows = false
		_mostrar()


## O que esta em teste fica no meio dos que aparecem.
func _primeiro() -> int:
	return clampi(_itens.find(_testando) - POR_VEZ / 2, 0, maxi(0, _itens.size() - POR_VEZ))


func _unhandled_input(evento: InputEvent) -> void:
	var fiz := true
	var sem_lista := _sem_lista()
	if evento.is_action_pressed("ui_cancel"):
		_voltar()
	elif evento.is_action_pressed("ui_accept"):
		if _no_botao:
			_abrir_o_windows()
		elif not sem_lista:
			_usar()
	elif sem_lista:
		fiz = false
	elif evento.is_action_pressed("ui_down", true) or _rodou(evento, MOUSE_BUTTON_WHEEL_DOWN):
		_andar(1)
	elif evento.is_action_pressed("ui_up", true) or _rodou(evento, MOUSE_BUTTON_WHEEL_UP):
		_andar(-1)
	elif evento.is_action_pressed("ui_right") and _tem_botao():
		_no_botao = true
		_mostrar()
	elif evento.is_action_pressed("ui_left"):
		_no_botao = false
		_mostrar()
	else:
		fiz = false
	if fiz and is_inside_tree():
		get_viewport().set_input_as_handled()


static func _rodou(evento: InputEvent, qual: MouseButton) -> bool:
	return evento is InputEventMouseButton and evento.pressed and evento.button_index == qual


func _mostrar() -> void:
	var nenhum := _painel == Painel.NENHUM
	_no_botao = _tem_botao() and (_no_botao or _sem_lista())
	for no in [_lista, _texto, _aneis]:
		for filho in no.get_children():
			no.remove_child(filho)
			filho.queue_free()
	for cara in _fantasminhas:
		_fantasminhas[cara].visible = cara == DIZ[_painel][0]
	_area_do_botao.visible = _tem_botao()
	for area in _areas:
		area.visible = not _sem_lista()
	_conta.texto = "%d de %d" % [_itens.find(_testando) + 1, _itens.size()] if _itens.size() > POR_VEZ and not nenhum else ""
	if nenhum:
		_lista.add_child(Pecas.criar(PASTA, "nenhum"))
		_escrever(_lista, "Nenhum microfone", Vector2(550.5, 764.4), 86.4, MAIS_CLARA, MEIO)
		_escrever(_lista, "o computador não mostrou nenhum", Vector2(550.5, 841.7), 52.3, APAGADA, MEIO)
	else:
		_mostrar_a_lista()
	if _painel in LISTA_APAGADA:
		_apagar_a_lista()
	_mostrar_o_painel()
	if _no_botao:
		_aneis.add_child(Pecas.criar(PASTA, "anel_do_windows"))
	_mostrar_as_teclas()


func _mostrar_a_lista() -> void:
	var curto := "_curto" if _itens.size() > POR_VEZ else ""
	var primeiro := _primeiro()
	for i in mini(POR_VEZ, _itens.size()):
		var nome := _itens[primeiro + i]
		var y := ENTRE_CARTOES * i
		var marcado := nome == microfone.escolhido()
		var partes := Microfone.partes_do_nome(nome)
		if nome == Microfone.PADRAO:
			partes = ["Automático", "o que o computador escolher"]
		elif _saiu(nome):
			partes[1] = "desligou"
		_peca(_lista, ("cartao_marcado" if marcado else "cartao") + curto, y)
		if marcado:
			_peca(_lista, "visto", y)
		var cor := TINTA if marcado else CLARA
		var aparelho := _escrever(_lista, Letra.caber(partes[0], 63.7, NOME_CABE), Vector2(168.3, 273.0 + y), 63.7, cor)
		_escrever(_lista, partes[1], Vector2(168.3, 320.8 + y), 43.2, TINTA_APAGADA if marcado else APAGADA)
		if _saiu(nome):
			var risco := ColorRect.new()
			risco.color = cor
			risco.position = Vector2(168.3, 251.4 + y)
			risco.size = Vector2(Letra.largura(aparelho.texto, 63.7) + 16.0, 6.8)
			_lista.add_child(risco)
		if nome == _testando and not _no_botao:
			_peca(_aneis, "anel_cartao" + curto, y)
	if not curto.is_empty():
		var parte := ROLAGEM.size.y / _itens.size()
		for r in [[Barra.APAGADA, ROLAGEM], [CLARA, Rect2(ROLAGEM.position + Vector2(0, parte * primeiro), Vector2(ROLAGEM.size.x, parte * POR_VEZ))]]:
			var trilho := ColorRect.new()
			trilho.color = r[0]
			trilho.position = r[1].position
			trilho.size = r[1].size
			_lista.add_child(trilho)


func _apagar_a_lista() -> void:
	for anel in _aneis.get_children():
		_aneis.remove_child(anel)
		anel.queue_free()
	var cartoes := mini(POR_VEZ, _itens.size())
	var escuro := ColorRect.new()
	escuro.color = Color(Color("070707"), APAGA_QUANTO)
	escuro.position = APAGA.position
	escuro.size = Vector2(APAGA.size.x, CARTAO.position.y + ENTRE_CARTOES * (cartoes - 1) + CARTAO.size.y + APAGA.size.y - APAGA.position.y)
	_lista.add_child(escuro)
	if cartoes < POR_VEZ:
		_escrever(_lista, "Trocar aqui não resolve", Vector2(550.5, 900.9), 61.4, CLARA, MEIO, 9.1)


func _mostrar_o_painel() -> void:
	var diz: Array = DIZ[_painel]
	_escrever(_texto, diz[1], Vector2(1492.3, 518.7), 72.8, MAIS_CLARA, MEIO)
	var aparelho := Microfone.partes_do_nome(_testando)[0]
	var comprido: bool = not _sem_lista() and not _tem_botao() and _painel != Painel.ESTE_OCUPADO and Letra.caber(aparelho, 63.7, NOME_CABE) != aparelho
	var y := 586.9
	# O nome inteiro ocupa o lugar de um paragrafo, como no desenho.
	var paragrafos: Array = diz[2]
	if comprido and _painel != Painel.ESTE_NAO_ABRIU:
		paragrafos = paragrafos.slice(-1) if _painel == Painel.OUVINDO else paragrafos.slice(0, 1)
	for paragrafo in paragrafos:
		for i in paragrafo.size():
			_escrever(_texto, paragrafo[i], Vector2(PAINEL_X, y + LINHA * i), 50.0)
		y += LINHA * (paragrafo.size() - 1) + ENTRE_PARAGRAFOS
	if _tem_botao():
		_peca(_texto, "botao_do_windows")
		_escrever(_texto, diz[3], Vector2(1492.3, 910.0), 61.4, CLARA, MEIO)
	if comprido:
		_escrever(_texto, "nome inteiro", Vector2(PAINEL_X, 809.9), 40.9, APAGADA)
		var linhas := _em_linhas(_testando, 45.5, PAINEL_CABE)
		for i in 2:
			if i < linhas.size():
				_escrever(_texto, linhas[i], Vector2(PAINEL_X, 873.6 + 54.6 * i), 45.5)


## Quebra nos espacos. O que passar da segunda linha termina em reticencias.
static func _em_linhas(frase: String, tamanho: float, ate: float) -> PackedStringArray:
	var linhas := PackedStringArray([""])
	for palavra in frase.split(" "):
		var junto := (linhas[-1] + " " + palavra).strip_edges()
		if Letra.largura(junto, tamanho) <= ate or linhas[-1].is_empty() or linhas.size() == 2:
			linhas[-1] = junto
		else:
			linhas.append(palavra)
	for i in linhas.size():
		linhas[i] = Letra.caber(linhas[i], tamanho, ate)
	return linhas


func _mostrar_as_teclas() -> void:
	_podia_usar = _pode_usar()
	var usa := _podia_usar or not na_musica and not na_medida and not _painel in ESTE_NAO_ABRE
	var dicas: Array = DICAS if usa else SEM_USAR
	if _tem_botao():
		dicas = DICAS_COM_BOTAO[_painel]
	elif _painel == Painel.NENHUM:
		dicas = SO_VOLTAR
	elif _painel in LISTA_APAGADA:
		dicas = SO_VOLTAR_COM_A_LISTA
	elif na_musica:
		dicas = DICAS_NA_MUSICA if usa else SEM_USAR_NA_MUSICA
	elif na_medida and usa:
		dicas = DICAS_NA_MEDIDA
	for d in dicas:
		var no := Pecas.criar(PASTA, "tecla_" + d[0])
		no.position = Vector2(d[1], 1012.3)
		_texto.add_child(no)
		if d.size() > 2:
			_escrever(_texto, d[2], Vector2(d[1] + TECLA_ATE_A_PALAVRA[d[0]], 1051.0), 43.2, CLARA, ESQUERDA, 9.1)


func _botao(nome: String, onde: Rect2, acao: Callable) -> Button:
	var b := Escolhas.botao(nome, onde)
	b.focus_mode = FOCUS_NONE
	b.pressed.connect(acao)
	add_child(b)
	return b


static func _peca(dentro_de: Node, nome: String, y := 0.0) -> void:
	var no := Pecas.criar(PASTA, nome)
	no.position.y = y
	dentro_de.add_child(no)


static func _escrever(dentro_de: Node, frase: String, onde: Vector2, tamanho: float, cor := CLARA, lado := ESQUERDA, contorno := 0.0) -> Letra:
	var l: Letra = Letra.criar(onde, tamanho, cor, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = ESCURA
	dentro_de.add_child(l)
	return l
