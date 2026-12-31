extends "res://afinador/quadro.gd"
## Tela de afinar uma corda: o que o jogo ouve, a altura certa, onde girar e o quanto falta.
## Mostra o que as regras de afinador.gd dizem.

signal trocou_de_corda(corda: int)
## Clicou na faixa de baixo quando ela pede Enter.
signal apertou_a_faixa
signal saiu

const Margens := preload("res://ajustes/margens.gd")
const Estado := Afinador.Estado

const ENTRE_FICHAS := 382.17
const FICHA := Rect2(373.1, 36.4, 364.0, 122.8)
const MENU := Rect2(36.4, 36.4, 309.4, 122.8)
const FAIXA := Rect2(36.4, 882.7, 1847.2, 177.4)
## So nestes a faixa pede Enter. Nos outros, clicar nela nao faz nada.
const PEDE_ENTER := [Estado.PARECE_VIZINHA, Estado.PARECE_ESPERA, Estado.SINTA, Estado.PEGUE, Estado.NAO_SUBIU, Estado.TUDO]
## Afinadas, a Sol e a Re tem quase a mesma firmeza no dedo.
const IGUAIS_AFINADAS := [0, 1]
## O violino so aparece dentro do quadrinho dele.
const QUADRINHO := Rect2(1328.5, 191.1, 555.1, 400.4)
const NOME_NA_CRAVELHA := [Vector2(1530.4, 424.9), Vector2(1530.4, 391.4), Vector2(1681.8, 436.0), Vector2(1681.8, 469.4)]

const NUMERO_X := 402.7
const NUMERO_Y := 514.1
const NUMERO_INTEIRO := 268.4
const NUMERO_COM_CASA := 236.6
const NUMERO_CABE := 660.0
const HZ_TAMANHO := 72.8
const HZ_DISTANCIA := 22.7
## O design conta as letras um pouco mais largas ao centralizar o numero com o Hz.
const HZ_LARGURA := 1.04
const NUMERO_APAGADO := Color("888784")
## O numero muda no maximo 8 vezes por segundo, para dar para ler.
const NUMERO_S := 0.125

## A pista: quanto ela anda para cada lado, e onde o fantasminha para.
const PISTA_X := 960.0
const PISTA_ANDA := 869.0
const PISTA_ATE := 855.4
const DESLIZA_S := 0.15
const AFLITO_CENTS := 350.0

## Palavras ate este tamanho cabem na letra grande.
const PALAVRA_CURTA := 8

var regras: Afinador
## Aberta no meio da espera pela La: Esc e Enter voltam para la.
var para_voltar := false:
	set(valor):
		para_voltar = valor
		_menu.texto = "Voltar" if valor else "Menu"
## Frase no lugar da ordem, quando o microfone nao esta ouvindo.
var problema := ""

var _fichas: Array[Array] = []  # [normal, escolhida, nome, hz, visto escuro, visto claro]
var _anel: Node2D
var _alvos: Array[Node2D] = []
var _certos: Array[Node2D] = []
var _menu := _letra(177.4, 125.1, 59.1, CLARA)
var _tua := _letra(NUMERO_X, 273.0, 68.2, CLARA, MEIO)
var _numero := _letra(0.0, NUMERO_Y, NUMERO_INTEIRO, FORTE)
var _hz := _letra(0.0, NUMERO_Y, HZ_TAMANHO, APAGADA)
var _alvo := _letra(1046.4, 273.0, 68.2, TINTA, MEIO)
var _alvo_hz := _letra(1046.4, 473.2, 195.6, TINTA, MEIO)
var _falta := _letra(1046.4, 550.5, 61.4, TINTA, MEIO)
var _violinos := {}
var _setas := {}
var _nome_na_cravelha := _letra(0.0, 0.0, 60.2, ESCURA, MEIO)
var _fantasminhas := {}
var _pista := Node2D.new()
var _icones := {}
var _interrogacao := _letra(131.9, 1010.0, 109.2, TINTA, MEIO)
var _palavra := _letra(227.5, 1010.0, 113.7, FORTE)
var _ordem := _letra(723.4, 964.5, 75.1, CLARA)
var _dica := _letra(723.4, 1032.8, 56.9, CLARA)
var _area_da_faixa: Button
var _desde_o_numero := NUMERO_S
var _hz_visto := 0.0
var _cents_vistos := 0.0


