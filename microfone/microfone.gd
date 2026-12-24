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

const PADRAO := "Default"
const CONFERIR_LISTA_S := 2.0
## Tempo sem chegar som para dizer que o microfone sumiu.
const PAROU_S := 1.0
## Ao ligar, alguns microfones demoram mais para mandar o primeiro som.
const LIGA_S := 3.0
## Silencio perfeito por este tempo e bloqueio ou botao de mudo, nao sala quieta.
const MUDO_S := 2.0
## Som guardado que passa disso e sobra de quando o microfone foi trocado.
const SOBRA_S := 0.25

var estado := Estado.DESLIGADO
var entrada = Entrada.new()
var opcoes := Opcoes.new()
## Leitura mais recente, para mostrar na tela: nota, hz, cents, volume_db, certeza,
## tocando e hora. nota = -1 quando nao ha som de violino.
var leitura := {"nota": -1, "hz": 0.0, "cents": 0.0, "volume_db": -120.0, "certeza": 0.0, "tocando": false, "hora": 0.0}

var _lista := PackedStringArray()
var _linha: Thread
var _trava := Mutex.new()
var _parar := false
var _ultimo_som_us := 0
var _ultimo_som_vivo_us := 0
var _ligou_us := 0
var _desde_a_lista := 0.0
var _taxa := 44100.0
var _reconhecedor: Reconhecedor
var _relogio: Relogio
var _eventos: Array[Dictionary] = []
var _leitura_nova := leitura
var _guardado := PackedFloat32Array()
var _guardar_ate := 0
var _primeira_guardada := 0
var _hora_do_guardado := -1.0


func _ready() -> void:
	_lista = entrada.listar()


func _exit_tree() -> void:
	desligar()


## Nomes que a pessoa pode escolher. O primeiro e sempre o padrao do sistema.
func listar() -> PackedStringArray:
	_lista = entrada.listar()
	return _lista


func nome_atual() -> String:
	return entrada.escolhido()


## Liga o microfone guardado ou, se ele nao estiver no computador, o padrao.
func ligar() -> void:
	desligar()
	var nomes := listar()
	if _sem_nenhum(nomes):
		_mudar(Estado.SEM_MICROFONE)
		return
	var guardado := opcoes.microfone()
	entrada.escolher(guardado if guardado in nomes else PADRAO)
	_mudar(Estado.LIGANDO)
	if entrada.ligar() != OK:
		_mudar(Estado.NEGADO)
		return
	var agora: int = entrada.agora_us()
	_ultimo_som_us = agora
	_ultimo_som_vivo_us = agora
	_ligou_us = agora
	_parar = false
	_comecar_a_ouvir(entrada.taxa())
	_linha = Thread.new()
	_linha.start(_ouvir_sem_parar, Thread.PRIORITY_HIGH)


func desligar() -> void:
	if _linha:
		_trava.lock()
		_parar = true
		_trava.unlock()
		_linha.wait_to_finish()
		_linha = null
		entrada.desligar()
	_mudar(Estado.DESLIGADO)


## Troca o microfone e lembra da escolha.
func escolher(nome: String) -> void:
	opcoes.guardar_microfone(nome)
	if estado != Estado.DESLIGADO:
		ligar()


## O que dizer a pessoa. Vazio quando esta tudo certo.
func texto_do_estado() -> String:
	match estado:
		Estado.SEM_MICROFONE:
			return "Nenhum microfone encontrado. Ligue um microfone no computador e tente de novo."
		Estado.NEGADO:
			return ("O computador não deixou o jogo usar o microfone. No Windows, abra Configurações, "
					+ "Privacidade e segurança, Microfone, e ligue o acesso para aplicativos da área de trabalho. "
					+ "Se já estiver ligado, feche outros programas que usam o microfone e tente de novo.")
		Estado.MUDO:
			return ("O microfone está ligado, mas não chega som nenhum. Faça um barulho perto dele. Se nada mudar, veja se ele tem um botão de mudo e se o "
					+ "Windows libera o microfone para aplicativos da área de trabalho.")
		Estado.DESCONECTADO:
			return "O microfone parou de responder. Conecte de novo ou escolha outro."
	return ""


## Abre a pagina do Windows em que se libera o microfone.
func abrir_permissoes_do_sistema() -> void:
	if OS.get_name() == "Windows":
		OS.shell_open("ms-settings:privacy-microphone")


func _process(delta: float) -> void:
	_desde_a_lista += delta
	if _desde_a_lista >= CONFERIR_LISTA_S:
		_desde_a_lista = 0.0
		conferir_lista()
	if _linha:
		_vigiar()
		_entregar()


