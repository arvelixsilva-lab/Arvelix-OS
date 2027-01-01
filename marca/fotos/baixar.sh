#!/usr/bin/env bash
# Baixa as fotos de lista.conf para marca/fotos/baixadas e confere cada uma. O que já está certo não é baixado de novo.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p baixadas
falhas=0
certa() { [ -f "$1" ] && [ "$(sha1sum "$1" | cut -d' ' -f1)" = "$2" ]; }
while IFS='|' read -r id sha _ _ titulo endereco; do
    case "$id" in ''|\#*) continue ;; esac
    f="baixadas/$id.jpg"
    certa "$f" "$sha" && continue
    echo "    $titulo"
    for t in 1 2 3; do
        wget -q --timeout=60 --tries=1 -U "ArvelixOS-build/1.0 (https://github.com/arvelixsilva-lab/Arvelix-OS)" \
            -O "$f.parte" "https://upload.wikimedia.org/wikipedia/commons/$endereco" && break
        sleep $((t * 10))
    done
    if certa "$f.parte" "$sha"; then mv "$f.parte" "$f"; sleep 1
    else echo "ERRO: não consegui baixar '$titulo', ou o arquivo mudou no Wikimedia Commons." >&2; rm -f "$f.parte"; falhas=1; fi
done < lista.conf
[ $falhas = 0 ] || { echo "Confira a internet e rode de novo: o que já foi baixado não se perde." >&2; exit 1; }
