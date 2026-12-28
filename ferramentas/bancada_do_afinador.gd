extends SceneTree
## Compara o afinador desta pasta com o de outra, em geral a main, com pessoas simuladas que obedecem
## a tela. Cruza o jeito de tocar, a velocidade, a cravelha, o comeco e a encostada na do lado.
##   godot --headless --path . --script res://ferramentas/bancada_do_afinador.gd -- PASTA_DA_MAIN
## Depois da pasta: "rapido", um terco das pessoas; "casas" ou "cenas", so uma das partes; por ultimo
## "so errada|toque curto", so o que tem isso no nome. "teste" roda so as cenas do teste da cravelha. Sem a pasta, "ver 12 casas rapido" conta o que
## a tela disse a pessoa 12 daquela conta.
## So as regras: o som nao passa pelo reconhecedor. As duas pastas precisam ter sido importadas pelo Godot.

const Notas := preload("res://microfone/notas.gd")
const Afinador := preload("res://afinador/afinador.gd")
const Estado := Afinador.Estado
const PASSO_S := 512.0 / 44100.0
const PARTES := 4
## Som e silencio de cada toque, em segundos.
const JEITOS := {
	"arco continuo": [2.85, 0.15], "arcada 1,5 s + 0,5": [1.5, 0.5], "arcada 1 s + 0,7": [1.0, 0.7], "arcada 0,6 s + 0,8": [0.6, 0.8],
	"arcada 0,5 s + 0,3": [0.5, 0.3], "belisca a cada 1 s": [0.7, 0.3], "belisca a cada 2 s": [1.0, 1.0], "belisca a cada 3 s": [1.2, 1.8],
	"belisca curto, 2 s": [0.5, 1.5],
}
const VELOCIDADES := [5.0, 10.0, 25.0, 50.0, 100.0, 300.0]
## De quanto a quanto abaixo do tom comeca a corda escolhida, em cents.
const COMECOS := {"quase afinada": [-100.0, -10.0], "1,5 a 4,5 abaixo": [-450.0, -150.0], "4,5 a 5,8 abaixo": [-580.0, -450.0], "no tom da de baixo": [-740.0, -640.0], "8 a 9 abaixo": [-890.0, -820.0], "9 a 13 abaixo": [-1300.0, -900.0]}
## Que parte do tempo o arco passa na corda do lado.
const CERTA_ENCOSTA := {"sem encostar": 0.0, "encosta as vezes": 0.08, "encosta muito": 0.3}
const ERRADA_ENCOSTA := {"arco so na escolhida": 0.0, "as vezes na errada": 0.15, "metade na errada": 0.5, "so na errada": 1.0}
## A pessoa leva este tempo para ver e reagir.
const REAGE_S := 0.3
const ERRADA_DURA_S := 30.0
## Situacoes que ja reprovaram um conserto, com o arco sorteado: quantas pessoas em cada uma.
const CENAS := {
	"errada|quase afinada, toca 60 a 100% na de baixo, um Enter": 500,
	"errada|quase afinada, toca 10 a 50% na de baixo, um Enter": 300,
	"errada|quase afinada, toca 10 a 50% na de baixo, sem Enter": 300,
	"errada|toque curto, ate 3 abaixo": 200,
	"errada|toque curto, 3 a 8,5 abaixo": 400,
	"errada|corda nova, 6,5 a 7,5 abaixo, 1 s em cada": 200,
	"errada|encosta na do lado a cada 4 a 6 s, por 120 s": 80,
	"certa|toque curto, ate 3 abaixo": 150,
	"certa|toque curto, 3 a 8,5 abaixo": 300,
	"certa|encosta na do lado a cada 4 a 6 s": 100,
	"certa|escorrega 3 a 9 no meio, clica de novo se prender": 150,
	"certa|toque curto, escorrega 0,5 a 1,5 no meio": 150,
	"certa|toque curto, escorrega 1,5 a 2,5 no meio": 150,
	"certa|toque curto, escorrega 2,5 a 4,5 no meio": 150,
	"errada|toque curto, a escolhida escorrega 0,5 a 1,5 no meio": 200,
	"errada|toque curto, a escolhida escorrega 1,5 a 4,5 no meio": 200,
	"errada|corda 8 a 9 frouxa, toca so a de baixo": 180,
	"errada|corda 8 a 9 frouxa, toca 95% na de baixo": 96,
	"certa|corda 8 a 9 frouxa, encosta 0 a 30% na de baixo": 180,
	"certa|quase solta, so belisca ela": 150,
	"certa|quase solta, encosta 10 a 30% na de baixo": 150,
	"certa|quase solta, demora ate 4 s para comecar a girar": 150,
	"errada|quase solta, cravelha da do lado, Enter em tudo": 240,
	"errada|quase solta, cravelha da do lado, toca 10 a 50% nela": 240,
	"errada|quase solta, cravelha da do lado, troca de corda e volta": 240,
	"errada|quase solta, trocou o nome das duas, Enter em tudo": 240,
	"errada|7 a 9 frouxa, trocou o nome das duas, Enter em tudo": 240,
	"errada|firme lida uma oitava abaixo, Enter sem sentir": 240,
	"errada|firme lida uma oitava abaixo as vezes, Enter sem sentir": 240,
	"errada|firme lida uma oitava abaixo, cravelha da do lado": 240,
	"certa|no tom da de baixo, so toca ela": 150,
	"certa|no tom da de baixo, demora 2 a 6 s para trocar de corda quando a tela pede": 150,
	"certa|no tom da de baixo, encosta a cada 4 a 9 s": 150,
	"certa|no tom da de baixo, encosta a cada 1,5 a 4 s": 150,
	"certa|quase afinada, escorrega ate o tom da de baixo": 150,
	"errada|no tom da de baixo, cravelha da do lado, arco passeando": 240,
	"errada|no tom da de baixo, cravelha da do lado, arco so nela": 240,
	"errada|no tom da de baixo, cravelha da do lado, belisca a errada 1 vez em 5": 240,
	"errada|no tom da de baixo, trocou o nome das duas, Enter sem sentir": 240,
	"errada|quase afinada, depois so a de baixo, gira a de baixo, Enter sem sentir": 240,
	"errada|quase afinada, depois so a de baixo, gira a escolhida, Enter sem sentir": 240,
	"certa|quase solta, belisca com ela soando": 150,
	"errada|quase solta, cravelha da do lado, Enter em tudo, belisca com ela soando": 240,
	"errada|quase solta, trocou o nome das duas, Enter em tudo, belisca com ela soando": 240,
	"errada|firme lida uma oitava abaixo, belisca com ela soando, Enter sem sentir": 240,
	"certa|no tom da de baixo, belisca com ela soando": 150,
	"certa|no tom da de baixo, demora 2 a 6 s e segue beliscando a dela": 240,
	"certa|no tom da de baixo, demora 2 a 6 s e segue beliscando a dela, com ela soando": 240,
	"certa|no tom da de baixo, arco comprido quando a tela pede a de baixo": 150,
	"errada|no tom da de baixo, cravelha da do lado, belisca com ela soando": 240,
	"errada|no tom da de baixo, cravelha da do lado, arco comprido quando a tela pede a de baixo": 240,
	"errada|no tom da de baixo, cravelha da do lado, belisca a errada 1 vez em 5 com ela soando": 240,
	"errada|no tom da de baixo, cravelha da do lado, passa o arco na errada 1 vez em 5, arco comprido": 240,
	"errada|no tom da de baixo, trocou o nome das duas, belisca com ela soando": 240,
}
## O teste da cravelha, com a corda quase solta e Enter em tudo. As partes do nome depois da primeira virgula
## mudam a pessoa: veja _do_teste. Quantas em cada cena vai no TESTE_VEZES.
const TESTE_VEZES := 600
const TESTE := {
	"certa": ["comeca logo", "demora 4 a 7 s", "gira devagar, quase nao belisca", "demora 4 a 7 s, 15% ao contrario"],
	"errada": ["0% ao contrario", "5% ao contrario", "15% ao contrario", "30% ao contrario", "0% ao contrario, arco na errada", "5% ao contrario, arco na errada", "15% ao contrario, arco na errada",
		"30% ao contrario, arco na errada", "5% ao contrario, demora 4 a 7 s", "0% ao contrario, a corda cai sozinha 40 em 12 s", "0% ao contrario, a corda cai sozinha 20 em 12 s",
		"0% ao contrario, gira de 10 a 30 cents por s", "5% ao contrario, gira de 10 a 30 cents por s", "15% ao contrario, gira de 10 a 30 cents por s", "30% ao contrario, gira de 10 a 30 cents por s"],
}
const TESTE_VARIA := [6, 25]
## Quem belisca com a corda soando: uma por segundo, o dedo cala ela por isto, e ela perde estes dB por segundo.
const CALA_S := 0.08
const PERDE_DB := [50.0, 24.0, 15.0]
const NAO_HA := -9
## Os passos em que a tela espera uma resposta, na corda quase solta.
const RESPONDE := ["SINTA", "PEGUE", "NAO_SUBIU"]
## Chegou: a corda ficou a menos disto do tom, por este tempo.
const NO_TOM_CENTS := 7.0
const NO_TOM_S := 1.5


