extends RefCounted
## O projeto abre e segue as regras do repositorio.

const Conferidor := preload("res://testes/conferidor.gd")
## So o texto e as licencas de fora tem outros nomes. As duas primeiras sao o exe de quem gera ele aqui.
const FORA: PackedStringArray = ["build", "builds", "docs", "licencas"]
## O computador poe sozinho, e o .gitignore ja deixa de fora.
const DO_SISTEMA: PackedStringArray = [".DS_Store", "Thumbs.db", "desktop.ini"]


func teste_tela_inicial_abre(c: Conferidor) -> void:
	var caminho: String = ProjectSettings.get_setting("application/run/main_scene")
	var cena: PackedScene = load(caminho)
	c.certo(cena != null, "a cena inicial nao carrega")
	if cena:
		var no := cena.instantiate()
		c.certo(no is Control, "a cena inicial deveria ser uma tela")
		no.free()


func teste_microfone_ligado_no_projeto(c: Conferidor) -> void:
	c.igual(ProjectSettings.get_setting("audio/driver/enable_input"), true, "entrada de audio do projeto")


func teste_nomes_em_snake_case_sem_acento(c: Conferidor) -> void:
	var vistas := PackedStringArray()
	for errado in _fora_do_padrao("res://", vistas):
		c.certo(false, "nome fora do padrao: " + errado)
	for pasta in ["antes_da_musica", "opcoes", "pausa", "perder", "tocar/som"]:
		c.certo(pasta in vistas, "nao olhou " + pasta)


func teste_acha_o_nome_errado_e_pula_o_do_sistema(c: Conferidor) -> void:
	var raiz := "user://nomes_%d" % OS.get_process_id()
	var arquivos := ["Solto.png", "docs/Fora.md", "certa/som.wav", "certa/Aço.png", "certa/dentro/Xis.gd", "Errada/certo.gd"]
	for do_sistema in DO_SISTEMA:
		arquivos.append("certa/dentro/" + do_sistema)
	for arquivo: String in arquivos:
		DirAccess.make_dir_recursive_absolute(raiz.path_join(arquivo).get_base_dir())
		FileAccess.open(raiz.path_join(arquivo), FileAccess.WRITE).close()
	var errados := _fora_do_padrao(raiz, PackedStringArray())
	errados.sort()
	c.igual(errados, ["Errada", "certa/Aço.png", "certa/dentro/Xis.gd"], "nomes errados")
	for arquivo: String in arquivos:
		DirAccess.remove_absolute(raiz.path_join(arquivo))
	for pasta in ["certa/dentro", "certa", "Errada", "docs", ""]:
		DirAccess.remove_absolute(raiz.path_join(pasta))
	c.certo(not DirAccess.dir_exists_absolute(raiz), "limpou")


## As pastas e os arquivos com nome errado. Nao olha os arquivos soltos na raiz. vistas: as pastas por onde passou.
static func _fora_do_padrao(raiz: String, vistas: PackedStringArray) -> Array[String]:
	var do_arquivo := RegEx.create_from_string("^[a-z0-9_]+(\\.[a-z0-9]+)+$")
	var da_pasta := RegEx.create_from_string("^[a-z0-9_]+$")
	var errados: Array[String] = []
	var faltam := Array(DirAccess.get_directories_at(raiz)).filter(func(p: String) -> bool: return not p in FORA and not p.begins_with("."))
	while not faltam.is_empty():
		var pasta: String = faltam.pop_back()
		vistas.append(pasta)
		if da_pasta.search(pasta.get_file()) == null:
			errados.append(pasta)
		for arquivo in DirAccess.get_files_at(raiz.path_join(pasta)):
			if not arquivo in DO_SISTEMA and do_arquivo.search(arquivo) == null:
				errados.append(pasta.path_join(arquivo))
		for dentro in DirAccess.get_directories_at(raiz.path_join(pasta)):
			faltam.append(pasta.path_join(dentro))
	return errados
