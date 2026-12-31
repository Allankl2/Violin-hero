extends RefCounted
## Antes da primeira musica, o jogo mede o atraso pelo fone ou pela caixa, e espera a corda La.

const Conferidor := preload("res://testes/conferidor.gd")
const Teclado := preload("res://testes/teclado_e_mouse.gd")
const Falsa := preload("res://testes/entrada_falsa.gd")
const Pecas := preload("res://desenho/pecas.gd")
const Tela := preload("res://antes_da_musica/preparo_do_som.gd")
const Medidor := preload("res://microfone/medidor_de_atraso.gd")
const Microfone := preload("res://microfone/microfone.gd")
const OpcoesDoSom := preload("res://microfone/opcoes_do_som.gd")
const TelaDeOpcoes := preload("res://opcoes/tela_de_opcoes.gd")
const Violino := preload("res://testes/violino_simulado.gd")
const Motivo := Microfone.Motivo
const Passo := Tela.Passo
const ARQUIVO := "user://teste_preparo.cfg"


func teste_pecas_do_som_existem(c: Conferidor) -> void:
	var dados := Pecas.dados(Tela.PASTA)
	for peca in dados:
		for camada in dados[peca]:
			c.certo(ResourceLoader.exists("%s/%s.png" % [Tela.PASTA, camada.imagem]), "falta a imagem %s" % camada.imagem)


## Mede uma vez com cada jogo de aparelhos. Quem pulou nao ve a pergunta de novo.
func teste_quando_falta_medir(c: Conferidor) -> void:
	var m := _microfone()
	c.certo(m.falta_medir(), "nunca mediu")
	m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.08)
	c.certo(m.falta_medir(), "mediu, mas nao diz se foi pelo fone ou pela caixa")
	m.opcoes.guardar_usa_caixa(false)
	c.certo(not m.falta_medir(), "ja mediu")
	m.entrada.nome_saidas = PackedStringArray(["Default", "Caixa", "Fone novo"])
	c.certo(m.falta_medir(), "ligou um fone novo")
	m.opcoes.guardar_que_pulou(m.chave_do_atraso())
	c.certo(not m.falta_medir(), "pulou")
	m.entrada.nomes = PackedStringArray(["Default"])
	c.certo(not m.falta_medir(), "sem microfone, nao ha o que medir")
	m.free()


## Cada assobio e procurado sozinho, assim que chega.
func teste_procura_um_de_cada_vez(c: Conferidor) -> void:
	var som := preload("res://testes/teste_atraso.gd").gravar(44100.0, 0.09, 0.1, 0.004, 0.0, [2])
	var t := Medidor.instantes()
	for k in t.size():
		var saiu := 0.13 + t[k]
		var achou := Medidor.procurar_um(som.slice(0, int((saiu + Medidor.MAIOR_ATRASO_S + Medidor.DURA_S) * 44100.0)), 44100.0, saiu)
		if k == 2:
			c.certo(is_nan(achou), "o 3 nao chegou")
		else:
			c.perto(achou, 0.09, 0.001, "assobio %d" % (k + 1))


