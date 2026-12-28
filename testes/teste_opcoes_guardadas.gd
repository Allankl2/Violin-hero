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


func teste_guarda_a_copia_de_antes(c: Conferidor) -> void:
	var jogo := DoJogo.new(_vazio("antes"))
	jogo.guardar_nota(DoJogo.Nota.NOME)
	jogo.guardar_susto(DoJogo.Susto.LEVE)
	c.igual(_texto("antes", ".antes"), "[opcoes]\n\nnota=\"nome\"\n", "a copia")
	c.igual(_texto("antes"), "[opcoes]\n\nnota=\"nome\"\nsusto=\"leve\"\n", "o de verdade")
	c.certo(not FileAccess.file_exists(_arquivo("antes") + ".novo"), "sem sobra")


## Vazio e cheio de zeros sao o que uma queda de luz deixa. O que falta vem da copia de antes, e o que se
## leu do cortado e mais novo que ela.
func teste_estragado_vale_pela_copia(c: Conferidor) -> void:
	var antes := SOM % "USB".md5_text()
	var zeros := PackedByteArray()
	zeros.resize(300)
	for caso in [["vazio", PackedByteArray(), "Microfone (USB Ágil)"], ["zeros", zeros, "Microfone (USB Ágil)"], ["cortado", "[microfone]\n\nnome=\"Novo\"\n\n[atraso]\n\nchave_a=\"0.0".to_utf8_buffer(), "Novo"]]:
		var nome := "estragado_" + str(caso[0])
		_limpar_estragados(nome)
		_por(nome, antes, ".antes")
		var f := FileAccess.open(_vazio_sem_a_copia(nome), FileAccess.WRITE)
		f.store_buffer(caso[1])
		f.close()
		var som := DoSom.new(_arquivo(nome))
		c.igual([som.microfone(), som.atraso("chave_a"), som.usa_caixa(), som.forca_do_violino("USB")], [caso[2], 0.0625, true, -20.5], "ao abrir, " + nome)
		c.igual(FileAccess.get_file_as_bytes(_arquivo(nome)), caso[1], "ler nao mexe, " + nome)
		c.igual(som.guardar_usa_caixa(false), OK, "guarda, " + nome)
		c.igual(_texto(nome), antes.replace("Microfone (USB Ágil)", caso[2]).replace("caixa", "fone"), "tudo de volta, " + nome)
		c.igual(FileAccess.get_file_as_bytes(_arquivo(nome) + ".estragado"), caso[1], "o estragado, " + nome)
		c.igual(_texto(nome, ".antes"), antes, "a copia boa fica, " + nome)
		_limpar_estragados(nome)


## Sem a copia de antes, vale o que se le. O primeiro estragado nao se perde quando vem outro.
func teste_estragado_sem_copia(c: Conferidor) -> void:
	_limpar_estragados("sem_copia")
	_vazio("sem_copia")
	for texto in ["[opcoes]\n\nnota=\"nome\"\nsusto=\"le", "[opcoes]\n\nsusto=\"sem\"\nnota=\"nu"]:
		_por("sem_copia", texto)
		DirAccess.remove_absolute(_arquivo("sem_copia") + ".antes")
		c.igual(DoJogo.new(_arquivo("sem_copia")).guardar_ultima_musica("estrelinha"), OK, "guarda")
	c.igual(_texto("sem_copia"), "[opcoes]\n\nsusto=\"sem\"\nultima_musica=\"estrelinha\"\n", "o que se leu, mais a linha nova")
	c.igual([_texto("sem_copia", ".estragado"), _texto("sem_copia", ".estragado2")], ["[opcoes]\n\nnota=\"nome\"\nsusto=\"le", "[opcoes]\n\nsusto=\"sem\"\nnota=\"nu"], "os dois estragados")
	_limpar_estragados("sem_copia")


## O jogo caiu em cada ponto da troca. O arquivo de verdade falta, ou e o velho.
func teste_queda_no_meio_da_troca(c: Conferidor) -> void:
	var velho := "[opcoes]\n\nnota=\"nome\"\n"
	var novo := "[opcoes]\n\nnota=\"nome\"\nsusto=\"sem\"\n"
	_vazio("queda")
	_por("queda", velho)
	_por("queda", novo.left(30), ".novo")
	c.igual(DoJogo.new(_arquivo("queda")).escolheu_o_susto(), false, "gravando o novo: vale o velho")
	_por("queda", novo, ".novo")
	c.igual(DoJogo.new(_arquivo("queda")).nota(), DoJogo.Nota.NOME, "antes de trocar: vale o velho")
	DirAccess.rename_absolute(_arquivo("queda"), _arquivo("queda") + ".antes")
	var jogo := DoJogo.new(_arquivo("queda"))
	c.igual([jogo.nota(), jogo.susto()], [DoJogo.Nota.NOME, DoJogo.Susto.SEM], "com o velho ja de lado: vale o novo")
	c.igual(jogo.guardar_ultima_musica("estrelinha"), OK, "e segue")
	c.igual(_texto("queda"), novo + "ultima_musica=\"estrelinha\"\n", "sem perder nada")