func _init(regras_: Afinador) -> void:
	regras = regras_
	set_anchors_preset(PRESET_FULL_RECT)
	_peca("topo")
	_menu.texto = "Menu"
	add_child(_menu)
	for i in 4:
		var x := ENTRE_FICHAS * i
		var ficha: Array = [_peca("ficha_" + NOMES[i]), _peca("ficha_%s_escolhida" % NOMES[i]),
				_escrever(Afinador.CORDAS[i].nome, 486.8 + x, 122.8, 72.8), _escrever(numero(hz_da_corda(i)), 714.3 + x, 120.6, 56.9, CLARA, DIREITA),
				_peca("visto_escuro"), _peca("visto_claro")]
		for visto in [ficha[4], ficha[5]]:
			visto.position.x = x
		_fichas.append(ficha)
	_peca("tua_corda")
	for c in NOMES:
		_alvos.append(_peca("alvo_" + c))
	for letra in [_tua, _numero, _hz, _alvo, _alvo_hz, _falta]:
		add_child(letra)
	for c in NOMES:
		for peca in ["cravelha_" + c, "parafuso_" + c]:
			_violinos[peca] = _peca(peca)
	add_child(_nome_na_cravelha)
	var janela := Control.new()
	janela.position = QUADRINHO.position
	janela.size = QUADRINHO.size
	janela.clip_contents = true
	janela.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(janela)
	for c in NOMES:
		for peca in ["seta_subir_" + c, "seta_descer_" + c, "relogio_como_" + c, "relogio_contra_" + c]:
			_setas[peca] = _peca(peca, janela)
			_setas[peca].position = -QUADRINHO.position
	_peca("pista")
	for c in NOMES:
		_certos.append(_peca("certo_" + c))
	for l in [["longe", 168.3], ["perto", 660.2], ["perto", 1259.8], ["longe", 1751.7], ["certo", 960.0]]:
		var meio: bool = l[0] == "certo"
		var letra := _escrever(l[0], l[1], 850.8 if meio else 848.5, 54.6 if meio else 50.0, CLARA if meio else APAGADA, MEIO)
		letra.contorno = 9.1
		letra.cor_do_contorno = ESCURA
	add_child(_pista)
	for cara in ["feliz", "ouve", "aflito", "dorme"]:
		_fantasminhas[cara] = _peca("fantasminha_" + cara, _pista)
	_peca("faixa")
	for icone in ["aumente", "diminua", "certo", "pergunta", "toque"]:
		_icones[icone] = _peca("faixa_" + icone)
	_interrogacao.texto = "?"
	for letra in [_interrogacao, _palavra, _ordem, _dica]:
		add_child(letra)
	_anel = _peca("anel_ficha")
	for i in 4:
		_botao("Corda " + Afinador.CORDAS[i].nome, Rect2(FICHA.position + Vector2(ENTRE_FICHAS * i, 0), FICHA.size), trocou_de_corda.emit.bind(i), false)
	_area_da_faixa = _botao("Enter", FAIXA, apertou_a_faixa.emit)
	_botao("Menu", MENU, saiu.emit)


## Sem numero e sem lugar guardado de antes.
func comecar() -> void:
	_desde_o_numero = NUMERO_S
	mostrar(0.0)
	_pista.position.x = _lugar_na_pista(regras.cents if regras.hz > 0.0 else 0.0)


func teclar(evento: InputEvent) -> bool:
	if evento.is_action_pressed("ui_left") and regras.corda > 0:
		trocou_de_corda.emit(regras.corda - 1)
	elif evento.is_action_pressed("ui_right") and regras.corda < 3:
		trocou_de_corda.emit(regras.corda + 1)
	else:
		return false
	return true


func mostrar(delta: float) -> void:
	_desde_o_numero += delta
	if _desde_o_numero >= NUMERO_S or _hz_visto <= 0.0:
		_desde_o_numero = 0.0
		_hz_visto = regras.hz
		_cents_vistos = regras.cents
	_mostrar_as_fichas()
	_mostrar_os_numeros()
	_mostrar_o_violino()
	_mostrar_a_pista(delta)
	_mostrar_a_faixa()


## Sem ouvir, a tela e a de esperar o toque, com o que ha no microfone.
func _estado() -> Estado:
	return Estado.SILENCIO if regras.surdo else regras.estado


func _mostrar_as_fichas() -> void:
	for i in 4:
		var f := _fichas[i]
		var esta := i == regras.corda
		f[0].visible = not esta
		f[1].visible = esta
		for letra in [f[2], f[3]]:
			letra.cor = TINTA if esta else CLARA
		f[4].visible = regras.prontas[i] and not esta
		f[5].visible = regras.prontas[i] and esta
		_alvos[i].visible = esta
		_certos[i].visible = esta
	_anel.position.x = ENTRE_FICHAS * regras.corda


