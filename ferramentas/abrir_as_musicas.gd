extends SceneTree
## Abre todas as musicas numa janela e passa por cada uma, do comeco ao fim, desenhando tudo. Quem usa e o
## gerar_exe.sh, com os dados que foram para dentro do exe:
##   godot --main-pack ViolinHero.exe --audio-driver Dummy --script /caminho/ferramentas/abrir_as_musicas.gd
##
## Os testes nao desenham. Um erro no desenho so escreve uma linha no registro do Godot, mas no exe fecha
## o jogo. Este roteiro nao procura erro nenhum: quem le o registro e o gerar_exe.sh. Aqui ele so garante
## que chegou ao fim, com FIM na ultima linha.
##
## Nao toca nem ouve nada, e as opcoes de quem gera o exe ficam como estao: as daqui vao para um arquivo so
## deste roteiro, que sai no fim.

const FIM := "todas abriram"
const OPCOES := "user://abrir_as_musicas.cfg"
const ENTRE_QUADROS_S := 0.35
## Tempo para a tela de cada musica aparecer sozinha, como no jogo.
const SOZINHA_S := 1.0


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		return _parar("sem janela nada se desenha")
	# A janela so aceita telas depois do primeiro quadro.
	await process_frame
	var musicas := DirAccess.get_directories_at("res://musicas")
	if musicas.is_empty():
		return _parar("nao achei nenhuma musica")
	var jogo: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	jogo._opcoes = load("res://jogo/opcoes.gd").new(OPCOES)
	root.add_child(jogo)
	for musica in musicas:
		jogo._tocar("res://musicas/" + musica)
		await create_timer(SOZINHA_S).timeout
		print("%s: %d quadros" % [musica, await _passar(jogo._tela)])
	jogo.queue_free()
	await process_frame
	for arquivo in DirAccess.get_files_at("user://"):
		if arquivo.begins_with(OPCOES.get_file()):
			DirAccess.remove_absolute("user://" + arquivo)
	print(FIM)
	quit()


## A musica inteira, com os cinco resultados nas notas e a plateia nos tres niveis. Na primeira metade a nota
## tem o numero, e na outra o nome.
func _passar(tela: Control) -> int:
	# Sem microfone o jogo para a musica e avisa. Daqui em diante quem anda com ela e este roteiro.
	tela.set_process(false)
	tela._sem_microfone.hide()
	var resultados := [tela.Estado.ACERTOU, tela.Estado.AGUDO, tela.Estado.GRAVE, tela.Estado.SOLTOU_CEDO, tela.Estado.ERROU]
	var acaba: float = tela.musica.som.get_length()
	var quadros := 0
	while quadros * ENTRE_QUADROS_S < acaba:
		var segundo := quadros * ENTRE_QUADROS_S
		for i in tela.musica.notas.size():
			if tela._segundo_da_nota(i) < segundo:
				tela.juiz.estados[i] = resultados[i % resultados.size()]
		tela._esteira.com_nome = segundo > acaba / 2.0
		tela._nivel = floorf(3.0 * segundo / acaba)
		tela.mostrar(segundo)
		await RenderingServer.frame_post_draw
		quadros += 1
	return quadros


func _parar(motivo: String) -> void:
	printerr("ERROR: " + motivo)
	quit(1)
