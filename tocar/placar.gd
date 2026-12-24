extends RefCounted
## Pontos, sequencia e barra da plateia, pela tabela "Acerto e pontos" do GDD.

const Estado := preload("res://tocar/juiz.gd").Estado

enum Plateia { LONGE, PERTO, QUASE }

const PONTOS_DA_NOTA := 50
const SOBE := 4
const DESCE := 6
## As primeiras notas da musica nao descontam.
const SEM_DESCONTO := 4

var pontos := 0
var seguidas := 0
var certas := 0
var julgadas := 0
var plateia := 70
## Uma vez por musica, o erro que zeraria a barra deixa ela onde esta.
var usou_a_chance := false


func contar(estado: Estado) -> void:
	julgadas += 1
	match estado:
		Estado.ACERTOU:
			seguidas += 1
			certas += 1
			pontos += PONTOS_DA_NOTA * vezes()
			plateia = mini(100, plateia + SOBE)
		Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO:
			pontos += PONTOS_DA_NOTA * vezes() / 2
		Estado.ERROU:
			seguidas = 0
			if julgadas <= SEM_DESCONTO:
				return
			if plateia <= DESCE and not usou_a_chance:
				usou_a_chance = true
			else:
				plateia = maxi(0, plateia - DESCE)


## O multiplicador.
func vezes() -> int:
	return clampi(seguidas / 10 + 1, 1, 4)


func perto() -> Plateia:
	return Plateia.LONGE if plateia >= 60 else (Plateia.PERTO if plateia >= 30 else Plateia.QUASE)


func perdeu() -> bool:
	return plateia <= 0


## De 0 a 100, sobre o total de notas da musica.
func porcentagem(total: int) -> int:
	return roundi(100.0 * certas / total)
