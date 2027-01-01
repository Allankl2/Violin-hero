# Violin Hero

Jogo de computador feito em Godot. Você toca um violino de verdade e acerta as notas que vêm pela esteira, com a partitura embaixo. Se errar demais, a plateia pega você.

**Situação:** em desenvolvimento, e já dá para jogar no Windows. Funcionam o menu, o Afinador das quatro cordas, as três músicas de iniciante (Estrelinha, Ode à Alegria e Frère Jacques), a pausa, a derrota nos três níveis de susto, a porcentagem no fim, a escolha do microfone e a medida do atraso, com fone ou com caixa de som. Falta acertar as margens de afinação e de tempo com um violino de verdade.

![A tela de tocar do Violin Hero: a esteira das quatro cordas, a plateia dos dois lados e a partitura embaixo](docs/imagens/tela-de-tocar.png)

## Documentos

| Documento | O que tem |
| --- | --- |
| [docs/GDD.md](docs/GDD.md) | Como o jogo funciona, o que está decidido e o que falta decidir |
| [docs/como-trabalhar.md](docs/como-trabalhar.md) | Branches, commits, pull requests e tarefas |
| [CREDITOS.md](CREDITOS.md) | Músicas, sons e fonte |
| [CHANGELOG.md](CHANGELOG.md) | Histórico de versões |

## As pastas

Cada parte do jogo tem a sua pasta, com o código, o desenho e o som dela. O jogo começa em `jogo/inicio.tscn`, e `jogo/inicio.gd` troca de uma tela para a outra. Duas telas também abrem outra por cima e depois voltam: o preparo do som abre o Afinador e a lista de microfones, e a tela de tocar abre a lista de microfones.

| Pasta | O que tem |
| --- | --- |
| `jogo/` | A troca entre as telas e o que a pessoa escolhe em Opções |
| `menu/` | O menu e a música dele |
| `escolha_da_musica/` | Os três cartazes |
| `antes_da_musica/` | Número ou nome da nota, nível de susto e preparo do som, com a medida do atraso |
| `tocar/` | A tela de tocar: a esteira das quatro cordas, a partitura, a comparação do som com a nota pedida, os pontos, a plateia e quem está no trono |
| `pausa/` | A pausa, a volta com 3, 2, 1, e os avisos que param a música: sem microfone, fone, caixa alta e violino que não se ouve |
| `perder/` | O bote, a cortina e a porcentagem de quem perdeu |
| `musica_completa/` | O fim de quem chegou até o fim |
| `afinador/` | O Afinador. As regras ficam em `afinador.gd`, sem desenho |
| `opcoes/` | Opções e a lista de microfones |
| `microfone/` | O som: abrir e vigiar o microfone, achar a nota, perceber o arco, medir o atraso e a música que vaza |
| `musicas/` | As notas e o acompanhamento de cada música |
| `ajustes/` | As margens de afinação e de tempo e os limites que mudam com o teste do violino |
| `desenho/` | O que todas as telas usam: letra, peças do desenho, botões e som do clique |
| `violinista/` | O violinista do menu e do fim do Afinador |
| `testes/` | Os testes |
| `ferramentas/` | Gerar o exe e medir o som. Não vão no jogo |
| `licencas/` | As licenças que vão junto com o jogo |

Os arquivos têm nome em `snake_case`, em português e sem acento. Um teste confere isso dentro de todas as pastas, menos `docs/` e `licencas/`. Ele não olha os arquivos soltos na raiz.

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

Um comando roda os testes, gera o `ViolinHero.exe`, abre as músicas dele numa janela para ver se alguma dá erro, e põe os créditos e as licenças ao lado, num zip:

```
GODOT=/caminho/do/godot ferramentas/gerar_exe.sh ../pasta-de-saida
```

Para o zip de quem vai testar, há mais dois caminhos: `--leia-me arquivo` põe o LEIA-ME daquela versão, e `--verificador pasta` põe o `Testar microfone.bat` e o verificador que ele abre. A fonte do verificador não fica neste repositório. Sem um deles, o zip sai sem ele, e o programa avisa no fim.

Precisa do Godot 4.7.2 e dos modelos de exportação da mesma versão, que se baixam no menu **Editor** do Godot. No Windows, rode pelo Git Bash, com o programa que termina em `_console.exe`. Num Linux sem tela, precisa também do `xvfb-run`. O exe não vai para o GitHub.

## Licença

Este repositório ainda não tem licença de uso. O código e a arte podem ser vistos, mas não reutilizados sem autorização. Sons e fonte de terceiros seguem as licenças de `licencas/`.
