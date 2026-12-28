extends RefCounted
## Guarda o resultado das conferencias de um teste.

var falhas := PackedStringArray()
var notas := PackedStringArray()
var conferidas := 0
## Por que este computador nao deixou fazer o teste. Vazio: o teste rodou.
var pulou := ""


func certo(condicao: bool, mensagem: String) -> void:
	conferidas += 1
	if not condicao:
		falhas.append(mensagem)


func igual(veio: Variant, esperado: Variant, mensagem: String) -> void:
	certo(veio == esperado, "%s: esperava %s, veio %s" % [mensagem, esperado, veio])


func perto(veio: float, esperado: float, folga: float, mensagem: String) -> void:
	certo(absf(veio - esperado) <= folga, "%s: esperava %.3f (folga %.3f), veio %.3f" % [mensagem, esperado, folga, veio])


## So para o que falta no computador, e nao no jogo. Quem roda ve que o teste nao foi feito.
func pular(motivo: String) -> void:
	pulou = motivo


## O codigo do teste, ou o do jogo que ele chama, parou no meio. Num laco, o mesmo erro conta uma vez.
func quebrou(erro: String) -> void:
	var falha := "o codigo quebrou em " + erro
	if not falhas.has(falha):
		falhas.append(falha)


## Numero que vale mostrar mesmo quando o teste passa.
func anotar(texto: String) -> void:
	notas.append(texto)