func _mostrar_os_numeros() -> void:
	var r := regras
	var estado := _estado()
	var vale := r.numero_aceso() and estado == r.estado
	_tua.texto = "Tua corda" if vale else "Último som"
	_tua.cor = CLARA if vale else APAGADA
	_numero.cor = FORTE if vale else NUMERO_APAGADO
	var perto := absf(_cents_vistos) <= Afinador.PERTO_CENTS
	var tamanho := NUMERO_COM_CASA if perto else NUMERO_INTEIRO
	var visto := snappedf(_hz_visto, 0.1 if perto else 1.0)
	_numero.texto = numero(visto, perto) if visto > 0.0 else "--"
	_hz.texto = "Hz" if visto > 0.0 else ""
	var hz_largura := Letra.largura("Hz", HZ_TAMANHO) * HZ_LARGURA
	var largura := Letra.largura(_numero.texto, tamanho) * HZ_LARGURA
	if largura + hz_largura > NUMERO_CABE:
		tamanho *= (NUMERO_CABE - hz_largura) / largura
		largura = NUMERO_CABE - hz_largura
	_numero.tamanho = tamanho
	_numero.position.x = NUMERO_X - (largura + HZ_DISTANCIA + hz_largura) / 2.0
	_hz.position.x = _numero.position.x + largura + HZ_DISTANCIA
	var certo := hz_da_corda(r.corda)
	_alvo.texto = r.nome_da_corda() + " é"
	_alvo_hz.texto = numero(certo)
	_alvo_hz.tamanho = 150.1 if "," in _alvo_hz.texto else 195.6
	match estado:
		Estado.SILENCIO, Estado.DUAS, Estado.PARECE_ESPERA:
			_falta.texto = ""
		Estado.OUTRA, Estado.PARECE_VIZINHA, Estado.VIZINHA_OK:
			_falta.texto = "toque a " + r.nome_da_corda()
		Estado.TOQUE_VIZINHA:
			_falta.texto = "belisque a " + r.nome_da_de_baixo()
		Estado.CRAVELHA_TROCADA:
			_falta.texto = "volte a " + r.nome_da_de_baixo()
		Estado.VIZINHA_FROUXA:
			_falta.texto = "toque a " + r.nome_da_de_baixo()
		Estado.MUITO_GRAVE:
			_falta.texto = "belisque a " + r.nome_da_corda()
		Estado.SINTA:
			_falta.texto = ("iguais? toque a " if r.corda in IGUAIS_AFINADAS else "firme? toque a ") + r.nome_da_corda()
		Estado.PEGUE:
			_falta.texto = "cravelha da " + r.nome_da_corda()
		Estado.SUBA:
			var parada := r.primeira_parada_hz()
			_falta.texto = "primeiro, " + numero(roundf(parada)) if parada > 0.0 else "rumo ao caracol"
		Estado.NAO_SUBIU:
			_falta.texto = "girou outra? volte"
		Estado.TESTE_DA_CRAVELHA:
			_falta.texto = "baixe até " + numero(floorf(r.baixe_ate_hz()))
		Estado.CRAVELHA_CERTA:
			var parada := r.primeira_parada_hz()
			_falta.texto = "primeiro, " + numero(roundf(parada)) if parada > 0.0 else "até quase a " + r.nome_da_que_sente()
		Estado.PARE_AQUI:
			_falta.texto = "confira as outras"
		Estado.CERTO, Estado.TUDO:
			_falta.texto = "certo"
		_:
			_falta.texto = ("faltam " if visto < certo else "passou ") + numero(absf(visto - certo))


func _mostrar_o_violino() -> void:
	var r := regras
	var estado := _estado()
	var c := NOMES[r.corda]
	var gira := estado in Afinador.MANDAM + Afinador.GIRAM_SEM_SOM
	var no_corpo: bool = estado == Estado.PERTO or (estado == Estado.PAROU and absf(r.cents) <= Afinador.PERTO_CENTS)
	var violino := ("parafuso_" if no_corpo else "cravelha_") + c
	for peca in _violinos:
		_violinos[peca].visible = peca == violino
	_nome_na_cravelha.visible = not no_corpo
	_nome_na_cravelha.texto = r.nome_da_corda()
	_nome_na_cravelha.position = NOME_NA_CRAVELHA[r.corda]
	var seta := ""
	if gira:
		var como := ["relogio_como_", "relogio_contra_"] if no_corpo else ["seta_subir_", "seta_descer_"]
		seta = como[0 if r.mandou == Afinador.Girar.SUBIR else 1] + c
	for peca in _setas:
		_setas[peca].visible = peca == seta


