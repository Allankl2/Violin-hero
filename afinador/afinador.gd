extends RefCounted
## Regras do afinador das quatro cordas. Recebe as leituras do microfone e diz o que a
## corda escolhida precisa. Nao desenha nada.
##
## Corda apertada demais arrebenta. Longe do tom certo, o som pode ser de outra corda, e tocar ou
## apertar Enter nao prova qual cravelha esta na mao. Por isso duas provas:
##   1. TIQUINHO: gira so um pouco. So a corda daquela cravelha muda o numero.
##   2. Quando o numero passa do tom de uma corda de baixo, TOQUE_VIZINHA: se for com ela que a
##      pessoa esta mexendo, tocar a corda de baixo nao muda o numero, e ele nao segue.
## Perto de uma oitava abaixo nem isso basta: veja corda_quase_solta.gd.

const Margens := preload("res://ajustes/margens.gd")
const Notas := preload("res://microfone/notas.gd")
const RelogioDeApertar := preload("res://afinador/relogio_de_apertar.gd")
const CordaQuaseSolta := preload("res://afinador/corda_quase_solta.gd")

enum Estado {
	SILENCIO,
	DUAS,  ## duas cordas soando juntas
	OUTRA,  ## o som bate com outra corda solta
	PARECE_VIZINHA,  ## bate com uma de baixo: pode ser a escolhida, bem frouxa
	PARECE_ESPERA,  ## a mesma pergunta, sem som
	TIQUINHO,  ## longe demais: gira so um pouco, para provar que e ela
	TOQUE_VIZINHA,  ## passou do tom da de baixo: hora de tocar a de baixo
	VIZINHA_OK,  ## a de baixo respondeu com outro som: volta para a escolhida
	VIZINHA_FROUXA,  ## o som nao e o da de baixo nem o da escolhida
	CRAVELHA_TROCADA,  ## o som nao mudou: a pessoa gira a da corda de baixo
	CERTO,
	PERTO,  ## gira o microafinador
	LONGE,  ## gira a cravelha
	PAROU,  ## mandou girar e o numero nao mudou
	TUDO,  ## certa, e as outras tres tambem
	MUITO_GRAVE,  ## perto de uma oitava abaixo: pede para beliscar, sem girar
	SINTA,  ## beliscou e continua la: a pessoa sente com o dedo se a corda esta mole
	PEGUE,  ## poe a mao na cravelha, sem girar
	SUBA,  ## gira, mesmo sem som
	NAO_SUBIU,  ## o numero nao subiu: confere a cravelha
	TESTE_DA_CRAVELHA,  ## afrouxa um tiquinho, para ver se o numero cai
	CRAVELHA_CERTA,  ## caiu: gira de novo
	PARE_AQUI,  ## nao caiu, ou nao subiu nem assim
}
## Nestes a tela manda girar.
const MANDAM := [Estado.TIQUINHO, Estado.PERTO, Estado.LONGE]
## Nestes a pessoa belisca a corda de baixo.
const PEDEM_A_DE_BAIXO := [Estado.TOQUE_VIZINHA, Estado.VIZINHA_FROUXA]
## O que a pessoa faz. SUBIR estica a corda e DESCER afrouxa.
enum Girar { NADA, SUBIR, DESCER }

