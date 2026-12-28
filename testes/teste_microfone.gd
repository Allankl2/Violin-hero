extends RefCounted
## Situacoes do microfone, com um microfone falso.

const Conferidor := preload("res://testes/conferidor.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Canais := preload("res://microfone/canais.gd")
const Entrada := preload("res://microfone/entrada_do_computador.gd")
const Prova := preload("res://microfone/prova.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const Notas := preload("res://microfone/notas.gd")
const Musica := preload("res://tocar/musica.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Estado := Microfone.Estado


func _novo(nome: String) -> Microfone:
	var arquivo := "user://teste_%s.cfg" % nome
	DirAccess.remove_absolute(arquivo)
	var m := Microfone.new()
	m.entrada = Falsa.new()
	m.opcoes = Opcoes.new(arquivo)
	m._lista = m.entrada.listar()
	return m


func _acabar(m: Microfone) -> void:
	m.desligar()
	DirAccess.remove_absolute(m.opcoes._arquivo._caminho)
	m.free()


static func _barulho(segundos: float, forca := 0.001) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(int(segundos * 44100))
	for i in x.size():
		x[i] = forca * sin(i * 0.31)
	return x


func teste_liga_e_ouve(c: Conferidor) -> void:
	var m := _novo("liga")
	m.ligar()
	c.igual(m.estado, Estado.LIGANDO, "antes de chegar som")
	m.entrada.passar(0.2, _barulho(0.2))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "depois de chegar som")
	c.igual(m.texto_do_estado(), "", "texto quando esta tudo certo")
	_acabar(m)


func teste_lembra_da_escolha(c: Conferidor) -> void:
	var m := _novo("lembra")
	m.escolher("USB")
	var de_novo := Opcoes.new(m.opcoes._arquivo._caminho)
	c.igual(de_novo.microfone(), "USB", "escolha guardada")
	m.opcoes = de_novo
	m.ligar()
	c.igual(m.nome_atual(), "USB", "microfone ao abrir de novo")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam"])
	m.ligar()
	c.igual(m.nome_atual(), "Default", "microfone quando o guardado nao esta no computador")
	c.igual(m.opcoes.microfone(), "USB", "a escolha continua guardada")
	_acabar(m)


## Alguem mexeu no arquivo: vale como se nada estivesse guardado, sem erro.
func teste_guardado_que_nao_e_nome(c: Conferidor) -> void:
	for lixo in [7, 3.5, ["USB"], {"a": 1}, null, true]:
		var m := _novo("lixo")
		m.opcoes._arquivo._dados.set_value("microfone", "nome", lixo)
		m.opcoes._arquivo._dados.set_value("atraso", "x", [lixo])
		c.igual([m.opcoes.microfone(), m.opcoes.atraso("x"), m.escolhido()], ["", -1.0, Microfone.PADRAO], "guardado %s" % [lixo])
		_acabar(m)


func teste_troca_com_o_microfone_ligado(c: Conferidor) -> void:
	var m := _novo("troca")
	m.ligar()
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	m.escolher("Webcam")
	c.igual(m.nome_atual(), "Webcam", "microfone em uso")
	c.certo(m.entrada.ligado, "o microfone deveria continuar ligado")
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "situacao depois da troca")
	_acabar(m)


func teste_permissao_negada(c: Conferidor) -> void:
	var m := _novo("negada")
	m.entrada.deixa_ligar = false
	m.entrada.por_que = Entrada.Causa.SEM_PERMISSAO
	m.ligar()
	c.igual(m.estado, Estado.NEGADO, "situacao")
	c.certo(m.texto_do_estado().contains("Privacidade"), "o texto deveria dizer onde liberar")
	_acabar(m)


func teste_sem_microfone_e_depois_com(c: Conferidor) -> void:
	var m := _novo("sem")
	m.entrada.nomes = PackedStringArray(["Default"])
	m.ligar()
	c.igual(m.estado, Estado.SEM_MICROFONE, "sem nenhum microfone")
	m.entrada.nomes = PackedStringArray(["Default", "USB"])
	m.conferir_lista()
	c.igual(m.estado, Estado.LIGANDO, "ao conectar um, liga sozinho")
	_acabar(m)


func teste_desconectado_no_meio(c: Conferidor) -> void:
	var m := _novo("desconectado")
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	m.entrada.passar(0.2, _barulho(0.2))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "antes")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam"])
	m.conferir_lista()
	c.igual([m.nome_atual(), m.entrada.atual, m.falta_o_escolhido()], ["Default", "Default", true], "ao puxar o cabo, ouve pelo padrao")
	c.igual(m.estado, Estado.LIGANDO, "e liga de novo")
	c.igual(m.opcoes.microfone(), "USB", "a escolha continua guardada")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam", "USB"])
	m.conferir_lista()
	c.igual([m.nome_atual(), m.entrada.atual, m.falta_o_escolhido()], ["USB", "USB", false], "ao conectar de novo, volta para o escolhido")
	m.entrada.passar(0.2, _barulho(0.2))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "e ouve")
	m.entrada.nomes = PackedStringArray(["Default"])
	m.conferir_lista()
	c.igual([m.estado, m.entrada.ligado], [Estado.SEM_MICROFONE, false], "sem nenhum")
	_acabar(m)


## Outro aparelho entrar ou sair nao mexe no que esta ouvindo.
func teste_lista_muda_sem_mexer_no_escolhido(c: Conferidor) -> void:
	var m := _novo("lista")
	var listas := []
	m.lista_mudou.connect(func(nomes: PackedStringArray): listas.append(Array(nomes)))
	m.escolher("USB")
	m.ligar()
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	m.entrada.nomes = PackedStringArray(["Default", "USB", "Microfone (Áudio da câmera)", "Microfone (Áudio da câmera)"])
	m.conferir_lista()
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.OUVINDO, 1], "nao liga de novo")
	c.igual(listas, [["Default", "USB", "Microfone (Áudio da câmera)"]], "nomes iguais aparecem uma vez so")
	m.escolher("Microfone (Áudio da câmera)")
	c.igual(Opcoes.new(m.opcoes._arquivo._caminho).microfone(), "Microfone (Áudio da câmera)", "nome com acento guardado")
	c.igual(m.entrada.atual, "Microfone (Áudio da câmera)", "e em uso")
	_acabar(m)


