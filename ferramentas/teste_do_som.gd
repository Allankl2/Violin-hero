extends Control
## FERRAMENTA DE TESTE, nao e a tela do jogo. Mostra em texto o que o jogo ouve.
## Abra esta cena no Godot e aperte F6.

const Microfone := preload("res://microfone/microfone.gd")
const Sessao := preload("res://microfone/sessao_de_atraso.gd")
const Notas := preload("res://microfone/notas.gd")
const Afinador := preload("res://afinador/afinador.gd")
const LINHAS := 14

var _mic := Microfone.new()
var _sessao := Sessao.new()
var _afinador := Afinador.new()
var _nota := Label.new()
var _detalhe := Label.new()
var _situacao := Label.new()
var _lista := OptionButton.new()
var _permissao := Button.new()
var _medir := Button.new()
var _atraso := Label.new()
var _afinar := Label.new()
var _diario := Label.new()
var _linhas := PackedStringArray()
var _resumo := PackedStringArray()
var _toques := {"silencio": 0, "outra_nota": 0, "arco": 0}
var _contagem := Label.new()


func _ready() -> void:
	_montar()
	add_child(_mic)
	_sessao.microfone = _mic
	add_child(_sessao)
	_mic.estado_mudou.connect(func(_e): _mostrar_situacao())
	_mic.lista_mudou.connect(func(_n): _encher_lista())
	_mic.aconteceu.connect(_aconteceu)
	_sessao.terminou.connect(_mediu)
	_mic.ligar()
	_encher_lista()
	_mostrar_situacao()
	_mostrar_atraso()


func _montar() -> void:
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 40)
	add_child(margem)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 60)
	margem.add_child(colunas)
	var esquerda := _coluna(colunas)
	var direita := _coluna(colunas)

	esquerda.add_child(_texto("FERRAMENTA DE TESTE DO SOM. Não é a tela do jogo.", 26))
	var linha := HBoxContainer.new()
	linha.add_child(_texto("Microfone: ", 26))
	_lista.add_theme_font_size_override("font_size", 26)
	_lista.fit_to_longest_item = false
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.item_selected.connect(func(i): _mic.escolher(_lista.get_item_text(i)))
	linha.add_child(_lista)
	esquerda.add_child(linha)
	_preparar(_situacao, 26, esquerda)
	_botao(_permissao, "Abrir permissões do Windows", func(): _mic.abrir_permissoes_do_sistema(), esquerda)
	_preparar(_nota, 200, esquerda)
	_preparar(_detalhe, 30, esquerda)
	esquerda.add_child(HSeparator.new())
	_preparar(_afinar, 30, esquerda)
	var botoes := HBoxContainer.new()
	for i in 4:
		_botao(Button.new(), Afinador.CORDAS[i].nome, func(): _afinador.escolher_corda(i), botoes)
	_botao(Button.new(), "É esta corda", _afinador.confirmar, botoes)
	_afinador.escolher_corda(0)
	esquerda.add_child(botoes)

	_botao(_medir, "Medir o atraso (6 assobios, sem fone e sem tocar)", _sessao.medir, direita)
	_preparar(_atraso, 26, direita)
	direita.add_child(HSeparator.new())
	_preparar(_contagem, 26, direita)
	var copia := HBoxContainer.new()
	_botao(Button.new(), "Zerar", _zerar, copia)
	_botao(Button.new(), "Copiar resultado", _copiar, copia)
	direita.add_child(copia)
	_preparar(_diario, 24, direita)
	_contar()


func _coluna(pai: Control) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 14)
	pai.add_child(c)
	return c


