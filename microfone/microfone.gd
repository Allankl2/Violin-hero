extends Node
## Liga, troca e vigia o microfone, e avisa o que a pessoa precisa fazer.
##
## O som e lido e analisado numa linha de execucao separada: se o desenho engasgar,
## o ouvido do jogo nao engasga junto. Nada e gravado nem enviado.

## Mudou a situacao. Use texto_do_estado() para explicar a pessoa.
signal estado_mudou(estado: Estado)
## Um acontecimento do violino. Veja reconhecedor.gd. O campo "hora" e o relogio do
## computador, em segundos, de quando o som chegou ao jogo.
signal aconteceu(evento: Dictionary)
## Cada leitura do som, em ordem com os acontecimentos. O som pode chegar aos solavancos, com
## varias leituras no mesmo quadro: quem julga uma nota precisa de todas.
signal leu(leitura: Dictionary)
## A lista de microfones do computador mudou.
signal lista_mudou(nomes: PackedStringArray)

const Entrada := preload("res://microfone/entrada_do_computador.gd")
const Opcoes := preload("res://microfone/opcoes_do_som.gd")
const Reconhecedor := preload("res://microfone/reconhecedor.gd")
const Relogio := preload("res://microfone/relogio_do_som.gd")

enum Estado {
	DESLIGADO,
	LIGANDO,
	OUVINDO,
	SEM_MICROFONE,  ## o computador nao tem nenhum
	NEGADO,  ## o sistema nao deixou abrir
	MUDO,  ## abriu, mas so chega silencio total
	DESCONECTADO,  ## estava ouvindo e o som parou de chegar
}

## Por que o microfone falha, para a tela dizer o que resolve. OUTRO: desligado, mudo ou preso.
## OCUPADO e NAO_ABRIU sao do padrao do Windows, por onde o jogo passa para chegar nos outros.
## ESTE_...: e so o que o jogo queria abrir, e outro da lista resolve.
enum Motivo { OUTRO, SEM_PERMISSAO, OCUPADO, NAO_ABRIU, ESTE_OCUPADO, ESTE_NAO_ABRIU }

const PADRAO := Entrada.PADRAO
## Como a prova diz que so este nao abre.
const NAO_ABRE_POR := {
	Entrada.Prova.NAO_ABRE: Entrada.Causa.NAO_SEI,
	Entrada.Prova.OCUPADO: Entrada.Causa.OCUPADO,
	Entrada.Prova.SEM_PERMISSAO: Entrada.Causa.SEM_PERMISSAO,
}
## Como a prova diz que o padrao nao abre. Deste, ela nao chega a saber.
const PADRAO_NAO_ABRE_POR := {
	Entrada.Prova.PADRAO_NAO_ABRE: Entrada.Causa.NAO_SEI,
	Entrada.Prova.PADRAO_OCUPADO: Entrada.Causa.OCUPADO,
	Entrada.Prova.PADRAO_SEM_PERMISSAO: Entrada.Causa.SEM_PERMISSAO,
}
const CONFERIR_LISTA_S := 2.0
## Tempo sem chegar som para dizer que o microfone sumiu.
const PAROU_S := 1.0
## Ao ligar, o primeiro som pode demorar, ainda mais num computador lento. O que nao abre a
## prova ja disse antes.
const LIGA_S := 8.0
## Silencio perfeito por este tempo e bloqueio ou botao de mudo, nao sala quieta.
const MUDO_S := 2.0
## Som mais fraco que isto e aparelho mudo, e nao sala quieta: dois degraus do som de 16
## bits. Ha aparelho que manda esse chiado no lugar do silencio.
const SILENCIO_TOTAL := 2.5 / 32768.0
## Sem som ou sem permissao, tenta abrir de novo a cada tanto. O Godot nao tenta sozinho.
const TENTA_DE_NOVO_S := 5.0
## Quando o som para de repente, a primeira tentativa e logo. Mas abrir pode congelar a tela por
## um tempo: da uns quadros para o aviso aparecer antes.
const TENTA_LOGO_S := 0.05
## O que ja estava aberto manda som na hora. Depois disto so com silencio, vale ver se ele ainda abre.
const APROVEITADO_MUDO_S := 0.5
## Quem anda depressa pela lista nao abre cada microfone do caminho.
const ESPERA_PARA_ABRIR_S := 0.15
## O Godot abre primeiro o microfone de antes, e troca em seguida.
const TROCA_S := 1.0
## A barrinha de entrada: de quanto a quanto, e quanto ela cai por segundo.
const NIVEL_DE_DB := -60.0
const NIVEL_ATE_DB := -6.0
const NIVEL_CAI_DB_POR_S := 270.0
## Som guardado que passa disso, alem do que estava faltando, e sobra de quando o microfone foi
## trocado.
const SOBRA_S := 0.25
## O som que falta ainda pode chegar, mais tarde. Mais que isto se perdeu.
const FALTANDO_NO_MAXIMO_S := 1.0
## Faltando mais som que isto entre um bloco e outro, espera um instante: se ele nao vier
## junto com o proximo, se perdeu. Falta menor o relogio do som percebe sozinho.
const FALTA_S := 0.08
const ESPERA_O_ATRASADO_US := 80_000
const OLHA_O_ATRASADO_US := 5_000
## A musica do menu ainda soa na sala depois de sair da caixa. Medido com caixa alta e sala com eco,
## simuladas: com 0,3 s o microfone ainda ouvia notas dela.
const SALA_S := 0.5
## O atraso do aparelho, enquanto ninguem mediu: cabe o do Bluetooth comum.
const CALA_SEM_MEDIR_S := 0.2
## Depois disto, a musica do menu ja acabou em qualquer aparelho.
const CALOU_HA_POUCO_US := 2_000_000
## Um bloco grande e lido em pedacos deste tamanho, com uma leitura por pedaco.
const ENTRE_LEITURAS_S := 0.0116