## Andar pela lista ouve cada um sem guardar. So escolher() guarda.
func teste_experimentar_sem_guardar(c: Conferidor) -> void:
	var m := _novo("experimentar")
	m.entrada.nomes = PackedStringArray(["Default", "USB", "Webcam", "Mesa"])
	m.escolher("USB")
	m.ligar()
	m.entrada.passar(0.3, _barulho(0.3, 0.5))
	m._process(0.016)
	c.certo(m.nivel() > 0.99, "barra do USB")
	# Anda depressa por dois: so abre o ultimo.
	m.experimentar("Webcam")
	c.igual([m.nivel(), m.leitura.nota], [0.0, -1], "a barra nao fica com o som do anterior")
	m._process(0.05)
	m.experimentar("Mesa")
	m._process(0.1)
	m._process(0.1)
	c.igual([m.nome_atual(), m.entrada.atual, m.entrada.vezes_que_ligou], ["Mesa", "Mesa", 2], "ouve o ultimo")
	m.entrada.passar(0.2, _barulho(0.2, 0.5))
	m._process(0.016)
	c.igual([m.estado, m.nivel() > 0.99, m.opcoes.microfone()], [Estado.OUVINDO, true, "USB"], "ouve sem guardar")
	m.voltar_ao_guardado()
	m._process(0.2)
	c.igual(m.entrada.atual, "USB", "Esc volta ao guardado")
	m.experimentar("Webcam")
	m._process(0.2)
	m.escolher("Webcam")
	c.igual([m.entrada.atual, m.opcoes.microfone(), m.entrada.vezes_que_ligou], ["Webcam", "Webcam", 4], "Enter guarda, sem abrir de novo")
	m.experimentar("Default")
	m._process(0.2)
	c.igual(m.entrada.atual, "Default", "o padrao tambem se experimenta")
	# O que estava sendo experimentado some.
	m.experimentar("Mesa")
	m._process(0.2)
	m.entrada.nomes = PackedStringArray(["Default", "USB", "Webcam"])
	m.conferir_lista()
	c.igual(m.nome_atual(), "Webcam", "volta ao guardado")
	_acabar(m)


## O Godot abre o de antes por um instante. Esse som nao vale para o novo.
func teste_som_do_anterior_nao_vale(c: Conferidor) -> void:
	var m := _novo("anterior")
	m.ligar()
	m.entrada.de_verdade = "Webcam"
	m.entrada.passar(0.3, _barulho(0.3, 0.5))
	m._process(0.016)
	c.igual([m.estado, m.nivel()], [Estado.LIGANDO, 0.0], "ainda e o som do anterior")
	m.entrada.de_verdade = "Default"
	m.entrada.passar(0.1, _barulho(0.1, 0.5))
	m._process(0.016)
	c.igual([m.estado, m.nivel() > 0.99], [Estado.OUVINDO, true], "agora e o novo")
	_acabar(m)


func teste_nome_em_duas_partes(c: Conferidor) -> void:
	for caso in [
		["Microfone (Realtek(R) Audio)", "Realtek(R) Audio", "Microfone"],
		["Conjunto de microfones (2- Tecnologia Intel® Smart Sound)", "2- Tecnologia Intel® Smart Sound", "Conjunto de microfones"],
		["CABLE Output (VB-Audio Virtual Cable)", "VB-Audio Virtual Cable", "CABLE Output"],
		["Built-in Audio Analog Stereo", "Built-in Audio Analog Stereo", ""],
		["(sem tipo)", "(sem tipo)", ""],
	]:
		c.igual(Array(Microfone.partes_do_nome(caso[0])), [caso[1], caso[2]], caso[0])


## O Godot nao tenta abrir de novo sozinho: quem libera a permissao ou reconecta o fio nao
## precisa sair da tela.
func teste_tenta_abrir_de_novo(c: Conferidor) -> void:
	var m := _novo("de_novo")
	m.entrada.deixa_ligar = false
	m.ligar()
	m._process(Microfone.TENTA_DE_NOVO_S)
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.NEGADO, 2], "ainda sem permissao")
	m.entrada.deixa_ligar = true
	m._process(1.0)
	c.igual(m.estado, Estado.NEGADO, "espera a hora")
	m._process(Microfone.TENTA_DE_NOVO_S)
	c.igual(m.estado, Estado.LIGANDO, "permissao liberada")
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "ouve")
	m.entrada.passar(1.2)
	m._process(0.016)
	c.igual(m.estado, Estado.DESCONECTADO, "o som parou")
	var mudou := [0]
	m.estado_mudou.connect(func(_e: Estado): mudou[0] += 1)
	m._process(Microfone.TENTA_LOGO_S)
	m._process(Microfone.TENTA_DE_NOVO_S)
	c.igual([m.entrada.vezes_que_ligou, mudou[0]], [5, 0], "uma vez logo e outra depois, sem piscar o aviso")
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "o som voltou")
	_acabar(m)


## O motivo so aparece ao tentar abrir: quando o som para no meio da musica, tenta logo, e uma vez.
func teste_para_no_meio_e_diz_o_motivo(c: Conferidor) -> void:
	var m := _novo("motivo_ja")
	m.ligar()
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	m.entrada.deixa_ligar = false
	m.entrada.por_que = Entrada.Causa.OCUPADO
	m.entrada.passar(1.2)
	m._process(0.016)
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.DESCONECTADO, 1], "abrir pode congelar a tela: o aviso vem antes")
	m._process(Microfone.TENTA_LOGO_S)
	c.igual([m.estado, m.motivo(), m.entrada.vezes_que_ligou], [Estado.NEGADO, Microfone.Motivo.OCUPADO, 2], "logo diz ocupado")
	m._process(1.0)
	c.igual(m.entrada.vezes_que_ligou, 2, "e depois espera a hora de sempre")
	m.entrada.deixa_ligar = true
	m._process(Microfone.TENTA_DE_NOVO_S)
	m.entrada.passar(Microfone.LIGA_S + 0.1)
	for i in 5:
		m._process(0.1)
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.DESCONECTADO, 3], "abriu e nao mandou nada: nao fica tentando sem parar")
	_acabar(m)


## Voltar do Windows com a permissao liberada: nao precisa esperar nem sair da tela.
func teste_volta_a_ouvir_quando_a_janela_volta(c: Conferidor) -> void:
	var m := _novo("janela")
	m.entrada.deixa_ligar = false
	m.ligar()
	m.entrada.deixa_ligar = true
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.LIGANDO, 2], "permissao liberada")
	var zeros := PackedFloat32Array()
	zeros.resize(44100 * 3)
	m.entrada.passar(2.3, zeros)
	m._process(0.016)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.MUDO, 3], "mudo: reabre sem piscar o aviso")
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "ouve")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	c.igual(m.entrada.vezes_que_ligou, 3, "ouvindo, nao mexe")
	_acabar(m)


func teste_barrinha_de_entrada(c: Conferidor) -> void:
	var m := _novo("nivel")
	c.igual(m.nivel(), 0.0, "desligado")
	m.ligar()
	for caso in [[0.5, 1.0], [0.0316, 0.55], [0.001, 0.0]]:
		m.entrada.passar(1.5, _barulho(1.5, caso[0]))
		m._process(0.016)
		c.perto(m.nivel(), caso[1], 0.02, "volume %s" % caso[0])
	_acabar(m)