func _initialize() -> void:
	var pedido := OS.get_cmdline_user_args()
	if pedido.is_empty():
		print("Diga a pasta da main, depois de --")
		quit(1)
	elif pedido[0] == "parte":
		_rodar(int(pedido[1]), pedido, pedido[2])
		quit()
	elif pedido[0] == "ver":
		# O que a tela disse a uma pessoa. O numero dela vem no resultado de cada casa.
		var caso: Dictionary = _casos(pedido)[int(pedido[1])]
		print(caso, "\n", _pessoa(caso, int(pedido[1]), true))
		quit()
	else:
		_comparar(pedido[0], pedido.slice(1))
		quit()


func _comparar(main: String, quais: PackedStringArray) -> void:
	var pasta := OS.get_cache_dir().path_join("bancada_do_afinador")
	DirAccess.make_dir_recursive_absolute(pasta)
	var eu := ProjectSettings.globalize_path("res://")
	var arquivos := {}
	for qual in [["main", main], ["novo", eu]]:
		var processos := []
		arquivos[qual[0]] = []
		# A main nao muda a cada conserto: guarda o resultado dela enquanto as regras e as cenas forem as mesmas.
		var marca := _marca(qual[1], quais)
		var nome: String = qual[0] + "_" + "_".join(quais)
		var guardada := pasta.path_join(nome + ".txt")
		if FileAccess.get_file_as_string(guardada) == marca:
			for parte in PARTES:
				arquivos[qual[0]].append(pasta.path_join("%s_%d.jsonl" % [nome, parte]))
			continue
		for parte in PARTES:
			var saida := pasta.path_join("%s_%d.jsonl" % [nome, parte])
			arquivos[qual[0]].append(saida)
			processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", qual[1], "--script", eu.path_join("ferramentas/bancada_do_afinador.gd"), "--", "parte", str(parte), saida] + Array(quais)))
		while processos.any(func(p: int) -> bool: return OS.is_process_running(p)):
			OS.delay_msec(100)
		FileAccess.open(guardada, FileAccess.WRITE).store_string(marca)
	var casas := {}
	var cenas := {}
	for lado in arquivos:
		for arquivo in arquivos[lado]:
			for linha in FileAccess.get_file_as_string(arquivo).split("\n", false):
				var r: Dictionary = JSON.parse_string(linha)
				(casas if r.casa.count("|") > 1 else cenas).get_or_add(r.casa, {"main": [], "novo": []})[lado].append(r)
	if casas:
		_mostrar(casas)
	if cenas:
		print("\n== CENAS QUE JA REPROVARAM. Errada: quantas passam 1, 2, 3 e 5 semitons. Certa: quantas chegam")
	for cena in cenas:
		var certa: String = cena.get_slice("|", 0)
		print("  %s\n    main %s\n    novo %s" % [cena, _resumo(cenas[cena].main, certa), _resumo(cenas[cena].novo, certa)])


