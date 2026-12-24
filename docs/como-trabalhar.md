# Como trabalhar neste repositório

A `main` é sempre a versão que funciona. Todo o resto acontece em branches curtas, que somem depois do merge.

## Caminho de uma tarefa

1. Escolha uma tarefa (issue) que não dependa de outra aberta.
2. Crie uma branch a partir da `main`.
3. Faça um commit por etapa, com os testes passando.
4. Abra um pull request para a `main` e escreva `Fecha #número`.
5. O tester confere e dá o veredito.
6. Faça o merge. A tarefa fecha e o GitHub apaga a branch.

## Nome da branch

`tema/assunto`, em minúsculas e sem acento.

| Tema | Para quê | Exemplo |
| --- | --- | --- |
| `microfone`, `afinador`, `tocar`, `telas`, `som` | Uma parte do jogo | `afinador/quatro-cordas` |
| `correcao` | Consertar um erro | `correcao/nota-repetida` |
| `testes` | Só testes | `testes/som-gerado` |
| `docs` | Só documentos | `docs/gdd-margens` |
| `release` | Fechar uma versão | `release/v0.1.0` |

## Commit

- Curto, em português e sem acento.
- Diz o que mudou, começando pela parte do jogo.
- Termina com a linha do canal, para saber quem fez.

```
Afinador: mostra o lado de girar a cravelha

Canal: desenvolvedor-game-2
```

## Merge

- Sempre por pull request, com merge commit, para o histórico mostrar cada tarefa inteira.
- O título do merge segue o padrão `Junta afinador/quatro-cordas na main`.
- Nunca commit direto na `main` nem histórico reescrito.
- A branch é apagada na hora do merge.

## Versões

Cada etapa do GDD fecha uma versão. Ela ganha uma marca na `main` (`v0.1.0`) e uma entrada no `CHANGELOG.md`.