## Interface de audio pode mandar o som so num canal. Microfone comum manda nos dois.
func teste_som_num_canal_so(c: Conferidor) -> void:
	var som := _barulho(1.0, 0.1)
	for caso in [["so na direita", 0.0, 1.0], ["direita, com chiado na esquerda", 0.02, 1.0], ["so na esquerda", 1.0, 0.0], ["igual nos dois", 1.0, 1.0], ["um pouco mais forte na direita", 1.0, 1.5]]:
		var canais := Canais.new()
		var saiu := PackedFloat32Array()
		for i in range(0, som.size(), 441):
			var bloco := PackedVector2Array()
			for v in som.slice(i, i + 441):
				bloco.append(Vector2(v * caso[1], v * caso[2]))
			saiu.append_array(canais.juntar(bloco))
		c.igual(saiu, som, caso[0] + ": inteiro e com a mesma forca")


func teste_ouve_o_violino_em_cada_taxa(c: Conferidor) -> void:
	for taxa in [16000.0, 44100.0, 48000.0]:
		for forca in [1.0, 0.03]:
			var m := _novo("taxa_%d_%s" % [taxa, forca])
			m.entrada.taxa_de_agora = taxa
			var ouvidas := []
			m.aconteceu.connect(func(e: Dictionary): if e.tipo == "tocou": ouvidas.append(e.nota))
			var v := Violino.new(taxa, 1.6)
			for i in 3:
				v.nota(0.1 + 0.5 * i, 0.45, [440.0, 493.88, 554.37][i])
			for i in v.som.size():
				v.som[i] *= forca
			m.ligar()
			m.entrada.passar(1.6, v.som)
			m._process(0.016)
			c.igual(ouvidas, [69, 71, 73], "%d Hz, forca %s" % [taxa, forca])
			_acabar(m)


func teste_som_para_de_chegar(c: Conferidor) -> void:
	var m := _novo("para")
	m.ligar()
	m.entrada.passar(0.2, _barulho(0.2))
	m._process(0.016)
	m.entrada.passar(1.2)
	m._process(0.016)
	c.igual(m.estado, Estado.DESCONECTADO, "um segundo sem som nenhum chegando")
	m.entrada.passar(0.2, _barulho(0.2))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "quando o som volta")
	_acabar(m)


func teste_silencio_total_e_mudo(c: Conferidor) -> void:
	var m := _novo("mudo")
	var zeros := PackedFloat32Array()
	zeros.resize(44100 * 3)
	m.ligar()
	m.entrada.passar(2.3, zeros)
	m._process(0.016)
	c.igual(m.estado, Estado.MUDO, "so zeros por mais de 2 s")
	m.entrada.passar(0.3, _barulho(0.3, 0.00006))
	m._process(0.016)
	c.igual(m.estado, Estado.MUDO, "o chiado de um aparelho mudo ainda e mudo")
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "quando chega som")
	_acabar(m)


## No Windows, o Godot fica preso no microfone que nao abre. O jogo prova antes de trocar.
func teste_um_que_nao_abre_nao_estraga_os_outros(c: Conferidor) -> void:
	for prova in [false, true]:
		var m := _novo("nao_abre")
		m.entrada.nomes = PackedStringArray(["Default", "Quebrado", "USB"])
		m.entrada.nao_abrem = PackedStringArray(["Quebrado"])
		m.entrada.prova = prova
		m.ligar()
		m.entrada.passar(0.1, _barulho(0.1))
		m._process(0.016)
		m.escolher("Quebrado")
		m._process(0.016)
		m.entrada.passar(Microfone.LIGA_S + 0.1)
		m._process(0.016)
		c.igual(m.estado, Estado.DESCONECTADO, "o que nao abre")
		m.escolher("USB")
		m._process(0.016)
		m.entrada.passar(0.1, _barulho(0.1))
		m._process(0.016)
		if prova:
			c.igual([m.estado, m.nome_atual(), m.entrada.escolhido()], [Estado.OUVINDO, "USB", "USB"], "o bom, depois dele")
		else:
			c.certo(m.estado == Estado.NEGADO and m.preso(), "sem a prova, o Godot fica preso")
			c.certo("abra de novo" in m.texto_do_estado(), "e o jogo diz o que fazer: " + m.texto_do_estado())
		_acabar(m)


func teste_prova_de_novo_o_que_nao_abria(c: Conferidor) -> void:
	var m := _novo("prova_de_novo")
	m.entrada.prova = true
	m.entrada.nao_abrem = PackedStringArray(["USB"])
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	c.igual(m.estado, Estado.LIGANDO, "provando")
	m._process(0.016)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.DESCONECTADO, "Default"], "nao abre, e o Godot segue solto")
	m.entrada.nao_abrem.clear()
	m._process(Microfone.TENTA_DE_NOVO_S)
	m._process(0.016)
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "USB"], "quando passa a abrir, o jogo volta sozinho")
	# Ja esta nele: abrir outra tela nao prova de novo.
	var antes: int = m.entrada.provados.size()
	m.ligar()
	c.igual(m.entrada.provados.size(), antes, "sem prova a toa")
	_acabar(m)


## So o escolhido falha: a prova diz por que, o jogo segue solto, e outro da lista abre.
func teste_so_o_escolhido_nao_abre(c: Conferidor) -> void:
	for caso in [[Entrada.Causa.OCUPADO, Microfone.Motivo.ESTE_OCUPADO], [Entrada.Causa.NAO_SEI, Microfone.Motivo.ESTE_NAO_ABRIU], [Entrada.Causa.SEM_PERMISSAO, Microfone.Motivo.SEM_PERMISSAO]]:
		var m := _novo("so_este")
		m.entrada.prova = true
		m.entrada.nao_abrem = PackedStringArray(["USB"])
		m.entrada.por_que = caso[0]
		m.opcoes.guardar_microfone("USB")
		m.ligar()
		c.igual(m.motivo(), Microfone.Motivo.OUTRO, "ainda provando")
		m._process(0.016)
		c.igual([m.estado, m.motivo(), m.entrada.escolhido()], [Estado.DESCONECTADO, caso[1], "Default"], "o motivo")
		m._process(Microfone.TENTA_DE_NOVO_S)
		c.igual(m.motivo(), caso[1], "provando de novo, o motivo fica")
		m._process(0.016)
		m.experimentar("Webcam")
		c.igual(m.motivo(), Microfone.Motivo.OUTRO, "testando outro, some")
		_abrir_e_ouvir(m)
		c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "Webcam"], "outro abre")
		_acabar(m)


## O escolhido para no meio e segue na lista. O jogo passa pelo padrao antes de fechar, senao
## ficaria preso.
func teste_o_escolhido_cai_e_segue_na_lista(c: Conferidor) -> void:
	var m := _novo("cai")
	m.entrada.prova = true
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	_abrir_e_ouvir(m)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "USB"], "ouvindo")
	m.entrada.nao_abrem = PackedStringArray(["USB"])
	m.entrada.por_que = Entrada.Causa.OCUPADO
	m.entrada.passar(1.2)
	m._process(0.016)
	m._process(Microfone.TENTA_LOGO_S)
	c.igual(m.entrada.escolhido(), "Default", "solto")
	m._process(0.016)
	c.igual([m.estado, m.motivo()], [Estado.DESCONECTADO, Microfone.Motivo.ESTE_OCUPADO], "diz o motivo")
	m.escolher("Webcam")
	_abrir_e_ouvir(m)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "Webcam"], "outro abre, sem reiniciar")
	_acabar(m)


