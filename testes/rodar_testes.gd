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
## no meio deixou sai na proxima, uma hora depois. A de uma rodada que so esta parada fica, porque o
## computador dormiu ou alguem parou no depurador.
##
## Erro de codigo no teste, ou no jogo que ele chama, e falha, mesmo que o resto do teste passe. Um teste
## nao usa await: a lista nao espera, e o que vem depois ficaria sem conferir.
##
## Nenhum teste abre uma pagina do Windows de verdade: ela responde que nao abriu.

const Conferidor := preload("res://testes/conferidor.gd")
const Ouvinte := preload("res://testes/ouvinte_de_erros.gd")
const Entrada := preload("res://microfone/entrada_do_computador.gd")
## Uma rodada leva perto de 1 minuto.
const VELHA_S := 3600
## So a pasta que tem este arquivo foi feita por uma rodada.
const MARCA := "rodada_de_testes"

var _casos: Array[Dictionary] = []
var _ouvinte := Ouvinte.new()
var _comeco_do_nome := ""
## Aberta ate o fim da rodada. No Windows, arquivo aberto nao se apaga.
var _marca: FileAccess
var _chegou_ao_fim := false


func _initialize() -> void:
	OS.add_logger(_ouvinte)
	_por_a_pasta_da_rodada()
	Entrada.abre_paginas = false
	# A janela so aceita telas depois do primeiro quadro.
	await process_frame
	var comeco := Time.get_ticks_msec()
	var filtro := OS.get_cmdline_user_args()
	var problemas := 0
	var pulados := 0
	for arquivo in DirAccess.get_files_at("res://testes"):
		if not (arquivo.begins_with("teste_") and arquivo.ends_with(".gd")):
			continue
		var do_arquivo := Conferidor.new()
		_ouvinte.comecar(do_arquivo)
		var roteiro: GDScript = load("res://testes/" + arquivo)
		_ouvinte.acabar()
		if roteiro != null and _usa_await(roteiro.source_code):
			do_arquivo.falhas.append("usa await, e a lista nao espera: o que vem depois nao e conferido")
		var abre := roteiro != null and roteiro.can_instantiate()
		if not abre:
			do_arquivo.falhas.insert(0, "o arquivo nao abre, e nenhum teste dele rodou")
		if not do_arquivo.falhas.is_empty():
			_casos.append({"nome": arquivo, "metodo": "", "objeto": null, "c": do_arquivo})
		if not abre:
			continue
		for metodo in roteiro.get_script_method_list():
			var nome: String = metodo.name
			var completo := arquivo.get_basename().trim_prefix("teste_") + " / " + nome.trim_prefix("teste_").trim_prefix("na_arvore_")
			if (nome.begins_with("teste_") or nome.begins_with("na_arvore_")) and (filtro.is_empty() or completo.contains(filtro[0])):
				_casos.append({"nome": completo, "metodo": nome, "objeto": roteiro.new(), "c": Conferidor.new()})
	var grupo := WorkerThreadPool.add_group_task(_rodar, _casos.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for caso in _casos:
		if caso.metodo.begins_with("na_arvore_"):
			_chamar(caso, [caso.c, root])
	# Soltar o teste tambem pode quebrar, e a falha e dele.
	for caso in _casos:
		_ouvinte.comecar(caso.c)
		caso.objeto = null
		_ouvinte.acabar()
	# O que os testes deixaram para o quadro seguinte tambem pode quebrar.
	await process_frame
	if not _ouvinte.soltos.falhas.is_empty():
		_casos.append({"nome": "fora de um teste", "metodo": "", "objeto": null, "c": _ouvinte.soltos})
	for caso in _casos:
		var c: Conferidor = caso.c
		if c.conferidas == 0 and c.pulou.is_empty() and c.falhas.is_empty():
			c.falhas.append("o teste nao conferiu nada")
		print(("FALHA " if not c.falhas.is_empty() else "ok    " if c.pulou.is_empty() else "PULOU ") + caso.nome)
		if not c.pulou.is_empty():
			print("        " + c.pulou)
			pulados += 1 if c.falhas.is_empty() else 0
		for n in c.notas:
			print("        " + n)
		for f in c.falhas:
			print("      > " + f)
		problemas += 0 if c.falhas.is_empty() else 1
	if _casos.is_empty():
		print("Nenhum teste encontrado.")
		problemas += 1
	print("\n%d testes, %d com problema, %sem %.1f s" % [_casos.size(), problemas, "%d pulado%s, " % [pulados, "s" if pulados > 1 else ""] if pulados > 0 else "", (Time.get_ticks_msec() - comeco) / 1000.0])
	if _marca:
		_marca.close()
	_tirar_a_pasta(OS.get_user_data_dir())
	_ouvinte.soltos = Conferidor.new()
	_chegou_ao_fim = true
	quit(1 if problemas > 0 else 0)


## O jogo tambem pode quebrar enquanto fecha as telas que um teste deixou abertas. Aqui elas ja fecharam.
func _finalize() -> void:
	OS.remove_logger(_ouvinte)
	if not _chegou_ao_fim:
		print("\nFALHA a lista nao chegou ao fim: algum teste fechou o jogo no meio")
		quit(1)
	if not _ouvinte.soltos.falhas.is_empty():
		print("\nFALHA ao fechar, depois de todos os testes")
		for f in _ouvinte.soltos.falhas:
			print("      > " + f)
		quit(1)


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
	_marca = FileAccess.open(OS.get_user_data_dir().path_join(MARCA), FileAccess.WRITE)
	if _marca:
		_marca.store_string(str(OS.get_process_id()))
		_marca.flush()
	_tirar_as_velhas(OS.get_user_data_dir().get_base_dir(), VELHA_S)


func _tirar_as_velhas(onde: String, idade_s: int) -> void:
	for vizinha in DirAccess.get_directories_at(onde):
		var qual := onde.path_join(vizinha)
		if qual != OS.get_user_data_dir() and Time.get_unix_time_from_system() - FileAccess.get_modified_time(qual) > idade_s and not _ainda_roda(qual):
			_tirar_a_pasta(qual)


## A rodada dona da pasta pode estar parada ha horas. No Windows, quem responde e a marca, que nao se apaga.
static func _ainda_roda(qual: String) -> bool:
	var dona := FileAccess.get_file_as_string(qual.path_join(MARCA)).to_int()
	return dona > 0 and OS.get_name() != "Windows" and OS.execute("kill", ["-0", str(dona)], [], true) == 0


## So apaga uma pasta feita por uma rodada: o nome inteiro, a marca, e nada de atalho. Tambem nao entra em
## pasta nenhuma dentro dela. Atalho la dentro fica como esta, e a pasta fica com ele.
func _tirar_a_pasta(qual: String) -> void:
	var numero := qual.get_file().trim_prefix(_comeco_do_nome)
	if qual.get_file() != _comeco_do_nome + str(numero.to_int()) or _e_atalho(qual):
		return
	var marca := qual.path_join(MARCA)
	if not FileAccess.file_exists(marca) or _e_atalho(marca) or DirAccess.remove_absolute(marca) != OK:
		return
	for arquivo in DirAccess.get_files_at(qual):
		if not _e_atalho(qual.path_join(arquivo)):
			DirAccess.remove_absolute(qual.path_join(arquivo))
	DirAccess.remove_absolute(qual)


## No Windows, vale tambem para a juncao de pastas.
static func _e_atalho(caminho: String) -> bool:
	return DirAccess.open(caminho.get_base_dir()).is_link(caminho)


## Fora dos textos e dos comentarios. Pega o await numa funcao de apoio do arquivo, que o Godot nao acusa.
static func _usa_await(codigo: String) -> bool:
	var texto_ou_comentario := RegEx.create_from_string("(?s)\"\"\"(\\\\.|[^\\\\])*?\"\"\"|'''(\\\\.|[^\\\\])*?'''|\"(\\\\.|[^\"\\\\])*\"|'(\\\\.|[^'\\\\])*'|#[^\n]*")
	return RegEx.create_from_string("\\bawait\\b").search(texto_ou_comentario.sub(codigo, "", true)) != null


func _rodar(i: int) -> void:
	var caso: Dictionary = _casos[i]
	if caso.metodo.begins_with("teste_"):
		_chamar(caso, [caso.c])


## Fora da lista: se o teste pede outros argumentos, o erro para esta funcao, e nao a rodada inteira.
func _chamar(caso: Dictionary, com: Array) -> void:
	_ouvinte.comecar(caso.c)
	# Nao tirar: guardar o que voltou faz o Godot acusar o teste que parou num await que veio de outro arquivo.
	var _voltou: Variant = caso.objeto.callv(caso.metodo, com)
	_ouvinte.acabar()
