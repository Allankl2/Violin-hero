# Violin Hero: GDD

Cópia do GDD oficial, de 24/12/2026.

Violin Hero é um jogo de computador em que a pessoa toca um violino de verdade e acerta as notas que correm na partitura. Se erra demais, a plateia pega.

## O que falta decidir

1. **Jogar sem fone:** o preparo do som usa o fone. Falta dizer como fica para quem não tem.

A tela de tocar já está no jogo, com a Estrelinha. Falta o teste com violino de verdade no Windows, que ajuda a definir as margens de acerto. Tela nova só vira código depois de aprovada.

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
3. A partitura corre até uma linha fixa. Quando a nota chega na linha, é hora de tocar.
4. O rastro da nota mostra até quando segurar o som.
5. O jogo ouve e avisa na hora: acertou, agudo, grave, soltou cedo ou errou.
6. Quem criou a música assiste de um trono e reage. A plateia chega mais perto a cada erro.
7. No fim aparecem a porcentagem e os botões para tocar de novo ou voltar ao menu.

**Decidido:** ninguém precisa mexer no computador durante a música, e tudo se lê de longe. Cada nota mostra o número do dedo ou o nome da nota, à escolha da pessoa. Antes da primeira música, o jogo pergunta isso e o susto, uma vez só. Toda música conta 1, 2, 3, 4 antes da primeira nota.

**Decidido:** a tecla Esc pausa, e a pessoa escolhe continuar, começar de novo ou ir ao menu. Ao continuar, o jogo conta 3, 2, 1 e volta no começo da nota interrompida, que vale outra vez. O microfone que cai durante a pausa só é avisado depois de Continuar.

**Decidido:** nota rápida errada fica cinza à esquerda da linha, com o símbolo do erro, longe da próxima nota.

## Acerto e pontos

| O que aconteceu | Pontos da nota | Sequência | Barra da plateia | Situação |
| --- | --- | --- | --- | --- |
| Acertou | Inteiros | Sobe | +4 | Decidido |
| Saiu agudo ou grave | Metade | Continua | Não muda | Decidido |
| Soltou cedo | Metade | Continua | Não muda | Decidido |
| Errou | Zero | Volta a zero | -6 | Decidido |
| Tocou na pausa | Só avisa | Não muda | Não muda | Decidido |
| Soltou tarde | Inteiros | Sobe | +4 | Sugestão |
| Não tocou a nota | Zero | Volta a zero | -6 | Sugestão |

**Sugestão**

- Cada nota certa vale 50 pontos.
- O multiplicador é x2 com 10 certas seguidas, x3 com 20 e x4 com 30.

**Decidido:** a porcentagem final é a soma das notas dividida pelo total da música. Certa vale 1, aguda, grave ou solta cedo vale meia, e errada ou não tocada vale zero. Só dá 100% com todas certas.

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
| Completo | Chega até bem perto | Quem está no trono engole a pessoa. A tela fica preta, com mancha de sangue e a porcentagem |
| Leve | Chega perto, sem encostar | O palco esvazia, a cortina fecha e aparece a porcentagem |
| Sem susto | Fica sempre longe | Igual ao leve |

**Sugestão:** a tela de escolha já vem com o susto completo marcado.

A regra só foi testada em conta, com erros ao acaso. Quem acerta metade das notas perde em 9% das vezes na Estrelinha, 32% na Ode à Alegria e 2% no Frère Jacques. Com a regra antiga, em que a barra parava em 10, eram 7%, 27% e 1%.

## Afinador

**Decidido**

- Entra na primeira versão.
- Abre perguntando qual corda afinar. Dá para trocar a qualquer hora, e nada passa sozinho para a próxima.
- Mostra sempre a frequência que está ouvindo, de perto ou de longe, ao lado da certa: Sol 196 Hz, Ré 293,7 Hz, Lá 440 Hz e Mi 659,3 Hz.
- Diz se aumenta ou diminui, quanto falta em Hz, e onde girar: a cravelha a mais de 1 semitom, o microafinador a menos.
- O fantasminha anda até o "certo". Com as quatro cordas certas, Enter chama o violinista.

**Sugestão**