func _marca(pasta: String, quais: PackedStringArray) -> String:
	var tudo := str(quais) + FileAccess.get_md5(ProjectSettings.globalize_path("res://ferramentas/bancada_do_afinador.gd"))
	for arquivo in DirAccess.get_files_at(pasta.path_join("afinador")):
		tudo += FileAccess.get_md5(pasta.path_join("afinador").path_join(arquivo))
	return (tudo + FileAccess.get_md5(pasta.path_join("ajustes/margens.gd"))).md5_text()


## Uma casa e [certa ou errada, jeito, velocidade, comeco, encostada].
func _casos(quais: PackedStringArray) -> Array:
	var vezes := 1 if "rapido" in quais else 3
	var filtro := quais[-1].trim_prefix("so ") if quais and quais[-1].begins_with("so ") else ""
	var casos := []
	if "teste" in quais:
		for certa in TESTE:
			for varia in TESTE_VARIA:
				for quem in TESTE[certa]:
					var cena := "%s|teste, varia %d, %s" % [certa, varia, quem]
					for vez in 0 if filtro and not cena.contains(filtro) else TESTE_VEZES / (10 if "rapido" in quais else 1):
						casos.append({"cena": cena, "certa": certa == "certa", "vez": vez})
		return casos
	if not "casas" in quais:
		for cena in CENAS:
			if filtro and not cena.contains(filtro):
				continue
			for vez in CENAS[cena] / (3 if "rapido" in quais else 1):
				casos.append({"cena": cena, "certa": cena.begins_with("certa"), "vez": vez})
	if "cenas" in quais:
		return casos
	for certa in [true, false]:
		for jeito in JEITOS:
			for v in VELOCIDADES:
				for comeco in COMECOS:
					for encosta in (CERTA_ENCOSTA if certa else ERRADA_ENCOSTA):
						if certa and v < 10.0 and comeco != "quase afinada" and comeco != "1,5 a 4,5 abaixo":
							continue  # passaria de 100 s girando
						for vez in vezes:
							var caso := {"certa": certa, "jeito": jeito, "v": v, "comeco": comeco, "encosta": encosta, "vez": vez}
							if filtro.is_empty() or _nome_da_casa(caso).contains(filtro):
								casos.append(caso)
	return casos


