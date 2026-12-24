extends RefCounted
## Guarda o resultado das conferencias de um teste.

var falhas := PackedStringArray()
var notas := PackedStringArray()
var conferidas := 0


func certo(condicao: bool, mensagem: String) -> void:
	conferidas += 1
	if not condicao:
		falhas.append(mensagem)


func igual(veio: Variant, esperado: Variant, mensagem: String) -> void:
	certo(veio == esperado, "%s: esperava %s, veio %s" % [mensagem, esperado, veio])


func perto(veio: float, esperado: float, folga: float, mensagem: String) -> void:
	certo(absf(veio - esperado) <= folga, "%s: esperava %.3f (folga %.3f), veio %.3f" % [mensagem, esperado, folga, veio])


## Numero que vale mostrar mesmo quando o teste passa.
func anotar(texto: String) -> void:
	notas.append(texto)
