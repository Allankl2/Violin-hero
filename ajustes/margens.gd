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
## Com 40, o teste passava sem ninguem girar: a beliscada varia sozinha.
## PARTIDA do design, para medir com violino. O "baixe ate" da tela acompanha.
const AFINADOR_TESTE_CENTS := 60.0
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

# --- Afinador: qual corda soa, e se ela anda ---
# Nos comentarios daqui ate "Tocar a musica" os nomes vem sem o comeco: PROVA_S e AFINADOR_PROVA_S. TIQUINHO e
# um estado de afinador/afinador.gd. SUBA, CERTA, MUITO_GRAVE e PARE_AQUI sao passos de afinador/corda_quase_solta.gd.
## A leitura pode errar isto. Na beirada, a duvida ganha: nao manda girar.
const AFINADOR_ERRO_CENTS := 2.0
## Para voltar atras de um limite, o som passa isto dele. Senao a tela treme na beirada.
const AFINADOR_FOLGA_CENTS := 10.0
## Salto maior que isto e outro som, mesmo depois de um silencio: tudo que ja se sabia cai.
const AFINADOR_OUTRO_SOM_CENTS := 200.0
## A prova do TIQUINHO: o numero anda PROVA_CENTS para o lado mandado. PROVA_S sem andar
## PAROU_CENTS: nao e a corda daquela cravelha.
const AFINADOR_PROVA_S := 4.0
const AFINADOR_PROVA_CENTS := 40.0
## Menos tempo sem o numero andar, somando as vezes, se a cravelha ja foi trocada ou se a escolhida ja
## soou perto do tom: pode ser so a de baixo tocando.
const AFINADOR_SUSPEITA_S := 2.0
## Enter com a pergunta em espera vale para o ultimo som. Som mais longe que isto dele, nao.
const AFINADOR_ESPERA_CENTS := 100.0
## A corda de baixo so conta como outro som se o numero muda pelo menos isto.
const AFINADOR_DIFERENTE_CENTS := 50.0
## O arco pulou de corda sem parar o som: a tela so volta a mandar girar com um som firme por isto.
## Encostar na vizinha e voltar sao dois pulos. Do terceiro em diante, o arco esta nas duas.
const AFINADOR_FIRME_S := 1.5
const AFINADOR_PULOS_DE_DUAS := 3
const AFINADOR_VOLTOU_FIRME_S := 1.0
## Silencio mais curto que isto, na troca de corda, ainda e pulo.
const AFINADOR_PULO_CALADO_S := 1.5
## Se quem anda parece ser a corda errada, o som firme que a tela pede dobra a cada vez, ate isto.
const AFINADOR_FIRME_NO_MAXIMO_S := 6.0
## Um som que andou menos que isto, com a tela mandando girar por GIRANDO_S, e de corda parada.
const AFINADOR_PARADA_CENTS := 25.0
const AFINADOR_GIRANDO_S := 1.0
## Soando menos que esta parte do tempo, e o arco que encosta na do lado, e nao a pessoa tocando ela.
const AFINADOR_ENCOSTA_PARTE := 0.2
## Ate aqui acima do tom da de baixo, o som ainda pode ser o dela, ja apertada um pouco.
const AFINADOR_PERTO_DA_DE_BAIXO_CENTS := 250.0
## Som perto do da de baixo, depois de ouvir a escolhida, e da de baixo. Firme por isto, pode ser a
## escolhida, que escorregou: so tocando a de baixo para saber.
const AFINADOR_ESCORREGOU_S := 8.0
## Mais que isto acima do tom da de baixo, por PERTO_FIRME_S, o som e da escolhida.
const AFINADOR_LONGE_DA_DE_BAIXO_CENTS := 150.0
const AFINADOR_PERTO_FIRME_S := 0.3
## So pergunta se e a escolhida depois de ouvir o som da de baixo por isto, sem ouvir a escolhida.
const AFINADOR_PERGUNTA_DEPOIS_S := 4.0
## O toque que vem depois de um silencio destes e outra beliscada.
const AFINADOR_CALOU_S := 0.2
## Com a corda ainda soando, a beliscada e o som que sobe isto de repente: mais forte que tudo o que
## soou de FORTE_DE_S a FORTE_ATE_S atras. O arco que troca de lado volta com a mesma forca.
const AFINADOR_BELISCOU_DB := 6.0
const AFINADOR_FORTE_DE_S := 0.3
const AFINADOR_FORTE_ATE_S := 0.08
## Quem toca a de baixo com o arco, sem parar: cada tanto disto vale uma beliscada. O arco segura a forca, e
## a corda beliscada perde SEGURA_DB antes disto. Por isso uma beliscada comprida segue sendo uma so.
const AFINADOR_ARCO_CONTA_S := 3.0
const AFINADOR_SEGURA_DB := 8.0
## Antes disto a pessoa ainda nao leu que e para beliscar a de baixo. A que vem em cima da corda soando so
## conta depois, e nao faz par com uma de antes.
const AFINADOR_LEU_S := 1.0
## Quem demora a ler segue beliscando a dela, que e igual a guardada. So depois disto ela acusa a cravelha.
const AFINADOR_IGUAL_CONTA_DEPOIS_S := 4.0
## Pulo de uma oitava sem parar o som e erro de leitura. Se ficar assim, passa a valer.
const AFINADOR_OITAVA_FOLGA_CENTS := 40.0
const AFINADOR_OITAVA_S := 1.0
## Girando a corda certa, o numero anda pelo menos isto, para o lado mandado, neste tempo. O som
## de uma corda parada balanca: por isso conta o valor do meio de MEIO_S, e so um lado.
const AFINADOR_PAROU_S := 6.0
## Longe do tom, a corda que ainda nao provou que anda tem menos tempo: a cravelha na mao pode
## ser de outra, e cada segundo a mais aperta ela. Provar e andar PROVA_CENTS no mesmo som.
const AFINADOR_PAROU_SEM_PROVA_S := 4.0
const AFINADOR_PAROU_CENTS := 10.0
const AFINADOR_ESCORREGOU_PROVA_S := 2.5
const AFINADOR_MEIO_S := 1.0
const AFINADOR_TOQUE_CURTO_S := 0.6
## A cravelha que escorrega e volta a subir ainda nao passou de onde estava, mas anda isto.
const AFINADOR_VOLTOU_A_ANDAR_CENTS := 50.0
## Um microfone que para leva este tempo para ser notado, sem leitura nenhuma. A pessoa seguiu girando.
const AFINADOR_SEM_LEITURA_NO_MAXIMO_S := 1.5