var estado := Estado.DESLIGADO
## Por que nao abriu, ou por que so chega silencio, quando da para saber.
var causa := Entrada.Causa.NAO_SEI
var entrada = Entrada.new()
var opcoes := Opcoes.new()
## Leitura mais recente, para mostrar na tela: nota, hz, cents, volume_db, certeza,
## tocando e hora. nota = -1 quando nao ha som de violino. entrada_db e o volume que chega
## do aparelho, seja que som for.
var leitura := {"nota": -1, "hz": 0.0, "cents": 0.0, "volume_db": -120.0, "certeza": 0.0, "tocando": false, "duas": false, "hora": 0.0, "entrada_db": -120.0}

## Ouve cordas bem mais frouxas e percebe duas juntas. So o afinador, antes de ligar.
var para_afinar := false

## Quando a musica do menu parou, no relogio do Godot, ou -1. Veja _ate_o_silencio().
static var _calou_us := -1

var _lista := PackedStringArray()
var _em_uso := PADRAO
var _experimentado := ""
var _abre_em := 0.0
var _provando := false
## A prova disse que este nao abre, e que o padrao abre.
var _so_este_falha := false
## Ouve pelo que ja estava aberto, e dele ainda nao chegou som nenhum.
var _aproveitado := false
## O que o jogo ouvia saiu do computador.
var _sumiu := false
var _linha: Thread
var _trava := Mutex.new()
var _parar := false
var _ultimo_som_us := 0
var _ultimo_som_vivo_us := 0
var _primeiro_som_us := 0
var _ligou_us := 0
## Ate aqui, no relogio do Godot, chega o resto da musica do menu.
var _surdo_ate_us := 0
var _desde_a_lista := 0.0
var _desde_a_tentativa := 0.0
var _entrada_db := -120.0
var _taxa := 44100.0
var _reconhecedor: Reconhecedor
var _relogio: Relogio
var _novidades: Array[Dictionary] = []  # acontecimentos e leituras, em ordem
var _leitura_nova := leitura
var _sem_leitura := leitura
var _guardado := PackedFloat32Array()
var _guardar_ate := 0
var _primeira_guardada := 0
var _buracos_antes := 0
var _hora_do_guardado := -1.0
## O que veio antes de cada buraco, com a hora certa: amostras e hora.
var _guardado_antes: Array[Dictionary] = []


## A musica do menu parou agora. O microfone que ligar em seguida nao ouve o resto dela.
static func o_jogo_calou() -> void:
	_calou_us = Time.get_ticks_usec()


static func esquecer_que_calou() -> void:
	_calou_us = -1


func _ready() -> void:
	_lista = _nomes()


func _exit_tree() -> void:
	desligar()


## Nomes que a pessoa pode escolher. O primeiro e sempre o padrao do sistema.
func listar() -> PackedStringArray:
	_lista = _nomes()
	return _lista


