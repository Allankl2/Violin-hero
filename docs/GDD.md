# Violin Hero: GDD

Cópia do GDD oficial, de 31/12/2026.

Violin Hero é um jogo de computador em que a pessoa toca um violino de verdade e acerta as notas que vêm pela esteira, com a partitura embaixo. Se erra demais, a plateia pega.

## O que falta decidir

1. **Margens de afinação e de tempo:** quanto a pessoa pode desafinar ou se adiantar e ainda acertar.
2. **Idade mínima do público.**

A tela de tocar já funciona com as três músicas: Estrelinha, Frère Jacques e Ode à Alegria. Desde 31/12/2026, ela é uma esteira de quatro cordas num teatro, com a partitura embaixo. Em 24/12/2026, ainda na tela antiga, a Estrelinha foi tocada com violino de verdade no Windows, e o jogo acertou. As margens de afinação e de tempo seguem em aberto. Tela nova só vira código depois de aprovada.

Neste documento, **Decidido** é o que o dono do jogo disse ou aprovou. **Sugestão** é proposta da equipe e pode mudar. **Em aberto** ainda não tem resposta.

## A ideia

**Decidido**

- É um jogo de ritmo tocado com um violino de verdade perto do microfone.
- É um programa instalado no computador, feito em Godot. Não roda no navegador.
- Serve para todos os níveis e começa pelo iniciante. Vai ter música fácil e música difícil.
- Tem clima de terror: quem toca mal é pego.

**Sugestão:** usar o Godot 4.7, que a equipe já usa, e começar pelo Windows.

**Em aberto:** a idade mínima do público.

## Como se joga

1. A pessoa afina as quatro cordas no afinador do jogo.
2. Escolhe a música.
3. As notas vêm pela esteira, cada uma na pista da corda dela, até uma linha fixa. Quando a nota chega na linha, é hora de tocar.
4. O rastro da nota mostra até quando segurar o som.
5. O jogo ouve e avisa na hora: acertou, agudo, grave, soltou cedo ou errou.
6. Quem criou a música assiste de um trono e reage. A plateia chega mais perto a cada erro.
7. No fim aparecem a porcentagem e os botões para tocar de novo ou voltar ao menu.

**Decidido:** ninguém precisa mexer no computador durante a música, e tudo se lê de longe. Cada nota mostra o número do dedo ou o nome da nota, à escolha da pessoa. Antes da primeira música, o jogo pergunta isso e o susto, uma vez só. Toda música conta 1, 2, 3, 4 antes da primeira nota.

**Decidido:** a tecla Esc pausa, e a pessoa escolhe continuar, começar de novo ou ir ao menu. Ao continuar, o jogo conta 3, 2, 1 e volta no começo da nota interrompida, que vale outra vez. O microfone que cai durante a pausa só é avisado depois de Continuar.

**Decidido:** nota rápida que falha fica cinza e entra no aviso, embaixo da linha, com o símbolo do que aconteceu. A próxima nota passa na frente.

## Acerto e pontos

| O que aconteceu | Pontos da nota | Sequência | Barra da plateia | Situação |
| --- | --- | --- | --- | --- |
| Acertou | Inteiros | Sobe | +4 | Decidido |
| Saiu agudo ou grave | Metade | Continua | Não muda | Decidido |
| Soltou cedo | Metade | Continua | Não muda | Decidido |
| Errou | Zero | Volta a zero | -6 | Decidido |
| Tocou na pausa | Só avisa | Não muda | Não muda | Decidido, ainda fora do jogo |
| Soltou tarde | Inteiros | Sobe | +4 | Sugestão |
| Não tocou a nota | Zero | Volta a zero | -6 | Sugestão |

**Sugestão**

- Cada nota certa vale 50 pontos.
- O multiplicador é x2 com 10 certas seguidas, x3 com 20 e x4 com 30.

**Decidido:** a porcentagem final é a soma das notas dividida pelo total da música. Certa vale 1, aguda ou grave vale meia, e errada ou não tocada vale zero. Soltar cedo também vale meia, por decisão da equipe. Só dá 100% com todas certas.

**Em aberto**

- **Margem de afinação:** quanto a pessoa pode desafinar e ainda acertar. O teste com o violino responde.
- **Margem de tempo:** quanto antes ou depois da linha a nota ainda vale.

## Perder e susto

**Decidido**