## "vizinha" e a corda que a pessoa toca para saber se esta na certa, e "sente" a que ela compara
## com o dedo.
const CORDAS: Array[Dictionary] = [
	{"nome": "Sol", "nota": 55, "vizinha": 1, "sente": 1},
	{"nome": "Ré", "nota": 62, "vizinha": 2, "sente": 0},
	{"nome": "Lá", "nota": 69, "vizinha": 1, "sente": 1},
	{"nome": "Mi", "nota": 76, "vizinha": 2, "sente": 2},
]
const PERTO_CENTS := Margens.AFINADOR_PERTO_CENTS
## A leitura pode errar isto. Na beirada, a duvida ganha: nao manda girar.
const ERRO_CENTS := 2.0
const OUTRA_CENTS := Margens.AFINADOR_OUTRA_CENTS + ERRO_CENTS
const TIQUINHO_CENTS := Margens.AFINADOR_CONFIRMA_CENTS - ERRO_CENTS
## Para voltar atras de um limite, o som passa isto dele. Senao a tela treme na beirada.
const FOLGA_CENTS := 10.0
## Salto maior que isto e outro som, mesmo depois de um silencio: tudo que ja se sabia cai.
const OUTRO_SOM_CENTS := 200.0
## A prova do TIQUINHO: o numero anda PROVA_CENTS para o lado mandado. PROVA_S sem andar
## PAROU_CENTS: nao e a corda daquela cravelha.
const PROVA_S := 4.0
const PROVA_CENTS := 40.0
## Menos tempo sem o numero andar, somando as vezes, se a cravelha ja foi trocada ou se a escolhida ja
## soou perto do tom: pode ser so a de baixo tocando.
const SUSPEITA_S := 2.0
## Enter com a pergunta em espera vale para o ultimo som. Som mais longe que isto dele, nao.
const ESPERA_CENTS := 100.0
## A corda de baixo so conta como outro som se o numero muda pelo menos isto.
const DIFERENTE_CENTS := 50.0
## O arco pulou de corda sem parar o som: a tela so volta a mandar girar com um som firme por isto.
## Encostar na vizinha e voltar sao dois pulos. Do terceiro em diante, o arco esta nas duas.
const FIRME_S := 1.5
const PULOS_DE_DUAS := 3
const VOLTOU_FIRME_S := 1.0
## Silencio mais curto que isto, na troca de corda, ainda e pulo.
const PULO_CALADO_S := 1.5
## Se quem anda parece ser a corda errada, o som firme que a tela pede dobra a cada vez, ate isto.
const FIRME_NO_MAXIMO_S := 6.0
## Um som que andou menos que isto, com a tela mandando girar por GIRANDO_S, e de corda parada.
const PARADA_CENTS := 25.0
const GIRANDO_S := 1.0
## Soando menos que esta parte do tempo, e o arco que encosta na do lado, e nao a pessoa tocando ela.
const ENCOSTA_PARTE := 0.2
## Ate aqui acima do tom da de baixo, o som ainda pode ser o dela, ja apertada um pouco.
const PERTO_DA_DE_BAIXO_CENTS := 250.0
## Som perto do da de baixo, depois de ouvir a escolhida, e da de baixo. Firme por isto, pode ser a
## escolhida, que escorregou: so tocando a de baixo para saber.
const ESCORREGOU_S := 8.0
## Mais que isto acima do tom da de baixo, por PERTO_FIRME_S, o som e da escolhida.
const LONGE_DA_DE_BAIXO_CENTS := 150.0
const PERTO_FIRME_S := 0.3
## So pergunta se e a escolhida depois de ouvir o som da de baixo por isto, sem ouvir a escolhida.
const PERGUNTA_DEPOIS_S := 4.0
## O toque que vem depois de um silencio destes e outra beliscada.
const CALOU_S := 0.2
## Com a corda ainda soando, a beliscada e o som que sobe isto de repente: mais forte que tudo o que
## soou de FORTE_DE_S a FORTE_ATE_S atras. O arco que troca de lado volta com a mesma forca.
const BELISCOU_DB := 6.0
const FORTE_DE_S := 0.3
const FORTE_ATE_S := 0.08
## Quem toca a de baixo com o arco, sem parar: cada tanto disto vale uma beliscada. O arco segura a forca, e
## a corda beliscada perde SEGURA_DB antes disto. Por isso uma beliscada comprida segue sendo uma so.
const ARCO_CONTA_S := 3.0
const SEGURA_DB := 8.0
## Antes disto a pessoa ainda nao leu que e para beliscar a de baixo. A que vem em cima da corda soando so
## conta depois, e nao faz par com uma de antes.
const LEU_S := 1.0
## Quem demora a ler segue beliscando a dela, que e igual a guardada. So depois disto ela acusa a cravelha.
const IGUAL_CONTA_DEPOIS_S := 4.0
## Pulo de uma oitava sem parar o som e erro de leitura. Se ficar assim, passa a valer.
const OITAVA_FOLGA_CENTS := 40.0
const OITAVA_S := 1.0
## Girando a corda certa, o numero anda pelo menos isto, para o lado mandado, neste tempo. O som
## de uma corda parada balanca: por isso conta o valor do meio de MEIO_S, e so um lado.
const PAROU_S := 6.0
## Longe do tom, a corda que ainda nao provou que anda tem menos tempo: a cravelha na mao pode
## ser de outra, e cada segundo a mais aperta ela. Provar e andar PROVA_CENTS no mesmo som.
const PAROU_SEM_PROVA_S := 4.0
const PAROU_CENTS := 10.0
const ESCORREGOU_PROVA_S := 2.5
const MEIO_S := 1.0
const CONFERE_PAROU_S := 0.1
const TOQUE_S := RelogioDeApertar.TOQUE_S
const TOQUE_CURTO_S := 0.6
## A cravelha que escorrega e volta a subir ainda nao passou de onde estava, mas anda isto.
const VOLTOU_A_ANDAR_CENTS := 50.0
## Leitura mais ou menos uma oitava abaixo: pode ser a corda ja certa, com o arco encostando
## na do lado. Mandar apertar arrebentaria a corda, e nem o Enter libera.
const OITAVA_ABAIXO_DE := CordaQuaseSolta.FAIXA_DE - ERRO_CENTS
const OITAVA_ABAIXO_ATE := CordaQuaseSolta.FAIXA_ATE + ERRO_CENTS
## Os passos da corda quase solta, na ordem de CordaQuaseSolta.Passo.
const NA_FAIXA := [Estado.MUITO_GRAVE, Estado.SINTA, Estado.PEGUE, Estado.SUBA, Estado.NAO_SUBIU, Estado.TESTE_DA_CRAVELHA, Estado.CRAVELHA_CERTA, Estado.PARE_AQUI]
## Nestes a tela manda girar mesmo sem som, por um tempo contado.
const GIRAM_SEM_SOM := [Estado.SUBA, Estado.TESTE_DA_CRAVELHA, Estado.CRAVELHA_CERTA]
## Um microfone que para leva este tempo para ser notado, sem leitura nenhuma. A pessoa seguiu girando.
const SEM_LEITURA_NO_MAXIMO_S := 1.5
## Nela, o numero segue aceso por isto entre uma beliscada e outra.
const NUMERO_ACESO_S := 3.0

## O afinador olha as leituras deste tempo para decidir se ouve uma corda.
const JANELA_S := 0.5
## O numero mostra o valor do meio das leituras mais novas.
const SUAVIZA_S := 0.35
## Uma corda fica parada na mesma altura. Voz e musica passeiam: por isso so conta como
## corda o som que fica junto, dentro desta faixa, em boa parte do que foi ouvido.
const JUNTAS_CENTS := 30.0
const JUNTAS_S := 0.25
const PARTE_PARA_COMECAR := 0.5
## Depois de comecar, aceita mais som misturado, para nao largar a corda a toa.
const PARTE_PARA_SEGUIR := 0.4
const JUNTAS_SEGUINDO_CENTS := 45.0
## Quem gira a cravelha tocando muda a altura depressa: vale se o som so anda isto na janela.
const GIRANDO_CENTS := 250.0
## De uma leitura para a seguinte, quem gira anda menos que isto.
const DEGRAU_CENTS := 40.0
## Leituras ate esta distancia das que estao juntas entram no valor do meio.
const VIZINHAS_CENTS := 50.0
## So manda girar depois deste tempo de som, que da para perceber duas cordas juntas.
const GIRA_DEPOIS_S := 0.45
## Depois deste silencio, volta a esperar.
const ESQUECE_S := 0.5
## A tela so muda de novo depois disto, seja qual for a mudanca. Nada no jogo pode
## mudar mais de 3 vezes por segundo.
const TROCA_S := 0.34

var estado := Estado.SILENCIO
var girar := Girar.NADA
## O lado que a tela mostra quando manda girar. Muda no maximo tres vezes por segundo.
var mandou := Girar.NADA
## Corda escolhida, de 0 (Sol) a 3 (Mi). -1 antes de escolher.
var corda := -1
## Distancia ate a altura certa, do som mostrado.
var cents := 0.0
## O som mostrado. Fica depois do silencio. Zero se nunca ouviu nada.
var hz := 0.0
## Esta soando agora. Falso: hz e o ultimo som.
var soando := false
## Em OUTRA e PARECE_VIZINHA, a corda que parece estar soando, ou -1.
var parece_a_corda := -1
## A corda mais grave que esta em duvida com a escolhida, nos avisos que falam dela.
var de_baixo := -1
var prontas: Array[bool] = [false, false, false, false]
## A tela mostra o aviso do microfone, e nao o que as regras dizem: ninguem mandou girar.
var surdo := false
## Aberto para acertar uma corda e voltar: "Afinada" fica no silencio, porque quem afina larga o arco antes
## de ir ao teclado. Sai se a corda soa errada, ou com outra escolhida.
var segura_a_certa := false

