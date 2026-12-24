extends RefCounted
## Contas entre frequencia, numero da nota (MIDI, La solto = 69) e nome.

const Margens := preload("res://ajustes/margens.gd")
const NOMES: PackedStringArray = [
	"Dó", "Dó#", "Ré", "Ré#", "Mi", "Fá", "Fá#", "Sol", "Sol#", "Lá", "Lá#", "Si",
]


static func hz_para_nota(hz: float) -> float:
	return 69.0 + 12.0 * log(hz / Margens.LA_HZ) / log(2.0)


static func nota_para_hz(nota: float) -> float:
	return Margens.LA_HZ * pow(2.0, (nota - 69.0) / 12.0)


## Diferenca em centesimos de meio tom. Negativo = grave, positivo = agudo.
static func cents(ouvida_hz: float, certa_hz: float) -> float:
	return 1200.0 * log(ouvida_hz / certa_hz) / log(2.0)


static func nome(nota: int) -> String:
	return NOMES[posmod(nota, 12)]
