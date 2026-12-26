extends SceneTree
## Roda todos os testes:
##   godot --headless --path . --script res://testes/rodar_testes.gd
## Para rodar so alguns, escreva parte do nome depois de "--":
##   godot --headless --path . --script res://testes/rodar_testes.gd -- altura
##
## Cada arquivo testes/teste_*.gd tem funcoes teste_*(c). Elas rodam ao mesmo tempo,
## entao uma nao pode depender da outra. As funcoes na_arvore_*(c, raiz) rodam uma de
## cada vez, com a janela do jogo, para testar telas.
##
## O que os testes guardam fica numa pasta so desta rodada, apagada no fim: duas rodadas lado a
## lado nao se atrapalham, e as opcoes do jogo de verdade ficam como estao. A que uma rodada derrubada
## no meio deixou sai na proxima, uma hora depois.
##
## Nenhum teste abre uma pagina do Windows de verdade: ela responde que nao abriu.

const Conferidor := preload("res://testes/conferidor.gd")
const Entrada := preload("res://microfone/entrada_do_computador.gd")
## Uma rodada leva perto de 1 minuto.
const VELHA_S := 3600
## So a pasta que tem este arquivo foi feita por uma rodada.
const MARCA := "rodada_de_testes"

var _casos: Array[Dictionary] = []
var _comeco_do_nome := ""


func _initialize() -> void:
	_por_a_pasta_da_rodada()
	Entrada.abre_paginas = false
	# A janela so aceita telas depois do primeiro quadro.
	await process_frame
	var comeco := Time.get_ticks_msec()
	var filtro := OS.get_cmdline_user_args()
	var problemas := 0
	for arquivo in DirAccess.get_files_at("res://testes"):
		if not (arquivo.begins_with("teste_") and arquivo.ends_with(".gd")):
			continue
		var roteiro: GDScript = load("res://testes/" + arquivo)
		if roteiro == null or not roteiro.can_instantiate():
			printerr("ERRO  %s nao abre" % arquivo)
			problemas += 1
			continue
		for metodo in roteiro.get_script_method_list():
			var nome: String = metodo.name
			var completo := arquivo.get_basename().trim_prefix("teste_") + " / " + nome.trim_prefix("teste_").trim_prefix("na_arvore_")
			if (nome.begins_with("teste_") or nome.begins_with("na_arvore_")) and (filtro.is_empty() or completo.contains(filtro[0])):
				_casos.append({"nome": completo, "metodo": nome, "objeto": roteiro.new(), "c": Conferidor.new(), "acabou": false})
	var grupo := WorkerThreadPool.add_group_task(_rodar, _casos.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for caso in _casos:
		if caso.metodo.begins_with("na_arvore_"):
			caso.objeto.call(caso.metodo, caso.c, root)
			caso.acabou = true
	for caso in _casos:
		var c: Conferidor = caso.c
		if not caso.acabou:
			c.falhas.append("o teste parou no meio por um erro no codigo")
		elif c.conferidas == 0:
			c.falhas.append("o teste nao conferiu nada")
		print(("ok    " if c.falhas.is_empty() else "FALHA ") + caso.nome)
		for n in c.notas:
			print("        " + n)
		for f in c.falhas:
			print("      > " + f)
		problemas += 0 if c.falhas.is_empty() else 1
	if _casos.is_empty():
		print("Nenhum teste encontrado.")
		problemas += 1
	print("\n%d testes, %d com problema, em %.1f s" % [_casos.size(), problemas, (Time.get_ticks_msec() - comeco) / 1000.0])
	_tirar_a_pasta(OS.get_user_data_dir())
	quit(1 if problemas > 0 else 0)


func _por_a_pasta_da_rodada() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	_comeco_do_nome = "%s testes " % ProjectSettings.get_setting("application/config/name")
	var numero := OS.get_process_id()
	ProjectSettings.set_setting("application/config/custom_user_dir_name", _comeco_do_nome + str(numero))
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir().get_base_dir())
	# Se ja existe, e de outra rodada, ou um atalho: usa o numero seguinte.
	while DirAccess.make_dir_absolute(OS.get_user_data_dir()) == ERR_ALREADY_EXISTS:
		numero += 1
		ProjectSettings.set_setting("application/config/custom_user_dir_name", _comeco_do_nome + str(numero))
	var marca := FileAccess.open(OS.get_user_data_dir().path_join(MARCA), FileAccess.WRITE)
	if marca:
		marca.close()
	_tirar_as_velhas(OS.get_user_data_dir().get_base_dir(), VELHA_S)


func _tirar_as_velhas(onde: String, idade_s: int) -> void:
	for vizinha in DirAccess.get_directories_at(onde):
		var qual := onde.path_join(vizinha)
		if qual != OS.get_user_data_dir() and Time.get_unix_time_from_system() - FileAccess.get_modified_time(qual) > idade_s:
			_tirar_a_pasta(qual)


## So apaga uma pasta feita por uma rodada: o nome inteiro, a marca, e nada de atalho. Tambem nao entra em
## pasta nenhuma dentro dela. Atalho la dentro fica como esta, e a pasta fica com ele.
func _tirar_a_pasta(qual: String) -> void:
	var numero := qual.get_file().trim_prefix(_comeco_do_nome)
	if qual.get_file() != _comeco_do_nome + str(numero.to_int()) or _e_atalho(qual):
		return
	var marca := qual.path_join(MARCA)
	if not FileAccess.file_exists(marca) or _e_atalho(marca):
		return
	for arquivo in DirAccess.get_files_at(qual):
		if not _e_atalho(qual.path_join(arquivo)):
			DirAccess.remove_absolute(qual.path_join(arquivo))
	DirAccess.remove_absolute(qual)


## No Windows, vale tambem para a juncao de pastas.
static func _e_atalho(caminho: String) -> bool:
	return DirAccess.open(caminho.get_base_dir()).is_link(caminho)


func _rodar(i: int) -> void:
	var caso: Dictionary = _casos[i]
	if caso.metodo.begins_with("na_arvore_"):
		return
	caso.objeto.call(caso.metodo, caso.c)
	caso.acabou = true