func na_arvore_do_fone_ate_a_musica(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	var fatos := _escutar(tela)
	c.igual([tela.passo, tela._dois.escolhido(), tela._na_faixa.texto], [Passo.FONE, 0, "Encoste o fone no microfone"], "comeca no fone, em Medir")
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(tela.passo, Passo.FONE, "o segundo Enter de um duplo nao passa")
	_soltar(tela)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual(tela.passo, Passo.FONE, "o microfone ainda esta abrindo")
	_abriu(tela)
	tela._process(0.016)
	c.igual([tela.passo, tela._linha.texto], [Passo.MEDINDO, ""], "abriu: mede sozinho")
	for i in 3:
		tela._sessao.procurou.emit(i + 1)
	c.igual([tela._linha.texto, _vistos(tela)], ["três bipes já ouvidos", 3], "acende um visto por bipe")
	tela._sessao.terminou.emit({"ok": true, "atraso_s": 0.08, "ouvidos": 6, "motivo": ""})
	c.igual([tela.passo, tela._na_faixa.texto, tela.microfone.opcoes.usa_caixa()], [Passo.PRONTO, "Já medi. Agora o fone no ouvido", false], "mediu")
	_tocar(tela, 62, 1.0)
	c.igual(fatos, [], "outra corda nao vale")
	_tocar(tela, 69, 0.2)
	c.igual(fatos, [], "um instante de La tambem nao")
	_tocar(tela, 69, 0.2)
	_tocar(tela, 69, 1.0)
	c.igual(fatos, ["pronto"], "a corda La segue, uma vez")
	_fechar(tela)


func na_arvore_pela_caixa(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_abriu(tela)
	_soltar(tela)
	Teclado.tecla(raiz, KEY_RIGHT)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual([tela.passo, tela._na_faixa.texto], [Passo.CAIXA, "Caixa mais baixa que o violino"], "Uso caixa")
	_soltar(tela)
	Teclado.clique(raiz, Tela.SO_UM.get_center())
	c.igual([tela.passo, tela._na_faixa.texto], [Passo.MEDINDO, "Fique quieto um instante"], "mede")
	c.certo(tela._nos.ondas_caixa.visible and not tela._nos.ondas_fone.visible, "as ondas saem da caixa")
	for caso in [[0, "nenhum bipe chegou"], [1, "só um bipe chegou"], [2, "só dois bipes chegaram"]]:
		tela._sessao.terminou.emit({"ok": false, "atraso_s": 0.0, "ouvidos": caso[0], "motivo": "nao_ouviu"})
		c.igual([tela.passo, tela._linha.texto, _vistos(tela), tela._embaixo.texto], [Passo.POUCOS, caso[1], caso[0], "Ou deixe a caixa mais perto do microfone"], "%d bipes" % caso[0])
	c.igual(tela.microfone.opcoes.usa_caixa(), false, "a troca so vale depois de medir")
	_soltar(tela)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual([tela.passo, _vistos(tela)], [Passo.MEDINDO, 0], "Medir de novo comeca do zero")
	tela._sessao.terminou.emit({"ok": true, "atraso_s": 0.1, "ouvidos": 5, "motivo": ""})
	c.igual([tela.passo, tela.microfone.opcoes.usa_caixa()], [Passo.PRONTO, true], "guarda que usa caixa")
	c.certo(tela._nos.fantasminha.visible and not tela._nos.fantasminha_de_fone.visible, "o fantasminha fica sem fone")
	_fechar(tela)


func na_arvore_pular_e_sair(c: Conferidor, raiz: Window) -> void:
	for caso in [[KEY_SPACE, "pronto", true], [KEY_ESCAPE, "saiu", false]]:
		var tela := _abrir(raiz)
		var fatos := _escutar(tela)
		_soltar(tela)
		Teclado.tecla(raiz, caso[0])
		c.igual([fatos, tela.microfone.opcoes.pulou(tela.microfone.chave_do_atraso())], [[caso[1]], caso[2]], OS.get_keycode_string(caso[0]))
		_fechar(tela)
	var tela := _abrir(raiz)
	var fatos := _escutar(tela)
	_soltar(tela)
	Teclado.clique(raiz, Tela.PULAR.get_center())
	Teclado.clique(raiz, Tela.MENU.get_center())
	c.igual(fatos, ["pronto", "saiu"], "com o mouse")
	_fechar(tela)


## Por Opcoes: o anel comeca no que esta em uso, e depois dos bipes acaba.
func na_arvore_medir_por_opcoes(c: Conferidor, raiz: Window) -> void:
	var m := _microfone()
	m.opcoes.guardar_usa_caixa(true)
	var tela := _abrir(raiz, m, true)
	var fatos := _escutar(tela)
	c.igual(tela._dois.escolhido(), 1, "em Uso caixa")
	_abriu(tela)
	_soltar(tela)
	Teclado.tecla(raiz, KEY_LEFT)
	Teclado.tecla(raiz, KEY_ENTER)
	tela._sessao.terminou.emit({"ok": true, "atraso_s": 0.05, "ouvidos": 6, "motivo": ""})
	c.igual([fatos, m.opcoes.usa_caixa()], [["pronto"], false], "acaba nos bipes, ja com o fone")
	_fechar(tela)


## So ruido, sem nenhum bipe: a tela nao diz que mediu, e o atraso de antes fica guardado.
func na_arvore_sem_bipe_a_medida_boa_fica(c: Conferidor, raiz: Window) -> void:
	var m := _microfone()
	var chave := m.chave_do_atraso()
	m.opcoes.guardar_atraso(chave, 0.08)
	var tela := _abrir(raiz, m, true)
	var fatos := _escutar(tela)
	_abriu(tela)
	tela._comecar_a_medir(false)
	for i in Medidor.QUANTOS:
		tela._sessao._chegadas.append(1.0 + 0.7 * i if i == 2 else NAN)
	tela._sessao._comecos.append(0.0)
	tela._sessao._acabou(Medidor.resumir(tela._sessao._atrasos()))
	c.igual([tela.passo, fatos], [Passo.POUCOS, []], "nao diz que mediu")
	c.perto(m.opcoes.atraso(chave), 0.08, 1e-6, "a medida boa fica")
	_fechar(tela)


## Trocou o microfone no meio dos bipes: a medida nao serve para nenhum dos dois.
func na_arvore_trocou_o_microfone_nos_bipes(c: Conferidor, raiz: Window) -> void:
	var m := _microfone()
	var tela := _abrir(raiz, m, true)
	_abriu(tela)
	tela._comecar_a_medir(false)
	var antes := m.chave_do_atraso()
	for i in Medidor.QUANTOS:
		tela._sessao._chegadas.append(Medidor.instantes()[i] + 0.08)
	tela._sessao._comecos.append(0.0)
	tela._sessao._chegadas.remove_at(5)
	tela._sessao._conta = Thread.new()
	tela._sessao._conta.start(func() -> float: return Medidor.instantes()[5] + 0.08)
	while tela._sessao._conta.is_alive():
		OS.delay_msec(1)
	m._em_uso = "Outro"
	for i in 2:
		tela._sessao._process(0.0)
	c.igual([tela.passo, _vistos(tela), tela._na_faixa.texto], [Passo.MUDOU, 0, "Outro"], "nao diz que mediu, nem que faltou bipe")
	c.certo(m.opcoes.atraso(antes) < 0.0 and m.opcoes.atraso(m.chave_do_atraso()) < 0.0, "nada guardado")
	_fechar(tela)


## O som dele parou de chegar no meio: volta para Medir do lado que a pessoa escolheu.
func na_arvore_o_microfone_para_nos_bipes(c: Conferidor, raiz: Window) -> void:
	for pela_caixa in [false, true]:
		var tela := _abrir(raiz, null, true)
		_abriu(tela)
		tela._comecar_a_medir(pela_caixa)
		tela._sessao._comecos.append(0.0)
		tela._sessao._chegadas.append(0.58)
		tela._sessao._acabou(tela._sessao._sem_som("microfone"))
		c.igual([tela.passo, _vistos(tela)], [Passo.CAIXA if pela_caixa else Passo.FONE, 0], "pela caixa: %s" % pela_caixa)
		_fechar(tela)


## Opcoes abre a medida. Depois dela, ou com Esc, volta para o mesmo botao.
func na_arvore_ida_e_volta_de_opcoes(c: Conferidor, raiz: Window) -> void:
	var jogo: Control = load("res://jogo/inicio.tscn").instantiate()
	raiz.add_child(jogo)
	jogo._abrir_opcoes(TelaDeOpcoes.Botao.ATRASO)
	jogo._tela._trava.aberta_ha = 1.0
	Teclado.tecla(raiz, KEY_ENTER)
	c.certo(jogo._tela is Tela and jogo._tela.so_medir, "abre a medida")
	jogo._tela.pronto.emit()
	c.certo(jogo._tela is TelaDeOpcoes, "volta para Opcoes")
	c.igual(jogo._tela._escolhas.escolhido(), TelaDeOpcoes.Botao.ATRASO, "no mesmo botao")
	jogo._medir_o_atraso()
	jogo._tela.saiu.emit()
	c.certo(jogo._tela is TelaDeOpcoes and jogo._tela._escolhas.escolhido() == TelaDeOpcoes.Botao.ATRASO, "Esc tambem")
	jogo.free()


## Sem microfone no meio dos bipes: a tela para neles, e o cartao fica um pouco. Voltou, comeca de novo.
func na_arvore_o_microfone_sai_na_medida(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_abriu(tela)
	tela._comecar_a_medir(false)
	tela.microfone.estado = Microfone.Estado.SEM_MICROFONE
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._sessao.medindo, tela.passo], [true, false, Passo.MEDINDO], "saiu")
	tela.microfone.estado = Microfone.Estado.OUVINDO
	_passar(tela, 1.3)
	c.certo(tela._sem_microfone.visible, "o cartao nao pisca")
	_passar(tela, 0.3)
	c.igual([tela._sem_microfone.visible, tela.passo], [false, Passo.FONE], "voltou")
	_fechar(tela)


## Os bipes param na hora. O aviso so vem quando o jogo sabe o motivo, ou depois de 1,5 s.
func na_arvore_o_aviso_espera_o_motivo(c: Conferidor, raiz: Window) -> void:
	for caso in [["USB", true, 0.7, Motivo.ESTE_OCUPADO], ["USB", false, 1.6, Motivo.ESTE_NAO_ABRIU], ["Default", false, 1.6, Motivo.NAO_ABRIU]]:
		var tela := _abrir(raiz)
		var m := tela.microfone
		m._em_uso = caso[0]
		_abriu(tela)
		tela._comecar_a_medir(false)
		m.estado = Microfone.Estado.DESCONECTADO
		_passar(tela, 0.6)
		c.igual([tela._sessao.medindo, tela.passo, tela._sem_microfone.visible], [false, Passo.MEDINDO, false], "%s: para, e nada de aviso" % [caso])
		m._so_este_falha = caso[1]
		m.causa = Microfone.Entrada.Causa.OCUPADO if caso[1] else Microfone.Entrada.Causa.NAO_SEI
		_passar(tela, caso[2] - 0.6)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "%s: o aviso certo, de primeira" % [caso])
		m.estado = Microfone.Estado.LIGANDO
		m._so_este_falha = false
		_passar(tela, 0.3)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "%s: abrindo de novo, o aviso fica" % [caso])
		m.estado = Microfone.Estado.OUVINDO
		_passar(tela, 1.6)
		c.igual([tela._sem_microfone.visible, tela.passo], [false, Passo.FONE], "%s: voltou" % [caso])
		_fechar(tela)
	var tela := _abrir(raiz)
	_abriu(tela)
	tela.microfone._sumiu = true
	tela.microfone.estado = Microfone.Estado.DESCONECTADO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, Motivo.OUTRO], "o aparelho saiu do computador: diz na hora")
	_fechar(tela)