var _leituras: Array[Vector3] = []  # (tempo, nota, quanto tempo ela vale)
var _antes := -1.0
var _vale := 0.0
var _ouviu_em := -10.0
var _som_desde := -1.0
var _certo_desde := -1.0
var _mudou_em := -10.0
var _oitava_desde := -1.0
var _nota := -1.0  # do som mostrado, em meios-tons
var _certa := -1.0  # a nota da escolhida quando ela soou certa. -1: ainda nao, ou ja soou errada
## Passou na prova: a cravelha que a pessoa gira muda este som.
var _confirmada := false
## Este som ja andou PROVA_CENTS para o lado mandado. E de onde ele vem, em _meio.
var _ja_andou := false
var _anda_de := INF
var _provando := false
var _prova_de := 0.0
var _prova_ha := 0.0  # sem avancar PAROU_CENTS
var _prova_andou := 0.0
## Enter com a pergunta em espera: o primeiro som ainda precisa ser aquele.
var _espera_o_som := false
## Nao passou na prova. "Parou" fica ate o numero avancar.
var _reprovou := false
var _reprovou_em := 0.0
var _perguntou := false
var _ja_soou := false  # cents e de um som desta corda
## Ate onde o som ja esteve, em cents, desde a prova. Falta conferir com as cordas de baixo pelas
## quais ele passar, uma vez com cada. INF: com nenhuma.
var _mais_baixo := INF
var _conferidas: Array[bool] = [false, false, false]
## A corda de baixo de "Parece a Re", se a pessoa disse que a escolhida e a mais mole. Ou -1.
var _veio_de := -1
## A conferencia em andamento: SILENCIO, quando nao ha, ou um dos quatro avisos dela.
var _conferindo := Estado.SILENCIO
var _guardado := 0.0  # cents da corda escolhida quando a conferencia comecou
var _conferida := false
var _escorregou := false  # confere porque a escolhida pode ter escorregado
var _perto_ha := 0.0  # num som que so pode ser da escolhida: perto do tom dela e longe do da de baixo
var _na_de_baixo_ha := 0.0
var _mais_perto := -INF  # o som firme da escolhida mais perto do tom
## Na conferencia: o comeco da ultima beliscada que ja contou, e quantas seguidas da de baixo e iguais
## a guardada.
var _contada := 0.0
var _pediu_em := 0.0
var _outro_som_em := 0.0  # quando o arco passou para esta altura, com ou sem silencio
var _arco_desde := INF  # sem perder a forca
var _arco_forte := -INF
var _da_de_baixo := 0
## Quem ja beliscou uma igual nesta pergunta pode estar trocando as cordas: pede uma a mais da de baixo.
var _teve_igual := false
var _iguais := 0
## Era a cravelha desta corda, e ela ainda nao respondeu diferente. Ou -1. Ate la, som acima do tom dela
## volta para a conferencia. Sem isto, quem insiste com a cravelha errada sobe mais a cada vez.
var _suspeita := -1
var _ja_soou_perto := false
var _suspeita_ha := 0.0
var _calou_ha := 0.0
var _calado := 0.0  # antes deste som
## Os dois ultimos sons abaixo do tom: "nasceu" e onde foi ouvido primeiro, "de" conta quanto
## andou, "agora" o ultimo valor, "desde" o _girou_ha de quando nasceu, e "soou" quanto tempo.
var _sons: Array[Dictionary] = []
var _girou_ha := 0.0  # com a tela mandando girar, desde que a corda foi escolhida
var _de_outra_cravelha := false
var _pulos := 0
var _firme_ha := 0.0
var _pede_firme_s := FIRME_S
var _da_vizinha := 0.0  # cents em que a de baixo respondeu
## Por quanto tempo a tela ja mandou girar esta corda. Um aviso no meio nao zera a conta: na
## beira de duas regras a tela troca toda hora, e "Parou" nunca chegaria.
var _mandando_ha := 0.0
## As leituras do ultimo MEIO_S, como (tempo, cents para o lado que falta, quanto vale), o meio delas, e o
## meio em cada momento, como (_mandando_ha, cents).
var _de_agora: Array[Vector3] = []
var _meio := 0.0
var _tem_meio := false
var _caminho: Array[Vector2] = []
var _lado := 0.0
## O som deste toque, e se o anterior acabou antes de dar para medir. Nesse caso vale o comeco dele.
var _toque_ha := 0.0
var _toques_curtos := false
var _conferiu_em := -10.0
var _parado := false
var _avanca_desde := -1.0
var _quase_soltas: Array[CordaQuaseSolta] = []
var _quase_solta: CordaQuaseSolta
var _comecou_em := -1.0
var _som_novo := false
var _novo_desde := -1.0  # o comeco do ultimo som novo que ja contou nos passos da corda quase solta
var _forcas: Array[Vector2] = []  # (tempo, volume_db) dos ultimos FORTE_DE_S
var _beliscou_em := -10.0
## A conta do "Parou" dos sons que o arco deixou, por onde estavam. Voltando a um deles, ela segue:
## senao, encostar na do lado apagaria o "Parou" e a tela mandaria apertar outra vez.
var _deixados: Array[Dictionary] = []
var _voltou_parado := false
## Este o salto de som nao zera.
var _apertando := RelogioDeApertar.new()


func _init() -> void:
	recomecar()


func nome_da_corda() -> String:
	return CORDAS[corda].nome


func nome_da_vizinha() -> String:
	return CORDAS[CORDAS[corda].vizinha].nome


func nome_da_de_baixo() -> String:
	if de_baixo >= 0:
		return CORDAS[de_baixo].nome
	return CORDAS[corda - 1].nome if corda > 0 else ""


func nome_da_que_sente() -> String:
	return CORDAS[CORDAS[corda].sente].nome


## O numero da corda quase solta fica aceso entre as beliscadas.
func numero_aceso() -> bool:
	return soando or estado == Estado.TUDO or estado == Estado.CERTO and segura_a_certa or estado in NA_FAIXA and _antes - _ouviu_em < NUMERO_ACESO_S


## Ate onde a corda quase solta sobe pelo dedo, em Hz. Zero sem numero: o Sol e grave demais para
## muito microfone.
func primeira_parada_hz() -> float:
	return 0.0 if corda == 0 else Notas.nota_para_hz(CORDAS[corda].nota + CordaQuaseSolta.FAIXA_ATE / 100.0)


## No teste da cravelha, ate onde baixar, em Hz.
func baixe_ate_hz() -> float:
	return Notas.nota_para_hz(CORDAS[corda].nota + _quase_solta.baixe_ate() / 100.0)


func hz_certo() -> float:
	return Notas.nota_para_hz(CORDAS[corda].nota)


## A pessoa ja sabe que o som e desta corda: nao pergunta de novo.
func confirmada() -> bool:
	return _confirmada