## Ve se algum microfone entrou ou saiu.
func conferir_lista() -> void:
	var nomes: PackedStringArray = entrada.listar()
	if nomes == _lista:
		return
	_lista = nomes
	lista_mudou.emit(nomes)
	if estado == Estado.OUVINDO and entrada.escolhido() != PADRAO and not entrada.escolhido() in nomes:
		_mudar(Estado.DESCONECTADO)
	elif estado in [Estado.DESCONECTADO, Estado.SEM_MICROFONE] and not _sem_nenhum(nomes):
		var guardado := opcoes.microfone()
		if guardado.is_empty() or guardado in nomes:
			ligar()


func _vigiar() -> void:
	_trava.lock()
	var chegou := _ultimo_som_us
	var vivo := _ultimo_som_vivo_us
	_trava.unlock()
	var agora: int = entrada.agora_us()
	var espera := LIGA_S if chegou <= _ligou_us else PAROU_S
	if agora - chegou > espera * 1e6:
		_mudar(Estado.DESCONECTADO)
	elif agora - vivo > MUDO_S * 1e6:
		_mudar(Estado.MUDO)
	elif vivo > _ligou_us and vivo == chegou:
		_mudar(Estado.OUVINDO)


func _mudar(novo: Estado) -> void:
	if novo == estado:
		return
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
		# Logo depois de ligar ou trocar, o Godot pode entregar de uma vez o que
		# sobrou do microfone anterior. Isso nao e som de agora.
		var sobra := n / taxa > (agora - antes) / 1e6 + SOBRA_S
		antes = agora
		if sobra:
			_som_cortado()
			continue
		var vivo := false
		for v in bloco:
			if v != 0.0:
				vivo = true
				break
		_trava.lock()
		_ultimo_som_us = agora
		if vivo:
			_ultimo_som_vivo_us = agora
		_trava.unlock()
		_ouvir_bloco(bloco, agora)


## Guarda na memoria, por alguns segundos, o som que esta chegando. Serve so para medir
## o atraso. Nada vai para arquivo, e a memoria e solta depois de lida.
func guardar_som(segundos: float) -> void:
	_trava.lock()
	_guardado = PackedFloat32Array()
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
		_guardar_ate = 0
	_trava.unlock()
	return resposta


## Tira o atraso medido da hora de um evento: da a hora do que a pessoa estava ouvindo
## quando tocou. Sem medida guardada, usa zero.
func hora_sem_atraso(hora: float) -> float:
	return hora - maxf(0.0, opcoes.atraso(chave_do_atraso()))


## O atraso muda com o microfone e com o fone ou caixa. A chave junta os dois e a lista
## de aparelhos: ligar um fone novo muda a chave, e o jogo sabe que precisa medir.
func chave_do_atraso() -> String:
	return "|".join([entrada.escolhido(), entrada.saida(), ",".join(entrada.saidas()), ",".join(_lista)]).md5_text()


func _comecar_a_ouvir(taxa: float) -> void:
	_taxa = taxa
	_som_cortado()
	_eventos.clear()


## Roda na linha de execucao do som.
func _ouvir_bloco(bloco: PackedFloat32Array, agora_us: int) -> void:
	_relogio.chegou(bloco.size(), agora_us)
	var novos := _reconhecedor.ouvir(bloco)
	for e in novos:
		e["hora"] = _relogio.hora(e.tempo)
	var r := _reconhecedor
	var agora := {
		"nota": r.nota, "hz": r.hz if r.nota >= 0 else 0.0, "cents": r.desvio_cents if r.nota >= 0 else 0.0,
		"volume_db": r.volume_db, "certeza": r.certeza, "tocando": r.tocando, "hora": _relogio.hora(r.tempo),
	}
	_trava.lock()
	if _guardado.size() < _guardar_ate:
		if _guardado.is_empty():
			_primeira_guardada = _relogio.amostras() - bloco.size()
		_guardado.append_array(bloco)
		_hora_do_guardado = _relogio.hora(_primeira_guardada / _taxa)
	_eventos.append_array(novos)
	_leitura_nova = agora
	_trava.unlock()


## Roda na linha de execucao do som. O reconhecimento recomeca do zero.
func _som_cortado() -> void:
	_reconhecedor = Reconhecedor.new(_taxa)
	_relogio = Relogio.new(_taxa)
	_trava.lock()
	_guardado = PackedFloat32Array()
	_trava.unlock()


## Roda na linha principal, uma vez por quadro.
func _entregar() -> void:
	_trava.lock()
	var eventos := _eventos
	_eventos = []
	leitura = _leitura_nova
	_trava.unlock()
	for e in eventos:
		aconteceu.emit(e)
