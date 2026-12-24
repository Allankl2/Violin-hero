# Regras para o Claude neste projeto

## Aprovação

- Peça aprovação antes de mudar regra do jogo, tela, música ou nome.
- Não gaste créditos de imagem ou de áudio sem aprovação.
- Responda e escreva documentação em português do Brasil, em linguagem simples.

## O que vale

- O jogo é um programa de computador feito em Godot. Não roda no navegador e não há versão para celular.
- Sugestão: Godot 4.7 em GDScript, começando pelo Windows.
- `docs/GDD.md` é **cópia** do GDD oficial. Mudança de regra é feita no oficial e copiada para cá.
- Cada item do GDD é Decidido, Sugestão ou Em aberto. Não trate sugestão como decisão.
- Tela nova só vira código depois de aprovada.
- A tela de tocar só começa depois do teste com violino de verdade.

## Como trabalhar

- Siga `docs/como-trabalhar.md`: uma branch por tarefa, pull request para a `main` e branch apagada depois do merge.
- Nunca faça commit direto na `main`.
- Rode os testes antes de cada commit.
- Termine cada commit com `Canal: <nome do canal ou da sessão>`.

## Regras do código

- Nomes de arquivos e pastas em `snake_case`, em português e sem acento.
- Pastas por funcionalidade (`microfone/`, `afinador/`, `tocar/`).
- Margens de afinação e de tempo, pontos e regra da plateia ficam num arquivo só, com nome claro. Nunca número solto no meio do código.
- O som do microfone é analisado no computador da pessoa. Não grave nem envie.
- O reconhecimento da nota tem prioridade sobre o desenho.
- O violino gravado da melodia fica desligado enquanto a pessoa toca.

## Este repositório é público

Não coloque senha, chave, dado de cliente, link interno nem conversa.
