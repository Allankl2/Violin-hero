extends RefCounted
## Todas as margens do jogo ficam neste arquivo, para mudar num lugar so.
##
## PROVISORIO: os valores abaixo sairam de som gerado e de gravacoes.
## Eles mudam depois do teste com um violino de verdade perto do microfone.

# --- Notas que o jogo aceita ouvir ---
## Mais grave que o Sol solto (196 Hz), para achar corda muito frouxa.
const FREQ_MINIMA_HZ := 155.0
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
## Quanto a nota pode escorregar sem virar a nota vizinha (100 = meio tom).
const SEGURA_A_NOTA_CENTS := 65.0

# --- Perceber um novo toque do arco na mesma nota ---
## Quanto a onda precisa se desmanchar para contar como arco novo. Menor = percebe
## mais arcos, e tambem mais alarmes falsos.
const ARCO_NOVO_PONTOS := 2.5
## Peso da queda de volume na conta acima, por dB.
const ARCO_NOVO_PESO_DO_VOLUME := 0.15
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
## Mais longe que isto da corda pedida, o jogo nao manda girar nada: pode ser outra
## corda, e apertar demais arrebenta.
const AFINADOR_LONGE_CENTS := 350.0

# --- Tocar a musica ---
## Desafinar ate aqui ainda e nota certa. Um iniciante erra mais que um afinador.
const NOTA_CERTA_CENTS := 35.0
## Dai ate aqui e a nota certa, saindo aguda ou grave. Mais que isto e outra nota.
const NOTA_VIZINHA_CENTS := 80.0
## Quanto antes e depois da linha a nota ainda vale.
const NOTA_ANTES_S := 0.2
const NOTA_DEPOIS_S := 0.35
## Tempo ouvindo a nota afinada para valer como certa.
const NOTA_CONFIRMA_S := 0.06
## Tempo ouvindo a nota desafinada para dizer que saiu aguda ou grave. Mais longo, para
## a pessoa ajustar o dedo.
const NOTA_DESAFINADA_S := 0.22
## Tempo sem ouvir a nota que conta como soltar. A troca do arco e mais curta, mas a
## musica tambem esconde a nota por instantes.
const NOTA_SOLTA_S := 0.3
## Parte da nota que a pessoa precisa segurar, ate a trava. Baixa, pelo mesmo motivo.
const NOTA_SEGURA_PARTE := 0.6
## Volume da musica enquanto a pessoa toca. Alta, ela entra no microfone.
const MUSICA_DB := -12.0
## Atraso usado enquanto ninguem mediu o deste computador, alem da saida de som.
const ATRASO_SEM_MEDIR_S := 0.03
