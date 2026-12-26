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
const Menu := preload("res://menu/menu.gd")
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
	c.igual([tela.passo, _vistos(tela)], [Passo.FONE, 0], "nao diz que mediu, nem que faltou bipe")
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


## Opcoes abre a medida. Depois dela, ou de pular, volta para o mesmo botao. Esc leva ao menu.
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
	c.certo(jogo._tela is Menu, "Esc: menu")
	jogo.free()


## Sem microfone no meio dos bipes: para de medir e mostra o cartao. Voltou, comeca de novo.
func na_arvore_o_microfone_sai_na_medida(c: Conferidor, raiz: Window) -> void:
	var tela := _abrir(raiz)
	_abriu(tela)
	tela._comecar_a_medir(false)
	tela.microfone.estado = Microfone.Estado.SEM_MICROFONE
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._sessao.medindo, tela.passo], [true, false, Passo.FONE], "saiu")
	tela.microfone.estado = Microfone.Estado.OUVINDO
	tela._process(0.016)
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
		c.igual([tela._sessao.medindo, tela.passo, tela._sem_microfone.visible], [false, Passo.FONE, false], "%s: para, e nada de aviso" % [caso])
		m._so_este_falha = caso[1]
		m.causa = Microfone.Entrada.Causa.OCUPADO if caso[1] else Microfone.Entrada.Causa.NAO_SEI
		_passar(tela, caso[2] - 0.6)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "%s: o aviso certo, de primeira" % [caso])
		m.estado = Microfone.Estado.LIGANDO
		m._so_este_falha = false
		_passar(tela, 0.3)
		c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, caso[3]], "%s: abrindo de novo, o aviso fica" % [caso])
		m.estado = Microfone.Estado.OUVINDO
		tela._process(0.016)
		c.igual([tela._sem_microfone.visible, tela.passo], [false, Passo.FONE], "%s: voltou" % [caso])
		_fechar(tela)
	var tela := _abrir(raiz)
	_abriu(tela)
	tela.microfone._sumiu = true
	tela.microfone.estado = Microfone.Estado.DESCONECTADO
	tela._process(0.016)
	c.igual([tela._sem_microfone.visible, tela._sem_microfone._motivo], [true, Motivo.OUTRO], "o aparelho saiu do computador: diz na hora")
	_fechar(tela)


## Voltou antes de o jogo descobrir o motivo: nenhum aviso. O Enter dado nesse meio tempo espera ele.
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
		c.igual([tela.passo, tela._sem_microfone.visible, tela._sessao.medindo], [Passo.FONE, false, false], "um quadro comprido nao gasta a espera")
		tela.microfone.estado = Microfone.Estado.OUVINDO
		tela._process(0.016)
		c.igual([tela.passo, tela._sem_microfone.visible], [Passo.MEDINDO if com_enter else Passo.FONE, false], "voltou, com Enter: %s" % com_enter)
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
	tela._abrir_a_lista()
	tela.microfone._em_uso = "Webcam"
	tela.microfone.estado = Microfone.Estado.LIGANDO
	tela._fechar_a_lista()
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
		c.igual([tela._sessao.medindo, tela.passo], [false, Passo.FONE], "nao mede")
		var pediu := []
		tela._sem_microfone.abre_o_windows = true
		tela._sem_microfone.pediu_o_windows.connect(func(m): pediu.append(m))
		tela._sem_microfone.pediu_o_windows.disconnect(tela._abrir_o_windows)
		tela._process(0.016)
		tela._sem_microfone._botao_ha = 1.0
		_soltar(tela)
		Teclado.tecla(raiz, KEY_ENTER)
		c.igual([pediu, tela.passo], [[Microfone.Motivo.SEM_PERMISSAO], Passo.FONE], "Enter abre a permissao, e nao mede")
		tela.microfone.estado = Microfone.Estado.LIGANDO
		tela._process(0.016)
		c.certo(tela._sem_microfone.visible, "abrindo de novo, o aviso fica")
		tela.microfone.estado = Microfone.Estado.OUVINDO
		tela._process(0.016)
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
				tela._abrir_a_lista()
			for vez in 3:
				Teclado.tecla(raiz, KEY_TAB)
				c.igual(raiz.gui_get_focus_owner(), null, texto + ": o Tab nao acha nada atras")
				tela._process(0.016)
			if com_a_lista:
				var testando: String = tela._lista._testando
				Teclado.tecla(raiz, KEY_UP)
				c.certo(tela._lista._testando != testando, texto + ": as setas andam pela lista")
				tela._fechar_a_lista()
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
			c.igual(tela.passo, Passo.FONE if sem else Passo.POUCOS if ouvidos == 2 else Passo.MEDINDO, "o que mostra, com %d bipes" % ouvidos)
			_fechar(tela)


func _vistos(tela: Tela) -> int:
	return tela._bipes.filter(func(b: Array) -> bool: return b[1].visible).size()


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
	tela.microfone.free()
	tela.free()
	DirAccess.remove_absolute(ARQUIVO)