- A barra da plateia vai de 0 a 100 e começa em 70.
- As 4 primeiras notas não descontam.
- Há uma última chance por música: na primeira vez que um erro zeraria a barra, ela fica parada no valor em que estava.
- Em zero, a pessoa perde. O que acontece depende do nível de susto.
- O susto se escolhe antes da primeira música e dá para trocar em Opções.
- No susto completo, a música corta quando o trono dá o bote. Nos outros dois, ela some aos poucos enquanto a cortina fecha.

| Nível de susto | Plateia | Quando perde |
| --- | --- | --- |
| Completo | Chega até bem perto e levanta | Quem está no trono engole a pessoa. A tela fica preta, com mancha de sangue e a porcentagem |
| Leve | Chega perto, sem encostar | O palco esvazia, a cortina fecha e aparece a porcentagem |
| Sem susto | Fica sempre longe | Igual ao leve |

**Sugestão:** a tela de escolha já vem com o susto completo marcado.

A regra só foi testada em conta, com erros ao acaso. Quem acerta metade das notas perde em 9% das vezes na Estrelinha, 32% na Ode à Alegria e 2% no Frère Jacques. Com a regra antiga, em que a barra parava em 10, eram 7%, 27% e 1%.

## Afinador

**Decidido**

- Entra na primeira versão.
- Abre perguntando qual corda afinar. Dá para trocar a qualquer hora, e nada passa sozinho para a próxima. O botão Pular saiu.
- Mostra sempre a frequência que está ouvindo, de perto ou de longe, ao lado da certa: Sol 196 Hz, Ré 293,7 Hz, Lá 440 Hz e Mi 659,3 Hz.
- Diz se aumenta ou diminui, quanto falta em Hz, e onde girar: a cravelha a mais de 1 semitom, o microafinador a menos.
- O fantasminha anda até o “certo”. Com as quatro cordas certas, Enter chama o violinista.
- Com a corda quase solta, se o número não sobe, a pessoa testa a cravelha afrouxando só um tiquinho. Se o número mudar, é a cravelha certa e dá para seguir. Se não mudar, para.
- Na Sol e na Ré, a pergunta do dedo é se a corda está “bem mais mole”, porque afinadas as duas têm quase a mesma firmeza.

**Sugestão**

- O jogo não manda girar na dúvida, porque corda apertada demais arrebenta. As regras estão no fim desta seção.
- Aberto pelo menu, o afinador volta ao menu. Aberto antes de uma música, segue para ela.

**Em aberto:** a margem que conta como afinado, e a posição das cravelhas, que falta comparar com um violino de verdade.

### Regras para não arrebentar a corda (Sugestão)