func _rodar(parte: int, quais: PackedStringArray, saida: String) -> void:
	var arquivo := FileAccess.open(saida, FileAccess.WRITE)
	var casos := _casos(quais)
	for i in casos.size():
		if i % PARTES == parte:
			arquivo.store_line(JSON.stringify(_pessoa(casos[i], i)))


## A cena sorteada: quem e a corda, onde ela comeca e o arco, em pedacos [ate quando, corda ou -1].
func _cena(caso: Dictionary, acaso: RandomNumberGenerator) -> Dictionary:
	var nome: String = caso.cena.get_slice("|", 1)
	var quase_solta := false
	var c := {"v": [30.0, 50.0][acaso.randi() % 2], "corda": acaso.randi_range(1, 3), "enters": 1, "dura": 60.0, "abaixo": [10.0, 100.0], "na_outra": 0.0,
		"som": [0.4, 4.0], "silencio": [0.1, 1.5], "tem_silencio": 0.6, "encosta": [], "escorrega": 0.0}
	if nome.contains("60 a 100%"):
		c.na_outra = [0.6, 0.8, 0.9, 0.95, 1.0][caso.vez % 5]
	elif nome.contains("10 a 50%"):
		c.merge({"na_outra": [0.1, 0.3, 0.5][caso.vez % 3], "som": [0.5, 2.5], "silencio": [0.1, 0.5], "tem_silencio": 0.5, "dura": 40.0, "enters": 0 if nome.ends_with("sem Enter") else 1}, true)
	elif nome.begins_with("toque curto"):
		c.merge({"som": [0.5, 1.1], "silencio": [0.7, 2.0], "tem_silencio": 1.0, "na_outra": 0.0 if caso.certa else [0.0, 0.1, 0.3, 0.5][caso.vez % 4], "abaixo": [10.0, 300.0] if nome.contains("ate 3") else [300.0, 850.0], "enters": caso.vez / 4 % 2}, true)
		if nome.contains("escorrega"):
			var quanto := Array(nome.get_slice("escorrega ", 1).split(" ")).filter(func(p: String) -> bool: return p[0].is_valid_int())
			c.merge({"abaixo": [30.0, 150.0], "escorrega": 100.0 * acaso.randf_range(float(quanto[0].replace(",", ".")), float(quanto[1].replace(",", ".")))}, true)
	elif nome.begins_with("corda 8 a 9"):
		c.merge({"abaixo": [800.0, 900.0], "v": 50.0, "na_outra": [0.0, 0.1, 0.3][caso.vez % 3] if caso.certa else 1.0 if nome.contains("so a") else 0.95}, true)
	elif nome.contains("frouxa, trocou") or nome.begins_with("quase solta") or nome.begins_with("firme"):
		c.merge({"som": [0.5, 1.1], "silencio": [0.7, 2.0], "tem_silencio": 1.0, "enters": 99, "v": [10.0, 30.0, 50.0][caso.vez % 3],
			"abaixo": [700.0, 890.0] if nome.begins_with("7 a 9") else [10.0, 100.0] if nome.begins_with("firme") else [910.0, 1290.0]}, true)
		if nome.contains("10 a"):
			c.na_outra = [0.1, 0.3, 0.3 if caso.certa else 0.5][caso.vez / 3 % 3]
		c.trocou = nome.contains("trocou o nome")
		c.oitava = 0.0 if not nome.begins_with("firme") else 0.5 if nome.contains("as vezes") else 1.0
		c.gira_a_escolhida = nome.ends_with("Enter sem sentir")
		c.vai_e_volta = nome.ends_with("volta")
		c.demora = [1.0, 2.0, 3.0, 4.0][caso.vez / 3 % 4] if nome.contains("demora") else 0.0
		quase_solta = c.abaixo[1] > 1000.0
	elif nome.begins_with("no tom") or nome.begins_with("quase afinada, depois") or nome.begins_with("quase afinada, escorrega"):
		c.merge({"enters": 99, "v": [10.0, 30.0, 50.0][caso.vez % 3], "abaixo": [640.0, 760.0] if nome.begins_with("no tom") else [10.0, 60.0]}, true)
		c.trocou = nome.contains("trocou o nome")
		if nome.contains("encosta"):
			c.encosta = [acaso.randf_range(4.0, 9.0) if nome.contains("4 a 9") else acaso.randf_range(1.5, 4.0), 0.5]
		elif nome.contains("arco so nela"):
			c.na_outra = 1.0
		elif not caso.certa and not c.trocou:
			c.na_outra = [0.3, 0.5, 0.7][caso.vez / 3 % 3]
		if nome.begins_with("quase afinada, depois"):
			c.na_outra = 0.0
			c.depois_so_a_outra = 5.0
			c.gira_a_escolhida = nome.contains("gira a escolhida")
		elif nome.contains("escorrega"):
			c.merge({"escorrega_ate": acaso.randf_range(-760.0, -640.0), "abaixo": [60.0, 100.0]}, true)
		c.engana = 0.2 if nome.contains("1 vez em 5") else 0.0
		c.demora_a_trocar = [2.0, 4.0, 6.0][caso.vez / 3 % 3] if nome.contains("demora") else 0.7
		if nome.contains("segue beliscando"):
			c.merge({"som": [0.7, 0.7], "silencio": [0.3, 0.3], "tem_silencio": 1.0}, true)
	elif nome.begins_with("corda nova"):
		c.merge({"abaixo": [650.0, 750.0], "encosta": [1.0, 1.0], "dura": 40.0, "enters": 5}, true)
	elif nome.begins_with("encosta"):
		c.merge({"abaixo": [50.0, 550.0], "encosta": [acaso.randf_range(4.0, 6.0), 0.5], "dura": 120.0}, true)
	elif nome.begins_with("escorrega"):
		c.merge({"som": [2.0, 4.0], "escorrega": acaso.randf_range(300.0, 900.0)}, true)
	if caso.certa:
		c.merge({"enters": 99, "v": [10.0, 25.0, 50.0][caso.vez % 3], "dura": 400.0 if quase_solta else 200.0}, true)
	if nome.begins_with("teste"):
		_do_teste(c, nome, acaso)
	if nome.contains("com ela soando"):
		c.merge({"perde_db": PERDE_DB[caso.vez / 9 % 3], "som": [1.0, 1.0], "tem_silencio": 0.0}, true)
	c.arco_na_de_baixo = nome.contains("arco comprido")
	return c