func _mostrar_a_pista(delta: float) -> void:
	var r := regras
	var estado := _estado()
	var cara := "ouve"
	match estado:
		Estado.SILENCIO:
			cara = "dorme"
		Estado.CERTO, Estado.TUDO, Estado.VIZINHA_OK, Estado.CRAVELHA_CERTA:
			cara = "feliz"
		Estado.DUAS, Estado.OUTRA, Estado.PAROU, Estado.PARECE_VIZINHA, Estado.VIZINHA_FROUXA, Estado.CRAVELHA_TROCADA, Estado.MUITO_GRAVE, Estado.NAO_SUBIU, Estado.PARE_AQUI:
			cara = "aflito"
		Estado.PERTO, Estado.LONGE:
			if r.cents > 0.0 or r.cents < -AFLITO_CENTS:
				cara = "aflito"
	for qual in _fantasminhas:
		_fantasminhas[qual].visible = qual == cara
	var apagada := estado in [Estado.SILENCIO, Estado.DUAS, Estado.PARECE_ESPERA] or estado in Afinador.NA_FAIXA and not r.numero_aceso()
	_pista.modulate.a = 0.5 if apagada else 1.0
	var vai := _lugar_na_pista(r.cents if r.hz > 0.0 else 0.0)
	_pista.position.x = lerpf(_pista.position.x, vai, 1.0 - exp(-delta * 3.0 / DESLIZA_S))


## Quanto sai do meio, em pontos. A caixa "certo" tem sempre a mesma largura: as bordas dela
## valem a margem do jogo.
static func _lugar_na_pista(cents: float) -> float:
	var certo := Margens.AFINADO_CENTS
	var a := absf(cents)
	var u := 1.0
	if a <= certo:
		u = 0.12 * a / certo
	elif a <= 100.0:
		u = 0.12 + 0.45 * log(a / certo) / log(100.0 / certo)
	elif a <= 400.0:
		u = 0.57 + 0.43 * log(a / 100.0) / log(4.0)
	return clampf(signf(cents) * PISTA_ANDA * u, -PISTA_ATE, PISTA_ATE)


