extends RefCounted
## A forca do violino no microfone, em dB: separa ele da musica que volta pela caixa, diz se ela esta
## alta demais perto dele, e tira das notas a forca que fica guardada para a proxima musica.
## So contas. Parar a musica, avisar e guardar e com a tela de tocar.

const Vazamento := preload("res://microfone/vazamento.gd")
const Margens := preload("res://ajustes/margens.gd")
const ENTRE_LEITURAS_S := preload("res://microfone/microfone.gd").ENTRE_LEITURAS_S

## Ate aqui a musica pode voltar pelo microfone.
var limite_db := 0.0
## Ja chegou som mais alto que a musica.
var ouviu_o_violino := false

## A forca da musica no microfone. O que for mais alto que ela e o violino.
var _musica_db := Vazamento.CALADO_DB
## A musica que a introducao mediu.
var _mediu_db := Vazamento.CALADO_DB
## De cada nota da musica, os volumes ouvidos enquanto ela soava certa.
var _volumes := {}
## A nota que soa com o aviso na tela.
var _nota_firme := -1
var _volumes_da_firme := PackedFloat32Array()


## A musica entra no microfone. violino_db e a forca guardada. Com nenhuma, que e NAN, nao ha com o que
## comparar, e o limite fica como estava.
func mediu_a_musica(musica_db: float, no_maximo_db: float, violino_db: float) -> void:
	_musica_db = no_maximo_db
	_mediu_db = musica_db
	# Ate aqui, a propria musica podia passar por violino.
	ouviu_o_violino = false
	if is_nan(violino_db):
		return
	mudar_a_forca(violino_db)
	# Sem saber direito, nao avisa, e o violino de sempre continua contando como violino.
	_musica_db = minf(_musica_db, maxf(musica_db, limite_db))


func mudar_a_forca(violino_db: float) -> void:
	limite_db = violino_db + linear_to_db(Margens.MUSICA_NO_MICROFONE_ATE)


func musica_alta() -> bool:
	return _mediu_db > limite_db


func a_musica_baixou() -> void:
	_musica_db = minf(_musica_db, limite_db)


## O som de agora, com a musica andando. nota e a da musica que esta soando certa, ou -1.
func ouvir(leitura: Dictionary, nota: int) -> void:
	if leitura.tocando and leitura.nota >= 0 and leitura.volume_db > _musica_db + Margens.VIOLINO_ACIMA_DA_MUSICA_DB:
		ouviu_o_violino = true
		if nota >= 0:
			_volumes.get_or_add(nota, PackedFloat32Array()).append(leitura.volume_db)


## A forca para guardar no fim da musica, ou NAN se quase nao se ouviu violino.
func da_musica() -> float:
	var todos := PackedFloat32Array()
	var das_notas := PackedFloat32Array()
	for volumes: PackedFloat32Array in _volumes.values():
		todos.append_array(volumes)
		if volumes.size() >= Margens.VIOLINO_LEITURAS_DA_NOTA:
			das_notas.append(_ate_esta_parte(volumes, Margens.VIOLINO_FORCA))
	if todos.size() * ENTRE_LEITURAS_S < Margens.VIOLINO_OUVIU_BASTANTE_S:
		return NAN
	# Com arcadas curtas, a maior parte e a corda ressoando, mais fraca que o arco: vale quase o topo.
	var forca := _ate_esta_parte(todos, Margens.VIOLINO_FORCA)
	if das_notas.size() >= Margens.VIOLINO_NOTAS_PARA_COMPARAR:
		forca = minf(forca, _ate_esta_parte(das_notas, Margens.VIOLINO_NOTAS_MAIS_FRACAS) + Margens.VIOLINO_FORTE_ACIMA_DA_FRACA_DB)
	return forca


## Com o aviso na tela: a forca de uma nota firme, quando ela completa o tempo. Antes disso, NAN. calado:
## o jogo nao esta tocando nada.
func da_nota_firme(leitura: Dictionary, calado: bool) -> float:
	if not leitura.tocando:
		# Notas curtas nao se somam.
		esquecer_a_nota_firme()
		return NAN
	if leitura.nota < 0 or not calado:
		return NAN
	if leitura.nota != _nota_firme:
		_nota_firme = leitura.nota
		_volumes_da_firme.clear()
	_volumes_da_firme.append(leitura.volume_db)
	if nota_firme_ha_s() < Margens.VIOLINO_NOTA_FIRME_S:
		return NAN
	esquecer_a_nota_firme()
	return _ate_esta_parte(_volumes_da_firme, 0.5)


func esquecer_a_nota_firme() -> void:
	_nota_firme = -1


## Ha quanto tempo ela soa, ou -1.
func nota_firme_ha_s() -> float:
	return _volumes_da_firme.size() * ENTRE_LEITURAS_S if _nota_firme >= 0 else -1.0


## O volume que esta parte deles nao passa.
static func _ate_esta_parte(volumes: PackedFloat32Array, parte: float) -> float:
	var em_ordem := volumes.duplicate()
	em_ordem.sort()
	return em_ordem[int(em_ordem.size() * parte)]
