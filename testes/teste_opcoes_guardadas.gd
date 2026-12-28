extends RefCounted
## O que fica guardado entre uma abertura e outra: o texto dos arquivos, e o que acontece quando um deles
## esta cortado, estragado ou preso.

const Conferidor := preload("res://testes/conferidor.gd")
const DoJogo := preload("res://jogo/opcoes.gd")
const DoSom := preload("res://microfone/opcoes_do_som.gd")
## Os arquivos como os testes 1 a 17 ja deixaram no computador de quem joga. Nome, parte e chave nao mudam.
const JOGO := """[opcoes]

nota="nome"
susto="leve"
ultima_musica="ode_a_alegria"
falta_aquecer="nao"
"""
const SOM := """[microfone]

nome="Microfone (USB Ágil)"

[atraso]

chave_a=0.0625

[pulou]

chave_b=true

[saida]

por="caixa"

[violino]

%s=-20.5
"""


func teste_o_texto_dos_arquivos(c: Conferidor) -> void:
	var jogo := DoJogo.new(_vazio("texto_jogo"))
	c.igual([jogo.guardar_nota(DoJogo.Nota.NOME), jogo.guardar_susto(DoJogo.Susto.LEVE), jogo.guardar_ultima_musica("ode_a_alegria"), jogo.guardar_falta_aquecer(false)], [OK, OK, OK, OK], "guardou o do jogo")
	c.igual(_texto("texto_jogo"), JOGO, "arquivo do jogo")
	var som := DoSom.new(_vazio("texto_som"))
	c.igual([som.guardar_microfone("Microfone (USB Ágil)"), som.guardar_atraso("chave_a", 0.0625), som.guardar_que_pulou("chave_b"), som.guardar_usa_caixa(true), som.guardar_forca_do_violino("USB", -20.5)], [OK, OK, OK, OK, OK], "guardou o do som")
	c.igual(_texto("texto_som"), SOM % "USB".md5_text(), "arquivo do som")


func teste_le_os_arquivos_que_ja_existem(c: Conferidor) -> void:
	_por("velho_jogo", JOGO)
	var jogo := DoJogo.new(_arquivo("velho_jogo"))
	c.igual([jogo.nota(), jogo.susto(), jogo.ultima_musica(), jogo.falta_aquecer(), jogo.escolheu_a_nota(), jogo.escolheu_o_susto()], [DoJogo.Nota.NOME, DoJogo.Susto.LEVE, "ode_a_alegria", false, true, true], "do jogo")
	_por("velho_som", SOM % "USB".md5_text())
	var som := DoSom.new(_arquivo("velho_som"))
	c.igual([som.microfone(), som.atraso("chave_a"), som.pulou("chave_b"), som.usa_caixa(), som.sabe_a_saida(), som.forca_do_violino("USB")], ["Microfone (USB Ágil)", 0.0625, true, true, true, -20.5], "do som")
	c.igual(_texto("velho_som"), SOM % "USB".md5_text(), "ler nao muda o arquivo")


## Duas partes do jogo escrevem no mesmo arquivo, cada uma com a sua copia.
func teste_cada_uma_muda_so_a_sua_linha(c: Conferidor) -> void:
	_por("linha", "[microfone]\n\nnome=\"USB\"\n\n[de_outra_versao]\n\nchave=7\n")
	var uma := DoSom.new(_arquivo("linha"))
	var outra := DoSom.new(_arquivo("linha"))
	uma.guardar_atraso("a", 0.05)
	outra.guardar_microfone("Outro")
	uma.guardar_usa_caixa(false)
	c.igual(_texto("linha"), "[microfone]\n\nnome=\"Outro\"\n\n[de_outra_versao]\n\nchave=7\n\n[atraso]\n\na=0.05\n\n[saida]\n\npor=\"fone\"\n", "as tres juntas, e a linha que o jogo nao conhece")
	c.igual([uma.microfone(), outra.atraso("a")], ["USB", -1.0], "a copia de cada uma so muda com o que ela guarda")


func teste_do_cortado_vale_o_que_se_le(c: Conferidor) -> void:
	_por("cortado_ler", "[opcoes]\n\nnota=\"nome\"\nsusto=\"le")
	var jogo := DoJogo.new(_arquivo("cortado_ler"))
	c.igual([jogo.nota(), jogo.escolheu_a_nota(), jogo.escolheu_o_susto()], [DoJogo.Nota.NOME, true, false], "so a nota")


## O lugar do arquivo esta tomado: nao da para ler nem para gravar.
func teste_sem_gravar_vale_a_memoria(c: Conferidor) -> void:
	DirAccess.make_dir_recursive_absolute(_arquivo("tomado").path_join("dentro"))
	var jogo := DoJogo.new(_arquivo("tomado"))
	c.certo(jogo.guardar_susto(DoJogo.Susto.SEM) != OK, "diz que nao guardou")
	c.igual(jogo.susto(), DoJogo.Susto.SEM, "vale ate fechar o jogo")
	DirAccess.remove_absolute(_arquivo("tomado").path_join("dentro"))
	DirAccess.remove_absolute(_arquivo("tomado"))


static func _arquivo(nome: String) -> String:
	return "user://guardadas_%s.cfg" % nome


static func _vazio(nome: String) -> String:
	for fim in ["", ".novo", ".antes"]:
		DirAccess.remove_absolute(_arquivo(nome) + fim)
	return _arquivo(nome)


static func _por(nome: String, texto: String, fim := "") -> void:
	var f := FileAccess.open(_arquivo(nome) + fim, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


static func _texto(nome: String, fim := "") -> String:
	return FileAccess.get_file_as_string(_arquivo(nome) + fim)
