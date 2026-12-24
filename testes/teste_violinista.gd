extends RefCounted
## O violinista do menu e do fim do afinador.

const Conferidor := preload("res://testes/conferidor.gd")
const Violinista := preload("res://violinista/violinista.gd")


func teste_pecas_e_movimentos_existem(c: Conferidor) -> void:
	var d := Violinista.dados()
	c.igual(d.camadas.size(), 50, "camadas")
	for camada in d.camadas:
		c.certo(ResourceLoader.exists("%s/%s.png" % [Violinista.PASTA, camada.imagem]), "falta a imagem " + camada.imagem)
		c.certo(d.movimentos.has(camada.movimento), "falta o movimento " + camada.movimento)
	for nome in d.movimentos:
		c.igual(d.movimentos[nome].size(), 315, "quadros de " + nome)


## Do ultimo quadro para o primeiro, nada anda mais que no resto do ciclo.
func teste_o_ciclo_nao_tem_emenda(c: Conferidor) -> void:
	var movimentos: Dictionary = Violinista.dados().movimentos
	for nome in movimentos:
		var m: Array[Transform2D] = movimentos[nome]
		var maior := 0.0
		for i in range(1, m.size()):
			maior = maxf(maior, (m[i].origin - m[i - 1].origin).length())
		c.certo((m[0].origin - m[-1].origin).length() <= maior, "salto em " + nome)
		c.perto(Violinista._entre(m, 315.0).origin.x, m[0].origin.x, 1e-3, nome + " depois de uma volta")
		c.perto(Violinista._entre(m, 314.5).origin.x, (m[-1].origin.x + m[0].origin.x) / 2.0, 1e-3, nome + " no meio da emenda")