- **Quando não manda girar:** o som bate com outra corda, duas cordas soam juntas, não há som ou o número não anda 10 centésimos de semitom em 6 s mandando girar. A mais de 1 semitom, são 4 s até a corda provar que anda, com 40 centésimos.
- **A mais de 6 semitons:** ele manda girar só um tiquinho. Se o número andar 40 centésimos, é ela. Se em 4 s não andar 10, diz “Parou”.
- **No tom da corda de baixo:** diz que parece ela. Depois de 4 s desse som, sem ouvir a escolhida, pede para sentir com o dedo qual das duas é a mais mole (na Ré, se ela está “bem mais mole”), e Enter só abre essa prova.
- **Se a escolhida já soou:** som até 2,5 semitons do tom da de baixo, sem ser bem nele, é da de baixo, a não ser que fique firme por 8 s: aí confere com ela.
- **Quando o número passa da corda de baixo:** ele também para e confere, pedindo para beliscar ela. Quem veio da pergunta do dedo confere mais cedo, a 75 centésimos do tom dela, e não a 100.
- **O que as beliscadas provam:** duas seguidas com outro som, perto do tom dela, provam que a corda é outra, ou três para quem já beliscou uma igual. As iguais só contam depois de 4 s de tela. Três iguais provam que era nela que a pessoa mexia: a tela diz para voltar aquela cravelha, e só recomeça quando o som cai 40 centésimos. Dali em diante, som acima da corda de baixo volta direto para essa conferência, e o tiquinho para em 2 s sem o número andar, até ela responder diferente.
- **Tiquinho de 2 s:** vale também quando a escolhida já tinha soado perto do tom.
- **Quando o arco pula de corda, com até 1,5 s de silêncio no meio:** ele espera 1,5 s de um som firme para mandar girar de novo, e do terceiro pulo em diante diz “Duas cordas”. Diz isso também quando o som que anda veio de perto da corda de baixo e o outro está parado, a não ser que o outro soe menos de um quinto do tempo, que é só o arco encostando: aí pede 3 s de um som só, e depois 6.
- **De 9 a 13 semitons abaixo:** pode ser a corda quase solta ou a já certa lida uma oitava abaixo. Nem Enter libera, e ele pede para beliscar. Três beliscadas ali levam a “Na dúvida”, em passos: a pessoa sente com o dedo se a corda é a mais mole (na Sol e na Ré, se está “bem mais mole”), põe a mão na cravelha acesa, e só depois de responder aos dois a tela manda girar, até a primeira parada.
- **Tempo de girar em “Na dúvida”:** dura 5 s, com ou sem som, e recomeça a cada 10 centésimos que o número sobe. Se ele não sobe, a tela para e pede para conferir a cravelha. Enter abre então o teste da cravelha: em até 12 s, a pessoa afrouxa só um tiquinho e belisca, e a tela avisa: “O número não caiu? Pare”. Se duas beliscadas seguidas saírem a 60 centésimos ou mais de onde o número estava, é a cravelha certa, e a tela manda apertar de novo, até 8 s sem o número subir. Se ele não mudar no teste, ou não subir depois, a tela para de vez. O teste é um só: ir a outra corda e voltar não dá outro, só o número subir 40 centésimos ou abrir o Afinador de novo.
- **Corda grave que não é a do lado:** o som também pode bater com ela. A pergunta e a prova são as mesmas, e ele confere uma vez com cada corda pela qual o número passar.
- **Teto para mandar apertar:** 8 s sem a corda andar, que o salto de um som para outro não zera.
- **Toques curtos, com silêncio no meio:** ele compara o começo de um toque com o do outro. Encostar na do lado não apaga o “Parou” nem o avanço da corda: na volta, a conta segue.

## Músicas e som

A primeira versão tem três músicas de iniciante, já escolhidas.

| Música | Quem ouve do trono | Batidas por minuto | Notas | Cordas | Som |
| --- | --- | --- | --- | --- | --- |
| Brilha, Brilha, Estrelinha | Jane Taylor, autora da letra | 70 | 42 | Lá e Mi | Aprovado |
| Ode à Alegria | Beethoven | 90 | 62 | Sol, Ré e Lá | Pronto |
| Frère Jacques | Frei Jacques, da letra | 80 | 32 | Sol, Ré e Lá | Pronto |

**Decidido:** piano e violino juntos, com um toque leve de terror. A melodia continua fácil de reconhecer.

**Decidido:** a música do menu é o tema do jogo, Baile elétrico. É original, um electro swing sombrio com piano acelerado.

**Em aberto:** uma Estrelinha de teste nesse estilo espera o dono do jogo tocar e aprovar. Até lá, a atual continua no jogo.

**Sugestão**

- O violino da melodia fica numa faixa separada, desligada enquanto a pessoa toca. Senão o jogo ouviria a si mesmo.
- A dificuldade vem da música e da margem de acerto, sem mudar o jeito de ler as notas.
- Depois destas, viriam Na Gruta do Rei da Montanha, de Grieg (média), e a Primavera, de Vivaldi (difícil).

**Decidido:** os efeitos sonoros do bote, da cortina, do acerto e do erro estão aprovados. O clique do menu também já está no jogo. Os que tocam durante a música não podem confundir o microfone.

As melodias estão em domínio público no Brasil. O acompanhamento foi feito para o jogo, com sons de licença livre que pede crédito.

## Telas

As primeiras 43 telas foram aprovadas em 24/12/2026, antes de o jogo passar para o computador. O desenho, as cores e as regras continuam valendo, menos na tela de tocar, que mudou de desenho.

**Decidido:** as telas de computador também foram aprovadas em 24/12/2026. São a escolha da música, Opções, a pausa, o bote, o fim da música, os avisos do afinador e o preparo do som.

**Decidido:** a tela de escolher o microfone está aprovada e já está no jogo.

**Decidido:** a tela de tocar foi trocada. A nova, com a esteira no teatro, foi aprovada em 28/12/2026 e já está no jogo. Ela está descrita no fim desta seção.

