extends RefCounted
## Guarda, entre uma abertura e outra do jogo, o microfone escolhido e o atraso
## medido. Fica so no computador da pessoa.

const ArquivoDeOpcoes := preload("res://jogo/arquivo_de_opcoes.gd")
const ARQUIVO := "user://opcoes_do_som.cfg"

var _arquivo: ArquivoDeOpcoes


func _init(arquivo := ARQUIVO) -> void:
	_arquivo = ArquivoDeOpcoes.new(arquivo)


func microfone() -> String:
	var nome: Variant = _arquivo.valor("microfone", "nome", "")
	return nome if nome is String else ""


func guardar_microfone(nome: String) -> Error:
	return _arquivo.guardar("microfone", "nome", nome)


## Atraso medido, em segundos, ou -1 se ainda nao foi medido com estes aparelhos.
func atraso(chave: String) -> float:
	var medido: Variant = _arquivo.valor("atraso", chave, -1.0)
	return medido if (medido is float or medido is int) and is_finite(medido) else -1.0


func guardar_atraso(chave: String, segundos: float) -> Error:
	return _arquivo.guardar("atraso", chave, segundos)


## A pessoa pulou a medida com estes aparelhos: nao pergunta de novo.
func pulou(chave: String) -> bool:
	return _arquivo.valor("pulou", chave, false) is bool and _arquivo.valor("pulou", chave, false)


func guardar_que_pulou(chave: String) -> Error:
	return _arquivo.guardar("pulou", chave, true)


## O som da musica sai por uma caixa, e nao pelo fone.
func usa_caixa() -> bool:
	return str(_arquivo.valor("saida", "por", "")) == "caixa"


func sabe_a_saida() -> bool:
	return str(_arquivo.valor("saida", "por", "")) in ["fone", "caixa"]


func guardar_usa_caixa(sim: bool) -> Error:
	return _arquivo.guardar("saida", "por", "caixa" if sim else "fone")


## O volume do violino da pessoa neste microfone, em dB, ou NAN se o jogo ainda nao ouviu.
func forca_do_violino(qual_microfone: String) -> float:
	var db: Variant = _arquivo.valor("violino", qual_microfone.md5_text(), NAN)
	return db if db is float or db is int else NAN


func guardar_forca_do_violino(qual_microfone: String, db: float) -> Error:
	return _arquivo.guardar("violino", qual_microfone.md5_text(), db)
