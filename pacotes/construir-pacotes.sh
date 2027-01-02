#!/usr/bin/env bash
# Gera os pacotes .deb do Arvelix.
# Uso: construir-pacotes.sh VERSAO PASTA_DOS_DEBS [PASTA_DO_QUE_SO_VAI_NA_ISO]
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
. ./distro.conf
VER="${1:?falta a versão, ex.: 1.0+20270101.0900}"; SAIDA="${2:?falta a pasta de saída}"; SO_ISO="${3:-}"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
./montar-arquivos.sh "$T/raiz"
mkdir -p "$SAIDA"
R="$T/raiz"
echo "BUILD_ID=${VER#*+}" >> "$R/usr/share/distro/os-release"
install -Dm644 "$R/usr/share/distro/os-release" "$R/usr/lib/os-release"

# Endereço e chave das atualizações. Sem a chave pública no projeto, ficam de fora.
if [ -s pacotes/arvelix.asc ]; then
    install -Dm644 pacotes/arvelix.asc "$R/usr/share/keyrings/arvelix.asc"
    printf 'Types: deb\nURIs: %s\nSuites: estavel\nComponents: main\nArchitectures: amd64\nSigned-By: /usr/share/keyrings/arvelix.asc\n' "$REPOSITORIO" > "$R/usr/share/distro/arvelix.sources"
else
    echo "AVISO: falta pacotes/arvelix.asc; o sistema não vai receber atualizações do Arvelix." >&2
fi

mover() { # pacote caminho...
    local p="$1"; shift
    for c in "$@"; do
        for f in "$R"/$c; do   # o curinga precisa expandir
            [ -e "$f" ] || { echo "ERRO: $c não existe (pacote $p)" >&2; exit 1; }
            local d="$T/$p/${f#"$R"/}"; mkdir -p "$(dirname "$d")"; mv "$f" "$d"
        done
    done
}
mover iso etc/calamares usr/lib/live usr/lib/distro/instalador usr/share/applications/distro-instalar.desktop
mover arvelix-grub-btrfs etc/grub.d/41_snapshots-btrfs etc/default/grub-btrfs usr/bin/grub-btrfsd \
    'usr/lib/systemd/system/grub-btrfsd.service*' usr/share/doc/grub-btrfs
# As fotos vão num pacote com versão própria: pesam dezenas de MB e quase nunca mudam
mapfile -t FOTOS < <(grep -v '^#' marca/fotos/lista.conf | cut -d'|' -f1 | sed 's/-[a-z]*$//' | sort -u)
VER_FOTOS="1.$(sed -n 's/^# VERSAO=//p' marca/fotos/lista.conf)"
for f in "${FOTOS[@]}"; do mover arvelix-fotos "usr/share/wallpapers/distro-$f-*"; done
mover arvelix-fotos usr/share/doc/arvelix-fotos
mover arvelix-temas usr/share/wallpapers usr/share/plasma usr/share/aurorae usr/share/color-schemes usr/share/icons usr/share/pixmaps \
    usr/share/distro/temas usr/share/distro/temas.conf usr/share/distro/identidade usr/share/distro/logo-inicio.png \
    usr/bin/distro-tema usr/bin/distro-perfil usr/bin/distro-leve usr/bin/distro-atalhos usr/share/kglobalaccel usr/share/kwin usr/bin/distro-janelas usr/bin/distro-icones usr/lib/systemd/user
mover arvelix-bem-vindo usr/bin/distro-bem-vindo usr/share/kio usr/share/applications etc/xdg/autostart usr/share/polkit-1 \
    usr/lib/distro/compartilhar usr/lib/distro/instalar-nvidia \
    usr/lib/distro/empresa usr/lib/distro/pastas-da-rede usr/lib/distro/primeiro-login usr/lib/distro/programa usr/lib/distro/pacote-local usr/bin/distro-procurar usr/bin/distro-site usr/bin/distro-ajuda usr/bin/distro-windows usr/share/distro/sites.conf usr/share/distro/programas.conf usr/share/distro/faixa.jpg
mv "$R" "$T/arvelix-base"

for p in arvelix-base arvelix-temas arvelix-fotos arvelix-bem-vindo arvelix-grub-btrfs; do
    V=$VER; [ $p != arvelix-fotos ] || V=$VER_FOTOS
    D="$T/$p"; mkdir -p "$D/DEBIAN"
    find "$D" -type d -empty -not -path "$D/DEBIAN" -delete
    sed "s|@VER@|$V|g" "pacotes/$p/control" > "$D/DEBIAN/control"
    echo "Installed-Size: $(du -sk --apparent-size --exclude=DEBIAN "$D" | cut -f1)" >> "$D/DEBIAN/control"
    for s in preinst postinst prerm postrm; do
        [ ! -f "pacotes/$p/$s" ] || install -m755 "pacotes/$p/$s" "$D/DEBIAN/$s"
    done
    [ ! -f "pacotes/$p/triggers" ] || install -m644 "pacotes/$p/triggers" "$D/DEBIAN/triggers"
    (cd "$D" && find etc -type f 2>/dev/null | sort | sed 's|^|/|') > "$D/DEBIAN/conffiles" || true
    [ -s "$D/DEBIAN/conffiles" ] || rm "$D/DEBIAN/conffiles"
    find "$D" -type d -exec chmod 755 {} +
    if [ $p = arvelix-fotos ]; then   # mesma versão, mesmo arquivo: datas fixas e sem recompactar JPEG
        export SOURCE_DATE_EPOCH=1798761600; find "$D" -exec touch -hd "@$SOURCE_DATE_EPOCH" {} +
        dpkg-deb --root-owner-group -Zxz -z0 --build "$D" "$SAIDA/${p}_${V}_all.deb" >/dev/null; unset SOURCE_DATE_EPOCH
    else dpkg-deb --root-owner-group -Zxz --build "$D" "$SAIDA/${p}_${V}_all.deb" >/dev/null; fi
    echo "    $(basename "$SAIDA"/"$p"_*.deb)  $(du -h "$SAIDA/${p}_${V}_all.deb" | cut -f1)"
done
if [ -n "$SO_ISO" ]; then mkdir -p "$SO_ISO"; cp -a "$T/iso/." "$SO_ISO/"; fi