## O escolhido para de abrir no menu, entre uma tela e outra. A tela nova diz o motivo, e outro da
## lista abre.
func teste_tomado_entre_as_telas(c: Conferidor) -> void:
	for caso in [[Entrada.Causa.OCUPADO, Microfone.Motivo.ESTE_OCUPADO], [Entrada.Causa.NAO_SEI, Microfone.Motivo.ESTE_NAO_ABRIU]]:
		for mudo in [false, true]:
			var antes := _novo("tomado")
			antes.entrada.prova = true
			antes.opcoes.guardar_microfone("USB")
			antes.ligar()
			_abrir_e_ouvir(antes)
			if mudo:
				antes.entrada.passar(2.1, _barulho(2.1, 0.0))
				antes._process(0.016)
			c.igual([antes.estado, antes.entrada.escolhido()], [Estado.MUDO if mudo else Estado.OUVINDO, "USB"], "antes")
			antes.desligar()
			var m := _novo("tomado")
			m.entrada = antes.entrada
			m.opcoes.guardar_microfone("USB")
			m.entrada.nao_abrem = PackedStringArray(["USB"])
			m.entrada.por_que = caso[0]
			m.ligar()
			m._process(0.016)
			c.igual([m.estado, m.motivo(), m.sabe_o_motivo()], [Estado.DESCONECTADO, caso[1], true], "diz o motivo; mudo: %s" % mudo)
			m.experimentar("Webcam")
			_abrir_e_ouvir(m)
			c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "Webcam"], "outro abre; mudo: %s" % mudo)
			_acabar(m)
			antes.free()


## O escolhido segue vivo no menu, mas nao abriria de novo. A tela nova ouve por ele, sem fechar. O que
## chegou enquanto ninguem ouvia nao vira nota.
func teste_vivo_mas_nao_abre_de_novo(c: Conferidor) -> void:
	for causa in [Entrada.Causa.OCUPADO, Entrada.Causa.NAO_SEI, Entrada.Causa.SEM_PERMISSAO]:
		for escolhido in ["USB", "Default"]:
			var antes := _novo("vivo")
			antes.entrada.prova = true
			antes.opcoes.guardar_microfone(escolhido)
			antes.ligar()
			_abrir_e_ouvir(antes)
			c.igual([antes.estado, antes.entrada.escolhido()], [Estado.OUVINDO, escolhido], "antes")
			antes.desligar()
			var m := _novo("vivo")
			m.entrada = antes.entrada
			m.opcoes.guardar_microfone(escolhido)
			m.entrada.nao_reabrem = PackedStringArray([escolhido])
			m.entrada.por_que = causa
			var violino := Violino.new(44100.0, 0.2)
			violino.nota(0.0, 0.2, 440.0)
			m.entrada.fila.append_array(violino.som)
			var notas := []
			m.leu.connect(func(l: Dictionary): notas.append(l.nota))
			m.aconteceu.connect(func(_e: Dictionary): notas.append("nota"))
			m.ligar()
			var texto := "%s, %s" % [escolhido, Entrada.Causa.keys()[causa]]
			c.igual(m.entrada.disponiveis(), 0, texto + ": o som velho foi jogado fora")
			m.entrada.passar(0.5, _barulho(0.5))
			m._process(0.016)
			c.igual([m.estado, m.preso()], [Estado.OUVINDO, false], texto + ": segue ouvindo")
			c.certo(not notas.is_empty() and notas.all(func(n): return n is int and n < 0), texto + ": nenhuma nota do som velho")
			m.experimentar("Webcam")
			_abrir_e_ouvir(m)
			c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "Webcam"], texto + ": e outro da lista abre")
			_acabar(m)
			antes.free()


## Outro programa pegou o microfone no menu, e ele segue aberto, so com silencio. O jogo ve em outro
## processo se ele ainda abre: se nao, diz o motivo; se abre, e um mudo, e o som dele nao para.
func teste_aproveitado_que_so_manda_silencio(c: Conferidor) -> void:
	for escolhido in ["USB", "Default"]:
		for caso in [
			["abre", [], Entrada.Causa.NAO_SEI, Estado.MUDO, Microfone.Motivo.OUTRO],
			["ocupado", [escolhido], Entrada.Causa.OCUPADO, Estado.DESCONECTADO, Microfone.Motivo.ESTE_OCUPADO],
			["nao abre", [escolhido], Entrada.Causa.NAO_SEI, Estado.DESCONECTADO, Microfone.Motivo.ESTE_NAO_ABRIU],
			["e tambem o padrao", ["USB", "Default"], Entrada.Causa.OCUPADO, Estado.NEGADO, Microfone.Motivo.OCUPADO],
			["voltou a tempo", [escolhido], Entrada.Causa.OCUPADO, Estado.OUVINDO, Microfone.Motivo.OUTRO],
		]:
			var texto := "%s, %s" % [escolhido, caso[0]]
			var antes := _novo("silencio")
			antes.entrada.prova = true
			antes.opcoes.guardar_microfone(escolhido)
			antes.ligar()
			_abrir_e_ouvir(antes)
			antes.desligar()
			var m := _novo("silencio")
			m.entrada = antes.entrada
			m.opcoes.guardar_microfone(escolhido)
			m.entrada.nao_reabrem = PackedStringArray(caso[1])
			m.entrada.por_que = caso[2]
			var provas: int = m.entrada.provados.size()
			var ligou: int = m.entrada.vezes_que_ligou
			m.ligar()
			m.entrada.passar(0.4, _barulho(0.4, 0.0))
			m._process(0.016)
			c.igual([m.estado, m._provando], [Estado.LIGANDO, false], texto + ": ainda cedo")
			m.entrada.passar(0.2, _barulho(0.2, 0.0))
			m._vigiar()
			c.igual([m._provando, m.entrada.provados.size()], [true, provas + 1], texto + ": ve se ainda abre")
			m.entrada.passar(0.1, _barulho(0.1, 0.001 if caso[0] == "voltou a tempo" else 0.0))
			m._process(0.016)
			m._process(0.016)
			if caso[3] == Estado.MUDO:
				m.entrada.passar(1.5, _barulho(1.5, 0.0))
				m._process(0.016)
			var espera: Array = [caso[3], caso[4]]
			if escolhido == "Default" and caso[3] == Estado.DESCONECTADO:
				espera = [Estado.NEGADO, Microfone.Motivo.OCUPADO if caso[2] == Entrada.Causa.OCUPADO else Microfone.Motivo.NAO_ABRIU]
			c.igual([m.estado, m.motivo()], espera, texto)
			if caso[3] in [Estado.MUDO, Estado.OUVINDO]:
				c.igual([m.entrada.vezes_que_ligou, m.entrada.provados.size()], [ligou, provas + 1], texto + ": nao fechou, e nao prova outra vez")
			m.entrada.nao_reabrem = PackedStringArray()
			m._process(Microfone.TENTA_DE_NOVO_S)
			_abrir_e_ouvir(m)
			c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, escolhido], texto + ": o programa largou, e volta sozinho")
			_acabar(m)
			antes.free()