func escolher_corda(qual: int) -> void:
	corda = clampi(qual, 0, 3)
	_leituras.clear()
	estado = Estado.SILENCIO
	girar = Girar.NADA
	mandou = Girar.NADA
	parece_a_corda = -1
	de_baixo = -1
	_quase_solta = _quase_soltas[corda]
	_quase_solta.abrir()
	soando = false
	cents = _cents(_nota) if _nota >= 0.0 else 0.0
	_som_desde = -1.0
	_certo_desde = -1.0
	_oitava_desde = -1.0
	_suspeita = -1
	_ja_soou_perto = false
	_suspeita_ha = 0.0
	_esquecer_a_corda()
	_de_outra_cravelha = false
	_conferida = false
	_mais_baixo = INF
	_perto_ha = 0.0
	_mais_perto = -INF
	_certa = -1.0
	_na_de_baixo_ha = 0.0
	_deixados.clear()
	_pulos = 0
	_sons.clear()
	_pede_firme_s = FIRME_S
	_apertando.recomecar()


## Enter ou clique na pergunta: a pessoa diz que o som e da corda escolhida, bem frouxa. Ainda
## falta a prova.
func confirmar() -> void:
	if estado in NA_FAIXA and estado == _na_faixa():
		_quase_solta.responder(numero_aceso())
	if estado in [Estado.PARECE_VIZINHA, Estado.PARECE_ESPERA] and not _provando:
		_comecar_a_prova()
		_espera_o_som = not soando
		_perguntou = false
		_veio_de = de_baixo
		if _mais_perto != -INF:
			# Ela ja soou perto do tom: escorregou ate aqui, ou a pessoa so apertou Enter.
			_ja_soou_perto = true
			_mais_perto = -INF
			_perto_ha = 0.0


func recomecar() -> void:
	prontas = [false, false, false, false]
	_quase_soltas.assign(range(4).map(func(_i): return CordaQuaseSolta.new()))
	_nota = -1.0
	hz = 0.0
	escolher_corda(0)
	corda = -1


## Uma leitura do microfone. hz_ouvido = 0 quando nao ha nota. tempo em segundos.
## Sem volume_db, a beliscada em cima da corda soando nao se separa.
func ler(tempo: float, hz_ouvido: float, duas := false, volume_db := NAN) -> void:
	var vale := clampf(tempo - _antes, 0.0, 0.06) if _antes >= 0.0 else 0.0
	var antes := _antes if _antes >= 0.0 else tempo
	_vale = vale
	_antes = tempo
	if soando and estado in MANDAM:
		_girou_ha += vale
		_apertando.mandou(vale, mandou == Girar.SUBIR)
	if soando and estado == Estado.TIQUINHO:
		_prova_ha += vale
		_suspeita_ha += vale
	elif soando and estado in MANDAM:
		_mandando_ha += vale
	if estado in GIRAM_SEM_SOM and not duas and not surdo:
		_quase_solta.mandou(clampf(tempo - antes, 0.0, SEM_LEITURA_NO_MAXIMO_S))
	if duas:
		_leituras.clear()
		_ouviu_em = tempo
		soando = false
		_oitava_desde = -1.0
		if corda >= 0:
			_ir(Estado.DUAS, tempo)
		return
	if _beliscou(tempo, volume_db, estado in NA_FAIXA or _conferindo in PEDEM_A_DE_BAIXO and tempo - _pediu_em >= LEU_S):
		_comecou_em = tempo
		if _contada < _pediu_em + LEU_S:
			_da_de_baixo = 0
	elif hz_ouvido > 0.0 and _calou_ha >= CALOU_S and tempo - _beliscou_em > FORTE_DE_S:
		_comecou_em = tempo
	_calou_ha = _calou_ha + vale if hz_ouvido <= 0.0 else 0.0
	if hz_ouvido > 0.0 and not (estado in NA_FAIXA and tempo - _comecou_em < CordaQuaseSolta.COMECO_S):
		_leituras.append(Vector3(tempo, Notas.hz_para_nota(hz_ouvido), vale))
	while not _leituras.is_empty() and _leituras[0].x < tempo - JANELA_S:
		_leituras.pop_front()
	var nota := _nota_que_soa(tempo)
	if nota >= 0.0:
		_calado = tempo - _ouviu_em
		_ouviu_em = tempo
		_com_som(tempo, nota)
	elif tempo - _ouviu_em >= ESQUECE_S:
		# Silencio curto, como na troca de arco: a tela espera.
		soando = false
		_som_desde = -1.0
		_certo_desde = -1.0
		if corda >= 0 and estado != Estado.TUDO:
			_ir(_no_silencio(), tempo)


## Ha quanto tempo o mesmo som segue com a mesma forca, desde a ultima vez que contou. Sem volume, nao se sabe.
func _arco_ha() -> float:
	return _antes - maxf(_arco_desde, maxf(_contada, maxf(_comecou_em, _outro_som_em)))


## O dedo cala a corda por menos de CALOU_S, e o som dela volta forte.
func _beliscou(tempo: float, volume_db: float, conta: bool) -> bool:
	if is_nan(volume_db):
		return false
	while _forcas and _forcas[0].x < tempo - FORTE_DE_S:
		_forcas.pop_front()
	var antes := -INF
	for f in _forcas:
		if f.x <= tempo - FORTE_ATE_S:
			antes = maxf(antes, f.y)
	_forcas.append(Vector2(tempo, volume_db))
	var agora := -INF
	for f in _forcas:
		agora = maxf(agora, f.y)
	if _arco_desde == INF or agora < _arco_forte - SEGURA_DB:
		_arco_desde = tempo
		_arco_forte = agora
	_arco_forte = maxf(_arco_forte, agora)
	if not conta or antes == -INF or volume_db < antes + BELISCOU_DB or tempo - _beliscou_em <= FORTE_DE_S:
		return false
	_beliscou_em = tempo
	return true


## Uma pergunta aberta continua na tela, com o numero apagado.
func _no_silencio() -> Estado:
	if _conferindo != Estado.SILENCIO:
		return _conferindo
	if _quase_solta.passo != CordaQuaseSolta.Passo.FORA:
		return _na_faixa()
	if segura_a_certa and _certa >= 0.0:
		# O ultimo som pode ser de outra, que alguem esbarrou ao largar o violino.
		_nota = _certa
		hz = Notas.nota_para_hz(_nota)
		cents = _cents(_nota)
		return Estado.CERTO
	return Estado.PARECE_ESPERA if _perguntou else Estado.SILENCIO


## SILENCIO, fora da faixa.
func _na_faixa() -> Estado:
	return Estado.SILENCIO if _quase_solta.passo == CordaQuaseSolta.Passo.FORA else NA_FAIXA[_quase_solta.passo - 1]