## Cortado no meio de um numero, o que sobra tambem e um numero. E a queda pode vir de novo no conserto.
func teste_cortado_no_meio_do_numero(c: Conferidor) -> void:
	var inteiro := "[atraso]\n\na=0.0625\nb=0.125\n"
	_limpar_estragados("numero")
	_vazio("numero")
	_por("numero", inteiro, ".antes")
	_por("numero", "[atraso]\n\na=0.25\nb=0.1")
	var som := DoSom.new(_arquivo("numero"))
	c.igual([som.atraso("a"), som.atraso("b")], [0.25, 0.125], "a linha inteira vale, a cortada vem da copia")
	_por("numero", "[atraso]\n\na=0.0", ".novo")
	som = DoSom.new(_arquivo("numero"))
	c.igual([som.atraso("a"), som.atraso("b")], [0.25, 0.125], "com o .novo cortado tambem")
	DirAccess.remove_absolute(_arquivo("numero"))
	som = DoSom.new(_arquivo("numero"))
	c.igual([som.atraso("a"), som.atraso("b")], [0.0625, 0.125], "sem o de verdade e com o .novo cortado: a copia")
	_vazio("numero")
	_por("numero", "[atraso]\n\na=0.25\nb=0.5")
	som = DoSom.new(_arquivo("numero"))
	c.igual([som.atraso("a"), som.atraso("b")], [0.25, 0.5], "sem copia, vale o que se le")
	_limpar_estragados("numero")


## Quem apaga o arquivo para comecar de novo comeca de novo.
func teste_apagado_comeca_do_zero(c: Conferidor) -> void:
	var jogo := DoJogo.new(_vazio("apagado"))
	jogo.guardar_nota(DoJogo.Nota.NOME)
	jogo.guardar_susto(DoJogo.Susto.LEVE)
	DirAccess.remove_absolute(_arquivo("apagado"))
	c.igual(DoJogo.new(_arquivo("apagado")).escolheu_a_nota(), false, "nao volta da copia")


## Se a troca nao da, grava por cima, como antes desta troca existir.
func teste_sem_a_copia_grava_por_cima(c: Conferidor) -> void:
	_por("por_cima", JOGO)
	DirAccess.make_dir_recursive_absolute(_arquivo("por_cima") + ".antes/dentro")
	c.igual(DoJogo.new(_arquivo("por_cima")).guardar_nota(DoJogo.Nota.NUMERO), OK, "guarda")
	c.igual(_texto("por_cima"), JOGO.replace("\"nome\"", "\"numero\""), "tudo la")
	c.certo(not FileAccess.file_exists(_arquivo("por_cima") + ".novo"), "sem sobra")
	DirAccess.remove_absolute(_arquivo("por_cima") + ".antes/dentro")
	DirAccess.remove_absolute(_arquivo("por_cima") + ".antes")


## O .novo da vez passada ainda esta preso: grava por cima, e nao perde a escolha.
func teste_sem_o_novo_grava_por_cima(c: Conferidor) -> void:
	_por("sem_novo", JOGO)
	DirAccess.make_dir_recursive_absolute(_arquivo("sem_novo") + ".novo/dentro")
	c.igual(DoJogo.new(_arquivo("sem_novo")).guardar_nota(DoJogo.Nota.NUMERO), OK, "guarda")
	c.igual(_texto("sem_novo"), JOGO.replace("\"nome\"", "\"numero\""), "tudo la")
	DirAccess.remove_absolute(_arquivo("sem_novo") + ".novo/dentro")
	DirAccess.remove_absolute(_arquivo("sem_novo") + ".novo")


## Outro programa segura o arquivo aberto. So no Windows isso impede a troca: aqui ele tem de guardar de
## qualquer jeito, sem perder o resto.
func teste_com_o_arquivo_aberto_por_outro(c: Conferidor) -> void:
	for qual in ["", ".antes", ".novo"]:
		_vazio("aberto")
		_por("aberto", JOGO)
		_por("aberto", JOGO, ".antes")
		if qual == ".novo":
			_por("aberto", "[opcoes]\n", ".novo")
		var outro := FileAccess.open(_arquivo("aberto") + qual, FileAccess.READ)
		c.igual(DoJogo.new(_arquivo("aberto")).guardar_nota(DoJogo.Nota.NUMERO), OK, "guarda com o outro em \"%s\"" % qual)
		c.igual(_texto("aberto"), JOGO.replace("\"nome\"", "\"numero\""), "tudo la, com o outro em \"%s\"" % qual)
		outro.close()
		c.igual(DoJogo.new(_arquivo("aberto")).guardar_susto(DoJogo.Susto.SEM), OK, "e depois que ele solta")
		c.igual(_texto("aberto"), JOGO.replace("\"nome\"", "\"numero\"").replace("leve", "sem"), "sem perder nada")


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


static func _vazio_sem_a_copia(nome: String) -> String:
	DirAccess.remove_absolute(_arquivo(nome))
	DirAccess.remove_absolute(_arquivo(nome) + ".novo")
	return _arquivo(nome)


static func _limpar_estragados(nome: String) -> void:
	for fim in [".estragado", ".estragado2"]:
		DirAccess.remove_absolute(_arquivo(nome) + fim)
