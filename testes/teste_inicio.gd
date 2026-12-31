extends RefCounted
## O que a troca de telas espera de cada uma. Os testes rodam sem desenhar: o que so o desenho usa
## precisa ser pedido aqui, porque no jogo exportado um erro no desenho fecha o jogo.

const Conferidor := preload("res://testes/conferidor.gd")
const Inicio := preload("res://jogo/inicio.gd")
const OpcoesDoJogo := preload("res://jogo/opcoes.gd")
const ARQUIVO := "user://teste_inicio.cfg"


## Toda tela diz ate onde vai o cenario dela, para escurecer os lados numa janela larga.
func na_arvore_o_cenario_de_cada_tela(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Inicio = load("res://jogo/inicio.tscn").instantiate()
	jogo._opcoes = OpcoesDoJogo.new(ARQUIVO)
	raiz.add_child(jogo)
	var telas := {}
	var passeio := [["menu", func() -> void: pass], ["musicas", jogo._abrir.bind("jogar")], ["nota", jogo._antes_de_tocar.bind("res://musicas/estrelinha")],
			["fim", jogo._acabou.bind(80, "res://musicas/estrelinha")], ["afinador", jogo._abrir.bind("afinador")], ["opcoes", jogo._abrir_opcoes.bind(0)],
			["microfone", func() -> void: jogo._abrir_microfone()], ["opcoes", jogo._abrir_opcoes.bind(0)], ["medida", func() -> void: jogo._medir_o_atraso()]]
	for musica in ["estrelinha", "ode_a_alegria", "frere_jacques"]:
		passeio.append([musica, jogo._tocar.bind("res://musicas/" + musica)])
	for vai in passeio:
		vai[1].call()
		var x := jogo._cenario()
		c.certo(x.x <= 0.0 and x.y >= Inicio.QUADRO.x, "%s: cobre o quadro, de %.0f a %.0f" % [vai[0], x.x, x.y])
		telas[jogo._tela.get_script()] = true
	c.igual(telas.size(), 9, "todas as telas")
	jogo.free()
	DirAccess.remove_absolute(ARQUIVO)