## O microfone em uso. PADRAO quando e o que o sistema usa.
func nome_atual() -> String:
	return _em_uso


## O que a pessoa escolheu, esteja ou nao no computador. PADRAO se ela nunca escolheu.
func escolhido() -> String:
	return PADRAO if opcoes.microfone().is_empty() else opcoes.microfone()


## O escolhido nao esta no computador, e o padrao ouve no lugar dele ate ele voltar.
func falta_o_escolhido() -> bool:
	return escolhido() != PADRAO and not escolhido() in _lista


## De 0 a 1, para a barrinha de entrada. Mexe com qualquer som, nao so com violino.
func nivel() -> float:
	if not estado in [Estado.OUVINDO, Estado.MUDO]:
		return 0.0
	return clampf(inverse_lerp(NIVEL_DE_DB, NIVEL_ATE_DB, leitura.entrada_db), 0.0, 1.0)


## Dois aparelhos com o mesmo nome viram um so: o Godot escolhe pelo nome, e so alcanca o
## primeiro.
func _nomes() -> PackedStringArray:
	var r := PackedStringArray()
	for nome in entrada.listar():
		if not nome in r:
			r.append(nome)
	return r


func _qual_ligar(nomes: PackedStringArray) -> String:
	for nome in [_experimentado, opcoes.microfone()]:
		if not nome.is_empty() and nome in nomes:
			return nome
	return PADRAO


## Aparelho e tipo, para mostrar em duas linhas. O Windows entrega os dois juntos, como em
## "Microfone (Realtek(R) Audio)". Sem os dois, o tipo fica vazio.
static func partes_do_nome(nome: String) -> PackedStringArray:
	var abre := nome.find(" (")
	if abre <= 0 or not nome.ends_with(")"):
		return [nome, ""]
	return [nome.substr(abre + 2, nome.length() - abre - 3), nome.left(abre)]


## Liga o microfone guardado ou, se ele nao estiver no computador, o padrao.
func ligar() -> void:
	desligar()
	if _sem_nenhum(listar()):
		_mudar(Estado.SEM_MICROFONE)
		return
	_mudar(Estado.LIGANDO)
	_abrir()


func desligar() -> void:
	# O mudo reabre do zero. Veja _notification.
	_fechar(estado != Estado.MUDO)
	_mudar(Estado.DESLIGADO)


func _abrir() -> void:
	_abre_em = 0.0
	_desde_a_tentativa = 0.0
	if entrada.parou():
		entrada.soltar()
		entrada.desligar()
	var qual := _qual_ligar(_lista)
	_so_este_falha = _so_este_falha and qual == _em_uso
	_em_uso = qual
	if entrada.precisa_provar(_em_uso):
		_provando = true
		entrada.provar(_em_uso)
		return
	_abrir_ja()


func _abrir_ja() -> void:
	_so_este_falha = false
	_aproveitado = false
	var o_mesmo: bool = entrada.escolhido() == _em_uso
	entrada.escolher(_em_uso)
	if entrada.aberto() and o_mesmo:
		# Ja esta aberto e ouvindo. Fechar para abrir de novo prenderia o jogo, se outro programa pegou
		# ele, ou se tiraram a permissao. So joga fora o que chegou enquanto ninguem ouvia.
		entrada.ler(entrada.disponiveis())
		_aproveitado = true
	elif entrada.aberto():
		# O Godot guarda o que ninguem leu, e com ele aberto o resto do anterior passaria por som
		# deste: um mudo pareceria bom. Fechar e abrir joga fora.
		entrada.esperar_a_troca(_em_uso)
		entrada.desligar()
	if not entrada.aberto() and entrada.ligar() != OK:
		_nao_abriu()
		return
	if estado == Estado.NEGADO:
		_mudar(Estado.LIGANDO)
	var agora: int = entrada.agora_us()
	_ultimo_som_us = agora
	_ultimo_som_vivo_us = agora
	_primeiro_som_us = 0
	_ligou_us = agora
	_surdo_ate_us = _ate_o_silencio()
	_parar = false
	_comecar_a_ouvir(entrada.taxa())
	_linha = Thread.new()
	_linha.start(_ouvir_sem_parar, Thread.PRIORITY_HIGH)