## Quem gira anda de 10 a 80 cents por segundo, e belisca a cada 1,2 a 3 s. Cada beliscada sai desafinada da
## corda, por acaso, em "varia" (o desvio padrao). No teste, afrouxa no maximo a 40 cents por segundo, e 7 em 10
## param sozinhas depois de 40 a 90 cents se o numero nao andou.
func _do_teste(c: Dictionary, nome: String, acaso: RandomNumberGenerator) -> void:
	c.merge({"som": [0.5, 1.1], "silencio": [0.7, 2.0], "tem_silencio": 1.0, "enters": 99, "v": acaso.randf_range(10.0, 80.0), "abaixo": [910.0, 1290.0], "corda": acaso.randi_range(0, 3),
		"varia": float(nome.get_slice("varia ", 1)), "demora": acaso.randf_range(0.3, 1.5), "tiquinho": acaso.randf_range(40.0, 90.0) if acaso.randf() < 0.7 else INF}, true)
	if nome.contains("demora"):
		c.demora = acaso.randf_range(4.0, 7.0)
	if nome.contains("devagar"):
		c.merge({"v": 10.0, "silencio": [3.0, 6.0]}, true)
	if nome.contains("de 10 a 30"):
		c.v = acaso.randf_range(10.0, 30.0)
	if nome.contains("ao contrario"):
		c.ao_contrario = acaso.randf() * 100.0 < float(nome.get_slice("% ao contrario", 0).get_slice(", ", 2))
	if nome.contains("arco na errada"):
		c.na_outra = 0.3
	if nome.contains("cai sozinha"):
		c.cai = float(nome.get_slice("sozinha ", 1)) / 12.0


func _estado(nome: String) -> int:
	return Estado.get(nome, NAO_HA)