- O jogo não manda girar quando o som bate com outra corda, quando duas cordas soam juntas, quando não há som ou quando o número não anda 10 centésimos de semitom em 6 s mandando girar. A mais de 1 semitom, são 4 s até a corda provar que anda, com 40 centésimos. A mais de 6 semitons ele manda girar só um tiquinho: se o número andar 40 centésimos, é ela; se em 4 s não andar 10, diz "Parou". No tom da corda de baixo, diz que parece ela. Depois de 4 s desse som, sem ouvir a escolhida, pede para sentir com o dedo qual das duas é a mais mole, e Enter só abre essa prova. Se a escolhida já soou, som até 2,5 semitons do tom da de baixo, sem ser bem nele, é da de baixo, a não ser que fique firme por 8 s: aí confere com ela. Quando o número passa da corda de baixo, ele também para e confere: pede para beliscar ela. Quem veio da pergunta do dedo confere mais cedo, a 75 centésimos do tom dela, e não a 100. Duas beliscadas seguidas com outro som, perto do tom dela, provam que a corda é outra. Três iguais provam que era nela que a pessoa mexia: a tela diz para voltar aquela cravelha, e só recomeça quando o som cai 40 centésimos. Dali em diante, som acima da corda de baixo volta direto para essa conferência, e o tiquinho para em 2 s sem o número andar, até ela responder diferente. O tiquinho também é de 2 s quando a escolhida já tinha soado perto do tom. Quando o arco pula de corda, com até 1,5 s de silêncio no meio, ele espera 1,5 s de um som firme para mandar girar de novo, e do terceiro pulo em diante diz "Duas cordas". Diz isso também quando o som que anda veio de perto da corda de baixo e o outro está parado, a não ser que o outro soe menos de um quinto do tempo, que é só o arco encostando: aí pede 3 s de um som só, e depois 6. De 9 a 13 semitons abaixo, pode ser a corda quase solta ou a já certa lida uma oitava abaixo: nem Enter libera, e ele pede para beliscar. Três beliscadas ali levam a "Na dúvida", em passos: a pessoa sente com o dedo se a corda é a mais mole, põe a mão na cravelha acesa, e só depois de responder aos dois a tela manda girar, até a primeira parada. Isso dura 5 s, com ou sem som, e recomeça a cada 10 centésimos que o número sobe. Se ele não sobe, a tela para e pede para conferir a cravelha. A segunda tentativa são 3 s, e aí para de vez: ir a outra corda e voltar não zera, só o número subir 40 centésimos ou abrir o Afinador de novo. Tentativa em que ele subiu 40 centésimos não conta. O som também pode bater com uma corda grave que não é a do lado: a pergunta e a prova são as mesmas, e ele confere uma vez com cada corda pela qual o número passar. Mandar apertar tem um teto de 8 s sem a corda andar, que o salto de um som para outro não zera. Em toques curtos, com silêncio no meio, ele compara o começo de um toque com o do outro. Encostar na do lado não apaga o "Parou" nem o avanço da corda: na volta, a conta segue. Corda apertada demais arrebenta.
- Aberto pelo menu, o afinador volta ao menu. Aberto antes de uma música, segue para ela.

**Em aberto:** a margem que conta como afinado, e a posição das cravelhas, que falta comparar com um violino de verdade.

## Músicas e som

A primeira versão tem três músicas de iniciante, já escolhidas.

| Música | Quem ouve do trono | Batidas por minuto | Notas | Cordas | Som |
| --- | --- | --- | --- | --- | --- |
| Brilha, Brilha, Estrelinha | Jane Taylor, autora da letra | 70 | 42 | Lá e Mi | Aprovado |
| Ode à Alegria | Beethoven | 90 | 62 | Sol, Ré e Lá | Pronto |
| Frère Jacques | Frei Jacques, da letra | 80 | 32 | Sol, Ré e Lá | Pronto |

**Decidido:** piano e violino juntos, com um toque leve de terror. A melodia continua fácil de reconhecer.

**Sugestão**

- O violino da melodia fica numa faixa separada, desligada enquanto a pessoa toca. Senão o jogo ouviria a si mesmo.
- A dificuldade vem da música e da margem de acerto, sem mudar o jeito de ler a partitura.
- Depois destas, viriam Na Gruta do Rei da Montanha, de Grieg (média), e a Primavera, de Vivaldi (difícil).

**Em aberto:** os efeitos sonoros do bote, da cortina, do acerto, do erro e do clique do menu estão prontos, falta o dono do jogo ouvir e aprovar. Os que tocam durante a música não podem confundir o microfone.

As melodias estão em domínio público no Brasil. O acompanhamento foi feito para o jogo, com sons de licença livre que pede crédito.

## Telas

As 43 telas foram aprovadas em 24/12/2026, antes de o jogo passar para o computador. O desenho, as cores e as regras continuam valendo.

**Decidido:** as telas de computador também foram aprovadas em 24/12/2026. São a escolha da música, Opções, a pausa, o bote, o fim da música, os avisos do afinador e o preparo do som.