## O fim da musica do menu demora a sair pelo aparelho e a chegar no microfone, tanto quanto o atraso
## medido, e ainda soa um pouco na sala. Zero se ela nao parou agora ha pouco.
func _ate_o_silencio() -> int:
	if _calou_us < 0 or Time.get_ticks_usec() - _calou_us > CALOU_HA_POUCO_US:
		return 0
	var medido := opcoes.atraso(chave_do_atraso())
	return _calou_us + int(((medido if medido >= 0.0 else CALA_SEM_MEDIR_S) + SALA_S) * 1e6)


func _nao_abriu() -> void:
	# Sem desligar, o Godot acha que ja esta ligado e nao tenta mais.
	entrada.desligar()
	causa = entrada.causa()
	_mudar(Estado.NEGADO)


## fica: se o microfone esta bom, para de ouvir sem fechar ele. Veja fica_aberto().
func _fechar(fica := false) -> void:
	_abre_em = 0.0
	if _provando:
		_provando = false
		entrada.parar_a_prova()
	if _linha:
		_trava.lock()
		_parar = true
		_trava.unlock()
		_linha.wait_to_finish()
		_linha = null
		if not (fica and estado != Estado.DESCONECTADO and entrada.fica_aberto()):
			if estado in [Estado.DESCONECTADO, Estado.MUDO, Estado.NEGADO] and _em_uso != PADRAO:
				entrada.soltar()
			entrada.desligar()
	_primeiro_som_us = 0


## Troca o microfone e lembra da escolha.
func escolher(nome: String) -> void:
	opcoes.guardar_microfone(nome)
	_experimentado = ""
	if estado != Estado.DESLIGADO and _qual_ligar(listar()) != _em_uso:
		ligar()


## Ja abriu, mesmo que so tenha mandado silencio ate agora.
func abriu() -> bool:
	_trava.lock()
	var sim := _primeiro_som_us > 0
	_trava.unlock()
	return sim


## Quando chegou o ultimo som que nao era silencio total, no relogio do campo "hora".
func ultimo_som_vivo() -> float:
	_trava.lock()
	var us := _ultimo_som_vivo_us
	_trava.unlock()
	return us / 1e6


## Ouve por este microfone sem guardar, para a pessoa ver a barrinha mexer.
func experimentar(nome: String) -> void:
	_experimentado = nome
	_trocar_ja_ja()


## Desiste do que estava experimentando e volta ao guardado.
func voltar_ao_guardado() -> void:
	_experimentado = ""
	_trocar_ja_ja()


func _trocar_ja_ja() -> void:
	if estado == Estado.DESLIGADO or _sem_nenhum(_lista):
		return
	if _qual_ligar(_lista) == _em_uso and _linha:
		return
	_fechar(true)
	_esquecer_o_que_ouviu()
	_em_uso = _qual_ligar(_lista)
	_abre_em = ESPERA_PARA_ABRIR_S
	_mudar(Estado.LIGANDO)


## O que dizer a pessoa. Vazio quando esta tudo certo.
func texto_do_estado() -> String:
	match estado:
		Estado.SEM_MICROFONE:
			return "Nenhum microfone encontrado. Ligue um microfone no computador e tente de novo."
		Estado.NEGADO when preso() and entrada.escolhido() != PADRAO:
			return "O microfone de antes parou de abrir e prendeu o jogo. Feche o jogo e abra de novo."
		Estado.NEGADO, Estado.MUDO when causa == Entrada.Causa.SEM_PERMISSAO:
			return ("O Windows não deixou o jogo usar o microfone. Abra Configurações, Privacidade e segurança, Microfone, "
					+ "e ligue o acesso para aplicativos da área de trabalho. O jogo volta sozinho.")
		Estado.NEGADO:
			return ("O microfone padrão do Windows não abriu, e o jogo passa por ele para chegar nos outros. "
					+ ("Outro programa está usando esse microfone só para ele. Feche esse programa" if causa == Entrada.Causa.OCUPADO else "Feche outros programas que usam o microfone")
					+ " ou, no Windows, troque o padrão em Configurações, Sistema, Som, Entrada. O jogo volta sozinho.")
		Estado.MUDO:
			return ("O microfone está ligado, mas não chega som nenhum. Faça um barulho perto dele. Se nada mudar, veja se ele tem um botão de mudo e se o "
					+ "Windows libera o microfone para aplicativos da área de trabalho.")
		Estado.DESCONECTADO:
			return "O microfone parou de responder. Conecte de novo ou escolha outro."
	return ""


