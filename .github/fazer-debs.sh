#!/bin/bash
# Pacotes de mentira para conferir o instalador de .deb:  fazer-debs.sh PASTA
set -eu
P=$1; mkdir -p "$P"; T=$(mktemp -d)
faz() { # arquivo pacote versão arquitetura linhas-extras [postinst]
    rm -rf "$T/d"; mkdir -p "$T/d/DEBIAN" "$T/d/usr/share/applications"
    printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Fabrica de Testes <teste@exemplo.com>\nDescription: Programa de teste\n%b' "$2" "$3" "$4" "$5" > "$T/d/DEBIAN/control"
    printf '[Desktop Entry]\nType=Application\nName=Teste %s\nExec=true\n' "$2" > "$T/d/usr/share/applications/$2.desktop"
    [ -z "${6:-}" ] || { printf '#!/bin/sh\n%s\n' "$6" > "$T/d/DEBIAN/postinst"; chmod 755 "$T/d/DEBIAN/postinst"; }
    dpkg-deb --root-owner-group -b "$T/d" "$P/$1" > /dev/null
}
faz "bom programa.deb" teste-bom 1.0 all "Depends: sl\n"
faz velho.deb teste-bom 0.5 all ""
faz outra-versao.deb teste-falta 1.0 all "Depends: libssl1.1, libc6\n"
faz arm.deb teste-arm 1.0 arm64 ""
faz briga.deb teste-briga 1.0 all "Conflicts: dbus-bin\n"
faz falha.deb teste-falha 1.0 all "" "exit 1"
head -c 300 "$P/arm.deb" > "$P/cortado.deb"
rm -rf "$T"