# --- Afinador: o que conta como corda soando ---
## O afinador olha as leituras deste tempo para decidir se ouve uma corda.
const AFINADOR_JANELA_S := 0.5
## O numero mostra o valor do meio das leituras mais novas.
const AFINADOR_SUAVIZA_S := 0.35
## Uma corda fica parada na mesma altura. Voz e musica passeiam: por isso so conta como
## corda o som que fica junto, dentro desta faixa, em boa parte do que foi ouvido.
const AFINADOR_JUNTAS_CENTS := 30.0
const AFINADOR_JUNTAS_S := 0.25
const AFINADOR_PARTE_PARA_COMECAR := 0.5
## Depois de comecar, aceita mais som misturado, para nao largar a corda a toa.
const AFINADOR_PARTE_PARA_SEGUIR := 0.4
const AFINADOR_JUNTAS_SEGUINDO_CENTS := 45.0
## Quem gira a cravelha tocando muda a altura depressa: vale se o som so anda isto na janela.
const AFINADOR_GIRANDO_CENTS := 250.0
## De uma leitura para a seguinte, quem gira anda menos que isto.
const AFINADOR_DEGRAU_CENTS := 40.0
## Leituras ate esta distancia das que estao juntas entram no valor do meio.
const AFINADOR_VIZINHAS_CENTS := 50.0
## So manda girar depois deste tempo de som, que da para perceber duas cordas juntas.
const AFINADOR_GIRA_DEPOIS_S := 0.45
## Depois deste silencio, volta a esperar.
const AFINADOR_ESQUECE_S := 0.5

