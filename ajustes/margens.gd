extends RefCounted
## Todas as margens do jogo ficam neste arquivo, para mudar num lugar so.
##
## PROVISORIO: os valores abaixo sairam de som gerado e de gravacoes.
## Eles mudam depois do teste com um violino de verdade perto do microfone.

# --- Notas que o jogo aceita ouvir ---
## Mais grave que o Sol solto (196 Hz), para achar corda muito frouxa.
const FREQ_MINIMA_HZ := 155.0
## O mesmo no afinador, onde a corda pode estar muito mais frouxa: uma oitava abaixo do Sol.
const AFINADOR_FREQ_MINIMA_HZ := 95.0
## Bem acima do Si mais agudo (988 Hz). Som alem disso nao e do violino do jogo.
const FREQ_MAXIMA_HZ := 1100.0
## Afinacao de referencia: La = 440 Hz.
const LA_HZ := 440.0

# --- Reconhecer a nota ---
## Quanto a onda pode mudar de um ciclo para o outro. Menor = mais exigente.
const ERRO_MAXIMO_DA_ONDA := 0.18
## O mesmo, quando ha outro som junto e nenhuma nota aparece limpa.
const ERRO_COM_OUTRO_SOM_JUNTO := 0.32
## Som mais fraco que isto e silencio, mesmo em sala quieta (dB).
const NIVEL_MINIMO_DB := -55.0
## Quanto o som precisa passar do barulho da sala (dB).
const ACIMA_DO_BARULHO_DB := 9.0
## Teto do barulho aprendido, para a musica alta nao fechar o ouvido do jogo (dB).
const BARULHO_MAXIMO_DB := -34.0
## Leituras seguidas da mesma nota para ela valer (uma leitura a cada 12 ms).
const LEITURAS_PARA_VALER := 3
## O mesmo, para trocar de nota sem silencio: na virada do arco o violino cai, e por
## um instante a musica aparece mais que ele.
const LEITURAS_PARA_TROCAR := 6
## Quanto a nota pode escorregar sem virar a nota vizinha (100 = meio tom).
const SEGURA_A_NOTA_CENTS := 65.0

# --- Perceber um novo toque do arco na mesma nota ---
## Quanto a nota precisa mudar para contar como arco novo. Menor = percebe mais arcos,
## e tambem mais alarmes falsos.
const ARCO_NOVO_PONTOS := 2.0
## Peso da queda dos harmonicos da nota, por dB.
const ARCO_NOVO_PESO_DA_QUEDA := 0.1
## Peso da onda desmanchada, que ouve tudo junto, musica tambem.
const ARCO_NOVO_PESO_DA_ONDA := 0.25
## Peso do volume dentro da onda desmanchada, por dB.
const ARCO_NOVO_PESO_DO_VOLUME := 0.15
## Mudanca minima nos harmonicos da nota atual para acreditar que veio outra nota. Abaixo
## disto ela segue soando igual, e a altura nova e da musica.
const NOTA_MEXEU := 0.5
## Se mesmo assim a outra nota durar tudo isto, ela vale.
const OUTRA_NOTA_CONFIRMA_S := 1.0
## Menor tempo entre dois toques. A nota mais curta das musicas de hoje dura 0,33 s.
const ENTRE_TOQUES_S := 0.12
## Espera antes de avisar do arco novo, para ficar com o ponto mais forte e desistir se
## a nota mudar. O aviso sai um pouco depois, mas com a hora certa.
const ARCO_CONFIRMA_S := 0.07

# --- Perceber que a pessoa parou de tocar ---
## Queda de volume que conta como arco parado. A corda ainda soa um pouco depois.
const SOLTOU_QUEDA_DB := 14.0
## Tempo com o volume caido para confirmar que parou, e nao so virou o arco.
const SOLTOU_CONFIRMA_S := 0.09

