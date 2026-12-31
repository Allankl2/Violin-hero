extends Control
## Tela de tocar: as notas vem pela esteira com a musica, o microfone julga cada uma, e a
## plateia e quem esta no trono reagem. Esc pausa. Quando a barra da plateia chega a
## zero, a musica acaba ali: o bote ou a cortina, e depois a porcentagem com os botoes.

signal saiu
## A musica chegou ao fim.
signal acabou(porcentagem: int)
## Acabaram as notas de aquecimento.
signal aqueceu
## A barra da plateia chegou a zero. fim = bote ou cortina, pelo susto escolhido.
signal perdeu(fim: Placar.Fim, porcentagem: int)
## Pediu a mesma musica outra vez, na pausa ou depois de perder.
signal de_novo

const Letra := preload("res://desenho/letra.gd")
const Musica := preload("res://tocar/musica.gd")
const Juiz := preload("res://tocar/juiz.gd")
const Placar := preload("res://tocar/placar.gd")
const Palco := preload("res://tocar/palco.gd")
const Esteira := preload("res://tocar/esteira.gd")
const Partitura := preload("res://tocar/partitura.gd")
const Painel := preload("res://tocar/painel.gd")
const Contagem := preload("res://tocar/contagem.gd")
const RelogioDaMusica := preload("res://tocar/relogio_da_musica.gd")
const Microfone := preload("res://microfone/microfone.gd")
const Bote := preload("res://perder/bote.gd")
const Cortina := preload("res://perder/cortina.gd")
const SemMicrofone := preload("res://pausa/sem_microfone.gd")
const Volta := preload("res://pausa/volta.gd")
const AvisoDeSom := preload("res://pausa/aviso_de_som.gd")
const Vazamento := preload("res://microfone/vazamento.gd")
const Pausa := preload("res://pausa/pausa.gd")
const Lista := preload("res://opcoes/tela_do_microfone.tscn")
const Margens := preload("res://ajustes/margens.gd")
const Susto := Placar.Susto
const Estado := Juiz.Estado
const Plateia := Placar.Plateia

const TROCA_DE_NIVEL_S := 0.6
## Quem esta no trono reage por este tempo. Para gostar de novo precisa do descanso; o
## erro nao espera, e tira o sorriso na hora.
const RECUO_S := 0.1
## Antes de a musica comecar, espera ate isto pelo microfone que esta abrindo.
const ESPERA_ABRIR_S := 1.0
## Abrindo por mais que isto e falta de microfone. No meio da musica, que e so uma troca de
## aparelho, espera menos.
const LIGANDO_S := 3.0
const TROCANDO_S := 0.5
## Sem chegar som por este tempo, o microfone pode ter caido.
const SURDO_S := 0.3
## O aparelho mudo pode dar um estalo ao abrir. So depois de uma nota, ou de chegar som por
## mais que isto, o jogo sabe que ele ouve.
const ESTALO_S := 2.5
## Abrir o microfone pode congelar a tela. Um quadro comprido nao gasta a espera pelo motivo.
const QUADRO_NO_MAXIMO_S := 0.25
const REACAO_S := 1.5
const ENTRE_REACOES_S := 3.0
## A pessoa tocou uma corda por este tempo, com a musica parada.
const TOCOU_S := 0.3
## Nada do violino nas primeiras notas todas: o microfone nao ouve ele.
const NOTAS_SEM_OUVIR := 4
## A musica alta no microfone para tudo so este tanto de vezes. Depois, segue assim mesmo.
const AVISOS_DE_VAZAR := 2
## O que se mede da musica: a introducao, em batidas antes das quatro que contam 1, 2, 3, 4. A
## batida que toca com ela parada e a terceira dessas quatro, quase sem resto da introducao.
const INTRODUCAO := 4
const FOLGA_DA_BATIDA_S := Vector2(0.02, 0.05)
const ANTES_DA_CONTAGEM_S := 0.1
## So violino, por este tempo ao todo, para guardar a forca dele.
const OUVIU_BASTANTE_S := 2.0
## A forca guardada e o volume que esta parte do som nao passa.
const FORCA_DO_VIOLINO := 0.8
## Quem toca umas notas bem fortes e o resto bem fraco guardava so a forca das fortes, e a musica tapava
## as fracas sem aviso. Esta parte das notas e mais fraca que a nota fraca; a forca guardada passa dela no
## maximo isto. Uma diferenca comum entre as notas fica abaixo.
const NOTAS_MAIS_FRACAS := 0.3
const FORTE_ACIMA_DA_FRACA_DB := 6.0
## Com menos leituras que isto a nota mal soou, e com menos notas nao da para saber qual e a fraca.
const LEITURAS_DA_NOTA := 6
const NOTAS_PARA_COMPARAR := 5
## Uma nota firme por este tempo, com o aviso na tela, e o violino. Fala muda de nota antes.
const NOTA_FIRME_S := 1.0
## O violino soa mais alto que a musica no microfone, contando o quanto ela sobe e desce.
const ACIMA_DA_MUSICA_DB := 6.0
## Do lado de fora do quadro, numa tela mais larga ou mais alta que ele.
const FORA_DO_QUADRO := Color("0a0a0c")
const QUADRO := Vector2(1920, 1080)