## O escolhido manda so silencio, e o padrao nao abre. Fechar prenderia o jogo ate o padrao voltar: ele diz
## o motivo e segue ouvindo pelo escolhido.
func teste_calado_sem_o_padrao(c: Conferidor) -> void:
	for causa in [[Entrada.Causa.OCUPADO, Microfone.Motivo.OCUPADO], [Entrada.Causa.NAO_SEI, Microfone.Motivo.NAO_ABRIU], [Entrada.Causa.SEM_PERMISSAO, Microfone.Motivo.SEM_PERMISSAO]]:
		for caso in ["tirou do mudo", "voltou do Windows", "outra tela", "outro da lista", "o padrao voltou", "so o padrao voltou", "parou"]:
			var texto := "%s, %s" % [Entrada.Causa.keys()[causa[0]], caso]
			var m := _novo("sem_padrao")
			m.entrada.prova = true
			m.entrada.de_verdade = "USB"
			m.entrada.ligado = true
			m.opcoes.guardar_microfone("USB")
			m.entrada.nao_reabrem = PackedStringArray(["Default", "USB"])
			m.entrada.por_que = causa[0]
			_calar_sem_o_padrao(m)
			var no_aviso := [Estado.NEGADO, causa[1], false, true]
			c.igual([m.estado, m.motivo(), m.preso(), m.entrada.ligado], no_aviso, texto + ": diz o motivo, sem fechar")
			m.entrada.passar(2.5, _barulho(2.5, 0.0))
			m._process(0.016)
			c.igual([m.estado, m.motivo(), m.preso(), m.entrada.ligado], no_aviso, texto + ": o motivo fica")
			var qual := "USB"
			match caso:
				"voltou do Windows":
					m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
					m._process(0.016)
					c.igual([m.estado, m.motivo(), m.preso(), m.entrada.ligado], no_aviso, texto + ": segue aberto")
				"outra tela":
					m.desligar()
					_calar_sem_o_padrao(m)
					c.igual([m.estado, m.motivo(), m.preso(), m.entrada.ligado], no_aviso, texto + ": o mesmo aviso")
				"outro da lista":
					qual = "Webcam"
					m.experimentar(qual)
				"o padrao voltou":
					m.entrada.nao_reabrem = PackedStringArray()
					var ligou: int = m.entrada.vezes_que_ligou
					m._process(Microfone.TENTA_DE_NOVO_S)
					m._process(0.016)
					c.igual(m.entrada.vezes_que_ligou, ligou, texto + ": passa pelo padrao, e prova outra vez")
					m._process(0.016)
					c.igual([m.estado, m.entrada.escolhido(), m.entrada.vezes_que_ligou], [Estado.LIGANDO, "USB", ligou + 1], texto + ": abre de novo")
				"so o padrao voltou":
					m.entrada.nao_reabrem = PackedStringArray(["USB"])
					m._process(Microfone.TENTA_DE_NOVO_S)
					m._process(0.016)
					c.igual([m.estado, m.sabe_o_motivo(), m.entrada.escolhido()], [Estado.DESCONECTADO, true, "Default"], texto + ": agora e so este")
					qual = "Webcam"
					m.experimentar(qual)
				"parou":
					m.entrada.passar(1.2)
					m._process(0.016)
					c.igual(m.estado, Estado.DESCONECTADO, texto)
					m.entrada.nao_reabrem = PackedStringArray()
					m._process(Microfone.TENTA_LOGO_S)
			_abrir_e_ouvir(m)
			c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, qual], texto + ": ouve")
			_acabar(m)


func _calar_sem_o_padrao(m: Microfone) -> void:
	m.ligar()
	m.entrada.passar(0.6, _barulho(0.6, 0.0))
	m._vigiar()
	m._process(0.016)


## No Windows, o microfone bom segue aberto de uma tela para a outra: nada de provar de novo. O mudo
## fecha, porque a pessoa pode ter liberado a permissao. Fora do Windows, fecha sempre.
func teste_fica_aberto_entre_as_telas(c: Conferidor) -> void:
	for caso in [[true, false, true], [true, true, false], [false, false, false]]:
		var m := _novo("fica")
		m.entrada.prova = caso[0]
		m.opcoes.guardar_microfone("USB")
		m.ligar()
		_abrir_e_ouvir(m)
		if caso[1]:
			m.entrada.passar(2.1, _barulho(2.1, 0.0))
			m._process(0.016)
		m.desligar()
		c.igual([m.estado, m.entrada.ligado], [Estado.DESLIGADO, caso[2]], "%s" % [caso])
		var provas: int = m.entrada.provados.size()
		m.ligar()
		_abrir_e_ouvir(m)
		c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "USB"], "a tela nova ouve: %s" % [caso])
		c.igual(m.entrada.provados.size() - provas, 1 if caso[1] else 0, "provas: %s" % [caso])
		_acabar(m)


## A prova diz que o padrao nao abre, mas o jogo esta com ele aberto: passa para o escolhido.
func teste_padrao_ja_aberto_serve_de_passagem(c: Conferidor) -> void:
	var m := _novo("passagem")
	m.entrada.prova = true
	m.ligar()
	_abrir_e_ouvir(m)
	m.experimentar("USB")
	m._process(Microfone.ESPERA_PARA_ABRIR_S - 0.01)
	m._abrir()
	m.entrada.nao_abrem = PackedStringArray(["Default"])
	_abrir_e_ouvir(m)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "USB"], "abre")
	_acabar(m)


## O de antes morre enquanto a pessoa anda pela lista: o jogo passa para o novo sem fechar.
func teste_o_de_antes_para_na_lista(c: Conferidor) -> void:
	var m := _novo("na_lista")
	m.entrada.prova = true
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	_abrir_e_ouvir(m)
	m.entrada.nao_abrem = PackedStringArray(["USB"])
	m.experimentar("Webcam")
	_abrir_e_ouvir(m)
	c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, "Webcam"], "abre")
	_acabar(m)


