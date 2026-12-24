extends RefCounted
## Situacoes do microfone, com um microfone falso.

const Conferidor := preload("res://testes/conferidor.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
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
	DirAccess.remove_absolute(m.opcoes._arquivo)
	m.free()


static func _barulho(segundos: float) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(int(segundos * 44100))
	for i in x.size():
		x[i] = 0.001 * sin(i * 0.31)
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
	var de_novo := Opcoes.new(m.opcoes._arquivo)
	c.igual(de_novo.microfone(), "USB", "escolha guardada")
	m.opcoes = de_novo
	m.ligar()
	c.igual(m.nome_atual(), "USB", "microfone ao abrir de novo")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam"])
	m.ligar()
	c.igual(m.nome_atual(), "Default", "microfone quando o guardado nao esta no computador")
	c.igual(m.opcoes.microfone(), "USB", "a escolha continua guardada")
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
	c.igual(m.estado, Estado.DESCONECTADO, "ao puxar o cabo")
	m.entrada.nomes = PackedStringArray(["Default", "Webcam", "USB"])
	m.conferir_lista()
	c.igual(m.estado, Estado.LIGANDO, "ao conectar de novo")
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
	m.entrada.passar(0.1, _barulho(0.1))
	m._process(0.016)
	c.igual(m.estado, Estado.OUVINDO, "quando chega som")
	_acabar(m)
