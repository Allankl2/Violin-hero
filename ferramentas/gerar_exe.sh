#!/usr/bin/env bash
# Gera o jogo para Windows: ViolinHero.exe, com os creditos e as licencas ao lado, num zip.
#
#   GODOT=/caminho/do/godot ferramentas/gerar_exe.sh [pasta de saida]
#
# Precisa do Godot 4.7.2 e dos modelos de exportacao da mesma versao. Sem pasta, sai em builds/, que
# nao vai para o GitHub: o exe nao entra no repositorio.
set -euo pipefail

GODOT="${GODOT:-godot}"
VERSAO_DO_GODOT="4.7.2.stable"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"

parar() { echo "PAROU: $1" >&2; exit 1; }
# Se parar no meio, nao deixa uma pasta pela metade.
ACABOU=nao
limpar() { [[ "$ACABOU" == sim || -z "${FEITA_AQUI:-}" ]] || rm -r -- "$FEITA_AQUI"; }
trap limpar EXIT

command -v zip > /dev/null || command -v powershell > /dev/null || parar "falta o programa zip"
QUAL="$("$GODOT" --version 2> /dev/null | tail -n 1)" || parar "nao achei o Godot. Diga onde: GODOT=/caminho ferramentas/gerar_exe.sh"
[[ "$QUAL" == "$VERSAO_DO_GODOT"* ]] || parar "o Godot e $QUAL, e o jogo usa $VERSAO_DO_GODOT"
[[ -z "$(git -C "$RAIZ" status --porcelain)" ]] || parar "ha mudancas fora do commit. O exe tem de sair de um commit"

COMMIT="$(git -C "$RAIZ" rev-parse --short HEAD)"
VERSAO="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$RAIZ/project.godot")"
NOME="ViolinHero-$VERSAO-$COMMIT"
SAIDA="$(mkdir -p "${1:-$RAIZ/builds}" && cd "${1:-$RAIZ/builds}" && pwd)"
[[ ! -e "$SAIDA/$NOME" && ! -e "$SAIDA/$NOME.zip" ]] || parar "$SAIDA/$NOME ja existe"

echo "1. Preparando as imagens e os sons"
"$GODOT" --headless --path "$RAIZ" --import > /dev/null 2>&1 || parar "o Godot nao importou o projeto"

echo "2. Rodando os testes"
TESTES="$("$GODOT" --headless --path "$RAIZ" --script res://testes/rodar_testes.gd 2>&1)" || { grep -A 5 "^FALHA" <<< "$TESTES" || tail -n 20 <<< "$TESTES"; parar "teste com problema"; }
grep " testes, " <<< "$TESTES"

echo "3. Gerando o exe"
mkdir "$SAIDA/$NOME"
FEITA_AQUI="$SAIDA/$NOME"
REGISTRO="$("$GODOT" --headless --path "$RAIZ" --export-release Windows "$SAIDA/$NOME/ViolinHero.exe" 2>&1)" || { tail -n 20 <<< "$REGISTRO"; parar "o Godot nao gerou o exe. Os modelos de exportacao estao instalados?"; }
[[ -s "$SAIDA/$NOME/ViolinHero.exe" ]] || { tail -n 20 <<< "$REGISTRO"; parar "o exe nao apareceu. Os modelos de exportacao estao instalados?"; }

echo "4. Creditos e licencas ao lado do jogo"
cp "$RAIZ/CREDITOS.md" "$SAIDA/$NOME/"
mkdir "$SAIDA/$NOME/licencas"
cp "$RAIZ"/licencas/*.txt "$SAIDA/$NOME/licencas/"
for licenca in $(grep -o "licencas/[A-Za-z0-9_-]*\.txt" "$RAIZ/CREDITOS.md" | sort -u); do
	[[ -s "$SAIDA/$NOME/$licenca" ]] || parar "os creditos citam $licenca, que nao existe"
done

echo "5. Abrindo os dados do exe, para ver se o jogo entra"
ABRIU="$(cd "$SAIDA/$NOME" && "$GODOT" --headless --main-pack ViolinHero.exe --quit-after 30 2>&1)" || { tail -n 20 <<< "$ABRIU"; parar "o jogo de dentro do exe nao abriu"; }
if grep -q "ERROR" <<< "$ABRIU"; then grep -A 2 "ERROR" <<< "$ABRIU" | head -n 20; parar "o jogo de dentro do exe abriu com erro"; fi

cd "$SAIDA"
if command -v zip > /dev/null; then
	zip -qr "$NOME.zip" "$NOME"
else
	# O Git Bash do Windows vem sem o zip.
	powershell -NoProfile -Command "Compress-Archive -Path '$NOME' -DestinationPath '$NOME.zip'"
fi
ACABOU=sim
echo
echo "Pronto: $SAIDA/$NOME.zip"
echo "commit $COMMIT"
sha256sum "$NOME.zip" 2> /dev/null || shasum -a 256 "$NOME.zip"