## Enquanto o novo e provado, o anterior segue aberto e mandando som, que ninguem le. Esse resto nao
## pode passar por som do novo: um mudo diria "Estou te ouvindo".
func teste_resto_do_anterior_nao_e_do_novo(c: Conferidor) -> void:
	for jeito in ["na lista", "de uma tela para outra"]:
		for mudo in [false, true]:
			var m := _novo("resto")
			m.entrada.prova = true
			m.opcoes.guardar_microfone("USB")
			m.ligar()
			_abrir_e_ouvir(m)
			c.igual(m.estado, Estado.OUVINDO, "o anterior ouve")
			if jeito == "na lista":
				m.experimentar("Webcam")
			else:
				m.desligar()
				m.opcoes.guardar_microfone("Webcam")
				m.ligar()
			var violino := Violino.new(44100.0, 0.1)
			violino.nota(0.0, 0.1, 440.0)
			m.entrada.fila.append_array(violino.som)
			m._process(Microfone.ESPERA_PARA_ABRIR_S + 0.01)
			m._process(0.016)
			var o_que := "%s, mudo: %s" % [jeito, mudo]
			c.igual(m.entrada.escolhido(), "Webcam", o_que + ": trocou")
			for i in 20:
				OS.delay_msec(5)
				m._process(0.016)
				if m.estado != Estado.LIGANDO or m.abriu() or m.leitura.nota >= 0:
					break
			c.igual([m.estado, m.abriu(), m.leitura.nota], [Estado.LIGANDO, false, -1], o_que + ": ainda nada do novo")
			m.entrada.passar(2.1, _barulho(2.1, 0.0) if mudo else _barulho(2.1))
			m._process(0.016)
			c.igual(m.estado, Estado.MUDO if mudo else Estado.OUVINDO, o_que + ": o novo")
			_acabar(m)


## So diz "Sem microfone" se o aparelho saiu do computador. Senao, espera a prova.
func teste_quando_sabe_o_motivo(c: Conferidor) -> void:
	for saiu in [false, true]:
		var m := _novo("sabe")
		m.entrada.prova = true
		m.opcoes.guardar_microfone("USB")
		m.ligar()
		_abrir_e_ouvir(m)
		m.entrada.nao_abrem = PackedStringArray(["USB"])
		if saiu:
			m.entrada.nomes = PackedStringArray(["Default", "Webcam"])
		m._desde_a_lista = 0.0
		m.entrada.passar(1.2)
		m._process(0.016)
		c.igual([m.estado, m.sabe_o_motivo()], [Estado.DESCONECTADO, false], "acabou de parar")
		m._process(0.016)
		c.igual(m.sabe_o_motivo(), saiu, "ja olhou a lista; saiu: %s" % saiu)
		m._process(Microfone.TENTA_LOGO_S)
		m._process(0.016)
		c.igual([m.sabe_o_motivo(), m.motivo()], [true, Microfone.Motivo.OUTRO if saiu else Microfone.Motivo.ESTE_NAO_ABRIU], "depois da prova")
		_abrir_e_ouvir(m)
		c.igual([m.estado == Estado.OUVINDO, m._sumiu], [saiu, false], "o padrao assume, e o que saiu fica para tras")
		_acabar(m)


func _abrir_e_ouvir(m: Microfone) -> void:
	m._process(Microfone.ESPERA_PARA_ABRIR_S + 0.01)
	m._process(0.016)
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)


## O escolhido sai no meio e o proximo demora: o som do antigo nao diz que o novo abriu.
func teste_o_proximo_ainda_nao_abriu(c: Conferidor) -> void:
	var m := _novo("proximo")
	m.entrada.prova = true
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	m._process(0.016)
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual([m.estado, m.abriu()], [Estado.OUVINDO, true], "ouvindo o escolhido")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam"])
	m.conferir_lista()
	c.igual([m.estado, m.abriu()], [Estado.LIGANDO, false], "provando o proximo")
	m._process(0.016)
	c.igual([m.estado, m.abriu()], [Estado.LIGANDO, false], "ligado, sem som ainda")
	m.entrada.passar(0.1, _barulho(0.1, 0.0))
	c.igual(m.abriu(), true, "chegou o primeiro som, mesmo que silencio")
	for i in 5:
		m._process(0.016)
		m.entrada.passar(0.5, _barulho(0.5, 0.0))
	m._process(0.016)
	c.igual(m.estado, Estado.MUDO, "o silencio dele conta desde que ele abriu")
	_acabar(m)


## Com outro escolhido ou no automatico, com cada causa. Quando o padrao abre, volta sozinho.
func teste_padrao_que_nao_abre(c: Conferidor) -> void:
	for escolhido in ["USB", "Default"]:
		for caso in [[Entrada.Causa.NAO_SEI, "Feche outros programas"], [Entrada.Causa.OCUPADO, "só para ele"], [Entrada.Causa.SEM_PERMISSAO, "Privacidade e segurança"]]:
			var m := _novo("padrao")
			m.entrada.prova = true
			m.entrada.nao_abrem = PackedStringArray(["Default"])
			m.entrada.por_que = caso[0]
			m.opcoes.guardar_microfone(escolhido)
			m.ligar()
			m._process(0.016)
			c.igual([m.estado, m.preso(), m.causa], [Estado.NEGADO, escolhido == "USB", caso[0]], "o padrao nao abre, com %s" % escolhido)
			c.certo(caso[1] in m.texto_do_estado(), "o que fazer: " + m.texto_do_estado())
			c.igual("microfone padrão" in m.texto_do_estado(), caso[0] != Entrada.Causa.SEM_PERMISSAO, "diz que e o padrao")
			# A pessoa trocou o padrao no Windows.
			m.entrada.nao_abrem.clear()
			m._process(Microfone.TENTA_DE_NOVO_S)
			m._process(0.016)
			m.entrada.passar(0.1, _barulho(0.1))
			m._process(0.016)
			c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, escolhido], "volta sozinho")
			_acabar(m)


## O jogo ja passou do padrao, e depois ele para de abrir: troca assim mesmo.
func teste_padrao_quebra_depois(c: Conferidor) -> void:
	var m := _novo("padrao_depois")
	m.entrada.prova = true
	for nome in ["Webcam", "USB"]:
		m.escolher(nome)
		if nome == "Webcam":
			m.ligar()
		m._process(0.016)
		m.entrada.passar(0.1, _barulho(0.1))
		m._process(0.016)
		c.igual([m.estado, m.entrada.escolhido()], [Estado.OUVINDO, nome], nome)
		m.entrada.nao_abrem = PackedStringArray(["Default"])
	_acabar(m)


## O texto do Godot 4.7.2 no Windows: o codigo sai com sinal, e ganha oito letras "f".
func teste_motivo_no_erro_do_godot(c: Conferidor) -> void:
	const TEXTO := "Condition \"hr != ((HRESULT)0L)\" is true. Returning: ERR_CANT_OPEN WASAPI: Initialize failed with error 0x%s."
	for caso in [["ffffffff8889000a", Entrada.Causa.OCUPADO], ["FFFFFFFF8889000A", Entrada.Causa.OCUPADO], ["8889000a", Entrada.Causa.OCUPADO],
			["ffffffff80070005", Entrada.Causa.SEM_PERMISSAO], ["ffffffff88890004", Entrada.Causa.NAO_SEI]]:
		c.igual(Entrada.causa_do_erro(TEXTO % caso[0]), caso[1], caso[0])
	c.igual(Entrada.causa_do_erro(""), Entrada.Causa.NAO_SEI, "sem erro nenhum")


