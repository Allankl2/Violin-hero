extends RefCounted
## Pontos, sequencia e barra da plateia, pela tabela "Acerto e pontos" do GDD.

const Estado := preload("res://tocar/juiz.gd").Estado
const Susto := preload("res://jogo/opcoes.gd").Susto

enum Plateia { LONGE, PERTO, QUASE }
## Como a musica acaba.
enum Fim { MUSICA_COMPLETA, BOTE, CORTINA }

## Ate onde a plateia chega em cada nivel de susto.
const MAIS_PERTO := {Susto.COMPLETO: Plateia.QUASE, Susto.LEVE: Plateia.PERTO, Susto.SEM: Plateia.LONGE}

const PONTOS_DA_NOTA := 50
const SOBE := 4
const DESCE := 6
## As primeiras notas da musica nao descontam.
const SEM_DESCONTO := 4

var pontos := 0
var seguidas := 0
var certas := 0
## As que sairam agudas, graves ou soltas cedo.
var meias := 0
var julgadas := 0
var plateia := 70
## Uma vez por musica, o erro que zeraria a barra deixa ela onde esta.
var usou_a_chance := false
var susto := Susto.COMPLETO


func contar(estado: Estado) -> void:
	julgadas += 1
	match estado:
		Estado.ACERTOU:
			seguidas += 1
			certas += 1
			pontos += PONTOS_DA_NOTA * vezes()
			plateia = mini(100, plateia + SOBE)
		Estado.AGUDO, Estado.GRAVE, Estado.SOLTOU_CEDO:
			meias += 1
			pontos += PONTOS_DA_NOTA * vezes() / 2
		Estado.ERROU:
			seguidas = 0
			if julgadas <= SEM_DESCONTO:
				return
			if plateia <= DESCE and not usou_a_chance:
				usou_a_chance = true
			else:
				plateia = maxi(0, plateia - DESCE)


## Tudo que uma nota pode mudar, para ela poder ser desfeita.
func guardar() -> Array:
	return [pontos, seguidas, certas, julgadas, plateia, usou_a_chance, meias]


func voltar_ao_guardado(antes: Array) -> void:
	pontos = antes[0]
	seguidas = antes[1]
	certas = antes[2]
	julgadas = antes[3]
	plateia = antes[4]
	usou_a_chance = antes[5]
	meias = antes[6]


## O multiplicador.
func vezes() -> int:
	return clampi(seguidas / 10 + 1, 1, 4)


## O perigo, igual em qualquer nivel de susto.
func perigo() -> Plateia:
	return Plateia.LONGE if plateia >= 60 else (Plateia.PERTO if plateia >= 30 else Plateia.QUASE)


## Onde a plateia aparece: o susto escolhido segura as cabecas mais longe.
func perto() -> Plateia:
	return mini(perigo(), MAIS_PERTO[susto]) as Plateia


func perdeu() -> bool:
	return plateia <= 0


func fim() -> Fim:
	if not perdeu():
		return Fim.MUSICA_COMPLETA
	return Fim.BOTE if susto == Susto.COMPLETO else Fim.CORTINA


## De 0 a 100, sobre o total de notas da musica, tambem quando a pessoa perde no meio.
## Aguda, grave ou solta cedo vale meia nota. So da 100 com todas certas.
func porcentagem(total: int) -> int:
	return 100 if certas == total else mini(99, roundi(100.0 * (certas + meias / 2.0) / total))
