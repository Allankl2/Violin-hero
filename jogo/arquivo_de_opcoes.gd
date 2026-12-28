extends RefCounted
## Um arquivo de opcoes que uma queda no meio da gravacao nao apaga.
##
## Cada gravacao escreve tudo num arquivo ao lado (.novo), confere e so entao troca pelo de verdade. O
## que estava valendo vira a copia de antes (.antes). Um arquivo que nao se le vale pela copia, e o
## estragado fica guardado (.estragado) antes de o jogo escrever.

const NOVO := ".novo"
const ANTES := ".antes"
const ESTRAGADO := ".estragado"

## SEGURO: existe, mas nao abre agora, porque outro programa segura ele.
enum Como { BOM, FALTA, ESTRAGADO, SEGURO }

var _caminho: String
var _dados: ConfigFile


func _init(caminho: String) -> void:
	_caminho = caminho
	_dados = _ler()[1]


func valor(parte: String, chave: String, se_faltar: Variant) -> Variant:
	return _dados.get_value(parte, chave, se_faltar)


## Muda so esta linha do arquivo. O resto pode ter sido guardado por outra parte do jogo depois que esta
## copia foi lida. Se nao der para gravar, a escolha vale ate o jogo fechar, e o motivo vai para o log.
func guardar(parte: String, chave: String, novo: Variant) -> Error:
	_dados.set_value(parte, chave, novo)
	var lido := _ler()
	var no_arquivo: ConfigFile = lido[1]
	no_arquivo.set_value(parte, chave, novo)
	var erro: Error = ERR_FILE_CANT_OPEN if lido[0] == Como.SEGURO else _escrever(no_arquivo, lido[0])
	if erro != OK:
		push_error("Nao guardou \"%s\" em %s: %s" % [parte, _caminho.get_file(), error_string(erro)])
	return erro


## Como o arquivo esta, e o que vale dele.
func _ler() -> Array:
	var dados := ConfigFile.new()
	if not FileAccess.file_exists(_caminho):
		# Com o .novo ali, a troca parou depois de tirar o velho. Sem ele, foi alguem que apagou.
		return [Como.FALTA, _das_copias() if FileAccess.file_exists(_caminho + NOVO) else dados]
	var arquivo := FileAccess.open(_caminho, FileAccess.READ)
	if arquivo == null:
		return [Como.SEGURO, dados]
	var texto := arquivo.get_buffer(arquivo.get_length()).get_string_from_utf8()
	arquivo.close()
	# Depois de uma queda, o arquivo pode ficar vazio, cheio de zeros ou cortado. O jogo sempre termina a
	# ultima linha: sem o fim dela, um -20.5 pode ter virado -2.
	if dados.parse(texto) == OK and texto.ends_with("\n") and not dados.get_sections().is_empty():
		return [Como.BOM, dados]
	var das_copias := _das_copias()
	var ate_a_ultima := ConfigFile.new()
	ate_a_ultima.parse(texto.left(texto.rfind("\n") + 1))
	_por_cima(das_copias, ate_a_ultima)
	_por_cima(dados, das_copias)
	return [Como.ESTRAGADO, dados]


## O .novo e mais novo que a copia de antes, mas pode ter parado no meio.
func _das_copias() -> ConfigFile:
	var dados := ConfigFile.new()
	for qual in [ANTES, NOVO]:
		_por_cima(dados, _copia_inteira(qual))
	return dados


## Vazia se a copia nao existe ou esta cortada.
func _copia_inteira(qual: String) -> ConfigFile:
	var dados := ConfigFile.new()
	if FileAccess.file_exists(_caminho + qual):
		var texto := FileAccess.get_file_as_string(_caminho + qual)
		if not texto.ends_with("\n") or dados.parse(texto) != OK:
			dados.clear()
	return dados


static func _por_cima(de_baixo: ConfigFile, de_cima: ConfigFile) -> void:
	for parte in de_cima.get_sections():
		for chave in de_cima.get_section_keys(parte):
			de_baixo.set_value(parte, chave, de_cima.get_value(parte, chave))


func _escrever(dados: ConfigFile, como: Como) -> Error:
	if como == Como.ESTRAGADO:
		var copia := _caminho + ESTRAGADO
		var numero := 1
		while FileAccess.file_exists(copia):
			numero += 1
			copia = _caminho + ESTRAGADO + str(numero)
		var copiou := DirAccess.copy_absolute(_caminho, copia)
		if copiou != OK:
			return copiou
		push_warning("%s estava estragado. A copia dele e %s" % [_caminho.get_file(), copia.get_file()])
	# O .novo que uma queda deixou pode ser a melhor copia que resta: nao escreve por cima dele.
	if como != Como.BOM and not _copia_inteira(NOVO).get_sections().is_empty():
		if como == Como.ESTRAGADO or DirAccess.rename_absolute(_caminho + NOVO, _caminho) != OK:
			return _gravar_por_cima(dados)
		como = Como.BOM
	var erro := dados.save(_caminho + NOVO)
	if erro == OK:
		if not _ficou_inteiro(_caminho + NOVO, dados):
			# Disco cheio, por exemplo. O que ja estava salvo fica como esta.
			DirAccess.remove_absolute(_caminho + NOVO)
			return ERR_FILE_CANT_WRITE
		# No Windows a troca apaga o velho antes de por o novo, e um programa pode segurar um dos dois. Por
		# isso o velho sai de lado primeiro.
		if como == Como.BOM:
			erro = DirAccess.rename_absolute(_caminho, _caminho + ANTES)
		if erro == OK:
			erro = DirAccess.rename_absolute(_caminho + NOVO, _caminho)
		if erro == OK:
			return OK
	# Um programa segura o velho ou o novo.
	erro = _gravar_por_cima(dados)
	if erro != OK and como == Como.FALTA:
		# So tem esta linha: nao serve de reserva.
		DirAccess.remove_absolute(_caminho + NOVO)
	return erro


## Sem troca. Se cair aqui no meio, o .novo e a copia de antes completam.
func _gravar_por_cima(dados: ConfigFile) -> Error:
	var erro := dados.save(_caminho)
	if erro == OK and not _ficou_inteiro(_caminho, dados):
		return ERR_FILE_CANT_WRITE
	if erro == OK:
		DirAccess.remove_absolute(_caminho + NOVO)
	return erro


static func _ficou_inteiro(qual: String, dados: ConfigFile) -> bool:
	return FileAccess.get_file_as_string(qual) == dados.encode_to_text()
