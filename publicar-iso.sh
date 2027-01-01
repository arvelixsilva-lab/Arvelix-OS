#!/usr/bin/env bash
# Envia a ISO mais nova desta pasta para o SourceForge:  ./publicar-iso.sh USUARIO PROJETO
# A senha é pedida pelo próprio SourceForge. Se a internet cair, rode de novo: o envio continua de onde parou.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
. ./distro.conf
[ $# -eq 2 ] || { echo "uso: $0 USUARIO PROJETO" >&2; exit 2; }
command -v rsync >/dev/null && command -v ssh >/dev/null || { echo "Instale antes: sudo apt install rsync openssh-client" >&2; exit 1; }
iso=$(find . -maxdepth 1 -name "$ID_SISTEMA-*.iso" -printf '%T@ %f\n' | sort -rn | head -1 | cut -d' ' -f2-)
[ -n "$iso" ] || { echo "ERRO: nenhuma ISO nesta pasta. Gere com: sudo ./construir.sh" >&2; exit 1; }
echo "ISO: $iso ($(du -h "$iso" | cut -f1))"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
echo "Calculando o SHA-256…"; sha256sum "$iso" > "$t/$iso.sha256"; cat "$t/$iso.sha256"
mkdir "$t/$VERSAO"; ln -s "$PWD/$iso" "$t/$VERSAO/$iso"; mv "$t/$iso.sha256" "$t/$VERSAO/"
rsync -rL --partial --append-verify --info=progress2 -e ssh "$t/$VERSAO" "$1@frs.sourceforge.net:/home/frs/project/$2/"
echo "Enviado. Em alguns minutos aparece em https://sourceforge.net/projects/$2/files/"