## Escreve o nome da nota no lugar do numero do dedo.
var com_nome := false
## Na primeira vez, quatro notas de aquecimento antes de valer.
var aquecer := false
var pasta_da_musica := "res://musicas/estrelinha"
var musica: Musica
var microfone: Microfone
var juiz: Juiz
var placar := Placar.new()
## A barra ja chegou a zero nesta musica.
var ja_perdeu := false

var _palco: Palco
## A esteira, os paineis e a partitura, que saem juntos quando a cortina fecha.
var _frente := Node2D.new()
var _esteira := Esteira.new()
var _painel := Painel.new()
var _partitura := Partitura.new()
var _contagem := Contagem.new()
var _som := AudioStreamPlayer.new()
## O som do resultado de uma nota. Aguda, grave e solta cedo nao tem som.
var _sons := {
	Estado.ACERTOU: _som_da_nota(preload("res://tocar/som/acerto.wav")),
	Estado.ERROU: _som_da_nota(preload("res://tocar/som/erro.wav")),
}
var _nivel := 0.0
var _relogio := RelogioDaMusica.new()
var _comecou := false
var _ultima_leitura := -1.0
var _cara := ""
var _cara_ate := -10.0
var _cara_desde := -10.0
var _erros_seguidos := 0
var _fim := false
var _na_tela := -INF
## Um dos dois, pelo susto escolhido. Fica pronto antes da musica, para nao travar na hora.
var _bote: Bote
var _cortina: Cortina
var _perdeu_ha := 0.0
## A musica parada, por falta de microfone ou pela pessoa, e a contagem para voltar.
var _sem_microfone := SemMicrofone.new()
var _volta := Volta.new()
var _aviso_de_som := AvisoDeSom.new()
var _vazamento := Vazamento.new()
var _pausa: Pausa
## Ha quanto tempo a musica parou por falta de microfone. Negativo quando nao parou.
var _sem_ouvir_ha := -1.0
## "Qual microfone?", aberta por cima da musica parada.
var _lista: Control
var _diz_na_volta := Volta.Diz.VOLTEI_A_OUVIR
## Pausou com a musica andando, e falta ver em que nota ela volta.
var _parou_na_nota := false
## Esperando o microfone abrir, antes de a musica comecar.
var _espera_abrir := false
var _ligando_ha := 0.0
var _ja_ouviu := false
var _ouvindo_ha := 0.0
var _volta_em := 0.0
## Pausou com o microfone em silencio total: desde quando. Se foi a permissao, a volta e dali.
var _calado_desde := INF
## Pausou com a derrota esperando esse silencio se explicar. So a permissao, ou o aparelho que saiu,
## apagam o erro que perdeu.
var _derrota_na_pausa := false
var _acaba_a_volta := 0.0
## A forca da musica no microfone. O que for mais alto que ela e o violino.
var _musica_db := Vazamento.CALADO_DB
var _ouviu_o_violino := false
var _nao_ouviu_nada := false
var _tocando_ha := 0.0
## De cada nota da musica, os volumes ouvidos enquanto ela soava certa.
var _volumes_do_violino := {}
## A musica que a introducao mediu, e a nota que soa com o aviso na tela.
var _mediu_db := Vazamento.CALADO_DB
var _nota_firme := -1
var _volumes_da_firme := PackedFloat32Array()
## Como estava tudo antes de cada nota julgada, para desfazer as que a parada estragou.
var _antes_da_nota := {}

static var _avisos_de_vazar := 0


## Feito para soar junto com a musica no volume dela: mais alto, entraria no microfone.
static func _som_da_nota(som: AudioStream) -> AudioStreamPlayer:
	var no := AudioStreamPlayer.new()
	no.stream = som
	no.volume_db = Margens.MUSICA_DB
	no.max_polyphony = 2
	return no


func _ready() -> void:
	Letra.decorar_os_numeros()
	if musica == null:
		musica = Musica.abrir(pasta_da_musica)
	if aquecer:
		musica.aquecer()
	juiz = Juiz.new(musica)
	juiz.mudou.connect(_julgou)
	_palco = Palco.new(musica.trono)
	_palco.plateia.batida_s = musica.batida_s()
	add_child(_palco)
	_esteira.musica = musica
	_esteira.estados = juiz.estados
	_esteira.com_nome = com_nome
	_partitura.musica = musica
	_preparar_o_fim()
	for no in [_esteira, _painel, _partitura, _contagem]:
		_frente.add_child(no)
	_nivel = placar.perto()
	_som.stream = musica.som
	_som.volume_db = Margens.MUSICA_DB
	add_child(_som)
	for estado in _sons:
		add_child(_sons[estado])
	if microfone == null:
		microfone = Microfone.new()
		add_child(microfone)
		microfone.ligar()
	_vazamento.microfone = microfone
	_vazamento.som = musica.som
	_vazamento.mediu.connect(_mediu_a_musica)
	_vazamento.baixou.connect(_contar_de_novo)
	add_child(_vazamento)
	microfone.aconteceu.connect(_aconteceu)
	microfone.leu.connect(_leu)
	microfone.estado_mudou.connect(_mudou_o_microfone)
	mostrar(0.0)


