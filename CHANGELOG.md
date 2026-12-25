# Histórico de versões

Versão no formato `MAIOR.MENOR.CORREÇÃO`. A menor sobe a cada etapa do GDD. A correção sobe em ajustes dentro da etapa.

## [Sem versão ainda]

- GDD, tarefas da primeira versão e regras de trabalho.
- O jogo passa a ser um programa de computador em Godot, e não mais uma página no navegador.
- Projeto Godot que abre numa tela vazia, com testes que rodam com um comando.
- Menu com as peças do design aprovado, com mouse, setas e Enter.
- Escolha da música, com três cartazes, e a tela Música completa, com a porcentagem e Tocar de novo.
- Afinador das quatro cordas com o desenho aprovado, aberto pelo menu e ouvindo o microfone.
- Tela de tocar com a Estrelinha: partitura, notas julgadas pelo microfone, pontos, plateia e quem está no trono.
- Afinador: não pisca mais com música alta, e fala perto do microfone quase nunca conta como corda.
- Microfone: o escolhido fica guardado e volta sozinho quando é reconectado. Som que chega só no canal da direita também é ouvido, e o jogo tenta abrir de novo um microfone que não abriu.
- Microfone: percebe o arco novo na mesma nota sem confundir com as batidas da música.
- Tocar: nota repetida mais fraca vale como tocada, a corda que só ressoa conta menos vezes, e o rastro da nota sai do rolo como no desenho.
- Tocar: uma nota desafinada não estraga a seguinte, e nota repetida que ninguém tocou é erro.
- Tocar: o erro muda a cara de quem está no trono na hora, e a nota surge no rolo como no desenho.
- A última chance da plateia deixa a barra onde está, em vez de subir para 10.
- Opções: número ou nome na nota, três níveis de susto, e o microfone. Medir o atraso aparece, e abre quando a tela dele existir.
- Quando o microfone padrão do Windows não abre, o jogo diz isso e o que fazer, separa falta de permissão de aparelho ocupado, e volta sozinho.
- Qual microfone: a lista do computador, com uma barra que mexe na hora e o que fazer quando não chega som.
- Microfone que demora a mandar o primeiro som, num computador lento, não é mais dado como desligado nem como mudo.
- Perder: no susto completo, o bote e a tela final com a mancha. Nos outros dois, a cortina fecha enquanto a música some. A porcentagem, tentar de novo e Menu vêm em seguida.
- Sons: o bote com um gritinho, o pano da cortina, nota certa, nota errada e o clique dos botões.
- Esc pausa a música, com Continuar, Começar de novo e Menu. Continuar conta 3, 2, 1 e volta no começo da nota, que vale outra vez.
- Se o microfone cair com o jogo pausado, a pausa fica, e a música volta de onde parou, com os mesmos pontos.
- Opções e a lista de microfones não contam cliques nos primeiros 0,3 s, para o que sobrou da tela anterior não marcar nada.
- Opções mostra o microfone que está ouvindo mesmo, clique duplo na lista usa o microfone, e nomes em outros alfabetos aparecem.
- Porcentagem final: nota aguda, grave ou solta cedo vale meia nota, como nos pontos.
- Ode à Alegria e Frère Jacques prontas, com Beethoven e o frei Jacques no trono. Abrem pela escolha da música.
- A escolha da música abre na última que foi tocada. Clique duplo em Jogar não começa mais uma música sozinho.
- Afinador: cliques rápidos em Pular voltam a pular uma corda cada um.
- Dois Enter com o jogo travado abriam a música duas vezes e desligavam o microfone. Agora abre uma vez só.
- Nota de meio tempo que sai errada, aguda, grave ou solta cedo aparece em cinza à esquerda da linha, e nada acende em cima da próxima.
- O aviso da nota rápida não some mais antes da hora quando o relógio do som oscila.
- A palavra da falha fica 0,45 s. Se a nota curta seguinte ainda não tem resultado, a faixa espera vazia, sem um "Acertou" relâmpago.
- Pausar logo depois de tocar não estraga mais a nota: o som que ainda estava a caminho conta, no segundo em que foi tocado.
- Som que chega aos solavancos não faz mais o jogo errar nota certa: todas as leituras contam, e não só a última de cada bloco. Vale também no Afinador.
- Trocar de microfone bem na hora de uma leitura não congela mais o jogo.
- Som que falta por um instante e chega em duas partes não é mais jogado fora.
- Pausar logo depois de uma nota não a transforma em erro: se ela ainda não tinha resultado, a música volta nela.
- Dois Enter rápidos em Menu, ao sair da música, não abrem mais a escolha da música.
- Som do microfone que falha por instantes, como num fone sem fio, não atrasa mais o julgamento das notas seguintes.
- Tela de tocar: a bola da nota e o que a cerca ficam 26% menores, e o número ou nome 14%. A partitura e a velocidade são as mesmas.
- Afinador novo: abre perguntando a corda, mostra sempre a frequência ouvida ao lado da certa, diz quanto falta e se gira a cravelha ou o microafinador. Não manda girar quando o som pode ser de outra corda ou de duas juntas, nem quando o número para de andar. O botão Pular saiu.
- Afinador com corda muito frouxa: manda girar só um tiquinho e segue se o número andar. Ao passar da corda de baixo, pede para tocar ela, para saber se a pessoa não está mexendo na corda errada. Apertar Enter ou tocar a do lado não basta mais, e o arco passeando entre duas cordas não deixa a ordem de apertar sem fim.
- Afinador: "Parou" chega em 4 s se a corda ainda não mostrou que anda. Com o arco pulando entre duas cordas, a tela só volta a mandar girar com um som firme, e avisa quando quem anda parece ser a corda errada.
- Afinador com corda nova, quase solta: em vez de prender em "Duas cordas", pede para beliscar e depois para sentir com o dedo se a corda está mole. Lá e Mi também podem começar do tom de uma corda mais grave que não é a do lado.
- Sem microfone, a música espera e avisa. Quando ele volta, conta 3, 2, 1 e recomeça da nota interrompida, sem nada virar erro.
- Quando o microfone falha, o aviso diz o motivo: sem permissão do Windows, ocupado por outro programa ou padrão que não abriu, com um botão que abre a página certa do Windows. Se o que falha é o padrão do Windows, a lista de microfones se apaga, porque trocar nela não resolve.
- Nos trechos rápidos, quem começa até 0,15 s tarde ainda acerta. A nota certa pega fogo e vira o visto.
- Em tela mais larga que 16:9 o cenário passa para os lados, sem faixas pretas.
- O violinista do menu e do fim do afinador toca com o corpo todo, no movimento escolhido em 24/12/2026.
- Afinador: volta a sombra no chão atrás do violinista. Em janela muito larga, os lados escurecem aos poucos onde o cenário acaba.
