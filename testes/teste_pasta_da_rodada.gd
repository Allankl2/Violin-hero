extends RefCounted
## A limpeza das pastas que os testes criam nunca apaga nada de fora. Tudo aqui dentro de uma pasta temporaria.

const Conferidor := preload("res://testes/conferidor.gd")
const NOME := "Violin Hero testes %d"
const MARCA := "rodada_de_testes"


## Sem atalho no sistema nao ha o que conferir. O Wine 9.0 nao faz nenhum.
func na_arvore_a_limpeza_nao_segue_atalho(c: Conferidor, raiz: Window) -> void:
	var limpeza := raiz.get_tree()
	var temporaria := DirAccess.create_temp("limpeza")
	var aqui := temporaria.get_current_dir()
	var fora := aqui.path_join("fora")
	_criar(fora, ["dele.txt", MARCA])
	var atalho := aqui.path_join(NOME % 1)
	if not _atalho(fora, atalho):
		c.pular("este sistema nao cria atalho de pasta")
		return
	var fica := func(texto: String) -> void:
		c.igual(DirAccess.get_files_at(fora), PackedStringArray(["dele.txt", MARCA]), texto + ": o de fora continua la")

	c.certo(temporaria.is_link(atalho), "fez o atalho")
	limpeza._tirar_a_pasta(atalho)
	fica.call("a pasta da rodada e um atalho")

	var com_atalho := aqui.path_join(NOME % 2)
	_criar(com_atalho, ["solto.cfg", MARCA])
	_atalho(fora, com_atalho.path_join("pasta"))
	c.certo(temporaria.is_link(com_atalho.path_join("pasta")), "fez o atalho de dentro")
	# No Windows, o atalho de arquivo pede permissao de administrador. Sem ela, este fica de fora.
	temporaria.create_link(fora.path_join("dele.txt"), com_atalho.path_join("arquivo.txt"))
	limpeza._tirar_a_pasta(com_atalho)
	fica.call("atalhos dentro da rodada")
	c.igual([FileAccess.file_exists(com_atalho.path_join("solto.cfg")), temporaria.is_link(com_atalho.path_join("pasta"))], [false, true], "tira o solto, e o atalho fica")
	limpeza._tirar_as_velhas(aqui, -1)
	fica.call("a limpeza inteira")


func na_arvore_a_limpeza_so_tira_o_de_uma_rodada(c: Conferidor, raiz: Window) -> void:
	var limpeza := raiz.get_tree()
	var temporaria := DirAccess.create_temp("limpeza")
	var aqui := temporaria.get_current_dir()
	var de_alguem := aqui.path_join(NOME % 3)
	_criar(de_alguem, ["dele.txt"])
	limpeza._tirar_a_pasta(de_alguem)
	c.certo(FileAccess.file_exists(de_alguem.path_join("dele.txt")), "sem a marca, nao foi uma rodada que fez")
	for nome in [NOME % 4 + " copia", "Outro testes 4"]:
		_criar(aqui.path_join(nome), ["dele.txt", MARCA])
		limpeza._tirar_a_pasta(aqui.path_join(nome))
		c.certo(FileAccess.file_exists(aqui.path_join(nome).path_join("dele.txt")), "nome parecido: " + nome)

	# Parada ha horas: a dona ainda roda. Aqui, a dona e esta rodada, que segura a marca aberta.
	_criar(aqui.path_join(NOME % 6), ["solto.cfg"])
	var marca := FileAccess.open(aqui.path_join(NOME % 6).path_join(MARCA), FileAccess.WRITE)
	marca.store_string(str(OS.get_process_id()))
	marca.flush()
	_criar(aqui.path_join(NOME % 5), ["solto.cfg", MARCA])
	limpeza._tirar_as_velhas(aqui, 3600)
	c.certo(DirAccess.dir_exists_absolute(aqui.path_join(NOME % 5)), "a nova fica")
	limpeza._tirar_as_velhas(aqui, -1)
	c.certo(not DirAccess.dir_exists_absolute(aqui.path_join(NOME % 5)), "a velha sai")
	c.igual(DirAccess.get_files_at(aqui.path_join(NOME % 6)), PackedStringArray([MARCA, "solto.cfg"]), "a parada fica inteira")
	# Nenhum computador chega a este numero de processo.
	marca.seek(0)
	marca.store_string("999999999")
	marca.close()
	limpeza._tirar_as_velhas(aqui, -1)
	c.certo(not DirAccess.dir_exists_absolute(aqui.path_join(NOME % 6)), "a dona acabou: sai")


func _criar(pasta: String, arquivos: Array) -> void:
	DirAccess.make_dir_absolute(pasta)
	for nome in arquivos:
		FileAccess.open(pasta.path_join(nome), FileAccess.WRITE).close()


## Diz se apareceu alguma coisa. No Windows, sem permissao de administrador, so da para fazer juncao.
func _atalho(para: String, onde: String) -> bool:
	var pasta := DirAccess.open(onde.get_base_dir())
	if pasta.create_link(para, onde) != OK:
		OS.execute("cmd", ["/c", "mklink", "/J", onde.replace("/", "\\"), para.replace("/", "\\")])
	return pasta.is_link(onde) or pasta.dir_exists(onde) or pasta.file_exists(onde)