## Comeca a musica. A pessoa ouve a introducao e quatro cliques antes da melodia. Se o
## microfone ainda esta abrindo, espera um instante por ele.
func comecar() -> void:
	_espera_abrir = microfone.estado == Microfone.Estado.LIGANDO or _falta_microfone()
	if not _espera_abrir:
		_comecar_ja()


func _comecar_ja() -> void:
	_espera_abrir = false
	_som.play()
	_comecou = true
	_relogio.comecar(_agora(), _hora_do_som())
	_vazamento.medir(_introducao(), _atraso())


## Congela a musica, a esteira e o julgamento.
func pausar() -> void:
	if _comecou and not _fim:
		if not _relogio.pausado:
			_vazamento.parou(_agora() - _relogio.segundo(_agora()) + _atraso())
		_relogio.pausar(_agora())
		_som.stream_paused = true


func continuar() -> void:
	_som.stream_paused = false
	_relogio.continuar(_agora())
	if not _ainda_nao_sabe():
		_perder_se_acabou()


## O ultimo erro pode ter chegado com o jogo parado.
func _perder_se_acabou() -> void:
	if placar.perdeu() and not ja_perdeu:
		_perder()


func _process(delta: float) -> void:
	if ja_perdeu:
		_seguir_o_fim(delta)
		return
	if _fim:
		return
	_vigiar_o_microfone(delta)
	if _espera_abrir:
		return
	if _relogio.pausado or _volta.visible:
		# Ainda chega o que foi tocado antes de parar.
		_ouvir()
		if _volta.visible:
			_contar_a_volta()
		elif _aviso_de_som.visible:
			_seguir_o_aviso(delta)
		mostrar(_na_tela)
		return
	if not _som.playing:
		if _comecou and placar.perdeu():
			# A ultima nota perdeu em silencio: a derrota tambem espera, e nao vira musica completa.
			if not _ainda_nao_sabe():
				_perder_se_acabou()
		elif _comecou:
			_fim = true
			_guardar_a_forca_do_violino()
			acabou.emit(_porcentagem())
		return
	_relogio.acertar(_agora(), _hora_do_som(), delta)
	_ouvir()
	_vazamento.seguir(_agora(), _agora() - _relogio.segundo(_agora()) + _atraso())
	if _nao_ouviu_nada:
		_parar_sem_ouvir()
	if _relogio.pausado:
		return
	if not _ainda_nao_sabe():
		_perder_se_acabou()
	if ja_perdeu:
		return
	_nivel = move_toward(_nivel, placar.perto(), delta / TROCA_DE_NIVEL_S)
	# O que sai na caixa agora saiu do jogo um pouco antes. Esse tempo oscila, e a tela espera
	# em vez de recuar.
	var segundo := _relogio.segundo(_agora()) - AudioServer.get_output_latency()
	_na_tela = sem_recuar(_na_tela, segundo)
	mostrar(_na_tela)


## Silencio nao para a musica: so quando o jogo sabe que o microfone nao abriu ou caiu. Ha
## microfone que corta todo o som fraco e parece mudo enquanto ninguem toca. Por isso, mudo so
## conta se a primeira nota inteira passou e nunca chegou som.
func _falta_microfone() -> bool:
	match microfone.estado:
		Microfone.Estado.SEM_MICROFONE, Microfone.Estado.NEGADO, Microfone.Estado.DESCONECTADO:
			return true
		Microfone.Estado.MUDO:
			return microfone.causa == Microfone.Entrada.Causa.SEM_PERMISSAO or not _ja_ouviu and _passou_a_primeira()
		Microfone.Estado.LIGANDO:
			return not microfone.abriu() and _ligando_ha > (TROCANDO_S if _ja_ouviu else LIGANDO_S)
	return false


func _passou_a_primeira() -> bool:
	var fim: float = _segundo_da_nota(0) + musica.notas[0].dura * musica.batida_s()
	return _comecou and _relogio.segundo(_agora() - _atraso()) > fim