func _mostrar_a_faixa() -> void:
	var r := regras
	var estado := _estado()
	_area_da_faixa.visible = estado in PEDE_ENTER or para_voltar and estado == Estado.CERTO
	var nome := r.nome_da_corda()
	var de_baixo := r.nome_da_de_baixo()
	match estado:
		Estado.SILENCIO:
			_falar("toque", "Toque", "Só a corda %s, solta, sem dedo" % nome, "O número fica aqui até tu tocar de novo")
			if not problema.is_empty():
				_falar("toque", "Toque", problema, "Confira o microfone e tente de novo")
		Estado.DUAS:
			_falar("pergunta", "Duas cordas", "Toque uma corda só", "O arco está encostando na do lado")
		Estado.OUTRA:
			var outra: String = Afinador.CORDAS[r.parece_a_corda].nome if r.parece_a_corda >= 0 else ""
			if not outra.is_empty():
				_falar("pergunta", "Parece a " + outra, "Não gire. Toque só a corda " + nome,
						"Esse som bate com o da corda %s: %s" % [outra, numero(hz_da_corda(r.parece_a_corda))])
		Estado.PARECE_VIZINHA, Estado.PARECE_ESPERA:
			_falar("pergunta", "Parece a " + de_baixo, "Não gire. Sinta com o dedo a %s e a %s" % [nome, de_baixo], _mais_mole())
		Estado.TIQUINHO:
			if r.mandou == Afinador.Girar.SUBIR:
				_falar("aumente", "É a %s?" % nome, "Gire só um tiquinho, rumo ao caracol", "Subiu o número? Siga. Não subiu? Pare e volte")
			else:
				_falar("diminua", "É a %s?" % nome, "Gire só um tiquinho, rumo ao corpo", "Baixou o número? Siga. Não baixou? Pare e volte")
		Estado.TOQUE_VIZINHA:
			_falar("pergunta", "Toque a " + de_baixo, "Não gire. Belisque só a %s com o dedo" % de_baixo, "Se o número não mudar, essa aí já é a " + de_baixo)
		Estado.VIZINHA_OK:
			var do_lado := r.de_baixo == r.corda - 1
			_falar("certo", "É a " + de_baixo, "Isso. Agora volte o arco para a " + nome, "Depois é só seguir aumentando" if do_lado else "Toque a %s antes de girar de novo" % nome)
		Estado.VIZINHA_FROUXA:
			_falar("pergunta", "Toque a " + de_baixo, "Não gire. Esse som não é o da " + de_baixo, "A %s também está frouxa? Clique nela e afine" % de_baixo)
		Estado.CRAVELHA_TROCADA:
			_falar("pergunta", "Parou", "A cravelha que tu girou é a da " + de_baixo, "Volte ela. Depois gire só a que está acesa")
		Estado.MUITO_GRAVE:
			_falar("pergunta", "Muito grave", "Não gire. Belisque só a %s com o dedo" % nome, "Corda quase solta, ou o arco pegou duas")
		Estado.SINTA:
			_falar("pergunta", "Na dúvida", "Não gire. Sinta com o dedo a %s e a %s" % [nome, r.nome_da_que_sente()], _mais_mole())
		Estado.PEGUE:
			_falar("pergunta", "Prepare", "Não gire. Pegue a cravelha acesa", "Pegou? Aperte Enter ou clique aqui")
		Estado.SUBA:
			var parada := r.primeira_parada_hz()
			_falar("aumente", "Aumente", "Gire devagar, rumo ao caracol, até " + numero(roundf(parada)) if parada > 0.0 else "Gire devagar até quase igualar a " + r.nome_da_que_sente(),
					"Vá beliscando. O número não subiu? Pare")
		Estado.NAO_SUBIU:
			_falar("pergunta", "Parou", "Não gire. Confira: é a cravelha acesa?", "Clique aqui ou aperte Enter para testar ela")
		Estado.TESTE_DA_CRAVELHA:
			_falar("diminua", "Diminua", "Gire só um tiquinho, rumo ao corpo", "Belisque a %s. O número não caiu? Pare" % nome)
		Estado.CRAVELHA_CERTA:
			_falar("aumente", "É essa", "Não solte. Agora gire rumo ao caracol", "Devagar, beliscando. O número não subiu? Pare")
		Estado.PARE_AQUI:
			_falar("pergunta", "Pare aqui", "Não gire mais. Peça ajuda a quem toca", "Siga com outra corda, ali em cima, ou Esc para sair")
		Estado.CERTO:
			_falar("certo", "Afinada", "A corda %s está certa" % nome, "Confira as outras com as setas. Enter volta" if para_voltar else "Setas escolhem outra corda. Esc sai")
		Estado.TUDO:
			_falar("certo", "Tudo certo", "As quatro cordas estão afinadas", "Clique aqui ou aperte Enter para " + ("voltar" if para_voltar else "terminar"))
		Estado.PAROU:
			_falar("pergunta", "Parou", "O número da corda %s não mudou" % nome, "Volte a que girou. Gire só a que está acesa")
		Estado.PERTO:
			if r.mandou == Afinador.Girar.SUBIR:
				_falar("aumente", "Aumente", "Quase! Microafinador, como o relógio", "Não tem nesta corda? Cravelha, bem pouquinho")
			else:
				_falar("diminua", "Diminua", "Microafinador, contra o relógio", "Não tem? Cravelha, bem pouquinho, rumo ao corpo")
		Estado.LONGE:
			var sobe := r.mandou == Afinador.Girar.SUBIR
			_falar("aumente" if sobe else "diminua", "Aumente" if sobe else "Diminua", "Cravelha, devagar, rumo ao " + ("caracol" if sobe else "corpo"),
					"Empurre ela para dentro enquanto gira" if r.confirmada() else "É a %s? Toque a %s: o número tem que mudar" % [nome, r.nome_da_vizinha()])


func _mais_mole() -> String:
	if regras.corda in IGUAIS_AFINADAS:
		return "A %s está bem mais mole? Enter ou clique aqui" % regras.nome_da_corda()
	return "A %s é a mais mole? Aperte Enter ou clique aqui" % regras.nome_da_corda()


func _falar(icone: String, palavra: String, ordem: String, dica: String) -> void:
	for qual in _icones:
		_icones[qual].visible = qual == icone
	_interrogacao.visible = icone == "pergunta"
	_palavra.texto = palavra
	_palavra.tamanho = 113.7 if palavra.length() <= PALAVRA_CURTA else 88.7
	_ordem.texto = ordem
	_dica.texto = dica


static func _letra(x: float, y: float, tamanho: float, cor: Color, lado := ESQUERDA) -> Letra:
	return Letra.criar(Vector2(x, y), tamanho, cor, lado)