func motivo() -> Motivo:
	var este := estado == Estado.DESCONECTADO and _so_este_falha
	if (este or estado in [Estado.NEGADO, Estado.MUDO]) and causa == Entrada.Causa.SEM_PERMISSAO:
		return Motivo.SEM_PERMISSAO
	if este:
		return Motivo.ESTE_OCUPADO if causa == Entrada.Causa.OCUPADO else Motivo.ESTE_NAO_ABRIU
	# O jogo passa pelo padrao do Windows para chegar nos outros: trocar na lista nao resolve.
	if estado == Estado.NEGADO and (entrada.escolhido() == PADRAO or _calado_sem_o_padrao()):
		return Motivo.OCUPADO if causa == Entrada.Causa.OCUPADO else Motivo.NAO_ABRIU
	# O Godot ja estava neste, e ficou preso nele: escolher outro so resolve depois que ele abrir.
	if estado == Estado.NEGADO and not preso() and causa == Entrada.Causa.OCUPADO:
		return Motivo.ESTE_OCUPADO
	return Motivo.OUTRO


## Logo que o som para, o jogo ainda nao sabe por que: a prova leva um tempo para responder.
func sabe_o_motivo() -> bool:
	if estado in [Estado.LIGANDO, Estado.DESCONECTADO]:
		return _sumiu or motivo() != Motivo.OUTRO
	return true


## Abre a pagina do Windows com os aparelhos e o volume de entrada.
func abrir_som_do_sistema() -> Error:
	return entrada.abrir_pagina("ms-settings:sound")


## Abre a pagina do Windows em que se libera o microfone.
func abrir_permissoes_do_sistema() -> Error:
	return entrada.abrir_pagina("ms-settings:privacy-microphone")


static func tem_paginas_do_sistema() -> bool:
	return OS.get_name() == "Windows"


## A pessoa pode ter ido ao Windows liberar a permissao ou ligar o microfone. O mudo
## tambem reabre: o Windows pode seguir mandando silencio a quem abriu antes de liberar.
func _notification(qual: int) -> void:
	if qual == NOTIFICATION_APPLICATION_FOCUS_IN and estado in [Estado.NEGADO, Estado.DESCONECTADO, Estado.MUDO]:
		_tentar_de_novo()


func _process(delta: float) -> void:
	var antes := estado
	_desde_a_lista += delta
	if _desde_a_lista >= CONFERIR_LISTA_S:
		_desde_a_lista = 0.0
		conferir_lista()
	if _abre_em > 0.0:
		_abre_em -= delta
		if _abre_em <= 0.0:
			_abrir()
	if _provando:
		_ver_a_prova()
	if _linha:
		_vigiar()
		_entregar()
	if estado == antes and estado in [Estado.NEGADO, Estado.DESCONECTADO] and not _provando:
		_desde_a_tentativa += delta
		if _desde_a_tentativa >= TENTA_DE_NOVO_S:
			_tentar_de_novo()


func _tentar_de_novo() -> void:
	if _calado_sem_o_padrao():
		_desde_a_tentativa = 0.0
		_provando = true
		entrada.provar(_em_uso)
		return
	_fechar()
	_abrir()


func _ver_a_prova() -> void:
	var foi: int = entrada.como_foi_a_prova()
	if foi == Entrada.Prova.ESPERANDO:
		return
	_provando = false
	if _linha:
		_conferiu_o_aproveitado(foi)
	elif foi in NAO_ABRE_POR:
		_so_este_falha = true
		causa = NAO_ABRE_POR[foi]
		_mudar(Estado.DESCONECTADO)
	elif foi == Entrada.Prova.ABRE or entrada.aberto() or entrada.escolhido() != PADRAO:
		# O padrao nao abre, mas o jogo ja passou dele, ou esta com ele aberto: so resta tentar.
		_abrir_ja()
	elif entrada.ligar() == OK:
		# Voltou a abrir enquanto a prova corria. Prova de novo na proxima tentativa.
		entrada.desligar()
		_mudar(Estado.DESCONECTADO)
	else:
		_nao_abriu()