func _vigiar_o_microfone(delta: float) -> void:
	if microfone.estado == Microfone.Estado.OUVINDO:
		_ouvindo_ha += delta
		_ja_ouviu = _ja_ouviu or _ouvindo_ha > ESTALO_S or microfone.leitura.nota >= 0
	_ligando_ha = _ligando_ha + delta if microfone.estado == Microfone.Estado.LIGANDO else 0.0
	if _lista:
		return
	if _pausa.visible:
		# Parado de proposito: o microfone so importa quando a pessoa continuar.
		return
	var falta := _falta_microfone()
	if falta and _sem_ouvir_ha < 0.0:
		_aviso_de_som.hide()
		_vazamento.parar()
		_parar_sem_microfone()
	elif _sem_ouvir_ha >= 0.0:
		_sem_ouvir_ha += minf(delta, QUADRO_NO_MAXIMO_S)
		if not falta and microfone.estado in [Microfone.Estado.OUVINDO, Microfone.Estado.MUDO]:
			_sem_ouvir_ha = -1.0
			_sem_microfone.hide()
			_voltar_a_ouvir()
		else:
			_dizer_o_motivo()
	elif _espera_abrir and (microfone.estado != Microfone.Estado.LIGANDO or _ligando_ha > ESPERA_ABRIR_S):
		_comecar_ja()


## Em segundos da musica, os quatro tempos antes da contagem dela.
func _introducao() -> Vector2:
	var fim := musica.comeco_s - Contagem.NUMEROS * musica.batida_s()
	return Vector2(fim - INTRODUCAO * musica.batida_s(), fim)


## A musica entra no microfone. Com violino nenhum guardado, nao ha com o que comparar.
func _mediu_a_musica(musica_db: float, no_maximo_db: float) -> void:
	_musica_db = no_maximo_db
	_mediu_db = musica_db
	# Ate aqui, a propria musica podia passar por violino.
	_ouviu_o_violino = false
	var violino_db: float = microfone.opcoes.forca_do_violino(microfone.nome_atual())
	if is_nan(violino_db):
		return
	_vazamento.limite_db = _limite_de(violino_db)
	# Sem saber direito, nao avisa, e o violino de sempre continua contando como violino.
	_musica_db = minf(_musica_db, maxf(musica_db, _vazamento.limite_db))
	if musica_db <= _vazamento.limite_db:
		_avisos_de_vazar = 0
	elif _avisos_de_vazar < AVISOS_DE_VAZAR:
		_avisos_de_vazar += 1
		_volta_em = 0.0
		pausar()
		_aviso_de_som.mostrar(AvisoDeSom.Qual.BAIXE_A_CAIXA if microfone.opcoes.usa_caixa() else AvisoDeSom.Qual.CADE_O_FONE)
		var b := musica.batida_s()
		var batida := Vector2(musica.comeco_s - 2.0 * b - FOLGA_DA_BATIDA_S.x, musica.comeco_s - b - FOLGA_DA_BATIDA_S.y)
		_nota_firme = -1
		_vazamento.esperar_baixar(_introducao(), batida, _agora())


func _limite_de(violino_db: float) -> float:
	return violino_db + linear_to_db(Margens.MUSICA_NO_MICROFONE_ATE)


## Quem encostou o arco de leve na corda La do preparo ficou com a forca fraca demais guardada, e
## o aviso aparece a toa. Tocou mais forte agora, com o jogo calado: vale esta.
func _ouvir_a_forca(leitura: Dictionary) -> void:
	if not leitura.tocando:
		# Notas curtas nao se somam.
		_nota_firme = -1
		return
	if leitura.nota < 0 or not _vazamento.calado(leitura.hora, _atraso()):
		return
	if leitura.nota != _nota_firme:
		_nota_firme = leitura.nota
		_volumes_da_firme.clear()
	_volumes_da_firme.append(leitura.volume_db)
	if _volumes_da_firme.size() * Microfone.ENTRE_LEITURAS_S < NOTA_FIRME_S:
		return
	_nota_firme = -1
	_volumes_da_firme.sort()
	var agora_db := _volumes_da_firme[_volumes_da_firme.size() / 2]
	if agora_db <= microfone.opcoes.forca_do_violino(microfone.nome_atual()):
		return
	microfone.opcoes.guardar_forca_do_violino(microfone.nome_atual(), agora_db)
	_vazamento.limite_db = _limite_de(agora_db)
	if _mediu_db <= _vazamento.limite_db:
		_avisos_de_vazar = 0
		_vazamento.parar()
		_contar_de_novo()


## Baixou: conta 1, 2, 3, 4 outra vez, sem a introducao.
func _contar_de_novo() -> void:
	_aviso_de_som.hide()
	_musica_db = minf(_musica_db, _vazamento.limite_db)
	var de := maxf(0.0, _segundo_da_nota(0) - Contagem.NUMEROS * musica.batida_s() - ANTES_DA_CONTAGEM_S)
	_som.stream_paused = false
	_relogio = RelogioDaMusica.new()
	_desfazer(0)
	juiz.retomar(de)
	_na_tela = -INF
	_som.play(de)
	_relogio.comecar(_agora(), de)


