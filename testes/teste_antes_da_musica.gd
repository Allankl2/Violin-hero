extends RefCounted
## Antes da primeira musica, a pessoa escolhe a nota e o susto. Em toda musica, conta 1, 2, 3, 4.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Letra := preload("res://desenho/letra.gd")
const Trava := preload("res://desenho/trava_de_clique.gd")
const Tela := preload("res://antes_da_musica/escolha_da_nota.gd")
const Menu := preload("res://menu/menu.gd")
const Tocar := preload("res://tocar/tela_de_tocar.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Opcoes := preload("res://jogo/opcoes.gd")
const Nota := Opcoes.Nota
const Susto := Opcoes.Susto
const Linha := Tela.Linha
const ARQUIVO := "user://teste_antes.cfg"
const MUSICAS: PackedStringArray = ["estrelinha", "frere_jacques", "ode_a_alegria"]


func teste_pecas_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Tela.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Tela.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


func na_arvore_so_na_primeira_vez(c: Conferidor, raiz: Window) -> void:
	var jogo := _abrir_na_escolha_da_musica(raiz)
	Teclado.tecla(raiz, KEY_ENTER)
	Teclado.tecla(raiz, KEY_ENTER)
	var tela: Tela = jogo._tela
	c.igual([tela._nota, tela._susto, tela._linha], [Nota.NUMERO, Susto.COMPLETO, Linha.NOTA], "o segundo Enter de um duplo nao passa, e abre ja marcado")
	_soltar(tela)
	for qual in [KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_ENTER]:
		Teclado.tecla(raiz, qual)
	var tocar: Tocar = jogo._tela
	c.igual([tocar.com_nome, tocar.placar.susto, tocar.pasta_da_musica], [true, Susto.LEVE, "res://musicas/estrelinha"], "Enter toca de qualquer linha, com o que foi escolhido")
	var guardadas := Opcoes.new(ARQUIVO)
	c.igual([guardadas.nota(), guardadas.susto()], [Nota.NOME, Susto.LEVE], "guardado")
	jogo._antes_de_tocar("res://musicas/estrelinha")
	c.certo(jogo._tela is Tocar, "nao pergunta outra vez")
	jogo.free()


## Quem so escolheu uma das duas em Opcoes ainda ve a tela, com ela marcada. Esc volta ao menu sem
## guardar nada.
func na_arvore_esc_nao_guarda(c: Conferidor, raiz: Window) -> void:
	var jogo := _abrir_na_escolha_da_musica(raiz)
	jogo._opcoes.guardar_nota(Nota.NOME)
	Teclado.tecla(raiz, KEY_ENTER)
	var tela: Tela = jogo._tela
	c.igual([tela._nota, tela._notas[1].marcado.visible], [Nota.NOME, true], "marcada")
	_soltar(tela)
	Teclado.tecla(raiz, KEY_LEFT)
	Teclado.tecla(raiz, KEY_ESCAPE)
	c.certo(jogo._tela is Menu, "volta ao menu")
	var guardadas := Opcoes.new(ARQUIVO)
	c.igual([guardadas.nota(), guardadas.escolheu_o_susto()], [Nota.NOME, false], "nada mudou")
	jogo.free()


func na_arvore_setas_e_mouse(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var tocou := [0]
	tela.tocar.connect(func(): tocou[0] += 1)
	for passo in [
		[KEY_LEFT, Nota.NUMERO, Susto.COMPLETO, Linha.NOTA], [KEY_RIGHT, Nota.NOME, Susto.COMPLETO, Linha.NOTA], [KEY_RIGHT, Nota.NOME, Susto.COMPLETO, Linha.NOTA],
		[KEY_UP, Nota.NOME, Susto.COMPLETO, Linha.NOTA], [KEY_DOWN, Nota.NOME, Susto.COMPLETO, Linha.SUSTO], [KEY_RIGHT, Nota.NOME, Susto.LEVE, Linha.SUSTO],
		[KEY_RIGHT, Nota.NOME, Susto.SEM, Linha.SUSTO], [KEY_RIGHT, Nota.NOME, Susto.SEM, Linha.SUSTO], [KEY_DOWN, Nota.NOME, Susto.SEM, Linha.TOCAR],
		[KEY_LEFT, Nota.NOME, Susto.SEM, Linha.TOCAR], [KEY_DOWN, Nota.NOME, Susto.SEM, Linha.TOCAR], [KEY_UP, Nota.NOME, Susto.SEM, Linha.SUSTO],
	]:
		Teclado.tecla(raiz, passo[0])
		_confere(c, tela, passo[1], passo[2], passo[3], OS.get_keycode_string(passo[0]))
	for i in 2:
		Teclado.clique(raiz, Tela.NOTA.get_center() + Vector2(Tela.ENTRE_NOTAS * i, 0))
		_confere(c, tela, i as Nota, Susto.SEM, Linha.NOTA, "clique na nota %d" % i)
	for i in 3:
		Teclado.clique(raiz, Tela.SUSTO.get_center() + Vector2(Tela.ENTRE_SUSTOS * i, 0))
		_confere(c, tela, Nota.NOME, i as Susto, Linha.SUSTO, "clique no susto %d" % i)
		c.certo(tela._explica.position.x + Letra.largura(tela._explica.texto, tela._explica.tamanho) < Tela.TOCAR.position.x - 30.0, "a explicacao nao encosta em Tocar: " + tela._explica.texto)
	c.igual(tocou[0], 0, "marcar nao toca")
	Teclado.clique(raiz, Tela.TOCAR.get_center())
	c.igual([tocou[0], Opcoes.new(ARQUIVO).susto()], [1, Susto.SEM], "clique em Tocar")
	tela.free()


## Um numero por tempo, ate a primeira nota. O 1 vem com 4 tempos inteiros em toda musica.
func na_arvore_conta_ate_quatro(c: Conferidor, raiz: Window) -> void:
	for musica in MUSICAS:
		var tela := _abrir_a_musica(raiz, musica)
		var b: float = tela.musica.batida_s()
		c.certo(tela.musica.comeco_s >= 4.0 * b, musica + ": cabem 4 tempos antes da primeira nota")
		for caso in [[-4.1, ""], [-4.0, "1"], [-3.1, "1"], [-2.9, "2"], [-2.0, "3"], [-0.9, "4"], [-0.05, "4"], [0.0, ""], [2.0, ""]]:
			tela.mostrar(tela.musica.comeco_s + caso[0] * b + 1e-5)
			c.igual(tela._contagem._numero.texto if tela._contagem.visible else "", caso[1], "%s, tempo %.2f" % [musica, caso[0]])
		_fechar(tela)


## Parou na contagem: ela some, e a volta conta 3, 2, 1 sozinha ate a primeira nota.
func na_arvore_pausa_na_contagem(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir_a_musica(raiz, "estrelinha")
	tela.comecar()
	tela._process(0.016)
	var s: float = tela.musica.comeco_s - 2.5 * tela.musica.batida_s()
	tela._relogio._zero = Tocar._agora() - s
	tela.mostrar(s)
	tela._na_tela = s
	c.certo(tela._contagem.visible, "contando")
	tela._pausar_e_perguntar()
	tela._process(0.016)
	c.certo(tela._pausa.visible and not tela._contagem.visible, "na pausa")
	tela._continuar_da_pausa()
	for falta in [2.5, 0.3, 0.05]:
		tela._acaba_a_volta = Tocar._agora() + falta * tela.musica.batida_s()
		tela._process(0.016)
		c.certo(tela._volta.visible and not tela._contagem.visible, "so uma contagem, faltando %.2f" % falta)
	_fechar(tela)


func _confere(c: Conferidor, tela: Tela, nota: Nota, susto: Susto, linha: Linha, quando: String) -> void:
	c.igual([tela._nota, tela._susto, tela._linha], [nota, susto, linha], quando)
	for i in 2:
		c.igual([tela._notas[i].marcado.visible, tela._notas[i].normal.visible], [i == nota, i != nota], quando + ": cartao da nota")
	for i in 3:
		c.igual([tela._sustos[i].marcado.visible, tela._aneis[i].visible], [i == susto, i == linha], quando + ": susto e anel")
	c.certo(tela._explica.texto.begins_with(tela._sustos[susto].letra.texto), quando + ": a explicacao")


func _abrir(raiz: Window) -> Tela:
	DirAccess.remove_absolute(ARQUIVO)
	var tela: Tela = load("res://antes_da_musica/escolha_da_nota.tscn").instantiate()
	tela.opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(tela)
	_soltar(tela)
	return tela


func _abrir_na_escolha_da_musica(raiz: Window) -> Control:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = Opcoes.new(ARQUIVO)
	raiz.add_child(jogo)
	Teclado.tecla(raiz, KEY_ENTER)
	return jogo


func _soltar(tela: Control) -> void:
	for filho in tela.get_children():
		if filho is Trava:
			filho.aberta_ha = 1.0


func _abrir_a_musica(raiz: Window, musica: String) -> Tocar:
	var tela: Tocar = load("res://tocar/tela_de_tocar.tscn").instantiate()
	tela.pasta_da_musica = "res://musicas/" + musica
	tela.microfone = Microfone.new()
	tela.microfone.estado = Microfone.Estado.OUVINDO
	raiz.add_child(tela)
	tela.set_process(false)
	return tela


func _fechar(tela: Tocar) -> void:
	tela.microfone.free()
	tela.free()