**Leitura do PO:** a aprovação inclui o aviso de jogo sem microfone, mostrado junto com o preparo do som. Sem microfone, a música para e nada conta como erro. O aviso diz o motivo quando dá para saber: sem permissão, ocupado ou padrão do Windows que não abriu. No Windows, o microfone fica aberto de uma tela para a outra até o jogo fechar, sem ninguém ouvir o som, porque fechado ele poderia prender o jogo.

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

| O que muda | Nas telas de hoje | No computador |
| --- | --- | --- |
| Formato | 844 x 390, bem largo | 16:9. Numa tela de 1920 x 1080, sobram 193 pontos de altura, usados para aumentar a partitura e a plateia |
| Controle | Toque | Mouse e teclado, com o botão escolhido em destaque |
| Microfone | O do celular | A pessoa escolhe qual usar |
| Fone | Opcional | Recomendado, porque a música não vaza para o microfone |
| Animação | Pensada para celular simples | Medir num computador comum |

**Faltam desenhar**

- Permitir e escolher o microfone, com volume.
- Ouvir a música antes de tocar.

## Personagens e visual

**Decidido**

- **Violinista:** rosto branco, cartola e sobretudo. Aparece no menu e no fim do afinador.
- **Fantasminha:** é o mascote. Aparece no afinador e na música completa, nunca no menu.
- **No trono:** Jane Taylor, Beethoven ou o frei Jacques, com três caras: ouvindo, gostou e não gostou.
- **Plateia:** só cabeças de máscara, sem mãos.
- **Cores:** preto, cinza e marfim. Só têm cor as cordas, o vermelho do perigo e detalhes do violinista.
- **Cordas:** cada uma tem cor e forma própria. Sol é quadrado, Ré é hexágono, Lá é círculo e Mi é losango.

## O que o computador precisa ouvir

O teste com violino de verdade ainda não foi feito. O reconhecimento da nota já existe no Godot, mas só foi medido com som gerado e com violino gravado. A nota repetida ainda é o ponto mais fraco.

- **A nota certa:** uma por vez. As três músicas vão do Lá grave (220 Hz) ao Fá sustenido agudo (740 Hz), e o afinador ouve desde 95 Hz, para achar corda muito frouxa.
- **A mesma nota repetida:** a Estrelinha repete quase tudo em pares. O jogo precisa perceber cada novo toque do arco.
- **O violino, e não a música:** na página de teste, antes do Godot, com o acompanhamento a um quarto da força do violino, o jogo reconheceu de 86% a 98%. Com a metade, só de 24% a 57%.
- **Sem atraso:** cada computador demora um tempo para ouvir. O jogo mede esse atraso e desconta. Fone sem fio pode aumentar a demora.

**Decidido:** antes da primeira música, o jogo mede o atraso sozinho. A pessoa encosta o fone no microfone uma vez, e o jogo toca bipes e escuta quanto demoram. Quem usa caixa de som mede do mesmo jeito, com ela no lugar de sempre e mais baixa que o violino. Trocou de fone, caixa ou microfone: ele mede de novo. Depois vêm 4 notas de aquecimento, que não contam pontos. Dá para medir de novo em Opções.

**Decidido:** se a corda Lá que começa a música está desafinada, a tela diz o que ouviu e leva ao Afinador, sem medir de novo na volta. Se o microfone cai nos bipes, o jogo diz o motivo; se troca, diz qual ouve agora. Nos dois, os bipes só recomeçam quando a pessoa pede.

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
| O computador não ouvir bem com a música tocando | Só há teste simulado, e o volume pesa muito | Testar com violino de verdade no Windows, com e sem fone |
| O reconhecimento da nota não funcionar tão bem no Godot | Já funciona com som gerado, mas ainda falha com violino gravado | Provar com violino de verdade no Windows |
| Terror num jogo que pode atrair crianças | O [guia de classificação de 2025](https://www.gov.br/mj/pt-br/assuntos/seus-direitos/classificacao-1/classind-audio-visual-2025-vs-10-nova-faixa.pdf) trata presença de sangue na faixa de 12 anos e medo leve na de 10. A [lei de proteção de crianças na internet](https://planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm) também alcança jogos que elas provavelmente acessem | Definir a idade do público e fazer a classificação antes de publicar. A mancha de sangue pode sair, se for preciso |
| Luzes que piscam | A regra das telas é nada piscar, com no máximo 3 trocas por segundo | Conferir em cada animação |
| Pouco tempo para ler a nota | A pessoa vê 3,3 segundos à frente na Estrelinha, 2,0 no Frère Jacques e 1,7 na Ode | Testar com iniciante |
| Animação pesada | O desenho original tem peças demais para rodar direto | Usar imagens prontas e dar prioridade ao som |

Sobre a lei, isto é um alerta, não uma conclusão jurídica. Fontes consultadas em 24/12/2026.
