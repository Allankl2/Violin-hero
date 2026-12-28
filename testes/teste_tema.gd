extends RefCounted
## O tema do jogo: em que telas toca, e o silencio antes de o microfone ouvir.
## Tudo na arvore: a hora em que ele parou vale para o jogo todo, e os outros testes rodam lado a lado.

const Conferidor := preload("res://testes/conferidor.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Inicio := preload("res://jogo/inicio.gd")
const Margens := preload("res://ajustes/margens.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const OpcoesDoJogo := preload("res://jogo/opcoes.gd")
const Estado := Microfone.Estado
const ESTRELINHA := "res://musicas/estrelinha"
const ARQUIVO := "user://teste_tema.cfg"


## Um passeio por todas as telas. Onde alguem ouve o microfone, o tema esta calado, e so ai.
func na_arvore_cala_em_toda_tela_que_ouve(c: Conferidor, raiz: Window) -> void:
	DirAccess.remove_absolute(ARQUIVO)
	var jogo: Inicio = load("res://jogo/inicio.tscn").instantiate()
	jogo._opcoes = OpcoesDoJogo.new(ARQUIVO)
	raiz.add_child(jogo)
	var telas := {}
	for vai in [["menu", func() -> void: pass], ["musicas", jogo._abrir.bind("jogar")], ["nota", jogo._antes_de_tocar.bind(ESTRELINHA)], ["tocar", jogo._tocar.bind(ESTRELINHA)],
			["fim", jogo._acabou.bind(80, ESTRELINHA)], ["de novo", func() -> void: jogo._tela.de_novo.emit()], ["menu", jogo._voltar_ao_menu], ["afinador", jogo._abrir.bind("afinador")],
			["menu", func() -> void: jogo._tela.saiu.emit()], ["opcoes", jogo._abrir.bind("opcoes")], ["microfone", func() -> void: jogo._tela.abriu_o_microfone.emit()],
			["opcoes", func() -> void: jogo._tela.saiu.emit()], ["medida", func() -> void: jogo._tela.abriu_o_atraso.emit()], ["opcoes", func() -> void: jogo._tela.saiu.emit()],
			["menu", func() -> void: jogo._tela.saiu.emit()]]:
		vai[1].call()
		var ouve: bool = jogo._tela.get("microfone") != null
		c.igual(jogo._tema.playing and not jogo._tema.stream_paused, not ouve, "tema em " + vai[0])
		telas[jogo._tela.get_script()] = ouve
	c.igual([telas.size(), telas.values().count(true)], [9, 5], "telas do jogo, e as que ouvem")
	jogo.free()
	c.igual(Microfone._calou_us, -1, "fechou o jogo")
	DirAccess.remove_absolute(ARQUIVO)


## Entre telas paradas ele segue. Depois de uma que ouve, continua de onde parou.
func na_arvore_nao_recomeca(c: Conferidor, raiz: Window) -> void:
	var jogo: Inicio = load("res://jogo/inicio.tscn").instantiate()
	raiz.add_child(jogo)
	c.certo(jogo._tema.stream.loop, "repete")
	c.igual(jogo._tema.volume_db, Margens.MUSICA_DB, "volume das musicas de tocar")
	jogo._tema.seek(20.0)
	OS.delay_msec(60)
	for vai in [jogo._abrir.bind("jogar"), jogo._voltar_ao_menu, jogo._abrir.bind("afinador"), jogo.abrir_menu.bind("afinador")]:
		vai.call()
		OS.delay_msec(60)
		c.perto(jogo._tema.get_playback_position(), 20.5, 0.5, "onde ele esta")
	jogo.free()


## O resto do tema ainda soa na sala. Quem liga nessa hora parece estar abrindo, e nao ouve nada.
func na_arvore_o_microfone_espera_o_silencio(c: Conferidor, _raiz: Window) -> void:
	for caso in [[false, false], [true, false], [true, true]]:
		var calou: bool = caso[0]
		var medido: bool = caso[1]
		var m := Microfone.new()
		m.entrada = Falsa.new()
		m.opcoes = Opcoes.new(ARQUIVO)
		m._lista = m.entrada.listar()
		if medido:
			m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.1)
		if calou:
			Microfone.o_jogo_calou()
		var de := Time.get_ticks_usec()
		m.ligar()
		m.entrada.passar(0.1, _tom(0.1))
		m._process(0.016)
		if calou:
			c.igual([m.estado, m.abriu(), m.leitura.nota, m.nivel()], [Estado.LIGANDO, false, -1, 0.0], "o resto do tema")
			c.perto((m._surdo_ate_us - de) / 1e6, Microfone.SALA_S + (0.1 if medido else Microfone.CALA_SEM_MEDIR_S), 0.05, "espera, medido: %s" % medido)
			while Time.get_ticks_usec() < m._surdo_ate_us:
				OS.delay_msec(5)
			m.entrada.passar(0.1, _tom(0.1))
			m._process(0.016)
		c.igual([m.estado, m.abriu()], [Estado.OUVINDO, true], "com o silencio, calou: %s" % calou)
		m.desligar()
		m.free()
		DirAccess.remove_absolute(ARQUIVO)
	# Bem depois, nada muda.
	Microfone._calou_us = Time.get_ticks_usec() - Microfone.CALOU_HA_POUCO_US - 1
	var depois := Microfone.new()
	c.igual(depois._ate_o_silencio(), 0, "calou ha tempo")
	depois.free()
	Microfone.esquecer_que_calou()


static func _tom(segundos: float) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(int(segundos * 44100))
	for i in x.size():
		x[i] = 0.2 * sin(i * TAU * 440.0 / 44100.0)
	return x