## O que ficou aberto so manda silencio. Outro processo ja viu se ele abre, sem parar de ouvir: se abre,
## e um microfone mudo, ou que corta o ruido. Se nao, fecha, e a partir daqui e como outro que nao abriu.
## Se quem nao abre e o padrao, este pode estar so no mudo, ou ser o mesmo aparelho. Fechado, nao abriria
## mais: diz o motivo do padrao, segue ouvindo, e prova de novo a cada tanto.
func _conferiu_o_aproveitado(foi: int) -> void:
	_trava.lock()
	var vivo := _ultimo_som_vivo_us
	_trava.unlock()
	if vivo > _ligou_us:
		return
	if foi in PADRAO_NAO_ABRE_POR and _em_uso != PADRAO:
		causa = PADRAO_NAO_ABRE_POR[foi]
		_mudar(Estado.NEGADO)
		return
	if foi == Entrada.Prova.ABRE and not _calado_sem_o_padrao():
		return
	var so_este := foi in NAO_ABRE_POR and _em_uso != PADRAO
	if so_este:
		_so_este_falha = true
		causa = NAO_ABRE_POR[foi]
	if foi != Entrada.Prova.ABRE:
		_mudar(Estado.DESCONECTADO)
	# Se o padrao voltou, o que ficou aberto ainda pode seguir calado: abre de novo.
	_fechar()
	_desde_a_tentativa = 0.0
	if not so_este:
		_abrir()


## O padrao nao abre, e o jogo segue com o escolhido aberto, so em silencio.
func _calado_sem_o_padrao() -> bool:
	return estado == Estado.NEGADO and _linha != null


## O Godot nao saiu do microfone de antes, que nao abre mais. Nenhum outro liga.
func preso() -> bool:
	return estado == Estado.NEGADO and entrada.escolhido() != _em_uso


## Ve se algum microfone entrou ou saiu. Se o escolhido sumiu, ouve pelo padrao; quando
## ele volta, volta para ele.
func conferir_lista() -> void:
	var nomes := _nomes()
	if nomes == _lista:
		return
	var tirados := Array(_lista).filter(func(n: String) -> bool: return not n in nomes)
	# Pelo padrao, o jogo nao sabe o nome do que ouve.
	_sumiu = _sumiu or (not tirados.is_empty() if _em_uso == PADRAO and estado == Estado.DESCONECTADO else _em_uso in tirados)
	_lista = nomes
	lista_mudou.emit(nomes)
	if estado == Estado.DESLIGADO:
		return
	if _sem_nenhum(nomes) or _qual_ligar(nomes) != _em_uso or not estado in [Estado.OUVINDO, Estado.LIGANDO, Estado.MUDO]:
		ligar()


func _vigiar() -> void:
	_trava.lock()
	var chegou := _ultimo_som_us
	var vivo := _ultimo_som_vivo_us
	var primeiro := _primeiro_som_us
	_trava.unlock()
	var agora: int = entrada.agora_us()
	# O Godot recem-aberto, no Linux, as vezes ignora a primeira troca.
	if chegou > _ligou_us and entrada.escolhido() != _em_uso:
		entrada.escolher(_em_uso)
	if vivo > _ligou_us:
		_aproveitado = false
	elif _aproveitado and primeiro > 0 and agora - primeiro > APROVEITADO_MUDO_S * 1e6:
		_aproveitado = false
		_provando = true
		entrada.provar(_em_uso)
	var espera := LIGA_S if chegou <= _ligou_us else PAROU_S
	if agora - chegou > espera * 1e6:
		# Parou de repente: tenta abrir ja, que e quando o Windows diz por que.
		if chegou > _ligou_us and estado != Estado.DESCONECTADO:
			_desde_a_tentativa = TENTA_DE_NOVO_S - TENTA_LOGO_S
			_desde_a_lista = CONFERIR_LISTA_S
		_mudar(Estado.DESCONECTADO)
	elif primeiro > 0 and agora - maxi(vivo, primeiro) > MUDO_S * 1e6:
		if _calado_sem_o_padrao():
			return
		if estado != Estado.MUDO:
			causa = entrada.causa()
		_mudar(Estado.MUDO)
	elif vivo > _ligou_us and vivo == chegou:
		_mudar(Estado.OUVINDO)


func _mudar(novo: Estado) -> void:
	if novo == estado:
		return
	if novo in [Estado.OUVINDO, Estado.MUDO]:
		_sumiu = false
	estado = novo
	estado_mudou.emit(novo)


static func _sem_nenhum(nomes: PackedStringArray) -> bool:
	for nome in nomes:
		if nome != PADRAO:
			return false
	return true