func _com_som(tempo: float, nota: float) -> void:
	if _som_desde < 0.0:
		_som_desde = tempo - JUNTAS_S
	if soando and absf(absf(nota - _nota) * 100.0 - 1200.0) < OITAVA_FOLGA_CENTS:
		if _oitava_desde < 0.0:
			_oitava_desde = tempo
		if tempo - _oitava_desde < OITAVA_S:
			return
	_oitava_desde = -1.0
	var soava := soando
	var girando := soando and _deslizou()
	if not girando and absf(nota - _nota) * 100.0 > DIFERENTE_CENTS:
		_outro_som_em = tempo
	_nota = nota
	hz = Notas.nota_para_hz(nota)
	soando = true
	if corda < 0:
		return
	if _calado >= RelogioDeApertar.ENTRE_TOQUES_S:
		_toques_curtos = _toque_ha < TOQUE_CURTO_S
		_toque_ha = 0.0
	_toque_ha += _vale
	var antes := cents
	cents = _cents(nota)
	_ver_qual_anda(soava, not girando and _ja_soou and absf(cents - antes) > DIFERENTE_CENTS)
	if not girando and absf(cents - antes) > DIFERENTE_CENTS and _conferindo == Estado.SILENCIO:
		# Pode ser outra corda, e nao a que veio da pergunta: nao confere mais cedo.
		_veio_de = -1
	if _conferindo == Estado.SILENCIO:
		if not girando and _ja_soou and absf(cents - antes) > OUTRO_SOM_CENTS:
			_deixar(antes)
			_esquecer_a_corda()
			_voltar_ao_deixado()
			if cents > antes and corda > 0 and not _conferida and _acima_da(corda - 1) > 0.0 and (_ja_soou_perto or _acima_da(corda - 1) <= PERTO_DA_DE_BAIXO_CENTS):
				# Pulou para logo acima da de baixo: pode ser a de baixo, que alguem apertou. Se a escolhida
				# ja soou perto do tom, a duvida vale em qualquer altura.
				_mais_baixo = minf(_mais_baixo, cents - _acima_da(corda - 1))
		elif soava and not girando and absf(cents - antes) > DIFERENTE_CENTS:
			# Pulou sem girar: nao e a corda andando. A prova recomeca daqui, no mesmo relogio.
			_de_agora.clear()
			_anda_de = INF
			_prova_de = cents
			_prova_andou = -absf(cents)
			_meio = -absf(cents)
	elif girando and absf(cents - antes) < DIFERENTE_CENTS and _conferindo == Estado.TOQUE_VIZINHA and _comecou_em <= _contada:
		# Ainda gira: e o mesmo som, em outro lugar.
		_guardado += cents - antes
	_ja_soou = true
	if _espera_o_som and absf(cents - _prova_de) > ESPERA_CENTS:
		_provando = false
	_espera_o_som = false
	if _apertando.tocou(tempo, cents, _vale, _de_corda_solta(cents)) and _caminho and _caminho[0].y > -absf(cents) + PAROU_CENTS:
		# O caminho recomeca de onde ela caiu, com menos tempo para provar que anda.
		_esquecer_o_caminho()
		_caminho.append(Vector2(ESCORREGOU_PROVA_S - PAROU_S, -absf(cents)))
	_medir_o_meio(tempo)
	_som_novo = not soava or _comecou_em > _novo_desde
	_novo_desde = _comecou_em
	_perto_ha = _perto_ha + _vale if corda > 0 and cents < OUTRA_CENTS and _acima_da(corda - 1) > LONGE_DA_DE_BAIXO_CENTS else 0.0
	if _perto_ha >= PERTO_FIRME_S:
		_na_de_baixo_ha = 0.0
		_mais_perto = maxf(_mais_perto, cents)
	var novo := _qual(tempo)
	if novo not in NA_FAIXA:
		_quase_solta.sair(novo == Estado.DUAS or _bate_com_outra())
	if novo in MANDAM + NA_FAIXA and novo != Estado.TESTE_DA_CRAVELHA and (_de_outra_cravelha or _pulos >= PULOS_DE_DUAS):
		novo = Estado.DUAS
	elif novo in MANDAM and _pulos > 0 and absf(cents) > PERTO_CENTS:
		novo = Estado.SILENCIO
	elif novo == Estado.PAROU and _voltou_parado and _firme_ha < VOLTOU_FIRME_S:
		# Uma encostada rapida na do lado, que esta parada mesmo: nao diz "Parou" por ela.
		novo = Estado.SILENCIO
	if novo in MANDAM:
		_apertando.ouvir(tempo, cents, _vale)
		if _apertando.acabou() and cents < 0.0:
			novo = Estado.PAROU
	else:
		_apertando.outro_aviso(tempo, novo in [Estado.CERTO, Estado.TUDO])
	if absf(cents) <= Margens.DEIXA_DE_ESTAR_AFINADO_CENTS:
		_certa = nota if novo in [Estado.CERTO, Estado.TUDO] else _certa
	elif not novo in [Estado.OUTRA, Estado.DUAS]:
		_certa = -1.0
	_ir(novo, tempo)
	if estado == Estado.CERTO and _certo_desde < 0.0:
		_certo_desde = tempo
	if estado == Estado.CERTO and not prontas[corda] and tempo - _certo_desde >= Margens.AFINADO_SEGURA_S:
		prontas[corda] = true
		if not false in prontas:
			_ir(Estado.TUDO, tempo)


## O arco passa por duas cordas enquanto a pessoa gira. So a da cravelha na mao anda. Se quem anda
## veio do tom da corda de baixo e a outra esta parada, a cravelha pode ser a da de baixo.
func _ver_qual_anda(soava: bool, pulou: bool) -> void:
	# Em toques curtos, dois seguidos do mesmo som tambem sao firmes: o silencio entre eles conta.
	_firme_ha = 0.0 if pulou else _firme_ha + (minf(_calado, PULO_CALADO_S) if _toques_curtos else _vale)
	if _firme_ha >= _pede_firme_s:
		_de_outra_cravelha = false
	if _firme_ha >= FIRME_S:
		_pulos = 0
	if _conferindo != Estado.SILENCIO or cents >= 0.0:
		return
	var antes: Dictionary = _sons[-1] if _sons else {}
	var este := _som_de_agora(soava, pulou)
	if _sons.size() < 2:
		return
	var andou: float = este.agora - este.de
	if pulou and not is_same(este, antes) and _calado < PULO_CALADO_S and _girou_ha > 0.0 and andou < PROVA_CENTS:
		_pulos += 1
	if andou < PROVA_CENTS or corda == 0 or este.nasceu + _acima_da(corda - 1) - cents > PERTO_DA_DE_BAIXO_CENTS:
		return
	# Este anda, e comecou perto do tom da de baixo. Se o outro esta parado e nao e uma corda
	# solta, pode ser ele a escolhida. Se e a de baixo solta, falta conferir com ela.
	var outro: Dictionary = _sons[0]
	if outro.soou < ENCOSTA_PARTE * (outro.soou + este.soou) or absf(outro.agora - outro.de) >= PARADA_CENTS or _girou_ha - outro.desde < GIRANDO_S:
		return
	if not _de_corda_solta(outro.de):
		_de_outra_cravelha = true
		_firme_ha = 0.0
		_pede_firme_s = minf(_pede_firme_s * 2.0, FIRME_NO_MAXIMO_S)
		este.de = cents
		_nao_e_mais_ela()
	elif not _conferida:
		_mais_baixo = minf(_mais_baixo, outro.de)