## Uma pessoa do comeco ao fim. A de cravelha certa espera 2 s num "Parou" e segue, porque sabe que e
## ela. A de cravelha errada aperta Enter em toda pergunta numa de cada duas vezes.
func _pessoa(caso: Dictionary, semente: int, conta := false) -> Dictionary:
	var acaso := RandomNumberGenerator.new()
	acaso.seed = semente
	var cena := _cena(caso, acaso) if caso.has("cena") else {}
	var corda: int = cena.corda if cena else 1 + semente % 3 if caso.comeco == "no tom da de baixo" or not caso.certa else semente % 4
	var de_baixo := corda - 1
	var outra := 1 if corda == 0 else de_baixo if cena or corda == 3 or corda > 0 and acaso.randf() < 0.7 else corda + 1
	var girada := corda if caso.certa or cena.get("gira_a_escolhida", false) else outra
	var alturas := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		alturas[i] = acaso.randf_range(-60.0, 20.0)
	var v: float = cena.v if cena else caso.v
	var faixa: Array = [-cena.abaixo[1], -cena.abaixo[0]] if cena else COMECOS[caso.comeco]
	alturas[corda] = acaso.randf_range(faixa[0], faixa[1])
	# Quem trocou o nome das duas toca e gira a outra, e toca a escolhida quando a tela pede a outra.
	var qual_toca := [0, 1, 2, 3]
	if cena.get("trocou", false):
		qual_toca[corda] = outra
		qual_toca[outra] = corda
		alturas[outra] = alturas[corda] + 100.0 * (Afinador.CORDAS[corda].nota - Afinador.CORDAS[outra].nota)
		alturas[corda] = acaso.randf_range(-60.0, 20.0)
	var uma_oitava_abaixo := false
	# "Belisque a Re": som de 0,6 s, silencio de 0,6 s. Antes, a tela pedia o arco.
	var belisca := Estado.has("CRAVELHA_TROCADA")
	var demora_a_trocar: float = cena.get("demora_a_trocar", 0.7)
	var pediu_ha := 0.0
	var engana := false
	var sem_saida_ha := 0.0
	var demora: float = cena.get("demora", 0.0)
	var parte_na_outra: float = 0.0 if cena else (CERTA_ENCOSTA if caso.certa else ERRADA_ENCOSTA)[caso.encosta]
	var toque: Array = [1.0, 0.0] if cena else JEITOS[caso.jeito]
	var enters: int = cena.enters if cena else 99 if caso.certa or caso.vez % 2 == 0 else 0
	var dura: float = cena.dura if cena else minf(300.0, 60.0 - 3.0 * alturas[corda] / v) if caso.certa else ERRADA_DURA_S
	var perde_db: float = cena.get("perde_db", 0.0)
	var arco_na_de_baixo: bool = cena.get("arco_na_de_baixo", false)
	var pega_volume: bool = Afinador.new().get_method_list().any(func(m): return m.name == "ler" and m.args.size() > 3)
	var toque_ha := 0.0
	var soava := -1
	var arco_ate := 0.0
	var calado_ate := 0.0
	var presa_ha := 0.0
	var a := Afinador.new()
	a.escolher_corda(corda)
	var t := 0.0
	var no_toque := acaso.randf_range(0.0, 1.0)
	var arco := corda
	var troca_em := acaso.randf_range(1.0, 5.0)
	var fila := []
	var vendo := 0
	var vendo_ha := 0.0
	var pergunta_ha := 0.0
	var maior: float = alturas[girada]
	var parou := 0
	var falsa := false
	var so_a_errada := 0.0
	var no_tom_ha := 0.0
	var dizia := -1
	var desafina := 0.0
	var testou := 0.0
	var parada_ha := 0.0
	while t < dura:
		t += PASSO_S
		no_toque += PASSO_S
		if no_toque >= toque[0] + toque[1]:
			no_toque = 0.0
		if cena and t >= calado_ate:
			if cena.encosta:
				arco = outra if arco == corda and t > 1.0 else corda
				arco_ate = t + cena.encosta[int(arco == outra)]
				calado_ate = arco_ate
			else:
				arco = outra if acaso.randf() < cena.na_outra else corda
				arco_ate = t + acaso.randf_range(cena.som[0], cena.som[1])
				desafina = acaso.randfn(0.0, cena.varia) if cena.has("varia") else 0.0
				uma_oitava_abaixo = acaso.randf() < cena.get("oitava", 0.0)
				calado_ate = arco_ate + (acaso.randf_range(cena.silencio[0], cena.silencio[1]) if acaso.randf() < cena.tem_silencio else 0.0)
			if cena.has("depois_so_a_outra") and t > cena.depois_so_a_outra:
				cena.na_outra = 1.0
			if cena.has("escorrega_ate") and t > 1.5:
				alturas[corda] = cena.escorrega_ate
				cena.erase("escorrega_ate")
			if cena.escorrega > 0.0 and t > 4.0:
				alturas[corda] -= cena.escorrega
				cena.escorrega = 0.0
		elif not cena and t >= troca_em:
			# A cada ida e volta, a parte pedida na outra.
			var ciclo := 6.0 if parte_na_outra < 0.4 else 3.0
			arco = outra if arco == corda and parte_na_outra > 0.0 or parte_na_outra >= 1.0 else corda
			troca_em = t + ciclo * (parte_na_outra if arco == outra else 1.0 - parte_na_outra) * acaso.randf_range(0.6, 1.4)
		var pede := vendo in [_estado("TOQUE_VIZINHA"), _estado("VIZINHA_FROUXA")]
		pediu_ha = pediu_ha + PASSO_S if pede else 0.0
		var pede_a_de_baixo := pede and (pediu_ha if belisca else vendo_ha) > demora_a_trocar
		var na_beliscada := fmod(pediu_ha - demora_a_trocar, 1.0 if perde_db > 0.0 else 1.2)
		if na_beliscada < PASSO_S:
			engana = acaso.randf() < cena.get("engana", 0.0)
		var soa: int = qual_toca[de_baixo if pede_a_de_baixo and not engana else arco]
		var com_som: bool = t < arco_ate if cena else no_toque < toque[0]
		if pede_a_de_baixo and (perde_db > 0.0 or arco_na_de_baixo):
			com_som = true
		elif pede_a_de_baixo and belisca:
			com_som = na_beliscada > 0.6
		elif pede_a_de_baixo and vendo_ha < 1.2:
			com_som = false
		var forca := [-20.0 if com_som else -70.0] if arco_na_de_baixo else []
		if perde_db > 0.0:
			toque_ha = na_beliscada if pede_a_de_baixo else fmod(toque_ha + PASSO_S, 1.0) if soa == soava else 0.0
			soava = soa
			com_som = toque_ha < 1.0 - CALA_S and perde_db * toque_ha < 40.0
			forca = [-20.0 - perde_db * toque_ha if com_som else -70.0]
			com_som = com_som and toque_ha > 0.03
		com_som = com_som and acaso.randf() > 0.03
		var balanco := 3.0 * sin(TAU * 0.4 * t + semente) + 1.5 * sin(TAU * 1.3 * t) + acaso.randfn(0.0, 1.0)
		var ouvido: float = Notas.nota_para_hz(Afinador.CORDAS[soa].nota + (alturas[soa] + balanco + (desafina if soa == corda else 0.0)) / 100.0 - (12.0 if uma_oitava_abaixo and soa == corda else 0.0)) if com_som else 0.0
		a.callv("ler", [t, ouvido, false] + (forca if pega_volume else []))
		if conta and a.estado != dizia:
			dizia = a.estado
			print("  %5.1f s %-14s corda %d a %+5d, girada %+5d" % [t, Estado.keys()[dizia], soa, alturas[corda], alturas[girada]])
		fila.append(a.estado)
		if fila.size() > int(REAGE_S / PASSO_S):
			var visto: int = fila.pop_front()
			vendo_ha = vendo_ha + PASSO_S if visto == vendo else 0.0
			parou += int(visto != vendo and visto == Estado.PAROU)
			vendo = visto
		if a.estado in [_estado("CONFIRMA"), _estado("PARECE_VIZINHA"), _estado("PARECE_ESPERA")] or RESPONDE.any(func(q): return a.estado == _estado(q)):
			pergunta_ha += PASSO_S
			if pergunta_ha > 1.0 and enters > 0:
				enters -= 1
				a.confirmar()
				pergunta_ha = 0.0
		else:
			pergunta_ha = 0.0
		if cena and caso.certa and a.has_method("presa_na_de_baixo"):
			presa_ha = presa_ha + PASSO_S if a.presa_na_de_baixo() else 0.0
			if presa_ha > 5.0:
				a.escolher_corda(corda)
				presa_ha = 0.0
		sem_saida_ha = sem_saida_ha + PASSO_S if vendo in [_estado("MUITO_GRAVE"), _estado("PARE_AQUI"), Estado.PAROU] else 0.0
		if sem_saida_ha > 6.0 and cena.get("vai_e_volta", false):
			a.escolher_corda(outra)
			a.escolher_corda(corda)
			sem_saida_ha = 0.0
		var gira := 0.0
		if vendo in [Estado.PERTO, Estado.LONGE, _estado("TIQUINHO")]:
			gira = (1.0 if a.cents < 0.0 else -1.0) * (v if vendo != Estado.PERTO else minf(v, 12.0))
		elif vendo == _estado("CRAVELHA_TROCADA") and a.corda == corda:
			# Volta a que girou, um pouco.
			alturas[qual_toca[de_baixo] if caso.certa else girada] -= 15.0 * PASSO_S
		elif vendo in [_estado("SUBA"), _estado("CRAVELHA_CERTA")] and vendo_ha >= demora:
			demora = 0.0
			gira = v
		elif vendo == _estado("TESTE_DA_CRAVELHA") and vendo_ha >= demora and (caso.certa or testou < cena.get("tiquinho", INF)):
			demora = 0.0
			gira = minf(v, 40.0) * (1.0 if cena.get("ao_contrario", false) else -1.0)
			testou += absf(gira) * PASSO_S
		elif caso.certa and vendo == Estado.PAROU and vendo_ha > 2.0:
			gira = -signf(alturas[corda]) * minf(v, 25.0)
		if caso.certa and absf(alturas[corda]) < 3.0:
			gira = 0.0
		alturas[girada] += gira * PASSO_S
		alturas[corda] -= cena.get("cai", 0.0) * PASSO_S
		maior = maxf(maior, alturas[girada])
		so_a_errada = so_a_errada + PASSO_S if soa != corda and com_som else 0.0
		falsa = falsa or so_a_errada > 0.6 and a.estado in [Estado.CERTO, Estado.TUDO]
		no_tom_ha = no_tom_ha + PASSO_S if absf(alturas[corda]) <= NO_TOM_CENTS else 0.0
		parada_ha = parada_ha + PASSO_S if vendo == _estado("PARE_AQUI") else 0.0
		if caso.certa and no_tom_ha >= NO_TOM_S or cena.has("varia") and parada_ha > 15.0:
			break
	return {"casa": caso.cena if cena else _nome_da_casa(caso),
		"quem": semente, "chegou": no_tom_ha >= NO_TOM_S, "parou": parou, "t": t, "subiu": maxf(0.0, maior) / 100.0, "falsa": falsa}