## Passaram quatro notas sem nenhum som do violino: nao foi a pessoa que errou.
func _parar_sem_ouvir() -> void:
	_nao_ouviu_nada = false
	_tocando_ha = 0.0
	_volta_em = _segundo_da_nota(0)
	pausar()
	_aviso_de_som.mostrar(AvisoDeSom.Qual.NAO_OUVI)


func _seguir_o_aviso(delta: float) -> void:
	if _aviso_de_som.qual != AvisoDeSom.Qual.NAO_OUVI:
		_vazamento.esperar(delta, _agora(), _atraso(), _volumes_da_firme.size() * Microfone.ENTRE_LEITURAS_S if _nota_firme >= 0 else -1.0)
		return
	_aviso_de_som.ouvindo(microfone.nivel(), delta)
	var tocou: bool = microfone.estado == Microfone.Estado.OUVINDO and microfone.leitura.nota >= 0 and microfone.leitura.tocando
	_tocando_ha = _tocando_ha + delta if tocou else 0.0
	if _tocando_ha >= TOCOU_S:
		_ouviu_o_violino = true
		_aviso_de_som.hide()
		_voltar(Volta.Diz.VOLTEI_A_OUVIR)


func _guardar_a_forca_do_violino() -> void:
	var todos := PackedFloat32Array()
	var das_notas := PackedFloat32Array()
	for volumes: PackedFloat32Array in _volumes_do_violino.values():
		todos.append_array(volumes)
		if volumes.size() >= LEITURAS_DA_NOTA:
			das_notas.append(_ate_esta_parte(volumes, FORCA_DO_VIOLINO))
	if todos.size() * Microfone.ENTRE_LEITURAS_S < OUVIU_BASTANTE_S:
		return
	# Com arcadas curtas, a maior parte e a corda ressoando, mais fraca que o arco: vale quase o topo.
	var forca := _ate_esta_parte(todos, FORCA_DO_VIOLINO)
	if das_notas.size() >= NOTAS_PARA_COMPARAR:
		forca = minf(forca, _ate_esta_parte(das_notas, NOTAS_MAIS_FRACAS) + FORTE_ACIMA_DA_FRACA_DB)
	microfone.opcoes.guardar_forca_do_violino(microfone.nome_atual(), forca)


## O volume que esta parte deles nao passa.
static func _ate_esta_parte(volumes: PackedFloat32Array, parte: float) -> float:
	var em_ordem := volumes.duplicate()
	em_ordem.sort()
	return em_ordem[int(em_ordem.size() * parte)]


## A musica para na hora. O aviso espera o motivo.
func _dizer_o_motivo() -> void:
	_sem_microfone.dizer(microfone, _sem_ouvir_ha, _antes_da_primeira())


func _parar_sem_microfone() -> void:
	# O tempo em que ele ja estava abrindo tambem conta.
	_sem_ouvir_ha = _ligando_ha
	if _volta.visible:
		# Caiu de novo na contagem: a volta segue sendo na mesma nota.
		_volta.hide()
		pausar()
	elif _comecou and not _relogio.pausado:
		_volta_em = minf(_relogio.segundo(_agora()), _ouviu_ate())
		pausar()
	if not _ja_ouviu and _passou_a_primeira():
		_volta_em = _segundo_da_nota(0)
	_dizer_o_motivo()


func _antes_da_primeira() -> bool:
	return not _comecou or _volta_em < _segundo_da_nota(0) - Margens.NOTA_ANTES_S


func _abrir_a_lista() -> void:
	_sem_microfone.hide()
	_lista = Lista.instantiate()
	_lista.microfone = microfone
	_lista.na_musica = true
	_lista.saiu.connect(_fechar_a_lista)
	add_child(_lista)


## Com um que abriu, a musica volta ja. Sem, o aviso segue como estava.
func _fechar_a_lista() -> void:
	# O Esc ou o Enter que fechou a lista nao vale tambem aqui.
	get_viewport().set_input_as_handled()
	remove_child(_lista)
	_lista.queue_free()
	_lista = null
	_sem_microfone.show()
	_vigiar_o_microfone(0.0)


func _abrir_o_windows(motivo: Microfone.Motivo) -> void:
	var abriu := microfone.abrir_permissoes_do_sistema() if motivo == Microfone.Motivo.SEM_PERMISSAO else microfone.abrir_som_do_sistema()
	if abriu != OK:
		_sem_microfone.abre_o_windows = false


## O jogo leva um tempo para notar que o microfone caiu. Volta para onde ainda ouvia. Sem
## permissao, o Windows segue mandando silencio: vale o ultimo som de verdade. O aparelho pode sair
## antes de o jogo notar esse silencio.
func _ouviu_ate() -> float:
	var vivo := microfone.ultimo_som_vivo()
	var calado := _ultima_leitura - vivo
	if _sem_permissao() or vivo > 0.0 and calado > SURDO_S and calado < Microfone.MUDO_S:
		return _relogio.segundo(vivo - _atraso())
	return _relogio.segundo(_ultima_leitura - _atraso()) if _ultima_leitura > 0.0 else INF