## Voltou antes de o jogo descobrir o motivo: nenhum aviso. Os bipes nao recomecam sozinhos.
func na_arvore_enter_enquanto_descobre(c: Conferidor, raiz: Window) -> void:
	for com_enter in [false, true]:
		var tela := _abrir(raiz)
		_abriu(tela)
		tela._comecar_a_medir(false)
		tela.microfone.estado = Microfone.Estado.DESCONECTADO
		_passar(tela, 0.4)
		_soltar(tela)
		if com_enter:
			Teclado.tecla(raiz, KEY_ENTER)
		tela._process(3.0)
		c.igual([tela.passo, tela._sem_microfone.visible, tela._sessao.medindo], [Passo.MEDINDO, false, false], "um quadro comprido nao gasta a espera")
		tela.microfone.estado = Microfone.Estado.OUVINDO
		tela._process(0.016)
		c.igual([tela.passo, tela._sem_microfone.visible], [Passo.FONE, false], "voltou, com Enter: %s" % com_enter)
		_fechar(tela)


## Enter em Medir logo depois da queda: se o aviso apareceu, a volta nao comeca os bipes.
func na_arvore_o_aviso_esquece_o_enter(c: Conferidor, raiz: Window) -> void:
	for com_aviso in [false, true]:
		var tela := _abrir(raiz)
		_abriu(tela)
		tela.microfone.estado = Microfone.Estado.DESCONECTADO
		_passar(tela, 0.4)
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		if com_aviso:
			_passar(tela, 1.5)
		c.igual(tela._sem_microfone.visible, com_aviso, "o aviso")
		tela.microfone.estado = Microfone.Estado.OUVINDO
		tela._process(0.016)
		c.igual(tela.passo, Passo.FONE if com_aviso else Passo.MEDINDO, "voltou, com aviso: %s" % com_aviso)
		_fechar(tela)