**Decidido:** os avisos de microfone estão aprovados. Sem microfone, a música para e nada conta como erro. O aviso diz o motivo quando dá para saber: sem permissão, ocupado ou que não abriu. No Windows, o microfone fica aberto de uma tela para a outra até o jogo fechar, sem ninguém ouvir o som, porque fechado ele poderia prender o jogo.

```mermaid
flowchart LR
  M[Menu] --> E[Escolher música] --> N[Só na primeira vez: número ou nome, susto e preparo do som] --> T[Tocar]
  M --> A[Afinador]
  M --> O[Opções]
  T --> C[Música completa]
  T --> K[A cortina fecha: susto leve ou sem susto]
  T --> B[O trono engole: susto completo]
```

Os três fins mostram a porcentagem, o botão de tocar de novo e o Menu.

![Principais telas aprovadas](imagens/telas.png)

A figura é de 24/12/2026 e ainda mostra telas antigas, como a de tocar e a do afinador.

| Assunto | Como é no computador |
| --- | --- |
| Formato | 16:9, desenhado para 1920 x 1080. Em tela mais larga, o cenário passa para os lados |
| Controle | Mouse e teclado, com o botão escolhido em destaque |
| Microfone | A pessoa escolhe qual usar |
| Fone | Recomendado, porque a música não vaza para o microfone |
| Animação | Falta medir num computador comum |

**Faltam desenhar**

- Ouvir a música antes de tocar.

### A tela de tocar

**Decidido**

- **Cenário:** o teatro do jogo. Quem criou a música fica no trono, no fundo, entre dois candelabros. A plateia senta dos dois lados.
- **Esteira:** são quatro pistas, uma por corda: Sol, Ré, Lá e Mi, da esquerda para a direita. As notas vêm do fundo até uma linha fixa, na cor e na forma da corda. A pista da próxima nota fica acesa.
- **Nota:** a bola traz o número do dedo ou o nome da nota. Quando traz o nome, a linha diz “corda Sol”, “corda Ré” e assim por diante, para a nota não se confundir com a corda.
- **Rastro:** aparece em nota de 1 tempo ou mais e acaba um pouco antes da próxima.
- **Avisos:** saem embaixo da linha, na pista da corda. A nota certa pega fogo e ganha um visto. Dos avisos, só “Errou” é vermelho.
- **Partitura:** fica embaixo, com quatro compassos e o nome e o dedo de cada nota. Uma linha acompanha a música, e uma metade troca enquanto a pessoa lê a outra.
- **Painéis:** multiplicador, pontos e sequência à esquerda, e a barra da plateia à direita.
- **Plateia:** fica longe com a barra em 60 ou mais. Abaixo de 60, chega mais perto. Abaixo de 30, levanta e se inclina para a esteira. O nível de susto limita até onde ela vai. Ela nunca cobre a esteira, os painéis nem a partitura.
- **Contagem e aquecimento:** o 1, 2, 3, 4 aparece ao lado da esteira. No aquecimento, o painel da esquerda diz o que fazer, no lugar dos pontos.
- **Volta da pausa:** a nota interrompida espera na linha, e só o cenário escurece.

As regras, os pontos e o jeito de ouvir o violino são os mesmos da tela antiga.

**Em aberto:** se dá para ler o número da nota de longe, com o violino na mão. No teste da equipe, a 2 m, ele só se lê quando a nota já está perto da linha.

## Personagens e visual

**Decidido**

- **Violinista:** rosto branco, cartola e sobretudo. Aparece no menu e no fim do afinador.
- **Fantasminha:** é o mascote. Aparece no afinador, no preparo do som, na tela do microfone e na música completa, nunca no menu.
- **No trono:** Jane Taylor, Beethoven ou o frei Jacques, com quatro caras: ouvindo, gostou, não gostou e a do perigo, com os dentes à mostra.
- **Plateia:** trinta pessoas de máscara, de corpo inteiro, sentadas em cadeiras, quinze de cada lado. Ninguém estica a mão para o jogador.
- **Cores:** preto, cinza e marfim. Só têm cor as cordas, o vermelho do perigo e detalhes do violinista.
- **Cordas:** cada uma tem cor e forma própria. Sol é quadrado, Ré é hexágono, Lá é círculo e Mi é losango.

## O que o computador precisa ouvir

O jogo já acertou a Estrelinha tocada com violino de verdade no Windows. As medidas de acerto ainda vêm de som gerado e de violino gravado. A nota repetida ainda é o ponto mais fraco.