func _sem_permissao() -> bool:
	return microfone.estado == Microfone.Estado.MUDO and microfone.motivo() == Microfone.Motivo.SEM_PERMISSAO


func _mudou_o_microfone(_novo: Microfone.Estado) -> void:
	if _pausa.visible and _sem_permissao():
		_volta_em = minf(_volta_em, _calado_desde)
	if _falta_microfone():
		_derrota_na_pausa = false


func _pausar_e_perguntar() -> void:
	_derrota_na_pausa = placar.perdeu() and not _surdo() and not _falta_microfone() and not _relogio.pausado
	_calado_desde = _relogio.segundo(microfone.ultimo_som_vivo() - _atraso()) if _calou() and not _relogio.pausado else INF
	if _volta.visible:
		# Parou de novo na contagem: a volta segue sendo na mesma nota.
		_volta.hide()
		pausar()
	elif _comecou:
		if _sem_ouvir_ha < 0.0:
			_volta_em = minf(_na_tela, _ouviu_ate()) if _surdo() else _na_tela
		_parou_na_nota = true
		pausar()
	_sem_ouvir_ha = -1.0
	_pausa.abrir()


func _continuar_da_pausa() -> void:
	_pausa.hide()
	if _falta_microfone():
		_parar_sem_microfone()
	elif _derrota_na_pausa:
		# Voltar no comeco da nota apagaria o erro que perdeu.
		_parou_na_nota = false
		continuar()
	elif _comecou:
		_vazamento.entregar()
		if _aviso_de_som.visible:
			# A musica entrava no microfone, medida ate a pausa.
			_parou_na_nota = false
			return
		if _parou_na_nota:
			# So agora: ate aqui ainda chegava o que foi tocado antes de parar.
			var qual := _nota_da_volta()
			var no_meio := qual >= 0 and _volta_em > _segundo_da_nota(qual)
			_diz_na_volta = Volta.Diz.DE_NOVO if no_meio else Volta.Diz.PREPARE
		_parou_na_nota = false
		_voltar(_diz_na_volta)


func _voltar_a_ouvir() -> void:
	_parou_na_nota = false
	if _antes_da_primeira():
		# Nenhuma nota ainda: comeca do zero, com a contagem da propria musica.
		_som.stream_paused = false
		_relogio = RelogioDaMusica.new()
		_desfazer(0)
		juiz.retomar(0.0)
		_na_tela = -INF
		_comecar_ja()
		return
	_voltar(Volta.Diz.VOLTEI_A_OUVIR)


## Volta no comeco da nota, depois de contar.
func _voltar(diz: Volta.Diz) -> void:
	_diz_na_volta = diz
	var qual := _nota_da_volta()
	if qual < 0:
		continuar()
		return
	_desfazer(qual)
	if placar.perdeu():
		# Perdeu antes de a musica parar.
		continuar()
		return
	_volta_em = _segundo_da_nota(qual)
	_na_tela = _volta_em
	_comeca_a_volta()


func _segundo_da_nota(qual: int) -> float:
	return musica.comeco_s + musica.notas[qual].tempo * musica.batida_s()


## A nota interrompida, ou a que vem quando a parada caiu entre duas. A que ainda nao tinha
## resultado volta tambem: sem o resto do som dela, viraria erro. -1 depois da ultima.
func _nota_da_volta() -> int:
	for i in mini(juiz.atual + 1, musica.notas.size()):
		if i == juiz.atual or _volta_em < musica.comeco_s + musica.solta_em(i) * musica.batida_s():
			return i
	return -1


func _desfazer(qual: int) -> void:
	juiz.refazer(qual)
	_esteira.voltar_a(qual)
	var desfeitas := _antes_da_nota.keys().filter(func(i: int) -> bool: return i >= qual)
	if not desfeitas.is_empty():
		var antes: Array = _antes_da_nota[desfeitas.min()]
		placar.voltar_ao_guardado(antes[0])
		_erros_seguidos = antes[1]
		for i in desfeitas:
			_antes_da_nota.erase(i)
	_cara_ate = -10.0


func _comeca_a_volta() -> void:
	_acaba_a_volta = _agora() + Volta.NUMEROS * musica.batida_s()
	_volta.dizer(_diz_na_volta)
	_volta.mostrar(Volta.NUMEROS)


## O arco pode comecar um pouco antes da hora, como em qualquer nota. Por isso o relogio
## volta a andar antes do som.
func _contar_a_volta() -> void:
	var falta := _acaba_a_volta - _agora()
	_volta.mostrar(falta / musica.batida_s())
	if _relogio.pausado and falta <= Margens.NOTA_ANTES_S:
		_relogio.voltar_de(_volta_em - falta)
		_relogio.continuar(_agora())
		juiz.retomar(_volta_em - falta)
	if falta <= 0.0:
		_volta.hide()
		_som.stream_paused = false
		_som.play(_relogio.segundo(_agora()))
		_perder_se_acabou()