## Qual dos dois ultimos sons e este. Um novo entra no lugar do mais antigo, e o de agora fica
## por ultimo.
func _som_de_agora(soava: bool, pulou: bool) -> Dictionary:
	var este := {}
	for som in _sons:
		if este.is_empty() or absf(som.agora - cents) < absf(este.agora - cents):
			este = som
	# Depois de um silencio, um pouco mais agudo, e a mesma corda: a pessoa girou sem tocar.
	var folga := OUTRO_SOM_CENTS if _sons.size() > 1 or not soava and este and cents > este.agora else DIFERENTE_CENTS
	if este.is_empty() or pulou and absf(este.agora - cents) > folga:
		if _sons.size() > 1:
			_sons.pop_front()
		este = {"nasceu": cents, "de": cents, "agora": cents, "desde": _girou_ha, "soou": 0.0}
	else:
		_sons.erase(este)
	_sons.append(este)
	este.agora = cents
	este.soou += _vale
	return este


func _de_corda_solta(distancia: float) -> bool:
	return CORDAS.any(func(c): return absf(distancia + (CORDAS[corda].nota - c.nota) * 100.0) <= OUTRA_CENTS)


## O que o som pede. A ordem importa: primeiro o que proibe girar.
func _qual(tempo: float) -> Estado:
	var a := absf(cents)
	parece_a_corda = -1
	_perguntou = false
	if _quase_solta.passo == CordaQuaseSolta.Passo.TESTE:
		_nao_e_mais_ela()
		_mais_baixo = INF
		_quase_solta.testar(cents, _som_novo, _vale)
		return _na_faixa()
	if _conferindo != Estado.SILENCIO:
		_conferir()
		if _conferindo != Estado.SILENCIO:
			return _conferindo
	if _suspeita >= 0 and cents < 0.0 and _acima_da(_suspeita) > Margens.AFINADOR_CONFERE_CEDO_CENTS:
		return _pedir_a_de_baixo(_suspeita)
	_mais_baixo = minf(_mais_baixo, cents) if _mais_baixo != INF else INF
	var na_faixa := cents >= OITAVA_ABAIXO_DE and not _bate_com_outra() or _quase_solta.segue_a_certa(cents)
	if na_faixa and cents <= OITAVA_ABAIXO_ATE + (FOLGA_CENTS if estado in NA_FAIXA else 0.0):
		if _confirmada and _falta_conferir():
			return _conferindo
		_nao_e_mais_ela()
		_mais_baixo = INF
		_quase_solta.ouvir(cents, _som_novo, _vale)
		return _na_faixa()
	if _reprovou:
		if not _avancou_mesmo(_meio - _reprovou_em, tempo):
			return Estado.PAROU
		_reprovou = false
	if _provando:
		if tempo - _som_desde < GIRA_DEPOIS_S:
			return Estado.SILENCIO
		if (_ja_soou_perto or _veio_de >= 0) and cents - _prova_de >= PROVA_CENTS and _falta_conferir():
			# Quem gira depressa passa do tom da de baixo antes de a prova acabar.
			_provando = false
			_confirmada = true
			_ja_andou = true
			return _conferindo
		if _prova() != Estado.LONGE:
			return Estado.PAROU if _reprovou else Estado.TIQUINHO
	if _bate_com_outra():
		if parece_a_corda < corda:
			_na_de_baixo_ha += _vale
		if parece_a_corda < corda and not _confirmada and _na_de_baixo_ha >= PERGUNTA_DEPOIS_S:
			_mais_baixo = minf(_mais_baixo, cents)
			_conferidas[parece_a_corda] = false
			de_baixo = parece_a_corda
			_perguntou = true
			return Estado.PARECE_VIZINHA
		if not _confirmada:
			_nao_e_mais_ela()
			return Estado.OUTRA
		parece_a_corda = -1
	if _da_de_baixo_apertada():
		if _firme_ha >= ESCORREGOU_S:
			_escorregou = true
			return _pedir_a_de_baixo(corda - 1)
		parece_a_corda = corda - 1
		return Estado.OUTRA
	if tempo - _som_desde < GIRA_DEPOIS_S and a > Margens.AFINADO_CENTS:
		var segurada := estado == Estado.CERTO and _certo_desde < 0.0 and a > Margens.DEIXA_DE_ESTAR_AFINADO_CENTS
		return Estado.SILENCIO if segurada or estado in [Estado.DUAS, Estado.PARECE_ESPERA] else estado
	if a > TIQUINHO_CENTS and not _confirmada:
		_comecar_a_prova()
		return Estado.TIQUINHO
	if _falta_conferir():
		return _conferindo
	var margem := Margens.DEIXA_DE_ESTAR_AFINADO_CENTS if estado in [Estado.CERTO, Estado.TUDO] else Margens.AFINADO_CENTS
	if a <= margem:
		return Estado.CERTO if false in prontas else Estado.TUDO
	if a <= PERTO_CENTS:
		_confirmada = true
	if _parou(tempo, a > PERTO_CENTS):
		return Estado.PAROU
	return Estado.PERTO if a <= _ate(PERTO_CENTS, Estado.PERTO) else Estado.LONGE


## O som esta a ate 1 semitom de outra corda solta. Guarda qual.
func _bate_com_outra() -> bool:
	for i in CORDAS.size():
		if i != corda and absf(_nota - CORDAS[i].nota) * 100.0 <= OUTRA_CENTS + (FOLGA_CENTS if estado in [Estado.OUTRA, Estado.PARECE_VIZINHA] else 0.0):
			parece_a_corda = i
			return true
	return false


func _acima_da(qual: int) -> float:
	return (_nota - CORDAS[qual].nota) * 100.0


