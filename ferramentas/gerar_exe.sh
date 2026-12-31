#!/usr/bin/env bash
# Gera o jogo para Windows: ViolinHero.exe, com os creditos e as licencas ao lado, num zip.
#
#   GODOT=/caminho/do/godot ferramentas/gerar_exe.sh [--leia-me arquivo] [--verificador pasta] [pasta de saida]
#
# --leia-me: o texto para quem vai testar esta versao. Entra no zip como LEIA-ME.txt.
# --verificador: a pasta com a fonte do verificador de microfone, que nao fica no repositorio. Tem de
#   ter teste_do_microfone/ inteira, gancho.diff e "Testar microfone.bat". O verificador vai dentro do exe, e o
#   .bat ao lado. Sem ela, o zip sai sem os dois.
#
# No passo 6, uma janela mostra as musicas passando depressa, sem som. Num Linux sem tela, precisa do xvfb-run.
#
# Precisa do Godot 4.7.2 e dos modelos de exportacao da mesma versao. Sem pasta, sai em builds/, que
# nao vai para o GitHub: o exe nao entra no repositorio.
set -euo pipefail

GODOT="${GODOT:-godot}"
VERSAO_DO_GODOT="4.7.2.stable"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"

# Os testes levam de 1 a 3 minutos, e as musicas menos de 1. Passou disto, algo travou.
TESTES_NO_MAXIMO_MIN=15
MUSICAS_NO_MAXIMO_MIN=3
O_BAT="Testar microfone.bat"

parar() { echo "PAROU: $1" >&2; exit 1; }

LEIA_ME=""
VERIFICADOR=""
while [[ "${1:-}" == --* ]]; do
	[[ -n "${2:-}" ]] || parar "falta dizer o caminho depois de $1"
	case "$1" in
		--leia-me) [[ -f "$2" && -s "$2" ]] || parar "nao achei o arquivo $2"; LEIA_ME="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")" ;;
		--verificador)
			for peca in teste_do_microfone/{teste_do_microfone.gd,medidor.gd,entrada_que_conta.gd,aparelhos.txt} gancho.diff "$O_BAT"; do [[ -f "$2/$peca" && -s "$2/$peca" ]] || parar "falta \"$peca\" em $2"; done
			VERIFICADOR="$(cd "$2" && pwd)" ;;
		*) parar "nao conheco $1" ;;
	esac
	shift 2
done
if [[ -n "$LEIA_ME" && -z "$VERIFICADOR" ]] && grep -qi "testar microfone" "$LEIA_ME"; then
	parar "o LEIA-ME fala do \"$O_BAT\", que so entra com --verificador"
fi

# Se parar no meio, nao deixa uma pasta pela metade.
ACABOU=nao
limpar() {
	[[ "$ACABOU" == sim || -z "${FEITA_AQUI:-}" ]] || rm -r -- "$FEITA_AQUI"
	[[ -z "${COPIA:-}" ]] || rm -rf -- "$COPIA"
	[[ -z "${ANOTADO:-}" ]] || rm -f -- "$ANOTADO"
}
trap limpar EXIT

# com_limite minutos programa...: o que ele escreve vai para SAIDA_DELE, e como acabou para ACABOU_COM.
# Roda ao fundo: o timeout poe o programa num grupo so dele, e o Ctrl+C nao chegaria la.
com_limite() {
	local minutos="$1" limite=()
	shift
	[[ "$TEM_TIMEOUT" == nao ]] || limite=(timeout -k 10 "${minutos}m")
	ANOTADO="${ANOTADO:-$(mktemp)}"
	(cd "${ONDE:-.}" && exec ${limite[@]+"${limite[@]}"} "$@") > "$ANOTADO" 2>&1 &
	RODANDO=$!
	trap 'trap - INT TERM HUP; kill "$RODANDO" 2> /dev/null; wait "$RODANDO" 2> /dev/null || true; exit 130' INT TERM HUP
	ACABOU_COM=0
	wait "$RODANDO" 2> /dev/null || ACABOU_COM=$?
	trap - INT TERM HUP
	SAIDA_DELE="$(cat "$ANOTADO")"
}

# travou o_que minutos: se o tempo acabou, mostra o erro que o Godot ja tinha escrito, e para.
travou() {
	(( ACABOU_COM == 124 || ACABOU_COM == 137 )) || return 0
	grep -A 1 "ERROR" <<< "$SAIDA_DELE" | head -n 10 || true
	parar "$1 passaram de $2 minutos sem acabar: algo travou"
}