- **A nota certa:** uma por vez. As três músicas vão do Lá grave (220 Hz) ao Fá sustenido agudo (740 Hz), e o afinador ouve desde 95 Hz, para achar corda muito frouxa.
- **A mesma nota repetida:** a Estrelinha repete quase tudo em pares. O jogo precisa perceber cada novo toque do arco.
- **O violino, e não a música:** na página de teste, antes do Godot, com o acompanhamento a um quarto da força do violino, o jogo reconheceu de 86% a 98%. Com a metade, só de 24% a 57%.
- **Sem atraso:** cada computador demora um tempo para ouvir. O jogo mede esse atraso e desconta. Fone sem fio pode aumentar a demora.

**Decidido:** antes da primeira música, o jogo mede o atraso sozinho. A pessoa encosta o fone no microfone uma vez, e o jogo toca bipes e escuta quanto demoram. Quem usa caixa de som mede do mesmo jeito, com ela no lugar de sempre e mais baixa que o violino. Se o Windows mostra outro aparelho de som ou outro microfone, ele mede de novo. Outro fone na mesma entrada o jogo não percebe, e a pessoa mede de novo em Opções. Depois vêm 4 notas de aquecimento, que não contam pontos. Dá para medir de novo em Opções.

**Decidido:** dá para jogar sem fone, com caixa de som em volume baixo.

**Decidido:** se a corda Lá que começa a música está desafinada, a tela diz o que ouviu e leva ao Afinador, sem medir de novo na volta. Se o microfone cai nos bipes, o jogo diz o motivo; se passa a ouvir por outro, diz qual. Ainda não percebe quando o Windows muda o microfone padrão com os dois ligados. Quando ele cai ou troca, os bipes só recomeçam quando a pessoa pede.

**Decidido:** a música espera, sem contar erro, em dois casos. Um é o microfone ouvir a música com mais de um quarto da força do violino: o jogo mede isso na introdução e pede o fone, ou a caixa mais baixa. O outro é passarem as 4 primeiras notas sem nenhum som do violino. Nos dois, ela volta sozinha. O limite de um quarto veio de som gerado e ainda precisa do teste com violino, caixa e sala de verdade.

**Sugestão:** o som é analisado no próprio computador, sem gravar nem enviar nada.

**Em aberto:** o quarto dedo soa igual à próxima corda solta, então só pelo som o jogo não sabe a corda usada. As três músicas de agora não usam esse dedo.

## O que fica fora da primeira versão

**Decidido**

- Carreira com história.
- Versão para celular.

**Sugestão**

- Músicas médias e difíceis.
- Treino com a música mais devagar.
- Conta de usuário, ranking e jogo entre pessoas.
- Venda em loja.

## Riscos

| Risco | O que se sabe | O que fazer |
| --- | --- | --- |
| O computador não ouvir bem com a música tocando | Só a Estrelinha foi tocada com violino de verdade, e o volume pesa muito | Testar com violino de verdade no Windows, com e sem fone |
| O reconhecimento da nota não funcionar tão bem no Godot | Acertou a Estrelinha com violino de verdade, mas ainda falha com violino gravado | Seguir testando com violino de verdade no Windows |
| Terror num jogo que pode atrair crianças | O [guia de classificação de 2025](https://www.gov.br/mj/pt-br/assuntos/seus-direitos/classificacao-1/classind-audio-visual-2025-vs-10-nova-faixa.pdf) trata presença de sangue na faixa de 12 anos e medo leve na de 10. A [lei de proteção de crianças na internet](https://planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm) também alcança jogos que elas provavelmente acessem | Definir a idade do público e fazer a classificação antes de publicar. A mancha de sangue pode sair, se for preciso |
| Luzes que piscam | A regra das telas é nada piscar, com no máximo 3 trocas por segundo | Conferir em cada animação |
| Pouco tempo para ler a nota | A pessoa vê 3,1 segundos à frente na Estrelinha, 2,7 no Frère Jacques e 2,4 na Ode. De longe, o número só se lê perto da linha | Testar com iniciante, com o violino na mão |
| Animação pesada | O desenho original tem peças demais para rodar direto, e a plateia agora tem trinta pessoas | Usar imagens prontas e dar prioridade ao som. Se pesar, as duas fileiras de trás viram imagem parada |

Sobre a lei, isto é um alerta, não uma conclusão jurídica. Fontes consultadas em 24/12/2026.
