# Decisões técnicas

## Godot 4.7

É a versão que a equipe já usa e está em manutenção. O jogo depende de ler o microfone direto (`AudioServer.get_input_frames`), que existe desde a 4.6. A 4.8 saiu em dezembro de 2026 e pode ser avaliada mais tarde.

## GDScript, sem C# nem extensão

Achar a altura de uma nota exige muita conta, e o medo era o GDScript não dar conta. Medido em 24/12/2026, num processador de servidor, com o Godot 4.7.2:

| Conta | Tempo por leitura |
| --- | --- |
| Completa, com todas as amostras (270 mil contas) | 11,9 ms |
| Encurtada, com um quarto das amostras (18 mil contas) | 0,9 ms |

O jogo lê a nota a cada 12 ms. A conta completa não cabe, e a encurtada cabe com folga. Assim ninguém precisa instalar .NET nem compilar nada. Falta medir num computador comum.

## Como o jogo separa o arco da música

Quando o arco recomeça na mesma nota, a altura não muda e o som quase não para. Antes, o jogo procurava um instante em que a onda se desmancha, mas cada batida da música também faz isso.

Agora ele mede seis harmônicos da nota e olha o do meio. O arco mexe em todos ao mesmo tempo, e a música só mexe em um ou dois. Em som gerado, com a música a um quarto da força, os toques falsos caíram de 40 para 4.

Num violino gravado de banco de sons isso ainda falha: o jogo percebe menos da metade das repetições e inventa toques. Por isso, na tela de tocar, a nota repetida também vale quando o som segue na mesma força, sem toque novo percebido.

A conta usa cerca de 0,2 de um núcleo num processador de servidor, contra 0,13 antes, fora da linha do desenho.

## Medir o atraso do som com a pessoa tocando junto

A pessoa ouve quatro batidas no fone e toca uma nota em cada uma das oito seguintes, na corda Lá solta. O jogo mede quanto cada nota chega depois da batida. Só existe a conta, em `microfone/medidor_tocando_junto.gd`: a tela espera o desenho aprovado.

O aviso de nota nova não serve aqui. Na corda solta, que segue ressoando, ele chegou a perceber menos de um terço das notas. A conta usa a subida do volume perto de cada batida.

Em som gerado, a conta erra 14 ms no típico e até 30 ms. O resto do erro é da pessoa, e o jogo não consegue separar: quem toca sempre 0,2 s tarde sai como se o computador fosse 0,2 s mais lento. O jeito dos assobios, com o fone no microfone, não depende da pessoa e erra menos de 1 ms em som gerado.
