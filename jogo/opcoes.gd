extends RefCounted
## O que a pessoa escolhe em Opcoes, guardado entre uma abertura e outra do jogo.
## Fica so no computador dela.

enum Nota { NUMERO, NOME }
enum Susto { COMPLETO, LEVE, SEM }

const ARQUIVO := "user://opcoes.cfg"
## Como cada escolha e escrita no arquivo. A ordem segue a dos enums.
const NOTAS: PackedStringArray = ["numero", "nome"]
const SUSTOS: PackedStringArray = ["completo", "leve", "sem"]

var _arquivo: String
var _dados := ConfigFile.new()


func _init(arquivo := ARQUIVO) -> void:
	_arquivo = arquivo
	_dados.load(arquivo)


## O que aparece dentro da nota: o numero do dedo ou o nome.
func nota() -> Nota:
	return maxi(0, NOTAS.find(_valor("nota"))) as Nota


func susto() -> Susto:
	return maxi(0, SUSTOS.find(_valor("susto"))) as Susto


## Pasta da ultima musica tocada, ou vazio.
func ultima_musica() -> String:
	return _valor("ultima_musica")


## Mediu o som e ainda nao fez as quatro notas de aquecimento.
func falta_aquecer() -> bool:
	return _valor("falta_aquecer") == "sim"


func guardar_falta_aquecer(sim: bool) -> Error:
	return _guardar("falta_aquecer", "sim" if sim else "nao")


## Falso ate a pessoa escolher, para o jogo poder perguntar antes da primeira musica.
func escolheu_a_nota() -> bool:
	return _valor("nota") in NOTAS


func escolheu_o_susto() -> bool:
	return _valor("susto") in SUSTOS


func guardar_nota(qual: Nota) -> Error:
	return _guardar("nota", NOTAS[qual])


func guardar_susto(qual: Susto) -> Error:
	return _guardar("susto", SUSTOS[qual])


func guardar_ultima_musica(pasta: String) -> Error:
	return _guardar("ultima_musica", pasta)


func _valor(chave: String) -> String:
	return str(_dados.get_value("opcoes", chave, ""))


func _guardar(chave: String, valor: String) -> Error:
	_dados.set_value("opcoes", chave, valor)
	# Muda so esta linha do arquivo. O resto pode ter sido guardado por outra parte do jogo
	# depois que esta copia foi lida.
	var no_arquivo := ConfigFile.new()
	no_arquivo.load(_arquivo)
	no_arquivo.set_value("opcoes", chave, valor)
	return no_arquivo.save(_arquivo)