func _ouvir_sem_parar() -> void:
	var taxa: float = entrada.taxa()
	var antes: int = entrada.agora_us()
	var faltando := 0.0
	while true:
		_trava.lock()
		var parar := _parar
		_trava.unlock()
		if parar:
			return
		var n: int = entrada.disponiveis()
		if n <= 0:
			OS.delay_usec(2000)
			continue
		var agora: int = entrada.agora_us()
		var bloco: PackedFloat32Array = entrada.ler(n)
		var faltou := false
		if (agora - antes) / 1e6 > n / taxa + FALTA_S:
			faltou = true
			for i in ESPERA_O_ATRASADO_US / OLHA_O_ATRASADO_US:
				OS.delay_usec(OLHA_O_ATRASADO_US)
				agora = entrada.agora_us()
				bloco.append_array(entrada.ler(entrada.disponiveis()))
				n = bloco.size()
				faltou = (agora - antes) / 1e6 > n / taxa + FALTA_S
				if not faltou:
					break
		if bloco.is_empty():
			# O microfone trocou entre a conta e a leitura.
			continue
		# Logo depois de ligar ou trocar, o Godot pode entregar de uma vez o que
		# sobrou do microfone anterior. Isso nao e som de agora.
		var passou := (agora - antes) / 1e6
		var sobra := n / taxa > passou + faltando + SOBRA_S
		var acabou_de_abrir := agora - _ligou_us < TROCA_S * 1e6
		# O tempo ate o primeiro som e o microfone abrindo, e nao som que falta chegar.
		faltando = 0.0 if acabou_de_abrir or sobra or _primeiro_som_us == 0 else clampf(faltando + passou - n / taxa, 0.0, FALTANDO_NO_MAXIMO_S)
		antes = agora
		if acabou_de_abrir and entrada.escolhido() != _em_uso:
			continue
		if Time.get_ticks_usec() < _surdo_ate_us:
			# O resto da musica do menu. Para as telas, o microfone ainda esta abrindo.
			continue
		if sobra:
			_som_cortado()
			continue
		if faltou:
			_relogio.faltou_som()
		var pico := 0.0
		for v in bloco:
			pico = maxf(pico, absf(v))
		var vivo := pico > SILENCIO_TOTAL
		_entrada_db = maxf(linear_to_db(maxf(pico, 1e-6)), _entrada_db - NIVEL_CAI_DB_POR_S * n / taxa)
		_trava.lock()
		_ultimo_som_us = agora
		if _primeiro_som_us == 0:
			_primeiro_som_us = agora
		if vivo:
			_ultimo_som_vivo_us = agora
		_trava.unlock()
		_ouvir_bloco(bloco, agora)


## Guarda na memoria, por alguns segundos, o som que esta chegando. Serve so para medir
## o atraso. Nada vai para arquivo, e a memoria e solta depois de lida.
func guardar_som(segundos: float) -> void:
	_trava.lock()
	_guardado = PackedFloat32Array()
	_guardado_antes = []
	_guardar_ate = int(segundos * _taxa)
	_hora_do_guardado = -1.0
	_trava.unlock()


## Devolve amostras, taxa e hora da primeira amostra. Vazio se ainda nao terminou.
func pegar_som_guardado() -> Dictionary:
	_trava.lock()
	var pronto := _guardar_ate > 0 and _guardado.size() >= _guardar_ate
	var resposta := {}
	if pronto:
		resposta = {"amostras": _guardado, "taxa": _taxa, "hora": _hora_do_guardado}
		_guardado = PackedFloat32Array()
		_guardado_antes = []
		_guardar_ate = 0
	_trava.unlock()
	return resposta


## O som guardado ate agora, sem esperar o fim. Vazio se ainda nao ha nada.
func som_ate_agora() -> Dictionary:
	_trava.lock()
	var resposta := {"amostras": _guardado.duplicate(), "taxa": _taxa, "hora": _hora_do_guardado} if not _guardado.is_empty() else {}
	_trava.unlock()
	return resposta


## O som guardado ate agora em pedacos inteiros, cada um com amostras e hora: entre um e outro o
## microfone falhou. Vazio se ainda nao ha nada.
func pedacos_ate_agora() -> Dictionary:
	_trava.lock()
	var pedacos := _guardado_antes.duplicate()
	if not _guardado.is_empty():
		pedacos.append({"amostras": _guardado.duplicate(), "hora": _hora_do_guardado})
	var resposta := {"pedacos": pedacos, "taxa": _taxa} if not pedacos.is_empty() else {}
	_trava.unlock()
	return resposta


