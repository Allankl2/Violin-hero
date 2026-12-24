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