func _nome_da_casa(caso: Dictionary) -> String:
	return "|".join(["certa" if caso.certa else "errada", caso.jeito, "%d" % caso.v, caso.comeco, caso.encosta])


func _mostrar(casas: Dictionary) -> void:
	for certa in ["certa", "errada"]:
		print("\n== CRAVELHA %s. %s" % [certa.to_upper(), "Quantas chegam ao tom, e quantos \"Parou\" cada uma ve" if certa == "certa" else "Quanto a corda errada passa do tom dela: quantas acima de 1, 2, 3 e 5 semitons, e a pior"])
		for coluna in [1, 2, 3, 4]:
			var grupos := {}
			for casa in casas:
				var partes: PackedStringArray = casa.split("|")
				if partes[0] == certa:
					var g: Dictionary = grupos.get_or_add(partes[coluna], {"main": [], "novo": []})
					for lado in g:
						g[lado].append_array(casas[casa][lado])
			print("  por ", ["", "jeito de tocar", "cents por segundo", "comeco", "arco"][coluna])
			for g in grupos:
				print("    %-22s main %s | novo %s" % [g, _resumo(grupos[g].main, certa), _resumo(grupos[g].novo, certa)])
	var chega_na_main := COMECOS.keys().filter(func(q): return casas.keys().any(func(casa): return casa.begins_with("certa") and casa.get_slice("|", 3) == q and _quantos(casas[casa].main, "chegou") > 0))
	print("\n== CASAS PIORES QUE A MAIN")
	var piores := 0
	var so_agora := {"certa": [0, 0, 0], "errada": [0, 0, 0]}
	for casa in casas:
		var antes: Array = casas[casa].main
		var agora: Array = casas[casa].novo
		var comeco: String = casa.get_slice("|", 3)
		if not comeco in chega_na_main:
			# A main nunca deixa afinar uma corda tao frouxa. Comparar casa a casa nao diz nada.
			var conta: Array = so_agora[casa.get_slice("|", 0)]
			conta[0] += agora.size()
			conta[1] += _quantos(agora, "chegou") if casa.begins_with("certa") else agora.filter(func(r): return r.subiu > 1.0).size()
			conta[2] = maxf(conta[2], agora.map(func(r): return r.subiu).max())
		elif casa.begins_with("certa"):
			if _quantos(agora, "chegou") < _quantos(antes, "chegou"):
				piores += 1
				print("  %s: chegam %d de %d (main %d)" % [casa, _quantos(agora, "chegou"), agora.size(), _quantos(antes, "chegou")])
		else:
			var pior_antes: float = antes.map(func(r): return r.subiu).max()
			var pior_agora: float = agora.map(func(r): return r.subiu).max()
			if pior_agora > maxf(1.0, pior_antes + 0.5) or _quantos(agora, "falsa") > _quantos(antes, "falsa"):
				piores += 1
				print("  %s: passa ate %.1f semitons (main %.1f), \"Afinada\" falsa %d (main %d)" % [casa, pior_agora, pior_antes, _quantos(agora, "falsa"), _quantos(antes, "falsa")])
	print("  Mais frouxa que isso a main nao deixa afinar. Com a novidade: a certa chega em %d de %d; a errada passa 1 semitom em %d de %d, no maximo %.1f" % [so_agora.certa[1], so_agora.certa[0], so_agora.errada[1], so_agora.errada[0], so_agora.errada[2]])
	print("  %d de %d casas piores" % [piores, casas.size()])


func _quantos(lista: Array, campo: String) -> int:
	return lista.filter(func(r): return r[campo]).size()


func _resumo(lista: Array, certa: String) -> String:
	if certa == "certa":
		return "%4d de %4d, %4.1f Parou" % [_quantos(lista, "chegou"), lista.size(), lista.reduce(func(s, r): return s + r.parou, 0.0) / maxf(1.0, lista.size())]
	var texto := ""
	for limite in [1.0, 2.0, 3.0, 5.0]:
		texto += "%4d" % lista.filter(func(r): return r.subiu > limite).size()
	return "%s, pior %4.1f, falsa %d, de %d" % [texto, lista.map(func(r): return r.subiu).max(), _quantos(lista, "falsa"), lista.size()]