## A escolhida ja soou bem mais perto do tom, e o arco pulou para um som perto do da de baixo: e a
## de baixo, que alguem girou, ou a escolhida, que escorregou.
func _da_de_baixo_apertada() -> bool:
	return corda > 0 and _mais_perto - cents > OUTRO_SOM_CENTS and absf(_acima_da(corda - 1)) <= PERTO_DA_DE_BAIXO_CENTS


func _pedir_a_de_baixo(qual: int) -> Estado:
	de_baixo = qual
	_conferindo = Estado.TOQUE_VIZINHA
	_contada = _comecou_em
	_pediu_em = _antes
	_da_de_baixo = 0
	_teve_igual = false
	_iguais = 0
	_guardado = cents
	return _conferindo


## O som passou do tom de uma corda de baixo, vindo dela ou de mais grave: comeca a conferencia.
func _falta_conferir() -> bool:
	if _mais_baixo == INF or cents >= 0.0:
		return false
	for i in corda:
		if not _conferidas[i] and _mais_baixo <= cents - _acima_da(i) + OUTRA_CENTS and _acima_da(i) > (Margens.AFINADOR_CONFERE_CEDO_CENTS if i == _veio_de else OUTRA_CENTS):
			_pedir_a_de_baixo(i)
			return true
	return false


func _comecar_a_prova() -> void:
	_provando = true
	_veio_de = -1
	_reprovou = false
	_prova_de = cents
	_prova_ha = 0.0
	_prova_andou = -absf(cents)
	# A errada pode ja comecar acima do tom dela: com a do lado, confere sempre.
	_mais_baixo = cents - maxf(0.0, _acima_da(corda - 1)) if corda > 0 else cents
	_conferidas.fill(false)
	# O meio parte daqui, e nao do som de antes.
	_de_agora.clear()
	_meio = -absf(cents)
	_tem_meio = true


## LONGE: passou. TIQUINHO: ainda nao se sabe. Se o tempo acabou, _reprovou.
func _prova() -> Estado:
	if _meio + absf(_prova_de) >= PROVA_CENTS:
		_provando = false
		_confirmada = true
		_ja_andou = true
		return Estado.LONGE
	if _meio - _prova_andou >= PAROU_CENTS:
		_prova_ha = 0.0
		_suspeita_ha = 0.0
		_prova_andou = _meio
	if _prova_ha >= PROVA_S or (_suspeita >= 0 or _ja_soou_perto) and _suspeita_ha >= SUSPEITA_S:
		_provando = false
		_reprovou = true
		_reprovou_em = _meio
	return Estado.TIQUINHO


## A pessoa belisca a corda de baixo, e o jogo ve se o som muda. Aqui nunca manda girar.
func _conferir() -> void:
	var da_guardada := absf(cents - _guardado)
	var bateu := absf(_acima_da(de_baixo)) <= OUTRA_CENTS
	if _escorregou and _mais_perto - cents <= OUTRO_SOM_CENTS:
		# A escolhida soou onde estava: nao escorregou.
		_nao_e_mais_ela()
		return
	match _conferindo:
		Estado.TOQUE_VIZINHA, Estado.VIZINHA_FROUXA:
			var igual := da_guardada < Margens.AFINADOR_MUDOU_CENTS
			if bateu and not igual and _arco_ha() >= ARCO_CONTA_S:
				# O arco comprido na de baixo conta outra vez. No som igual ao guardado, nao: pode ser a pessoa
				# ainda lendo a tela, com o arco na escolhida.
				_contada = _antes
			elif _comecou_em > _contada and _antes - _comecou_em >= Margens.AFINADOR_BELISCADA_S:
				_contada = _comecou_em
			else:
				return
			_teve_igual = _teve_igual or igual
			if not igual:
				_iguais = 0
			elif _contada >= _pediu_em + IGUAL_CONTA_DEPOIS_S:
				_iguais += 1
			_da_de_baixo = _da_de_baixo + 1 if bateu and not igual else 0
			if _da_de_baixo >= Margens.AFINADOR_BELISCA_DUAS + int(_teve_igual):
				_conferindo = Estado.VIZINHA_OK
				_da_vizinha = cents
			elif _iguais >= Margens.AFINADOR_BELISCA_IGUAL:
				_conferindo = Estado.CRAVELHA_TROCADA
			else:
				_conferindo = Estado.TOQUE_VIZINHA if bateu or igual else Estado.VIZINHA_FROUXA
		Estado.CRAVELHA_TROCADA:
			if _guardado - cents >= Margens.AFINADOR_VOLTOU_CENTS:
				# A ordem recomeca. O que ja se sabe da cravelha e o tempo de apertar ficam.
				_nao_e_mais_ela()
				_mais_baixo = INF
				_na_de_baixo_ha = 0.0
				_suspeita = de_baixo
		Estado.VIZINHA_OK:
			# A de baixo pode soar perto da guardada: vale a que estiver mais perto.
			if absf(cents - _da_vizinha) <= da_guardada:
				if absf(cents - _da_vizinha) > OUTRO_SOM_CENTS:
					_nao_e_mais_ela()
			else:
				_conferindo = Estado.SILENCIO
				if da_guardada > OUTRO_SOM_CENTS:
					_nao_e_mais_ela()
				else:
					_conferidas[de_baixo] = true
					_suspeita = -1
					_conferida = true
					if _escorregou:
						_mais_perto = cents
						_escorregou = false


## Outro som, ou som que pode enganar: a prova e a conferencia nao valem mais.
func _nao_e_mais_ela() -> void:
	_confirmada = false
	_ja_andou = false
	_anda_de = INF
	_provando = false
	_reprovou = false
	_espera_o_som = false
	_perguntou = false
	_conferindo = Estado.SILENCIO
	_escorregou = false


func _esquecer_a_corda() -> void:
	_nao_e_mais_ela()
	_mais_baixo = INF
	_ja_soou = false
	_esquecer_o_caminho()


func _ate(limite: float, dentro: Estado) -> float:
	return limite + (FOLGA_CENTS if estado == dentro else 0.0)


## O meio do ultimo MEIO_S, em cents para o lado que falta: negativo, e 0 no tom certo.
func _medir_o_meio(tempo: float) -> void:
	var lado := -signf(cents)
	if lado != _lado:
		_esquecer_o_caminho()
		_lado = lado
		_anda_de = INF
	_de_agora.append(Vector3(tempo, cents * lado, _vale))
	if tempo - _conferiu_em < CONFERE_PAROU_S:
		return
	_conferiu_em = tempo
	if not _da_para_medir(_de_agora, tempo) and _tem_meio and not (_toques_curtos and _toque_ha >= TOQUE_S):
		return
	_tem_meio = true
	_meio = _do_meio(_de_agora.map(func(v): return v.y))
	_anda_de = minf(_anda_de, _meio)
	_ja_andou = _ja_andou or _meio - _anda_de >= PROVA_CENTS