## Os cinco cartoes de quem cai no meio dos bipes, antes da musica e por Opcoes.
func na_arvore_cartoes_dos_bipes(c: Conferidor, raiz: Window) -> void:
	for por_opcoes in [false, true]:
		for motivo in [Motivo.OUTRO, Motivo.OCUPADO, Motivo.NAO_ABRIU, Motivo.SEM_PERMISSAO, Motivo.ESTE_NAO_ABRIU]:
			var tela := _abrir(raiz, null, por_opcoes)
			_abriu(tela)
			tela._comecar_a_medir(true)
			tela._sem_microfone.para_medir = true
			tela._sem_microfone.mostrar(motivo, true)
			var textos := _textos(tela._sem_microfone)
			c.certo("Depois é medir de novo, do zero." in textos, "%s: do zero" % motivo)
			c.igual(["Opções" in textos, "Menu" in textos], [por_opcoes, not por_opcoes], "%s: o que o Esc diz" % motivo)
			c.igual("e volte para medir" in textos, motivo == Motivo.ESTE_NAO_ABRIU, "%s: a lista" % motivo)
			c.certo(not textos.any(func(x: String) -> bool: return "música" in x), "%s: nada da musica" % motivo)
			_fechar(tela)


## Voltou por outro microfone: diz qual, e so mede quando a pessoa pede.
func na_arvore_o_microfone_mudou(c: Conferidor, raiz: Window) -> void:
	for pela_caixa in [false, true]:
		var m := _microfone()
		m._em_uso = "USB"
		var tela := _abrir(raiz, m)
		_abriu(tela)
		tela._comecar_a_medir(pela_caixa)
		tela._procurou(3)
		# O escolhido saiu do computador: o automatico abre no lugar dele.
		m._em_uso = Microfone.PADRAO
		m._sumiu = true
		m._primeiro_som_us = 0
		m.estado = Microfone.Estado.LIGANDO
		_passar(tela, 1.0)
		c.igual([tela._sem_microfone.visible, tela._sessao.medindo, tela.passo], [false, false, Passo.MEDINDO], "o outro ainda abre")
		_abriu(tela)
		tela._process(0.016)
		c.igual([tela.passo, _vistos(tela), tela._titulo.texto, tela._nome.texto, tela._na_faixa.texto], [Passo.MUDOU, 0, "O microfone mudou", "Agora", "O padrão do Windows"], "diz que mudou")
		c.igual(tela._embaixo.texto, "A caixa fica onde está. Os seis bipes recomeçam" if pela_caixa else "Encoste o fone nele. Os seis bipes recomeçam", "o que fazer")
		m._em_uso = "Microfone (Realtek High Definition Audio (SST) de nome bem comprido)"
		tela._process(0.016)
		c.certo(tela.passo == Passo.MUDOU and tela._na_faixa.texto.begins_with("Realtek High") and tela._na_faixa.texto.ends_with("..."), "trocou outra vez: so a linha")
		m.estado = Microfone.Estado.SEM_MICROFONE
		tela._process(0.016)
		c.certo(tela._sem_microfone.visible and tela._sem_microfone.para_medir, "caiu: o cartao")
		m.estado = Microfone.Estado.OUVINDO
		_passar(tela, 1.6)
		c.igual([tela._sem_microfone.visible, tela.passo, tela._sessao.medindo], [false, Passo.MUDOU, false], "voltou, e nada comeca sozinho")
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual([tela.passo, tela.usa_caixa], [Passo.MEDINDO, pela_caixa], "Medir de novo mede direto")
		_fechar(tela)


## Com o microfone do jogo: o cabo do escolhido sai no meio dos bipes, e volta.
func na_arvore_puxa_o_cabo_nos_bipes(c: Conferidor, raiz: Window) -> void:
	var m := _microfone()
	m.opcoes.guardar_microfone("USB")
	m.ligar()
	var tela := _abrir(raiz, m)
	tela.set_process(false)
	var chiado := Violino.new(44100.0, 0.3)
	chiado.nota(0.0, 0.3, 150.0, {"forca": 0.002})
	var chega := func() -> void:
		m.entrada.passar(0.3, chiado.som)
		m._process(0.016)
		tela._process(0.016)
	chega.call()
	tela._comecar_a_medir(false)
	c.igual([m.estado, tela.passo], [Microfone.Estado.OUVINDO, Passo.MEDINDO], "mede pelo USB")
	for caso in [[["Default", "Webcam"], "O padrão do Windows"], [["Default", "Webcam", "USB"], "USB"]]:
		m.entrada.nomes = PackedStringArray(caso[0])
		m.conferir_lista()
		tela._process(0.016)
		c.igual([tela._sessao.medindo, tela._sem_microfone.visible], [false, false], "para, sem cartao enquanto o outro abre")
		chega.call()
		c.igual([tela.passo, tela._na_faixa.texto], [Passo.MUDOU, caso[1]], "quem ouve agora")
	_fechar(tela)