# --- Afinador: a corda quase solta ---
## De 9 a 13 semitons abaixo do tom.
const AFINADOR_SOLTA_FAIXA_DE := -1300.0
const AFINADOR_SOLTA_FAIXA_ATE := -900.0
## Tantas em MUITO_GRAVE levam ao passo 1.
const AFINADOR_SOLTA_BELISCADAS := 3
## Subir isto recomeca o tempo do SUBA e do CERTA.
const AFINADOR_SOLTA_AVANCO_CENTS := 10.0
## O numero subiu isto: a pessoa pode testar de novo. Em PARE_AQUI, traz o convite de volta.
const AFINADOR_SOLTA_SUBIU_CENTS := 40.0
## No teste a corda desce: vale o som desta faixa, a ate PULO_CENTS da beliscada anterior. O resto e outra
## corda, e nao conta. Um som comprido so conta outra vez depois de TESTE_DE_NOVO_S.
const AFINADOR_SOLTA_TESTE_DE := -1500.0
const AFINADOR_SOLTA_TESTE_ATE := -850.0
const AFINADOR_SOLTA_PULO_CENTS := 150.0
const AFINADOR_SOLTA_TESTE_DE_NOVO_S := 3.0
## De uma leitura para a outra, mais que isto e outro som, mesmo sem silencio no meio.
const AFINADOR_SOLTA_SALTO_CENTS := 50.0
## A cravelha escorregou: em PARE_AQUI, a subida passa a contar dali.
const AFINADOR_SOLTA_DESCEU_CENTS := 50.0
## Uma beliscada mal lida nao prova que o numero andou: vale o meio das ultimas OUVE. Um som comprido
## conta outra vez a cada DE_NOVO_S. Se so uma subiu, o SUBA espera a seguinte por mais ESPERA_S.
const AFINADOR_SOLTA_OUVE := 3
const AFINADOR_SOLTA_DE_NOVO_S := 1.0
const AFINADOR_SOLTA_ESPERA_S := 3.0
## A beliscada comeca mais aguda. O som dela so vale depois disto.
const AFINADOR_SOLTA_COMECO_S := 0.1
## E o valor dela, depois de soar isto.
const AFINADOR_SOLTA_VALOR_S := 0.3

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

# --- A forca do violino, para o aviso da musica alta ---
## So violino, por este tempo ao todo, para guardar a forca dele.
const VIOLINO_OUVIU_BASTANTE_S := 2.0
## A forca guardada e o volume que esta parte do som nao passa.
const VIOLINO_FORCA := 0.8
## Quem toca umas notas bem fortes e o resto bem fraco guardava so a forca das fortes, e a musica tapava
## as fracas sem aviso. Esta parte das notas e mais fraca que a nota fraca; a forca guardada passa dela no
## maximo isto. Uma diferenca comum entre as notas fica abaixo.
const VIOLINO_NOTAS_MAIS_FRACAS := 0.3
const VIOLINO_FORTE_ACIMA_DA_FRACA_DB := 6.0
## Com menos leituras que isto a nota mal soou, e com menos notas nao da para saber qual e a fraca.
const VIOLINO_LEITURAS_DA_NOTA := 6
const VIOLINO_NOTAS_PARA_COMPARAR := 5
## Uma nota firme por este tempo, com o aviso na tela, e o violino. Fala muda de nota antes.
const VIOLINO_NOTA_FIRME_S := 1.0
## O violino soa mais alto que a musica no microfone, contando o quanto ela sobe e desce.
const VIOLINO_ACIMA_DA_MUSICA_DB := 6.0