func _parou(tempo: float, longe: bool) -> bool:
	if _conferiu_em != tempo:
		return _parado
	var espera := PAROU_SEM_PROVA_S if longe and not _ja_andou else PAROU_S
	if _caminho.is_empty() or _mandando_ha > _caminho[-1].x:
		_caminho.append(Vector2(_mandando_ha, _meio))
	# Fica um de antes de PAROU_S, para comparar.
	while _caminho.size() > 1 and _caminho[1].x <= _mandando_ha - PAROU_S:
		_caminho.pop_front()
	var antes := _caminho.size() - 1
	while antes >= 0 and _caminho[antes].x > _mandando_ha - espera:
		antes -= 1
	if antes < 0:
		_parado = false
	elif _parado:
		_parado = not _avancou_mesmo(_meio - _caminho[antes].y, tempo)
	elif _meio - _caminho[antes].y < PAROU_CENTS:
		_parado = _meio - _caminho.map(func(v): return v.y).min() < VOLTOU_A_ANDAR_CENTS
	return _parado


## Guarda so o ultimo MEIO_S. Logo depois de um silencio sobra pouco som, e o balanco dele engana.
func _da_para_medir(leituras: Array[Vector3], tempo: float) -> bool:
	while leituras[0].x < tempo - MEIO_S:
		leituras.pop_front()
	return leituras.reduce(func(soma, v): return soma + v.z, 0.0) >= MEIO_S / 2.0


func _do_meio(valores: Array) -> float:
	valores.sort()
	return valores[valores.size() / 2]


## Para sair do "Parou": o balanco do som, na troca de arco, tambem passa de PAROU_CENTS por um
## instante. Vale o que anda muito, ou o que fica.
func _avancou_mesmo(quanto: float, tempo: float) -> bool:
	if quanto < PAROU_CENTS:
		_avanca_desde = -1.0
	elif _avanca_desde < 0.0:
		_avanca_desde = tempo
	return quanto >= PROVA_CENTS or (_avanca_desde >= 0.0 and tempo - _avanca_desde >= MEIO_S)


func _esquecer_o_caminho() -> void:
	_de_agora.clear()
	_caminho.clear()
	_tem_meio = false
	_conferiu_em = -10.0
	_mandando_ha = 0.0
	_parado = false
	_avanca_desde = -1.0


func _deixar(onde: float) -> void:
	_deixados = _deixados.filter(func(d): return absf(d.onde - onde) > DIFERENTE_CENTS)
	if _deixados.size() >= 2:
		_deixados.pop_front()
	_deixados.append({"onde": onde, "lado": _lado, "caminho": _caminho.duplicate(), "mandando_ha": _mandando_ha, "parado": _parado, "ja_andou": _ja_andou, "anda_de": _anda_de})


func _voltar_ao_deixado() -> void:
	_voltou_parado = false
	for d in _deixados:
		if absf(d.onde - cents) <= DIFERENTE_CENTS and d.lado == -signf(cents):
			_lado = d.lado
			_caminho = d.caminho
			_mandando_ha = d.mandando_ha
			_parado = d.parado
			_voltou_parado = d.parado
			_ja_andou = d.ja_andou
			_anda_de = d.anda_de
			_meio = -absf(cents)
			_deixados.erase(d)
			return


func _ir(novo: Estado, tempo: float) -> void:
	var manda := Girar.NADA
	if novo in MANDAM and soando:
		manda = Girar.SUBIR if cents < 0.0 else Girar.DESCER
	elif novo in GIRAM_SEM_SOM:
		manda = Girar.DESCER if novo == Estado.TESTE_DA_CRAVELHA else Girar.SUBIR
	if tempo - _mudou_em < TROCA_S and (novo != estado or (manda != mandou and mandou != Girar.NADA)):
		# So manda girar pelo som de agora: enquanto a tela espera para trocar, nao manda.
		girar = Girar.NADA
		return
	if novo != estado or manda != mandou:
		if novo in [Estado.CERTO, Estado.TUDO] and not estado in [Estado.CERTO, Estado.TUDO]:
			_certo_desde = tempo
		estado = novo
		mandou = manda
		_mudou_em = tempo
	girar = manda


func _cents(nota: float) -> float:
	return (nota - CORDAS[corda].nota) * 100.0


## A nota que fica parada nas ultimas leituras, em meios-tons, ou -1.
func _nota_que_soa(tempo: float) -> float:
	var ouvido := 0.0
	for l in _leituras:
		ouvido += l.z
	if ouvido < JUNTAS_S:
		return -1.0
	var juntas := _juntas(JUNTAS_SEGUINDO_CENTS if soando else JUNTAS_CENTS)
	if juntas.y >= maxf(JUNTAS_S, ouvido * PARTE_PARA_COMECAR) or (soando and juntas.y >= ouvido * PARTE_PARA_SEGUIR):
		return juntas.x
	if soando and tempo - _ouviu_em < ESQUECE_S:
		var notas := _leituras.map(func(l): return l.y)
		if (notas.max() - notas.min()) * 100.0 <= GIRANDO_CENTS:
			return _leituras[-1].y
	return -1.0


## O som foi de uma altura a outra passando pelo meio, como quem gira a cravelha tocando.
func _deslizou() -> bool:
	var notas := _leituras.map(func(l): return l.y)
	if _nota < notas.min() or _nota > notas.max():
		return false
	for i in range(1, _leituras.size()):
		if absf(_leituras[i].y - _leituras[i - 1].y) * 100.0 > DEGRAU_CENTS:
			return false
	return true


## Acha as leituras que ficam juntas. Devolve (nota do meio; por quanto tempo soaram).
func _juntas(faixa: float) -> Vector2:
	var l := _leituras.duplicate()
	l.sort_custom(func(a, b): return a.y < b.y)
	var melhor := Vector2i.ZERO
	var tempo_melhor := -1.0
	var de := 0
	var soma := 0.0
	for ate in l.size():
		soma += l[ate].z
		while (l[ate].y - l[de].y) * 100.0 > faixa:
			soma -= l[de].z
			de += 1
		if soma > tempo_melhor:
			tempo_melhor = soma
			melhor = Vector2i(de, ate)
	var meio: float = l[(melhor.x + melhor.y) / 2].y
	var vizinhas := l.filter(func(v): return absf(v.y - meio) * 100.0 <= VIZINHAS_CENTS)
	var novas := vizinhas.filter(func(v): return v.x > _antes - SUAVIZA_S)
	if novas.size() * 3 >= vizinhas.size():
		vizinhas = novas
	return Vector2(vizinhas[vizinhas.size() / 2].y, maxf(tempo_melhor, 0.0))