## Com o som de um violino: a La em 392 avisa, e na volta do Afinador a mesma corda soando nao entra.
func na_arvore_a_la_frouxa_com_som(c: Conferidor, raiz: Window) -> void:
	var m := _microfone()
	m.ligar()
	var tela := _abrir(raiz, m)
	tela.set_process(false)
	var fatos := _escutar(tela)
	var toca := func(hz: float, segundos: float) -> void:
		var v := Violino.new(44100.0, segundos)
		if hz > 0.0:
			v.nota(0.0, segundos, hz, {"ataque": 0.02})
		m.entrada.passar(segundos, v.som)
		m._process(0.016)
	toca.call(0.0, 0.3)
	tela._comecar_a_medir(false)
	m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.08)
	tela._sessao.parar()
	tela._sessao.terminou.emit({"ok": true, "atraso_s": 0.08, "ouvidos": 6, "motivo": ""})
	toca.call(392.0, 2.6)
	c.igual([tela._ouvi.texto, tela._nome.texto, fatos], ["Ouvi 392 Hz. A Lá é 440", "Longe da Lá", []], "avisa")
	tela._abrir_o_afinador()
	toca.call(392.0, 1.0)
	tela._afinador._process(0.016)
	c.igual([tela._afinador.regras.corda, tela._afinador.regras.estado], [2, tela._afinador.Estado.LONGE], "o Afinador ouve pelo mesmo microfone")
	toca.call(440.0, 1.0)
	tela._afinador.saiu.emit()
	toca.call(440.0, 1.0)
	c.igual(fatos, [], "a que ainda soa nao conta")
	toca.call(0.0, 0.8)
	toca.call(440.0, 0.8)
	c.igual(fatos, ["pronto"], "a tocada depois conta")
	c.certo(not is_nan(m.opcoes.forca_do_violino(m.nome_atual())), "a forca do violino veio dela")
	_fechar(tela)


## Pelo padrao do Windows, a lista que muda conta como troca. Com o escolhido pelo nome, nao.
func na_arvore_a_lista_muda_nos_bipes(c: Conferidor, raiz: Window) -> void:
	for nome in ["Default", "USB"]:
		var m := _microfone()
		m._em_uso = nome
		var tela := _abrir(raiz, m)
		_abriu(tela)
		tela._comecar_a_medir(false)
		m.lista_mudou.emit(PackedStringArray(["Default", "USB", "Webcam", "Novo"]))
		tela._process(0.016)
		c.igual([tela.passo, tela._sessao.medindo], [Passo.MUDOU, false] if nome == "Default" else [Passo.MEDINDO, true], nome)
		_fechar(tela)


## Trocou depois dos bipes: a medida e do outro. Se este ja foi medido, serve.
func na_arvore_trocou_depois_dos_bipes(c: Conferidor, raiz: Window) -> void:
	for ja_medido in [false, true]:
		var m := _microfone()
		var tela := _pronta(raiz, m)
		m._em_uso = "USB"
		if ja_medido:
			m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.05)
		tela._process(0.016)
		c.igual(tela.passo, Passo.PRONTO if ja_medido else Passo.MUDOU, "ja medido: %s" % ja_medido)
		_fechar(tela)


## Escolheu outro na lista: volta para Medir, sem dizer que mudou.
func na_arvore_outro_da_lista_nos_bipes(c: Conferidor, raiz: Window) -> void:
	for troca in [false, true]:
		var m := _microfone()
		m._em_uso = "USB"
		m.opcoes.guardar_microfone("USB")
		var tela := _abrir(raiz, m)
		_abriu(tela)
		tela._comecar_a_medir(true)
		m._so_este_falha = true
		m.estado = Microfone.Estado.DESCONECTADO
		_passar(tela, 0.2)
		c.certo(tela._sem_microfone.visible, "o cartao")
		tela._sem_microfone._abrir_a_lista()
		c.certo("Voltar" in _textos(tela._sem_microfone.lista), "a lista volta para a medida")
		if troca:
			m._em_uso = "Webcam"
			m.opcoes.guardar_microfone("Webcam")
			_abriu(tela)
			tela._sem_microfone.lista._mostrar_as_teclas()
			c.certo("usar este e medir" in _textos(tela._sem_microfone.lista), "o que o Enter faz")
		tela._sem_microfone._fechar_a_lista()
		_passar(tela, 0.2)
		c.igual([tela.passo, tela._sem_microfone.visible], [Passo.CAIXA, false] if troca else [Passo.MEDINDO, true], "trocou: %s" % troca)
		_fechar(tela)