func _texto(conteudo: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = conteudo
	l.add_theme_font_size_override("font_size", tamanho)
	return l


func _preparar(l: Label, tamanho: int, pai: Control) -> void:
	l.add_theme_font_size_override("font_size", tamanho)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pai.add_child(l)


func _botao(b: Button, conteudo: String, acao: Callable, pai: Control) -> void:
	b.text = conteudo
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(acao)
	pai.add_child(b)


func _process(_delta: float) -> void:
	var l := _mic.leitura
	if l.nota < 0:
		_nota.text = "-"
		_detalhe.text = "Volume %d dB. Toque uma nota." % l.volume_db
	else:
		_nota.text = Notas.nome(l.nota)
		_detalhe.text = "%.1f Hz, %+d cents, volume %d dB, certeza %d%%" % [l.hz, roundi(l.cents), l.volume_db, l.certeza * 100]
	_afinador.ler(l.hora, l.hz, l.duas)
	_mostrar_afinador()
	_medir.disabled = _sessao.medindo or _mic.estado != Microfone.Estado.OUVINDO
	if _sessao.medindo:
		_atraso.text = "Medindo, não toque: %d%%" % (_sessao.andamento() * 100)


func _mostrar_afinador() -> void:
	var a := _afinador
	var fala := ""
	match a.estado:
		Afinador.Estado.SILENCIO:
			fala = "toque a corda solta"
		Afinador.Estado.PERTO, Afinador.Estado.LONGE:
			fala = "%s a corda (%+d cents)" % ["estique" if a.mandou == Afinador.Girar.SUBIR else "afrouxe", roundi(a.cents)]
		Afinador.Estado.CERTO, Afinador.Estado.TUDO:
			fala = "certo"
		Afinador.Estado.OUTRA, Afinador.Estado.PARECE_VIZINHA, Afinador.Estado.PARECE_ESPERA:
			fala = "não gire nada. Parece outra corda"
		Afinador.Estado.TIQUINHO:
			fala = "gire só um pouco (%+d cents)" % roundi(a.cents)
		Afinador.Estado.TOQUE_VIZINHA, Afinador.Estado.VIZINHA_OK, Afinador.Estado.VIZINHA_FROUXA:
			fala = "pare de girar e toque a corda de baixo"
		Afinador.Estado.DUAS:
			fala = "duas cordas juntas"
		Afinador.Estado.PAROU:
			fala = "o som não mudou"
	_afinar.text = "Afinador, corda %s (%.1f Hz): %s" % [a.nome_da_corda(), a.hz_certo(), fala]


func _aconteceu(e: Dictionary) -> void:
	if e.tipo == "tocou":
		_toques[e.motivo] += 1
		_anotar("tocou %s (%s)" % [Notas.nome(e.nota), {"silencio": "do silêncio", "outra_nota": "trocou a nota", "arco": "arco novo"}[e.motivo]])
	else:
		_anotar("soltou %s, afinação %+d cents" % [Notas.nome(e.nota), roundi(e.cents)])
	_contar()


func _anotar(linha: String) -> void:
	_linhas.append(linha)
	_resumo.append(linha)
	if _linhas.size() > LINHAS:
		_linhas.remove_at(0)
	_diario.text = "\n".join(_linhas)


func _contar() -> void:
	_contagem.text = "Toques ouvidos: %d (arco novo na mesma nota: %d)" % [_toques.values().reduce(func(a, b): return a + b), _toques.arco]


func _zerar() -> void:
	_linhas.clear()
	_resumo.clear()
	_diario.text = ""
	for k in _toques:
		_toques[k] = 0
	_contar()


func _copiar() -> void:
	DisplayServer.clipboard_set("\n".join([
		"Violin Hero, teste do som", "Microfone: %s, %d Hz" % [_mic.nome_atual(), AudioServer.get_input_mix_rate()],
		"Saída: %s" % AudioServer.output_device, _atraso.text, _contagem.text, ""] + Array(_resumo.slice(-60))))


func _encher_lista() -> void:
	_lista.clear()
	var guardado := _mic.opcoes.microfone()
	for nome in _mic.listar():
		_lista.add_item(nome)
		if nome == _mic.nome_atual():
			_lista.select(_lista.item_count - 1)
	if not guardado.is_empty() and guardado != _mic.nome_atual():
		_anotar("o microfone guardado (%s) não está ligado" % guardado)


func _mostrar_situacao() -> void:
	var fala := _mic.texto_do_estado()
	if fala.is_empty():
		fala = "Ouvindo." if _mic.estado == Microfone.Estado.OUVINDO else "Ligando o microfone."
	_situacao.text = fala
	_permissao.visible = _mic.estado in [Microfone.Estado.NEGADO, Microfone.Estado.MUDO]
	_mostrar_atraso()


func _mostrar_atraso() -> void:
	var a := _mic.opcoes.atraso(_mic.chave_do_atraso())
	_atraso.text = "Atraso ainda não medido com este microfone e esta saída." if a < 0.0 else "Atraso guardado: %d ms" % roundi(a * 1000.0)


func _mediu(r: Dictionary) -> void:
	if r.ok:
		_atraso.text = "Atraso medido: %d ms (%d de 6 assobios)" % [roundi(r.atraso_s * 1000.0), r.ouvidos]
		return
	_atraso.text = {
		"nao_ouviu": "Ouvi só %d de 6 assobios. Aumente o volume, tire o fone ou encoste o fone no microfone." % r.ouvidos,
		"variou": "As medidas não bateram entre si. Tente de novo em silêncio.",
		"microfone": "O microfone parou durante a medida.",
		"nao_tocou": "O som não tocou.",
	}[r.motivo]