# --- Afinador ---
## Dentro disto a corda conta como afinada.
const AFINADO_CENTS := 6.0
## Depois de afinada, so deixa de estar quando passa disto. Evita piscar na beirada.
const DEIXA_DE_ESTAR_AFINADO_CENTS := 9.0
## Tempo afinada, sem sair, para passar para a proxima corda.
const AFINADO_SEGURA_S := 1.0
## Ate aqui, 1 semitom, gira o microafinador. Daqui em diante, a cravelha.
const AFINADOR_PERTO_CENTS := 100.0
## Ate esta distancia da altura de outra corda solta, o som e dela.
const AFINADOR_OUTRA_CENTS := 100.0
## A partir daqui, 6 semitons, pode ser a corda vizinha: o jogo manda girar so um pouco, para
## provar que e ela, porque apertar demais arrebenta. Suposicao do design.
const AFINADOR_CONFIRMA_CENTS := 600.0
## Tempo, em segundos, que a tela pode mandar apertar sem a corda andar, somando os saltos para
## outro som. Suposicao do design, para medir com 8, 10 e 12.
const AFINADOR_APERTA_NO_MAXIMO_S := 8.0
## Com a corda quase solta, a tela manda girar so por isto sem o numero subir. Com 8, a cravelha errada
## sobe quase o dobro; com 4, quem demora a comecar a girar nao consegue.
const AFINADOR_SUBA_S := 5.0
## O teste da cravelha, quando o numero nao subiu: a pessoa afrouxa um pouco, e tantas beliscadas seguidas
## a esta distancia de onde estava provam que a mao esta na cravelha certa. Acaba neste tempo.
## PARTIDA do design, para medir com violino. O "baixe ate" da tela acompanha.
const AFINADOR_TESTE_CENTS := 40.0
const AFINADOR_TESTE_BELISCADAS := 2
const AFINADOR_TESTE_S := 12.0
## Provada a cravelha, a tela manda girar por isto sem o numero subir.
const AFINADOR_CERTA_S := 8.0

## O teste com a corda de baixo: quem disse que a escolhida e a mais mole faz ele a isto do tom da de
## baixo, e nao a AFINADOR_OUTRA_CENTS.
const AFINADOR_CONFERE_CEDO_CENTS := 75.0
## Tantas beliscadas seguidas provam que a de baixo e outra corda, ou que e nela que a pessoa mexe.
const AFINADOR_BELISCA_DUAS := 2
const AFINADOR_BELISCA_IGUAL := 3
const AFINADOR_BELISCADA_S := 0.3
## A de baixo soa diferente da escolhida a partir disto. A cravelha trocada voltou quando o som cai:
const AFINADOR_MUDOU_CENTS := 30.0
const AFINADOR_VOLTOU_CENTS := 40.0