func na_arvore_nenhum_bipe_diz_de_novo(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	for ouvidos in [0, 1]:
		tela._sessao.terminou.emit({"ok": false, "atraso_s": 0.0, "ouvidos": ouvidos, "motivo": "nao_ouviu"})
		c.igual(tela._nome.texto, ["De novo", "Quase"][ouvidos], "%d bipes" % ouvidos)
	_fechar(tela)


func na_arvore_textos_por_opcoes(c: Conferidor, raiz: Window) -> void:
	for so_medir in [false, true]:
		var tela := _abrir(raiz, null, so_medir)
		var fatos := _escutar(tela)
		var textos := _textos(tela)
		for frase in ["Opções", "Medir o atraso", "sem o violino na mão", "Seis bipes, uns 6 segundos. E volta para Opções"]:
			c.igual(frase in textos, so_medir, frase)
		for frase in ["Menu", "Antes da primeira música", "Pular", "antes de pegar o violino", "Seis bipes, uns 6 segundos. Só na primeira vez"]:
			c.igual(frase in textos, not so_medir, frase)
		_soltar(tela)
		Teclado.clique(raiz, Tela.PULAR.get_center())
		Teclado.tecla(raiz, KEY_SPACE)
		c.igual(fatos, [] if so_medir else ["pronto", "pronto"], "Pular")
		c.igual(tela.passo, Passo.FONE, "o Espaco nao aperta o Medir")
		_fechar(tela)


## A La frouxa: diz o que ouviu, leva ao Afinador, e na volta so vale a La tocada depois.
func na_arvore_a_la_desafinada(c: Conferidor, raiz: Window) -> void:
	for pela_caixa in [false, true]:
		var m := _microfone()
		m.opcoes.guardar_usa_caixa(pela_caixa)
		var tela := _pronta(raiz, m, pela_caixa)
		var fatos := _escutar(tela)
		var chave := m.chave_do_atraso()
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual(tela._afinador, null, "sem o aviso, Enter nao faz nada")
		_tocar(tela, 67, 1.9)
		c.certo(not tela._ouvi.visible, "ainda nao")
		_tocar(tela, 67, 0.2)
		c.igual([tela._ouvi.visible, tela._nome.texto, tela._ouvi.texto], [true, "Longe da Lá", "Ouvi 397 Hz. A Lá é 440"], "diz o que ouviu")
		c.igual([tela._nos.fantasminha_ouve.visible, tela._nos.fantasminha_ouve_de_fone.visible, tela._barra.visible], [pela_caixa, not pela_caixa, false], "o desenho")
		_tocar(tela, 62, 0.4)
		c.igual(tela._nome.texto, "Longe da Lá", "um instante de outro som nao troca")
		_tocar(tela, 62, 0.2)
		c.igual([tela._nome.texto, tela._ouvi.texto], ["Parece a Ré", "Ouvi 297 Hz. A Lá é 440"], "outro som firme troca")
		_calar(tela, 5.0)
		c.certo(tela._ouvi.visible, "o silencio nao tira")
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		c.certo(tela._afinador != null and tela._afinador.regras.corda == 2 and m.para_afinar, "abre o Afinador na La")
		c.igual([tela._afinador.regras.prontas.has(true), "Voltar" in _textos(tela._afinador)], [false, true], "nada confirmado, e Voltar")
		c.perto(m.opcoes.atraso(chave), 0.08, 1e-6, "a medida ja esta guardada")
		Teclado.tecla(raiz, KEY_ESCAPE)
		c.igual([tela._afinador, m.para_afinar, tela.passo, tela._ouvi.visible, fatos], [null, false, Passo.PRONTO, false, []], "Esc volta para a mesma tela")
		_tocar(tela, 69, 1.0)
		c.igual(fatos, [], "a corda que ainda soa nao conta")
		_calar(tela, 0.6)
		_tocar(tela, 69, 0.4)
		c.igual(fatos, ["pronto"], "a La tocada depois conta")
		_fechar(tela)


## Um ataque novo tambem vale na volta. O primeiro, de quando o microfone volta a ouvir, nao.
func na_arvore_ataque_na_volta(c: Conferidor, raiz: Window) -> void:
	for caso in [["silencio", 0.05, false], ["silencio", 0.2, true], ["arco", 0.0, true]]:
		var tela := _pronta(raiz, _microfone())
		var fatos := _escutar(tela)
		tela._abrir_o_afinador()
		tela._afinador.saiu.emit()
		_calar(tela, caso[1])
		tela._aconteceu({"tipo": "tocou", "motivo": caso[0], "nota": 69})
		_tocar(tela, 69, 0.4)
		c.igual(fatos, ["pronto"] if caso[2] else [], str(caso))
		_fechar(tela)


## Certa, ou as quatro certas: Enter ou o clique na faixa volta, sem a comemoracao.
func na_arvore_enter_volta_do_afinador(c: Conferidor, raiz: Window) -> void:
	for estado in ["CERTO", "TUDO", "LONGE"]:
		for com_clique in [false, true]:
			var tela := _pronta(raiz, _microfone())
			tela._abrir_o_afinador()
			var afinador: Control = tela._afinador
			afinador.set_process(false)
			var r = afinador.regras
			r.estado = r.Estado[estado]
			afinador._mostrar(0.0)
			afinador._contar_o_aviso(0.05)
			afinador._aviso_ha = 2.0
			for no in afinador.get_children():
				if "aberta_ha" in no:
					no.aberta_ha = 1.0
			c.certo(not (estado == "CERTO") or "Confira as outras com as setas. Enter volta" in _textos(afinador), "o que diz")
			c.certo(not (estado == "TUDO") or "Clique aqui ou aperte Enter para voltar" in _textos(afinador), "o que diz")
			_soltar(tela)
			if com_clique:
				Teclado.clique(raiz, afinador._afinar.FAIXA.get_center())
			else:
				Teclado.tecla(raiz, KEY_ENTER)
			c.igual(tela._afinador == null, estado != "LONGE", "%s, clique: %s" % [estado, com_clique])
			_fechar(tela)


## Quem afina larga o arco e so depois vai ao teclado: a frase fica, e Enter e clique ainda voltam.
func na_arvore_enter_volta_depois_do_som(c: Conferidor, raiz: Window) -> void:
	for som in [0.35, 2.0]:
		for com_clique in [false, true]:
			var m := _microfone()
			var tela := _pronta(raiz, m)
			tela._abrir_o_afinador()
			var afinador: Control = tela._afinador
			afinador.set_process(false)
			var hora := 100.0
			for i in 1200:
				hora += 1.0 / 60.0
				m.leitura = m.leitura.merged({"hz": 440.0 if i < som * 60.0 else 0.0, "duas": false, "hora": hora}, true)
				m.estado = Microfone.Estado.OUVINDO
				afinador._process(1.0 / 60.0)
			for no in afinador.get_children():
				if "aberta_ha" in no:
					no.aberta_ha = 1.0
			c.certo("Confira as outras com as setas. Enter volta" in _textos(afinador), "18 s depois, a frase esta la")
			_soltar(tela)
			if com_clique:
				Teclado.clique(raiz, afinador._afinar.FAIXA.get_center())
			else:
				Teclado.tecla(raiz, KEY_ENTER)
			c.igual(tela._afinador, null, "som de %.2f s, clique %s: volta" % [som, com_clique])
			_fechar(tela)


## O que a pessoa escolhe na lista do aviso ainda esta abrindo: nada de dizer que ele nao abriu.
func na_arvore_escolheu_outro_no_aviso(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_abriu(tela)
	tela.microfone._em_uso = "USB"
	tela.microfone.opcoes.guardar_microfone("USB")
	tela.microfone.estado = Microfone.Estado.DESCONECTADO
	_passar(tela, 1.6)
	c.certo(tela._sem_microfone.visible, "o aviso")
	tela._sem_microfone._abrir_a_lista()
	tela.microfone._em_uso = "Webcam"
	tela.microfone.estado = Microfone.Estado.LIGANDO
	tela._sem_microfone._fechar_a_lista()
	_passar(tela, 0.5)
	c.certo(not tela._sem_microfone.visible, "abrindo o novo")
	_fechar(tela)


static func _passar(tela: Tela, segundos: float) -> void:
	for i in maxi(1, roundi(segundos / 0.1)):
		tela._process(minf(segundos, 0.1))


## Sem permissao, o Windows abre o microfone e manda silencio. Volta sozinho quando ela volta.
func na_arvore_sem_permissao(c: Conferidor, raiz: Window) -> void:
	for medindo in [false, true]:
		var tela := _abrir(raiz)
		_abriu(tela)
		if medindo:
			tela._comecar_a_medir(false)
		tela.microfone.causa = Microfone.Entrada.Causa.NAO_SEI
		tela.microfone.estado = Microfone.Estado.MUDO
		tela._process(0.016)
		c.igual([tela._sem_microfone.visible, tela._sessao.medindo], [false, medindo], "microfone que corta o ruido")
		tela.microfone.causa = Microfone.Entrada.Causa.SEM_PERMISSAO
		tela._process(0.016)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, Microfone.Motivo.SEM_PERMISSAO], "diz que falta a permissao")
		c.igual([tela._sessao.medindo, tela.passo], [false, Passo.MEDINDO if medindo else Passo.FONE], "nao mede")
		var entrada: Falsa = tela.microfone.entrada
		entrada.pagina_abre = true
		tela._sem_microfone.abre_o_windows = true
		tela._process(0.016)
		tela._sem_microfone._botao_ha = 1.0
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual([entrada.paginas, tela.passo], [PackedStringArray(["ms-settings:privacy-microphone"]), Passo.MEDINDO if medindo else Passo.FONE], "Enter abre a permissao, e nao mede")
		tela.microfone.estado = Microfone.Estado.LIGANDO
		tela._process(0.016)
		c.certo(tela._sem_microfone.visible, "abrindo de novo, o aviso fica")
		tela.microfone.estado = Microfone.Estado.OUVINDO
		_passar(tela, 1.6)
		c.igual([tela._sem_microfone.visible, tela.passo], [false, Passo.FONE], "voltou")
		_fechar(tela)