## Um recuo grande e a musica voltando de proposito.
static func sem_recuar(antes: float, agora: float) -> float:
	return antes if agora < antes and antes - agora < RECUO_S else agora


static func _agora() -> float:
	return Time.get_ticks_usec() / 1e6


## Com a saida de som travada, como na hora em que o microfone abre, a musica tambem nao anda.
func _hora_do_som() -> float:
	return _som.get_playback_position() + minf(AudioServer.get_time_since_last_mix(), RECUO_S)


func _ouvir() -> void:
	if microfone.estado == Microfone.Estado.OUVINDO:
		_leu(microfone.leitura)
	elif not _relogio.pausado:
		var hora := _agora() - _atraso()
		if _relogio.vale(hora):
			juiz.avancar(_relogio.segundo(hora))


func _leu(leitura: Dictionary) -> void:
	if not _comecou or _fim or microfone.estado != Microfone.Estado.OUVINDO or leitura.hora == _ultima_leitura:
		return
	_ultima_leitura = leitura.hora
	if _aviso_de_som.visible and _aviso_de_som.qual != AvisoDeSom.Qual.NAO_OUVI:
		_ouvir_a_forca(leitura)
	var hora: float = leitura.hora - _atraso()
	if _relogio.vale(hora):
		juiz.ler(_relogio.segundo(hora), leitura.hz, leitura.volume_db, leitura.tocando)
		if leitura.tocando and leitura.nota >= 0 and leitura.volume_db > _musica_db + ACIMA_DA_MUSICA_DB:
			_ouviu_o_violino = true
			if not juiz.acabou() and juiz.estados[juiz.atual] == Estado.TOCANDO:
				_volumes_do_violino.get_or_add(juiz.atual, PackedFloat32Array()).append(leitura.volume_db)


## O som parou de chegar agora ha pouco. O microfone pode ter caido, e o jogo ja vai saber.
func _surdo() -> bool:
	return microfone.estado in [Microfone.Estado.OUVINDO, Microfone.Estado.LIGANDO] and _ultima_leitura > 0.0 and _agora() - _ultima_leitura > SURDO_S


## Silencio total, e nao sala quieta. Pode ser a permissao que acabaram de tirar, e o jogo so sabe
## depois de MUDO_S.
func _calou() -> bool:
	var vivo := microfone.ultimo_som_vivo()
	return microfone.estado == Microfone.Estado.OUVINDO and vivo > 0.0 and _agora() - vivo > SURDO_S


## A derrota espera saber se o microfone caiu.
func _ainda_nao_sabe() -> bool:
	return _surdo() or _calou()


func _aconteceu(evento: Dictionary) -> void:
	var hora: float = evento.hora - _atraso()
	if evento.tipo == "tocou" and _comecou and not _fim and _relogio.vale(hora):
		juiz.ouviu_tocar(_relogio.segundo(hora), evento.nota)


## Tempo entre o jogo tocar algo e ouvir a resposta pelo microfone.
func _atraso() -> float:
	var medido: float = microfone.opcoes.atraso(microfone.chave_do_atraso())
	return medido if medido >= 0.0 else AudioServer.get_output_latency() + Margens.ATRASO_SEM_MEDIR_S


func _julgou(qual: int, estado: Estado) -> void:
	if estado == Estado.TOCANDO or _fim:
		return
	# Com o jogo parado, a derrota espera a volta. O que chega depois do ultimo erro nao salva.
	if placar.perdeu():
		return
	if qual == NOTAS_SEM_OUVIR - 1 and estado == Estado.ERROU and not _ouviu_o_violino and not _relogio.pausado and not _surdo():
		_nao_ouviu_nada = true
		return
	if qual < musica.aquece:
		if estado == Estado.ACERTOU:
			_sons[estado].play()
		if qual == musica.aquece - 1:
			aqueceu.emit()
		return
	if estado in _sons:
		_sons[estado].play()
	_antes_da_nota[qual] = [placar.guardar(), _erros_seguidos]
	placar.contar(estado)
	var longa: bool = musica.notas[qual].dura >= 2.0
	_erros_seguidos = _erros_seguidos + 1 if estado == Estado.ERROU else 0
	if estado == Estado.ERROU:
		# Em musica rapida um erro so tira o sorriso; dois seguidos trazem a cara feia.
		if _erros_seguidos >= (2 if musica.tem_meio_tempo() else 1):
			_reagir("trono_nao_gostou")
		elif _cara == "trono_gostou":
			_cara_ate = -10.0
	elif estado == Estado.ACERTOU and (longa or placar.seguidas == 4 or (placar.seguidas > 4 and (placar.seguidas - 4) % 8 == 0)):
		_reagir("trono_gostou")
	if placar.perdeu() and not ja_perdeu and not _relogio.pausado and not _ainda_nao_sabe():
		_perder()