## Tira o atraso medido da hora de um evento: da a hora do que a pessoa estava ouvindo
## quando tocou. Sem medida guardada, usa zero.
func hora_sem_atraso(hora: float) -> float:
	return hora - maxf(0.0, opcoes.atraso(chave_do_atraso()))


## O atraso muda com o microfone e com o fone ou caixa. A chave junta os dois e a lista
## de aparelhos: ligar um fone novo muda a chave, e o jogo sabe que precisa medir.
func chave_do_atraso(qual := _em_uso) -> String:
	return "|".join([qual, entrada.saida(), ",".join(entrada.saidas()), ",".join(_lista)]).md5_text()


## Ainda nao mediu com estes aparelhos, nem pulou a medida. Uma medida que nao diz se foi pelo fone
## ou pela caixa nao vale. Pergunta antes de ligar. Sem microfone nenhum nao ha o que medir.
func falta_medir() -> bool:
	var chave := chave_do_atraso(_qual_ligar(listar()))
	return not _sem_nenhum(_lista) and (opcoes.atraso(chave) < 0.0 or not opcoes.sabe_a_saida()) and not opcoes.pulou(chave)


func _comecar_a_ouvir(taxa: float) -> void:
	_taxa = taxa
	_entrada_db = -120.0
	_esquecer_o_que_ouviu()
	_som_cortado()
	_novidades.clear()


func _esquecer_o_que_ouviu() -> void:
	_leitura_nova = _sem_leitura
	leitura = _sem_leitura


## Roda na linha de execucao do som.
func _ouvir_bloco(bloco: PackedFloat32Array, agora_us: int) -> void:
	_relogio.chegou(bloco.size(), agora_us)
	var novidades: Array[Dictionary] = []
	var pedaco := int(_taxa * ENTRE_LEITURAS_S)
	for i in range(0, bloco.size(), pedaco):
		for e in _reconhecedor.ouvir(bloco.slice(i, i + pedaco)):
			e["hora"] = _relogio.hora(e.tempo)
			novidades.append(e)
		novidades.append(_ler_agora())
	_trava.lock()
	if _guardado.size() < _guardar_ate:
		# Com um buraco no meio nao serve para medir: comeca outra vez.
		if _guardado.is_empty() or _buracos_antes != _relogio.buracos:
			_guardar_o_de_antes()
			_guardado = PackedFloat32Array()
			_buracos_antes = _relogio.buracos
			_primeira_guardada = _relogio.amostras() - bloco.size()
		_guardado.append_array(bloco)
		_hora_do_guardado = _relogio.hora(_primeira_guardada / _taxa)
	_novidades.append_array(novidades)
	_leitura_nova = novidades[-1]
	_trava.unlock()


## Um buraco: o som ate ele tem a hora de antes. O que veio depois dele, antes de ser percebido, ja tem
## a nova.
func _guardar_o_de_antes() -> void:
	var inteiras := clampi(_relogio.inteiro_ate - _primeira_guardada, 0, _guardado.size())
	if inteiras > 0:
		_guardado_antes.append({"amostras": _guardado.slice(0, inteiras), "hora": _hora_do_guardado})
	if inteiras < _guardado.size():
		_guardado_antes.append({"amostras": _guardado.slice(inteiras), "hora": _relogio.hora((_primeira_guardada + inteiras) / _taxa)})


func _ler_agora() -> Dictionary:
	var r := _reconhecedor
	return {
		"nota": r.nota, "hz": r.hz if r.nota >= 0 else 0.0, "cents": r.desvio_cents if r.nota >= 0 else 0.0,
		"volume_db": r.volume_db, "certeza": r.certeza, "tocando": r.tocando, "hora": _relogio.hora(r.tempo),
		"entrada_db": _entrada_db, "duas": r.duas,
	}


## Roda na linha de execucao do som. O reconhecimento recomeca do zero.
func _som_cortado() -> void:
	_reconhecedor = Reconhecedor.new(_taxa, para_afinar)
	_relogio = Relogio.new(_taxa)
	_trava.lock()
	_guardado = PackedFloat32Array()
	_guardado_antes = []
	_trava.unlock()


## Roda na linha principal, uma vez por quadro.
func _entregar() -> void:
	_trava.lock()
	var novidades := _novidades
	_novidades = []
	leitura = _leitura_nova
	_trava.unlock()
	for n in novidades:
		if n.has("tipo"):
			aconteceu.emit(n)
		else:
			leu.emit(n)