## O aviso cobre a tela: o mouse e as setas nao mexem nos botoes de tras.
func na_arvore_o_aviso_segura_o_clique(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_abriu(tela)
	var dono := raiz.gui_get_focus_owner()
	tela.microfone.estado = Microfone.Estado.SEM_MICROFONE
	tela._process(0.016)
	_soltar(tela)
	for x in range(40, 1920, 80):
		for y in range(40, 1080, 80):
			Teclado.mouse(raiz, Vector2(x, y))
			var em_cima := raiz.gui_get_hovered_control()
			if em_cima is BaseButton and not tela._sem_microfone.is_ancestor_of(em_cima):
				c.certo(false, "o mouse chega no botao de tras, em %d, %d" % [x, y])
	Teclado.clique(raiz, Tela.USO_CAIXA.get_center())
	for seta in [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		Teclado.tecla(raiz, seta)
	Teclado.tecla(raiz, KEY_ENTER)
	c.igual([tela.passo, tela.usa_caixa, tela._dois.escolhido()], [Passo.FONE, false, 0], "nada mudou atras")
	tela.microfone.estado = Microfone.Estado.OUVINDO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, raiz.gui_get_focus_owner()], [false, dono], "o anel volta para onde estava")
	_soltar(tela)
	Teclado.clique(raiz, Tela.USO_CAIXA.get_center())
	c.igual(tela.passo, Passo.CAIXA, "sem o aviso, o botao vale")
	_fechar(tela)