func teste_permissao_do_windows(c: Conferidor) -> void:
	var resposta := "\r\nHKEY_CURRENT_USER\\SOFTWARE\\...\\microphone\r\n    Value    REG_SZ    %s\r\n\r\n"
	c.igual([Entrada.negado([resposta % "Deny"]), Entrada.negado([resposta % "Allow"]), Entrada.negado([""]), Entrada.negado([])], [true, false, false, false], "o que o reg responde")


## A prova nao conta o tempo: abre de novo e ve na hora. Um microfone que so manda o primeiro
## som bem depois tambem passa.
func teste_o_processo_que_prova(c: Conferidor) -> void:
	for caso in [["USB", [], Entrada.SAIU_ABRE], ["Quebrado", ["Quebrado"], Entrada.SAIU_NAO_ABRE]]:
		var p := Prova.new(caso[0])
		p.entrada = Falsa.new()
		p.entrada.nao_abrem = PackedStringArray(caso[1])
		p.entrada.ligar()
		p.entrada.nome_que_nao_troca = caso[0]
		c.igual(p.conferir(5000), 0, "o Godot ainda esta no padrao")
		p.entrada.nome_que_nao_troca = ""
		p.entrada.escolher(caso[0])
		c.igual(p.conferir(5100), caso[2], "%s, sem chegar som" % caso[0])
		p.entrada.nome_que_nao_troca = caso[0]
		p.entrada.de_verdade = "Default"
		p.entrada.ligar()
		c.igual(p.conferir(Prova.NO_MAXIMO_MS + 1), Entrada.SAIU_SEM_SABER, "nunca passou: nao da o microfone como ruim")
		p.free()
	c.igual([_resposta(Entrada.SAIU_OCUPADO), _resposta(Entrada.SAIU_SEM_PERMISSAO)], [Entrada.Prova.OCUPADO, Entrada.Prova.SEM_PERMISSAO], "o motivo chega ao jogo")
	c.igual([Entrada.Causa.NAO_SEI, Entrada.Causa.OCUPADO, Entrada.Causa.SEM_PERMISSAO].map(func(causa): return _resposta(Prova.saida_do_padrao(causa))),
			[Entrada.Prova.PADRAO_NAO_ABRE, Entrada.Prova.PADRAO_OCUPADO, Entrada.Prova.PADRAO_SEM_PERMISSAO], "e o do padrao tambem")
	c.igual([_resposta(Entrada.SAIU_ABRE), _resposta(Entrada.SAIU_NAO_ABRE), _resposta(Entrada.SAIU_PADRAO_NAO_ABRE), _resposta(Entrada.SAIU_SEM_SABER), _resposta(1)],
			[Entrada.Prova.ABRE, Entrada.Prova.NAO_ABRE, Entrada.Prova.PADRAO_NAO_ABRE, Entrada.Prova.ABRE, Entrada.Prova.ABRE], "na duvida, o jogo tenta")


func _resposta(saida: int) -> Entrada.Prova:
	return Entrada.resposta(saida)


## Num computador lento, o primeiro som demora. Ate la o jogo esta ligando: nao diz que o
## microfone sumiu, nem que esta mudo.
func teste_microfone_que_demora(c: Conferidor) -> void:
	for demora in [1.5, 3.4, 7.5]:
		var m := _novo("demora")
		m.ligar()
		for i in roundi(demora / 0.1):
			m.entrada.passar(0.1)
			m._process(0.1)
			c.igual(m.estado, Estado.LIGANDO, "aos %.1f s de %.1f" % [(i + 1) * 0.1, demora])
		# Os primeiros pedacos ainda vem em silencio.
		m.entrada.passar(0.3, _barulho(0.3, 0.0))
		m._process(0.1)
		c.igual(m.estado, Estado.LIGANDO, "silencio curto no comeco nao e mudo")
		m.entrada.passar(0.2, _barulho(0.2))
		m._process(0.1)
		c.igual([m.estado, m.entrada.vezes_que_ligou], [Estado.OUVINDO, 1], "ouve, sem abrir de novo")
		_acabar(m)


## Fone sem fio que falha: parte do som se perde, e o jogo continua sabendo a hora de cada nota.
func teste_som_que_se_perde(c: Conferidor) -> void:
	var m := _novo("perde")
	m.ligar()
	m.entrada.passar(1.0, _barulho(1.0))
	for falta in [0.3, 3.0]:
		m.entrada.passar(falta)
		m.entrada.passar(0.2, _barulho(0.2))
		m._process(0.016)
		c.igual(m.estado, Estado.OUVINDO, "voltou")
		c.perto(m.leitura.hora, m.entrada.agora_us() / 1e6, 0.06, "faltou %.1f s: a hora e a de agora" % falta)
	_acabar(m)


## O computador trava, e o som guardado chega depois, inteiro ou em pedacos: nada se perde.
func teste_som_que_se_atrasa(c: Conferidor) -> void:
	for pedaco in [44100, 4410]:
		var m := _novo("atrasa")
		m.ligar()
		m.entrada.passar(1.0, _barulho(1.0))
		m.entrada.passar(0.99)
		var som := _barulho(1.0)
		for i in range(0, 44100, pedaco):
			m.entrada.passar(0.01 if i == 0 else 0.0)
			_entregar(m, som.slice(i, i + pedaco))
		# A conta de um segundo inteiro de som demora.
		for i in 300:
			m._process(0.0)
			if m.leitura.hora > 2.5:
				break
			OS.delay_msec(10)
		c.perto(m.leitura.hora, m.entrada.agora_us() / 1e6, 0.06, "em pedacos de %d" % pedaco)
		_acabar(m)


## O computador entrega o som aos solavancos, com varias leituras de uma vez. Todas chegam a
## quem julga, em ordem, e as notas saem certas como no som que chega liso.
func teste_som_em_blocos_grandes(c: Conferidor) -> void:
	var musica := Musica.abrir("res://musicas/estrelinha")
	var b: float = musica.batida_s()
	var v := Violino.new(44100.0, 7.5 * b + 0.5)
	for i in 6:
		v.nota(0.5 + musica.notas[i].tempo * b, 0.95 * musica.notas[i].dura * b, Notas.nota_para_hz(musica.notas[i].midi))
	for bloco in [0.12, 0.4]:
		var m := _novo("blocos")
		var juiz := Juiz.new(musica)
		var horas := []
		m.ligar()
		var zero: float = m.entrada.agora_us() / 1e6 + 0.5 - musica.comeco_s
		m.aconteceu.connect(func(e: Dictionary): if e.tipo == "tocou": juiz.ouviu_tocar(e.hora - zero, e.nota))
		m.leu.connect(func(l: Dictionary):
			horas.append(l.hora)
			juiz.ler(l.hora - zero, l.hz, l.volume_db, l.tocando))
		var n := int(bloco * 44100)
		for i in range(0, v.som.size(), n):
			m.entrada.passar(bloco)
			_entregar(m, v.som.slice(i, i + n))
			OS.delay_msec(5)
			m._process(0.0)
		var maior := 0.0
		for i in range(1, horas.size()):
			c.certo(horas[i] >= horas[i - 1] - 0.001, "em ordem")
			maior = maxf(maior, horas[i] - horas[i - 1])
		c.certo(maior < 0.03, "blocos de %.2f s: sem buraco entre as leituras (o maior foi de %.3f s)" % [bloco, maior])
		c.igual(juiz.estados.slice(0, 6), [2, 2, 2, 2, 2, 2], "blocos de %.2f s: notas certas" % bloco)
		_acabar(m)


