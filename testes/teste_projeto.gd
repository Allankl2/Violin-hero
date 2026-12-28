extends RefCounted
## O projeto abre e segue as regras do repositorio.

const Conferidor := preload("res://testes/conferidor.gd")
## So o texto e as licencas de fora tem outros nomes. As duas primeiras sao o exe de quem gera ele aqui.
const FORA: PackedStringArray = ["build", "builds", "docs", "licencas"]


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
	var regra := RegEx.create_from_string("^[a-z0-9_]+(\\.[a-z0-9]+)+$")
	var regra_da_pasta := RegEx.create_from_string("^[a-z0-9_]+$")
	var vistas := PackedStringArray()
	var faltam := Array(DirAccess.get_directories_at("res://")).filter(func(p: String) -> bool: return not p in FORA and not p.begins_with("."))
	while not faltam.is_empty():
		var pasta: String = faltam.pop_back()
		vistas.append(pasta)
		c.certo(regra_da_pasta.search(pasta.get_file()) != null, "pasta fora do padrao: " + pasta)
		for arquivo in DirAccess.get_files_at("res://" + pasta):
			c.certo(regra.search(arquivo) != null, "nome fora do padrao: %s/%s" % [pasta, arquivo])
		for dentro in DirAccess.get_directories_at("res://" + pasta):
			faltam.append(pasta.path_join(dentro))
	for pasta in ["antes_da_musica", "opcoes", "pausa", "perder", "tocar/som"]:
		c.certo(pasta in vistas, "nao olhou " + pasta)