## O Tab tambem nao chega nos botoes de tras, nem no aviso nem na lista aberta por ele.
func na_arvore_tab_nao_passa_do_aviso(c: Conferidor, raiz: Window) -> void:
	for qual in [0, 1]:
		for com_a_lista in [false, true]:
			var texto := "%s, %s" % [["Medir", "Uso caixa"][qual], "lista" if com_a_lista else "aviso"]
			var tela := _abrir(raiz)
			_abriu(tela)
			_soltar(tela)
			tela._dois.escolher(qual)
			# So o escolhido nao abre: o aviso leva para a lista.
			tela.microfone.opcoes.guardar_microfone("USB")
			tela.microfone._em_uso = "USB"
			tela.microfone._so_este_falha = true
			tela.microfone.estado = Microfone.Estado.DESCONECTADO
			tela._process(0.016)
			if com_a_lista:
				tela._sem_microfone._abrir_a_lista()
			for vez in 3:
				Teclado.tecla(raiz, KEY_TAB)
				c.igual(raiz.gui_get_focus_owner(), null, texto + ": o Tab nao acha nada atras")
				tela._process(0.016)
			if com_a_lista:
				var testando: String = tela._sem_microfone.lista._testando
				Teclado.tecla(raiz, KEY_UP)
				c.certo(tela._sem_microfone.lista._testando != testando, texto + ": as setas andam pela lista")
				tela._sem_microfone._fechar_a_lista()
				tela.microfone.voltar_ao_guardado()
				tela.microfone.estado = Microfone.Estado.DESCONECTADO
				tela._process(0.016)
			c.igual([tela.passo, tela._sem_microfone.visible, tela._sessao.medindo], [Passo.FONE, true, false], texto + ": nada mudou")
			tela.microfone.estado = Microfone.Estado.OUVINDO
			tela._process(0.016)
			c.igual([tela._sem_microfone.visible, tela._dois.escolhido(), raiz.gui_get_focus_owner()], [false, qual, tela._dois.areas[qual]], texto + ": volta no mesmo botao")
			Teclado.tecla(raiz, KEY_TAB)
			c.igual(tela._dois.escolhido(), 1 - qual, texto + ": sem o aviso, o Tab anda")
			_fechar(tela)


## Tiraram a permissao no fim dos bipes: a medida espera o microfone dizer por que calou.
func na_arvore_calou_no_fim_dos_bipes(c: Conferidor, raiz: Window) -> void:
	for ouvidos in [2, 4]:
		for causa in [Microfone.Entrada.Causa.SEM_PERMISSAO, Microfone.Entrada.Causa.NAO_SEI]:
			var m := _microfone()
			var tela := _abrir(raiz, m, true)
			_abriu(tela)
			tela._comecar_a_medir(false)
			tela._sessao._tocador.stop()
			tela._sessao._comecos.append(0.0)
			for i in Medidor.QUANTOS:
				tela._sessao._chegadas.append(Medidor.instantes()[i] + 0.08 if i < ouvidos else NAN)
			m._ultimo_som_vivo_us = m.entrada.agora_us() - 1_000_000
			tela._sessao._process(0.0)
			c.igual([tela._sessao.medindo, tela.passo], [true, Passo.MEDINDO], "ainda nao sabe por que calou")
			m.causa = causa
			m.estado = Microfone.Estado.MUDO
			tela._sessao._process(0.0)
			var sem: bool = causa == Microfone.Entrada.Causa.SEM_PERMISSAO
			c.igual(m.opcoes.atraso(m.chave_do_atraso()) >= 0.0, not sem and ouvidos == 4, "guarda, com %d bipes" % ouvidos)
			c.igual(tela.passo, Passo.POUCOS if ouvidos == 2 and not sem else Passo.MEDINDO, "o que mostra, com %d bipes" % ouvidos)
			tela._process(0.016)
			c.igual(tela._sem_microfone.visible, sem, "o cartao, com %d bipes" % ouvidos)
			_fechar(tela)


func _vistos(tela: Tela) -> int:
	return tela._bipes.filter(func(b: Array) -> bool: return b[1].visible).size()


## Ja mediu, e espera a La.
func _pronta(raiz: Window, m: Microfone, pela_caixa := false) -> Tela:
	var tela := _abrir(raiz, m)
	_abriu(tela)
	tela._comecar_a_medir(pela_caixa)
	m.opcoes.guardar_atraso(m.chave_do_atraso(), 0.08)
	tela._sessao.parar()
	tela._sessao.terminou.emit({"ok": true, "atraso_s": 0.08, "ouvidos": 6, "motivo": ""})
	return tela


## O que se le na tela.
func _textos(de: Node) -> Array:
	var r := []
	for no in de.find_children("*", "", true, false):
		if "tamanho" in no and "texto" in no and no.is_visible_in_tree() and not no.texto.is_empty():
			r.append(no.texto)
	return r


func _calar(tela: Tela, segundos: float) -> void:
	for i in int(segundos / Microfone.ENTRE_LEITURAS_S):
		tela._leu({"nota": -1, "cents": 0.0, "volume_db": -90.0})


func _escutar(tela: Tela) -> Array:
	var fatos := []
	tela.pronto.connect(func(): fatos.append("pronto"))
	tela.saiu.connect(func(): fatos.append("saiu"))
	return fatos


func _tocar(tela: Tela, nota: int, segundos: float) -> void:
	for i in int(segundos / Microfone.ENTRE_LEITURAS_S):
		tela._leu({"nota": nota, "cents": 20.0, "volume_db": -24.0})


func _abriu(tela: Tela) -> void:
	tela.microfone._primeiro_som_us = 1
	tela.microfone._ultimo_som_vivo_us = tela.microfone.entrada.agora_us()
	tela.microfone.estado = Microfone.Estado.OUVINDO


func _soltar(tela: Tela) -> void:
	tela._trava.aberta_ha = 1.0


func _microfone() -> Microfone:
	DirAccess.remove_absolute(ARQUIVO)
	var m := Microfone.new()
	m.entrada = Falsa.new()
	m.opcoes = OpcoesDoSom.new(ARQUIVO)
	m._lista = m.entrada.nomes
	m.estado = Microfone.Estado.LIGANDO
	return m


func _abrir(raiz: Window, m: Microfone = null, so_medir := false) -> Tela:
	var tela: Tela = load("res://antes_da_musica/preparo_do_som.tscn").instantiate()
	tela.microfone = m if m else _microfone()
	tela.so_medir = so_medir
	raiz.add_child(tela)
	return tela


func _fechar(tela: Tela) -> void:
	tela.microfone.desligar()
	tela.microfone.free()
	tela.free()
	DirAccess.remove_absolute(ARQUIVO)
