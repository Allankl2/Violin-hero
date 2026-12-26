extends RefCounted
## Mede quanto o computador demora para ouvir o que ele mesmo tocou.
##
## Toca alguns assobios curtos e procura cada um no som do microfone. O atraso inclui
## a saida, a caixa de som, o ar, o microfone e a entrada: exatamente o que precisa
## ser descontado de quem toca junto com a musica.
## Aqui ficam so as contas. Quem toca e escuta e a sessao_de_atraso.gd.

const QUANTOS := 6
const DURA_S := 0.03
const DE_HZ := 800.0
const ATE_HZ := 3000.0
## Cinco decibeis abaixo do que ja se ouve bem: com o fone no ouvido, mais alto assusta. Com cinco a
## menos ainda, a fala tao alta quanto o violino cobria o bipe quando a musica esta baixa.
const FORCA := 0.34
## Maior atraso procurado. Fone sem fio costuma passar de 0,1 s.
const MAIOR_ATRASO_S := 0.6
## Assobios que precisam ser ouvidos para a medida valer.
const MINIMO_OUVIDOS := 3
## Quanto uma medida pode fugir da outra. Barulho cai em qualquer lugar: tres picos dele quase nunca
## ficam tao juntos. Com fone Bluetooth, o atraso anda ou balanca uns milesimos durante os bipes.
const ESPALHA_S := 0.006
## A procura comeca um pouco antes de o assobio sair. Achado ali, alem do erro da conta, e outro som.
const ANTES_DE_SAIR_S := 0.002
## O assobio precisa se destacar tantas vezes do resto do som. O maior pico de um chiado passa de 6.
const DESTAQUE := 9.0
## E o som daquele instante precisa ser parecido com o assobio: 1 e igual. Uma silaba ou uma batida
## tambem se destacam, mas sao outro som.
const PARECIDO := 0.2
const TAXA_DA_BUSCA := 15000.0


## Tempo de cada assobio. Os espacos sao diferentes, para um nao passar pelo outro.
static func instantes() -> PackedFloat64Array:
	var t := PackedFloat64Array()
	for k in QUANTOS:
		t.append(0.5 + k * 0.72 + [0.0, 0.05, 0.02, 0.07, 0.01, 0.04][k])
	return t


static func duracao() -> float:
	return instantes()[-1] + MAIOR_ATRASO_S + 0.2


static func assobio(taxa: float) -> PackedFloat32Array:
	var n := int(DURA_S * taxa)
	var x := PackedFloat32Array()
	x.resize(n)
	for i in n:
		var t := i / taxa
		var janela := 0.5 - 0.5 * cos(TAU * i / (n - 1))
		x[i] = janela * sin(TAU * (DE_HZ * t + (ATE_HZ - DE_HZ) * t * t / (2.0 * DURA_S)))
	return x


## A faixa inteira de assobios, pronta para tocar.
static func faixa(taxa: int) -> AudioStreamWAV:
	var um := assobio(taxa)
	var dados := PackedByteArray()
	dados.resize(int(duracao() * taxa) * 2)
	for t in instantes():
		var de := int(t * taxa)
		for i in um.size():
			dados.encode_s16((de + i) * 2, int(um[i] * FORCA * 32767.0))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = taxa
	som.data = dados
	return som


## Procura os assobios na gravacao. comeco_da_faixa e o tempo, dentro da gravacao, em
## que a faixa comecou a tocar. Devolve o atraso de cada um, ou NAN se nao ouviu.
static func procurar(gravacao: PackedFloat32Array, taxa: float, comeco_da_faixa: float) -> PackedFloat64Array:
	var atrasos := PackedFloat64Array()
	for t in instantes():
		atrasos.append(procurar_um(gravacao, taxa, comeco_da_faixa + t))
	return atrasos


## saiu_em: quando este assobio saiu, dentro da gravacao.
static func procurar_um(gravacao: PackedFloat32Array, taxa: float, saiu_em: float) -> float:
	var um := assobio(taxa)
	var de := int((saiu_em - 0.02) * taxa)
	var ate := mini(int((saiu_em + MAIOR_ATRASO_S) * taxa), gravacao.size() - um.size())
	if de < 0 or ate - de < um.size():
		return NAN
	var melhor := _achar(gravacao, um, de, ate, maxi(1, roundi(taxa / TAXA_DA_BUSCA)))
	return NAN if melhor < 0 else melhor / taxa - saiu_em


static func _achar(x: PackedFloat32Array, um: PackedFloat32Array, de: int, ate: int, passo: int) -> int:
	var forcas := PackedFloat32Array()
	var maior := 0.0
	for o in range(de, ate, passo):
		var f := absf(_combinar(x, um, o, passo))
		forcas.append(f)
		maior = maxf(maior, f)
	var ordenadas := forcas.duplicate()
	ordenadas.sort()
	var destaque := ordenadas[ordenadas.size() / 2] * DESTAQUE
	if maior <= 1e-6 or maior < destaque:
		return -1
	# O som direto chega antes do eco da sala, mesmo quando o eco e mais forte.
	var i := 0
	while forcas[i] < maxf(maior * 0.5, destaque):
		i += 1
	var perto := de + i * passo
	var melhor := perto
	maior = 0.0
	for o in range(maxi(0, perto - passo), mini(x.size() - um.size(), perto + passo * 5)):
		var f := absf(_combinar(x, um, o, 1))
		if f > maior:
			maior = f
			melhor = o
	return melhor if maior >= PARECIDO * sqrt(_energia(x, melhor, um.size()) * _energia(um, 0, um.size())) else -1


static func _energia(x: PackedFloat32Array, de: int, quantas: int) -> float:
	var s := 0.0
	for i in range(de, de + quantas):
		s += x[i] * x[i]
	return s


static func _combinar(x: PackedFloat32Array, um: PackedFloat32Array, o: int, passo: int) -> float:
	var s := 0.0
	for i in range(0, um.size(), passo):
		s += x[o + i] * um[i]
	return s


## Junta as medidas. Devolve ok, atraso_s, ouvidos e motivo ("", "nao_ouviu", "variou"). Quando
## variou, ouvidos conta so os que combinam.
static func resumir(atrasos: PackedFloat64Array) -> Dictionary:
	var ouvidos := PackedFloat64Array()
	for a in atrasos:
		if not is_nan(a) and a >= -ANTES_DE_SAIR_S:
			ouvidos.append(a)
	if ouvidos.size() < MINIMO_OUVIDOS:
		return {"ok": false, "atraso_s": 0.0, "ouvidos": ouvidos.size(), "motivo": "nao_ouviu"}
	ouvidos.sort()
	var meio := ouvidos[ouvidos.size() / 2]
	var juntos := 0
	for a in ouvidos:
		if absf(a - meio) <= ESPALHA_S:
			juntos += 1
	if juntos < MINIMO_OUVIDOS:
		return {"ok": false, "atraso_s": meio, "ouvidos": juntos, "motivo": "variou"}
	return {"ok": true, "atraso_s": maxf(0.0, meio), "ouvidos": ouvidos.size(), "motivo": ""}
