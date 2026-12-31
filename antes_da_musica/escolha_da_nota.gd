extends Control
## Antes da primeira musica: numero do dedo ou nome da nota, e quanto susto. Setas para cima e
## para baixo mudam de linha, para os lados escolhem, e Enter toca de qualquer linha. Aparece uma
## vez so. Depois, muda em Opcoes.

signal saiu
## Ja guardou as duas escolhas.
signal tocar

const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Escolhas := preload("res://desenho/escolhas.gd")
const TravaDeClique := preload("res://desenho/trava_de_clique.gd")
const TelaDeOpcoes := preload("res://opcoes/tela_de_opcoes.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const PASTA := "res://antes_da_musica/desenho"
const CLARA := Color("efece4")
const TINTA := Color("121212")
const ESCURA := Color("101010")
const MEIO := Letra.Lado.MEIO
const ESQUERDA := Letra.Lado.ESQUERDA

enum Linha { NOTA, SUSTO, TOCAR }

const NOTA := Rect2(186.5, 209.3, 746.2, 464.1)
const ENTRE_NOTAS := 800.8
## Dentro da bola de exemplo: o texto, a linha de base e o tamanho, achatado como na esteira.
const EXEMPLOS := [["2", 472.1, 156.6], ["Fá#", 456.1, 107.3]]
const ACHATA := 0.9
const SUSTO := Rect2(432.2, 709.8, 423.2, 122.9)
const ENTRE_SUSTOS := 439.05
const TOCAR := Rect2(1233.0, 864.5, 500.5, 127.4)
const DICAS := [["cima", 423.4], ["baixo", 482.5, 555.3, "mudar de linha"], ["esquerda", 891.5], ["direita", 950.7, 1023.5, "escolher"], ["enter", 1240.9, 1397.9, "tocar"]]

var opcoes: Opcoes

var _linha := Linha.NOTA
var _nota := Opcoes.Nota.NUMERO
var _susto := Opcoes.Susto.COMPLETO
var _notas: Array[Dictionary] = []
var _sustos: Array[Dictionary] = []
var _explica: Letra
var _aneis: Array[Node2D] = []


func _ready() -> void:
	if opcoes == null:
		opcoes = Opcoes.new()
	_nota = opcoes.nota()
	_susto = opcoes.susto()
	for peca in ["fundo", "nevoa", "topo_da_escolha"]:
		add_child(Pecas.criar(PASTA, peca))
	_escrever("Antes da primeira música", 960.0, 143.3, 81.9)
	for i in EXEMPLOS.size():
		var x := ENTRE_NOTAS * i
		var cartao := {"normal": _peca("nota_normal", x), "marcado": _peca("nota_marcada", x)}
		_peca("exemplo", x)
		var exemplo := _escrever(EXEMPLOS[i][0], 559.0 + x, EXEMPLOS[i][1], EXEMPLOS[i][2])
		exemplo.cor = Color("121116")
		exemplo.fina = true
		exemplo.scale.y = ACHATA
		cartao.letra = _escrever(TelaDeOpcoes.NOTAS[i], 559.6 + x, 646.1, 84.2)
		_notas.append(cartao)
		_botao(TelaDeOpcoes.NOTAS[i], Rect2(NOTA.position + Vector2(x, 0), NOTA.size), _marcar.bind(Linha.NOTA, i))
	_escrever("Susto", 186.5, 787.1, 81.9, ESQUERDA, 9.1)
	for i in TelaDeOpcoes.SUSTOS.size():
		var x := ENTRE_SUSTOS * i
		var nome: String = TelaDeOpcoes.SUSTOS[i][0]
		_sustos.append({"normal": _peca("susto_normal", x), "marcado": _peca("susto_marcado", x), "letra": _escrever(nome, 643.8 + x, 793.9, 72.8)})
		_botao(nome, Rect2(SUSTO.position + Vector2(x, 0), SUSTO.size), _marcar.bind(Linha.SUSTO, i))
	_explica = _escrever("", 186.5, 914.5, 61.4, ESQUERDA, 9.1)
	_escrever("dá para trocar depois, em Opções", 186.5, 978.2, 52.3, ESQUERDA, 9.1)
	_peca("tocar")
	_escrever("Tocar", 1483.2, 960.9, 91.0).cor = TINTA
	_botao("Tocar", TOCAR, _tocar)
	for d in DICAS:
		_peca("tecla_" + d[0], d[1], 1014.6)
		if d.size() > 2:
			_escrever(d[3], d[2], 1053.3, 43.2, ESQUERDA, 9.1)
	for anel in ["anel_nota", "anel_susto", "anel_tocar"]:
		_aneis.append(_peca(anel))
	_mostrar()
	var trava := TravaDeClique.new()
	# O segundo Enter de um duplo, vindo da escolha da musica, comecaria sem ela escolher nada.
	trava.segura_enter = true
	add_child(trava)


func _marcar(linha: Linha, qual: int) -> void:
	_linha = linha
	if linha == Linha.NOTA:
		_nota = clampi(qual, 0, _notas.size() - 1) as Opcoes.Nota
	else:
		_susto = clampi(qual, 0, _sustos.size() - 1) as Opcoes.Susto
	_mostrar()


func _andar(quanto: int) -> void:
	if _linha != Linha.TOCAR:
		_marcar(_linha, (_nota if _linha == Linha.NOTA else _susto) + quanto)


func _mudar_de_linha(quanto: int) -> void:
	_linha = clampi(_linha + quanto, 0, Linha.TOCAR) as Linha
	_mostrar()


func _tocar() -> void:
	opcoes.guardar_nota(_nota)
	opcoes.guardar_susto(_susto)
	tocar.emit()


func _mostrar() -> void:
	for par in [[_notas, _nota], [_sustos, _susto]]:
		for i in par[0].size():
			var marcado: bool = i == par[1]
			par[0][i].normal.visible = not marcado
			par[0][i].marcado.visible = marcado
			par[0][i].letra.cor = TINTA if marcado else CLARA
	_explica.texto = "%s: %s" % TelaDeOpcoes.SUSTOS[_susto]
	for i in _aneis.size():
		_aneis[i].visible = i == _linha
	_aneis[Linha.NOTA].position.x = ENTRE_NOTAS * _nota
	_aneis[Linha.SUSTO].position.x = ENTRE_SUSTOS * _susto


func _unhandled_input(evento: InputEvent) -> void:
	for acao in [["ui_down", _mudar_de_linha.bind(1)], ["ui_up", _mudar_de_linha.bind(-1)], ["ui_right", _andar.bind(1)], ["ui_left", _andar.bind(-1)], ["ui_accept", _tocar], ["ui_cancel", saiu.emit]]:
		if evento.is_action_pressed(acao[0]):
			get_viewport().set_input_as_handled()
			acao[1].call()
			return


func _botao(nome: String, onde: Rect2, acao: Callable) -> void:
	var b := Escolhas.botao(nome, onde)
	b.focus_mode = FOCUS_NONE
	b.pressed.connect(acao)
	add_child(b)


func _peca(nome: String, x := 0.0, y := 0.0) -> Node2D:
	var no := Pecas.criar(PASTA, nome)
	no.position = Vector2(x, y)
	add_child(no)
	return no


func _escrever(frase: String, x: float, y: float, tamanho: float, lado := MEIO, contorno := 0.0) -> Letra:
	var l: Letra = Letra.criar(Vector2(x, y), tamanho, CLARA, lado)
	l.texto = frase
	l.contorno = contorno
	l.cor_do_contorno = ESCURA
	add_child(l)
	return l