## O palco e a plateia so tem desenho dentro do quadro.
func _por_beiras() -> void:
	for onde in [Rect2(-QUADRO.x, -QUADRO.y, QUADRO.x, QUADRO.y * 3.0), Rect2(QUADRO.x, -QUADRO.y, QUADRO.x, QUADRO.y * 3.0)]:
		add_child(Bote.tampa(onde, FORA_DO_QUADRO))


## O fim de quem perde, escondido, por cima do que ja esta na tela.
func _preparar_o_fim() -> void:
	if placar.susto == Susto.COMPLETO:
		_bote = Bote.new(musica.trono)
		add_child(_bote.sorrindo)
	else:
		_cortina = Cortina.new()
		add_child(_cortina.vazio)
	add_child(_frente)
	_por_beiras()
	var cena: Node2D = _bote if _bote else _cortina
	add_child(cena)
	cena.aquecer()
	cena.fim.saiu.connect(saiu.emit)
	cena.fim.de_novo.connect(de_novo.emit)
	_pausa = Pausa.new(musica.titulo)
	for aviso in [_aviso_de_som, _sem_microfone, _volta, _pausa]:
		add_child(aviso)
	for aviso in [_aviso_de_som, _sem_microfone, _pausa]:
		aviso.saiu.connect(saiu.emit)
	_sem_microfone.pediu_o_windows.connect(_abrir_o_windows)
	_sem_microfone.pediu_a_lista.connect(_abrir_a_lista)
	_pausa.de_novo.connect(de_novo.emit)
	_pausa.continuou.connect(_continuar_da_pausa)


func _porcentagem() -> int:
	return placar.porcentagem(musica.notas.size() - musica.aquece)


func _perder() -> void:
	_guardar_a_forca_do_violino()
	ja_perdeu = true
	_fim = true
	var porcentagem := _porcentagem()
	# O erro que acabou com a musica tambem aparece no painel.
	mostrar(musica.comeco_s + _esteira.batida * musica.batida_s())
	_esteira.mostrar_inteiro()
	if _bote:
		_som.stop()
		_palco.esvaziar_o_trono()
		_bote.fim.dizer(porcentagem)
	else:
		_cortina.fim.dizer(porcentagem)
	_seguir_o_fim(0.0)
	perdeu.emit(placar.fim(), porcentagem)


func _seguir_o_fim(delta: float) -> void:
	_perdeu_ha += delta
	var cena: Node2D = _bote if _bote else _cortina
	if _bote:
		_bote.mostrar(_perdeu_ha)
	else:
		_fechar_a_cortina()
	if _perdeu_ha >= cena.dura and not cena.fim.aberto:
		cena.fim.abrir()
		microfone.desligar()


## A esteira e a partitura saem paradas como estavam no ultimo erro. So a musica segue, ate sumir.
func _fechar_a_cortina() -> void:
	_cortina.mostrar(_perdeu_ha, _palco.nevoa)
	_frente.position.y = _cortina.desceu(_perdeu_ha)
	var volume := _cortina.volume(_perdeu_ha)
	if volume <= 0.0:
		_som.stop()
	else:
		_som.volume_db = Margens.MUSICA_DB + linear_to_db(volume)


func _reagir(cara: String) -> void:
	var agora := _esteira.batida * musica.batida_s()
	if cara == "trono_gostou" and agora - _cara_desde < ENTRE_REACOES_S:
		return
	_cara = cara
	_cara_desde = agora
	_cara_ate = agora + REACAO_S


func _unhandled_input(evento: InputEvent) -> void:
	if ja_perdeu and _perdeu_ha < (_bote if _bote else _cortina).dura:
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _pausa.visible:
			_continuar_da_pausa()
		elif _fim or _sem_microfone.visible or _aviso_de_som.visible:
			saiu.emit()
		else:
			_pausar_e_perguntar()


## Poe a tela no segundo pedido da musica.
func mostrar(segundo: float) -> void:
	var batida := (segundo - musica.comeco_s) / musica.batida_s()
	_esteira.batida = batida
	_esteira.atualizar()
	_partitura.batida = batida
	_partitura.atualizar()
	_contagem.mostrar(batida - musica.notas[0].tempo)
	# Com a musica parada, quem conta e a volta.
	_contagem.visible = _contagem.visible and not (_relogio.pausado or _volta.visible)
	_painel.aquecendo = musica.aquece > 0 and batida >= musica.notas[0].tempo and batida < musica.notas[musica.aquece].tempo
	_painel.mostrar(placar)
	_mostrar_o_palco()


func _mostrar_o_palco() -> void:
	_palco.apagado = _volta.visible
	_palco.mostrar(_nivel, _esteira.para_olhar())
	var cara := "trono_ouvindo"
	if _esteira.batida * musica.batida_s() < _cara_ate:
		cara = _cara
	elif placar.perto() == Plateia.QUASE:
		cara = "trono_quase"
	_palco.cara = cara