## O microfone novo demora a mandar o primeiro som, e so depois dele chega o resto do anterior.
func teste_resto_do_anterior_depois_da_demora(c: Conferidor) -> void:
	for demora in [0.6, 1.2]:
		var m := _novo("resto")
		m.ligar()
		OS.delay_msec(20)
		m.entrada.passar(demora)
		_entregar(m, _barulho(0.02))
		OS.delay_msec(150)
		var reconhecedor := m._reconhecedor
		m.entrada.passar(0.02)
		_entregar(m, _barulho(0.6, 0.5))
		OS.delay_msec(150)
		c.certo(m._reconhecedor != reconhecedor, "demorou %.1f s: o resto e jogado fora" % demora)
		m._process(0.016)
		c.certo(m.leitura.entrada_db < -20.0, "e nao mexe na barra")
		m.entrada.passar(0.3, _barulho(0.3))
		m._process(0.016)
		c.igual(m.estado, Estado.OUVINDO, "o novo segue")
		_acabar(m)


## Depois de uma falta, chega primeiro um pedacinho, e o resto logo depois. O resto e som bom.
func teste_som_em_duas_partes(c: Conferidor) -> void:
	for atraso in [0.02, 0.2]:
		var m := _novo("duas_partes")
		m.ligar()
		var horas := []
		m.leu.connect(func(l: Dictionary): horas.append(l.hora))
		m.entrada.passar(1.5, _barulho(1.5))
		var reconhecedor := m._reconhecedor
		m.entrada.passar(0.34)
		_entregar(m, _barulho(0.01))
		OS.delay_msec(100)
		m.entrada.passar(atraso)
		_entregar(m, _barulho(0.33 + atraso))
		OS.delay_msec(100)
		m.entrada.passar(0.2, _barulho(0.2))
		m._process(0.016)
		c.igual(m._reconhecedor, reconhecedor, "%.2f s depois: nada foi jogado fora" % atraso)
		horas.sort()
		var maior := 0.0
		for i in range(1, horas.size()):
			maior = maxf(maior, horas[i] - horas[i - 1])
		c.certo(maior < 0.03, "todas as leituras: o maior buraco foi de %.3f s" % maior)
		c.perto(m.leitura.hora, m.entrada.agora_us() / 1e6, 0.06, "e a hora e a de agora")
		_acabar(m)


## O Godot pode dizer que tem som e devolver um bloco vazio, se o microfone troca bem na hora.
func teste_bloco_vazio(c: Conferidor) -> void:
	var m := _novo("vazio")
	var falsa := FalsaVazia.new()
	m.entrada = falsa
	m.ligar()
	m.entrada.passar(0.5, _barulho(0.5))
	falsa.vazios = 3
	while falsa.vazios > 0 and m._linha.is_alive():
		OS.delay_msec(1)
	OS.delay_msec(20)
	c.certo(m._linha.is_alive() and m._trava.try_lock(), "segue ouvindo, sem prender o jogo")
	m._trava.unlock()
	m.entrada.passar(0.5, _barulho(0.5))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "e ouve o que vem depois")
	c.perto(m.leitura.hora, m.entrada.agora_us() / 1e6, 0.06, "na hora certa")
	_acabar(m)


class FalsaVazia extends Falsa:
	var vazios := 0

	func disponiveis() -> int:
		return 1 if vazios > 0 else super()

	func ler(quantas: int) -> PackedFloat32Array:
		if vazios > 0:
			vazios -= 1
			return PackedFloat32Array()
		return super(quantas)


## Uma gravacao com um buraco no meio diria um atraso errado.
func teste_gravacao_com_buraco_recomeca(c: Conferidor) -> void:
	var m := _novo("gravacao")
	m.ligar()
	m.entrada.passar(0.5, _barulho(0.5))
	m.guardar_som(1.0)
	m.entrada.passar(0.6, _barulho(0.6))
	m.entrada.passar(0.4)
	m.entrada.passar(0.6, _barulho(0.6))
	c.certo(m.pegar_som_guardado().is_empty(), "o que veio antes do buraco nao conta")
	m.entrada.passar(0.6, _barulho(0.6))
	c.certo(not m.pegar_som_guardado().is_empty(), "inteira, serve")
	_acabar(m)


## Mas a forca da musica sai dos pedacos, cada um na hora certa.
func teste_gravacao_com_buraco_em_pedacos(c: Conferidor) -> void:
	var m := _novo("pedacos")
	m.ligar()
	m.entrada.passar(0.5, _barulho(0.5))
	m.guardar_som(5.0)
	var comeco: float = m.entrada.agora_us() / 1e6
	c.certo(m.pedacos_ate_agora().is_empty(), "ainda nada")
	# Cada pedaco e um volume, para saber de quando e cada amostra.
	for vez in 3:
		var som := PackedFloat32Array()
		som.resize(int(0.8 * m._taxa))
		som.fill(0.1 * (vez + 1))
		m.entrada.passar(0.8, som)
		m.entrada.passar(0.4)
	var pedacos: Array = m.pedacos_ate_agora().pedacos
	var ouviu := 0.0
	var antes := 0.0
	for p: Dictionary in pedacos:
		c.certo(p.hora >= antes - 0.03, "em ordem")
		antes = p.hora + p.amostras.size() / m._taxa
		ouviu += p.amostras.size() / m._taxa
		for i in range(0, p.amostras.size(), 500):
			var hora: float = p.hora + i / m._taxa - comeco
			var vez := roundi(p.amostras[i] / 0.1) - 1
			c.certo(hora > vez * 1.2 - 0.06 and hora < vez * 1.2 + 0.86, "o som %d em %.2f s" % [vez + 1, hora])
	c.perto(ouviu, 2.4, 0.05, "nada do que chegou se perde")
	m.guardar_som(0.0)
	c.certo(m.pedacos_ate_agora().is_empty(), "solta tudo")
	_acabar(m)


static func _entregar(m: Microfone, som: PackedFloat32Array) -> void:
	m.entrada._trava.lock()
	m.entrada.fila.append_array(som)
	m.entrada._trava.unlock()
	while m.entrada.disponiveis() > 0:
		OS.delay_usec(500)
	OS.delay_msec(10)