TELA=()
if [[ "$(uname -s)" == Linux && -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
	command -v xvfb-run > /dev/null || parar "falta uma tela para abrir as musicas. Instale o xvfb"
	TELA=(xvfb-run -a -s "-screen 0 1280x720x24")
fi
command -v zip > /dev/null || command -v powershell > /dev/null || parar "falta o programa zip"
QUAL="$("$GODOT" --version 2> /dev/null | tail -n 1)" || parar "nao achei o Godot. Diga onde: GODOT=/caminho ferramentas/gerar_exe.sh"
[[ "$QUAL" == "$VERSAO_DO_GODOT"* ]] || parar "o Godot e $QUAL, e o jogo usa $VERSAO_DO_GODOT"
[[ -z "$(git -C "$RAIZ" status --porcelain)" ]] || parar "ha mudancas fora do commit. O exe tem de sair de um commit"

COMMIT="$(git -C "$RAIZ" rev-parse --short HEAD)"
VERSAO="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$RAIZ/project.godot")"
NOME="ViolinHero-$VERSAO-$COMMIT"
SAIDA="$(mkdir -p "${1:-$RAIZ/builds}" && cd "${1:-$RAIZ/builds}" && pwd)"
[[ ! -e "$SAIDA/$NOME" && ! -e "$SAIDA/$NOME.zip" ]] || parar "$SAIDA/$NOME ja existe"

PROJETO="$RAIZ"
if [[ -n "$VERIFICADOR" ]]; then
	# O verificador entra numa copia do commit: o repositorio fica como esta.
	COPIA="$(mktemp -d)"
	PROJETO="$COPIA"
	git -C "$RAIZ" archive HEAD | tar -x -C "$COPIA"
	cp -r "$VERIFICADOR/teste_do_microfone" "$COPIA/"
	(cd "$COPIA" && git apply --include=jogo/inicio.gd "$VERIFICADOR/gancho.diff") || parar "o gancho.diff nao serve mais para jogo/inicio.gd"
	grep -q "testar-microfone" "$COPIA/jogo/inicio.gd" || parar "o gancho.diff nao muda jogo/inicio.gd"
	# O verificador anota a versao no microfone.txt: diz de que commit ela e.
	sed -i.velho "s/^config\/version=.*/config\/version=\"$VERSAO-$COMMIT\"/" "$COPIA/project.godot"
	sed -i.velho "s/^include_filter=.*/include_filter=\"teste_do_microfone\/*.txt\"/" "$COPIA/export_presets.cfg"
	rm -- "$COPIA/project.godot.velho" "$COPIA/export_presets.cfg.velho"
fi

echo "1. Preparando as imagens e os sons"
"$GODOT" --headless --path "$PROJETO" --import > /dev/null 2>&1 || parar "o Godot nao importou o projeto"

echo "2. Rodando os testes"
# O timeout do Windows, que e outro programa, nao conhece --version. O Mac vem sem nenhum.
TEM_TIMEOUT=sim
timeout --version > /dev/null 2>&1 || { TEM_TIMEOUT=nao; echo "Sem o programa timeout: se um teste ou uma musica travar, pare com Ctrl+C"; }
com_limite "$TESTES_NO_MAXIMO_MIN" "$GODOT" --headless --path "$PROJETO" --script res://testes/rodar_testes.gd
travou "os testes" "$TESTES_NO_MAXIMO_MIN"
if (( ACABOU_COM != 0 )); then
	grep -A 5 "^FALHA" <<< "$SAIDA_DELE" || tail -n 20 <<< "$SAIDA_DELE"
	parar "teste com problema"
fi
grep " testes, " <<< "$SAIDA_DELE"
grep -A 1 "^PULOU" <<< "$SAIDA_DELE" || true

echo "3. Gerando o exe"
mkdir "$SAIDA/$NOME"
FEITA_AQUI="$SAIDA/$NOME"
REGISTRO="$("$GODOT" --headless --path "$PROJETO" --export-release Windows "$SAIDA/$NOME/ViolinHero.exe" 2>&1)" || { tail -n 20 <<< "$REGISTRO"; parar "o Godot nao gerou o exe. Os modelos de exportacao estao instalados?"; }
[[ -s "$SAIDA/$NOME/ViolinHero.exe" ]] || { tail -n 20 <<< "$REGISTRO"; parar "o exe nao apareceu. Os modelos de exportacao estao instalados?"; }

echo "4. O que vai ao lado do jogo"
cp "$RAIZ/CREDITOS.md" "$SAIDA/$NOME/"
mkdir "$SAIDA/$NOME/licencas"
cp "$RAIZ"/licencas/*.txt "$SAIDA/$NOME/licencas/"
for licenca in $(grep -o "licencas/[A-Za-z0-9_-]*\.txt" "$RAIZ/CREDITOS.md" | sort -u); do
	[[ -s "$SAIDA/$NOME/$licenca" ]] || parar "os creditos citam $licenca, que nao existe"
done
FALTOU=()
if [[ -n "$LEIA_ME" ]]; then cp "$LEIA_ME" "$SAIDA/$NOME/LEIA-ME.txt"; else FALTOU+=("Sem o LEIA-ME.txt: para por, use --leia-me."); fi
if [[ -n "$VERIFICADOR" ]]; then cp "$VERIFICADOR/$O_BAT" "$SAIDA/$NOME/"; else FALTOU+=("Sem o \"$O_BAT\": para por, use --verificador."); fi

echo "5. Abrindo os dados do exe, para ver se o jogo entra"
ABRIU="$(cd "$SAIDA/$NOME" && "$GODOT" --headless --main-pack ViolinHero.exe --quit-after 30 2>&1)" || { tail -n 20 <<< "$ABRIU"; parar "o jogo de dentro do exe nao abriu"; }
# O tema do menu ainda toca quando o jogo fecha, e o Godot avisa que os 2 recursos dele ficaram na memoria.
# So essa linha, inteira, passa: com outro numero, algo mais vazou.
SO_O_TEMA='/^ERROR: 2 resources still in use at exit (run with --verbose for details)\.$/d'
ABRIU="$(sed "$SO_O_TEMA" <<< "$ABRIU")"
if grep -q "ERROR" <<< "$ABRIU"; then grep -A 2 "ERROR" <<< "$ABRIU" | head -n 20 || true; parar "o jogo de dentro do exe abriu com erro"; fi
if [[ -n "$VERIFICADOR" ]]; then
	for roteiro in teste_do_microfone medidor; do
		ABRIU="$(cd "$SAIDA/$NOME" && "$GODOT" --headless --main-pack ViolinHero.exe --check-only --script "res://teste_do_microfone/$roteiro.gd" 2>&1)" && ! grep -q "ERROR" <<< "$ABRIU" \
				|| { tail -n 20 <<< "$ABRIU"; parar "o verificador de dentro do exe nao abriu"; }
	done
fi

echo "6. Abrindo as musicas do exe numa janela, para ver se o desenho da erro"
# Os testes e o passo 5 nao desenham, e no exe um erro no desenho fecha o jogo.
# De dentro da pasta do exe: na do projeto, o Godot acharia ali o arquivo que falta no exe.
ONDE="$SAIDA/$NOME"
com_limite "$MUSICAS_NO_MAXIMO_MIN" ${TELA[@]+"${TELA[@]}"} "$GODOT" --main-pack ViolinHero.exe --audio-driver Dummy --script "$RAIZ/ferramentas/abrir_as_musicas.gd"
travou "as musicas de dentro do exe" "$MUSICAS_NO_MAXIMO_MIN"
(( ACABOU_COM == 0 )) || { tail -n 20 <<< "$SAIDA_DELE"; parar "as musicas de dentro do exe nao abriram"; }
ABRIU="$(sed "$SO_O_TEMA" <<< "$SAIDA_DELE")"
if grep -q "ERROR" <<< "$ABRIU"; then grep -A 5 "ERROR" <<< "$ABRIU" | head -n 20 || true; parar "uma musica de dentro do exe deu erro"; fi
grep -q "^todas abriram" <<< "$ABRIU" || { tail -n 20 <<< "$ABRIU"; parar "as musicas de dentro do exe nao chegaram ao fim"; }
grep " quadros" <<< "$ABRIU"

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
for aviso in ${FALTOU[@]+"${FALTOU[@]}"}; do echo "$aviso"; done
sha256sum "$NOME.zip" 2> /dev/null || shasum -a 256 "$NOME.zip"