# --- Tocar a musica ---
## Desafinar ate aqui ainda e nota certa. Um iniciante erra mais que um afinador.
const NOTA_CERTA_CENTS := 35.0
## Dai ate aqui e a nota certa, saindo aguda ou grave. Mais que isto e outra nota.
const NOTA_VIZINHA_CENTS := 80.0
## Quanto antes e depois da linha a nota ainda vale.
const NOTA_ANTES_S := 0.2
const NOTA_DEPOIS_S := 0.35
## Som desafinado ate aqui, depois da linha, ainda pode ser o resto da nota anterior.
const NOTA_RESTO_S := 0.1
## Tempo ouvindo a nota afinada para valer como certa.
const NOTA_CONFIRMA_S := 0.06
## Tempo ouvindo a nota desafinada para dizer que saiu aguda ou grave. Mais longo, para
## a pessoa ajustar o dedo.
const NOTA_DESAFINADA_S := 0.22
## Nota repetida sem toque novo percebido. A corda que so ressoa cai sem parar; a nota
## tocada pode comecar mais fraca, mas se mantem. Cair mais que isto, em dB por segundo,
## e so resto. A queda e medida nesta parte final do som, com pelo menos o minimo.
const RESTO_CAI_DB_POR_S := 20.0
const RESTO_OLHA_S := 0.2
const RESTO_OLHA_MINIMO_S := 0.15
## Mesmo com toque novo percebido, se o volume nao sobe isto e cai mais que isto desde o
## toque, foi a corda ressoando que pareceu um toque.
const TOQUE_SOBE_DB := 3.0
const TOQUE_CAI_DB_POR_S := 25.0
## O volume que sobe isto num instante e arcada nova, mesmo que o som logo caia: a corda
## que so ressoa oscila menos, ate uns 8 dB.
const ARCADA_SOBE_DB := 10.0
const ARCADA_SOBE_S := 0.15
## Depois de uma troca de arco a ate PERTO_S da linha, o volume que fica SEGURA_S sem cair CAI_DB
## tambem e arcada nova. A corda que so ressoa cai mais que isso nesse tempo.
const ARCADA_SEGURA_S := 0.1
const ARCADA_CAI_DB := 3.0
const ARCADA_PERTO_S := 0.05
## Som abaixo disto e o microfone mandando zero, e nao uma sala quieta. Ate BORDA_S do corte, o
## volume ainda e meio som, meio zero. Corte mais curto que ENGASGO_S pode ser so o microfone.
const SILENCIO_TOTAL_DB := -95.0
const CORTE_BORDA_S := 0.03
const ENGASGO_S := 0.25
## O engasgo em cima da linha esconde a troca de arco. O volume que segue parado logo depois dele, sem
## cair CAI_DB em SEGURA_S, e do arco: a corda que so ressoa cai mais.
const ENGASGO_SEGURA_S := 0.06
const ENGASGO_CAI_DB := 1.0
## Mais tempo que isto sem som nenhum, no meio do violino, e o microfone parado: a pessoa pode estar
## tocando. A nota espera ate o maximo, e quem ja soava na volta aparece ate VOLTA_S depois dela.
const PARADO_S := 0.1
const PARADO_NO_MAXIMO_S := 1.0
const PARADO_VOLTA_S := 0.08
## O microfone que corta o ruido tambem manda zero, mas so depois de o som cair mais que isto.
const PARADO_CAI_DB := 6.0
## Quanto o som do violino cai no maximo sozinho, em dB por segundo.
const VIVO_CAI_DB_POR_S := 150.0
## Tempo sem ouvir a nota que conta como soltar. A troca do arco e mais curta, mas a
## musica tambem esconde a nota por instantes.
const NOTA_SOLTA_S := 0.3
## Parte da nota que a pessoa precisa segurar, ate a trava. Baixa, pelo mesmo motivo.
const NOTA_SEGURA_PARTE := 0.6
## A musica que volta pelo microfone pode ter ate esta parte da forca do violino. Acima, o jogo
## pede o fone, ou a caixa mais baixa. Veio de som gerado no computador.
const MUSICA_NO_MICROFONE_ATE := 0.25
## Volume da musica enquanto a pessoa toca. Alta, ela entra no microfone. O tema do menu usa o mesmo, e sai uns 3 dB
## mais baixo que elas: ele tem dois canais, e o som delas, de um canal so, sai inteiro nos dois lados.
const MUSICA_DB := -12.0
## Atraso usado enquanto ninguem mediu o deste computador, alem da saida de som.
const ATRASO_SEM_MEDIR_S := 0.03

## Medida do atraso tocando junto. A nota da corda solta precisa subir isto em volume,
const JUNTO_SOBE_DB := 2.5
## em pelo menos tantas das oito batidas,
const JUNTO_MINIMO_DE_NOTAS := 5
## e as notas nao podem se espalhar mais que isto. Acima, a pessoa esta fora do ritmo.
const JUNTO_ESPALHA_S := 0.07
## Som tao certo assim enquanto a pessoa so escuta e a batida entrando no microfone.
const JUNTO_BATIDA_ESPALHA_S := 0.02
## O ouvido do jogo marca a nota este tempo depois do comeco dela.
const JUNTO_DEMORA_S := 0.045
