extends RefCounted
## O projeto abre e segue as regras do repositorio.

const Conferidor := preload("res://testes/conferidor.gd")
const PASTAS: PackedStringArray = ["ajustes", "afinador", "desenho", "escolha_da_musica", "ferramentas", "jogo", "menu", "microfone", "musica_completa", "musicas", "testes", "tocar", "violinista"]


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
	for pasta in PASTAS:
		if not DirAccess.dir_exists_absolute("res://" + pasta):
			continue
		for arquivo in DirAccess.get_files_at("res://" + pasta):
			c.certo(regra.search(arquivo) != null, "nome fora do padrao: %s/%s" % [pasta, arquivo])
