# Violin Hero

Jogo de computador feito em Godot. Você toca um violino de verdade e acerta as notas que correm na partitura. Se errar demais, a plateia pega você.

**Situação:** no começo do desenvolvimento. O menu, o afinador e a primeira música, a Estrelinha, já funcionam.

![Principais telas do Violin Hero](docs/imagens/telas.png)

## Documentos

| Documento | O que tem |
| --- | --- |
| [docs/GDD.md](docs/GDD.md) | Como o jogo funciona, o que está decidido e o que falta decidir |
| [docs/como-trabalhar.md](docs/como-trabalhar.md) | Branches, commits, pull requests e tarefas |
| [CREDITOS.md](CREDITOS.md) | Músicas, sons e fonte |
| [CHANGELOG.md](CHANGELOG.md) | Histórico de versões |

## Como rodar

1. Baixe o **Godot 4.7** (versão padrão, sem .NET) em [godotengine.org](https://godotengine.org/download).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para abrir o jogo.

Não precisa instalar mais nada.

## Como testar

Um comando roda todos os testes, sem abrir janela:

```
godot --headless --path . --script res://testes/rodar_testes.gd
```

No Windows, troque `godot` pelo caminho do programa que termina em `_console.exe`, entre aspas e com `&` na frente se estiver no PowerShell.

O jogo é escrito em GDScript. O motivo está em [docs/decisoes_tecnicas.md](docs/decisoes_tecnicas.md).

## Como gerar o exe

Um comando roda os testes, gera o `ViolinHero.exe` e põe os créditos e as licenças ao lado, num zip:

```
GODOT=/caminho/do/godot ferramentas/gerar_exe.sh pasta-de-saida
```

Para o zip de quem vai testar, há mais dois caminhos: `--leia-me arquivo` põe o LEIA-ME daquela versão, e `--verificador pasta` põe o `Testar microfone.bat` e o verificador que ele abre. A fonte do verificador não fica neste repositório. Sem um deles, o zip sai sem ele, e o programa avisa no fim.

Precisa do Godot 4.7.2 e dos modelos de exportação da mesma versão, que se baixam no menu **Editor** do Godot. No Windows, rode pelo Git Bash, com o programa que termina em `_console.exe`. O exe não vai para o GitHub.

## Licença

Este repositório ainda não tem licença de uso. O código e a arte podem ser vistos, mas não reutilizados sem autorização. Sons e fonte de terceiros seguem as licenças de `licencas/`.
