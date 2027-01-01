#!/usr/bin/env bash
# Gera a ISO instalável. Rode num Debian 13 (trixie):  sudo ./construir.sh
# Opções:  --verificar  só confere os pacotes      --limpar  recomeça do zero
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
. ./distro.conf

erro() { echo "ERRO: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || erro "rode com sudo."
. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || erro "este projeto precisa ser construído num Debian 13 (trixie)."

echo "==> Ferramentas"
apt-get update -qq
apt-get install -y -qq live-build librsvg2-bin imagemagick python3 curl wget git ca-certificates >/dev/null

echo "==> Conferindo os nomes dos pacotes"
# Consulta os índices do Debian sem mexer nos repositórios desta máquina.
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T"/{lists/partial,cache/archives/partial}
touch "$T/status"
echo "deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] $ESPELHO trixie main contrib non-free non-free-firmware" > "$T/s.list"
APT=(-o Dir::Etc::sourcelist="$T/s.list" -o Dir::Etc::sourceparts=/dev/null -o Dir::State::lists="$T/lists" -o Dir::State::status="$T/status" -o Dir::Cache="$T/cache" -o APT::Sandbox::User=root)
apt-get "${APT[@]}" update -qq
sed 's/#.*//' config/package-lists/*.list.chroot | tr -s ' \t' '\n' | grep . | sort -u > "$T/pacotes"
mapfile -t pacotes < "$T/pacotes"
# "Candidate" é o que importa: apt-cache show aceita até pacote que só é citado por outros.
faltam=()
for p in "${pacotes[@]}"; do
    c=$(LC_ALL=C apt-cache "${APT[@]}" policy "$p" | sed -n 's/^ *Candidate: //p')
    if [ -z "$c" ] || [ "$c" = "(none)" ]; then faltam+=("$p"); fi
done
[ ${#faltam[@]} -eq 0 ] || erro "pacotes que não existem no Debian 13: ${faltam[*]}"
echo "==> Simulando a instalação de todos juntos"
if ! LC_ALL=C apt-get "${APT[@]}" install --simulate -y "${pacotes[@]}" > "$T/sim.log" 2>&1; then
    tail -25 "$T/sim.log" >&2
    erro "há pacotes em conflito (veja acima)."
fi
echo "    $(grep -c '^Inst ' "$T/sim.log") pacotes serão instalados"
echo "    tudo certo"
[ "${1:-}" != --verificar ] || exit 0

livre=$(df --output=avail -BG . | tail -1 | tr -dc 0-9)
[ "$livre" -ge 25 ] || erro "são necessários uns 25 GB livres (há $livre GB)."

echo "==> Montando os arquivos do sistema"
[ "${1:-}" != --limpar ] || lb clean --purge || true
lb clean || true
BUILD=$(date +%Y%m%d.%H%M)
rm -rf config/includes.chroot config/packages.chroot
# Os arquivos do Arvelix entram como pacotes .deb, para quem instalou receber atualizações.
# Só o instalador e os ajustes do pendrive são copiados direto para a imagem.
./pacotes/construir-pacotes.sh "$VERSAO+$BUILD" config/packages.chroot config/includes.chroot
echo "    identidade: $IDENTIDADE   build: $BUILD"

echo "==> Construindo a ISO (de 30 a 90 minutos na primeira vez)"
final="$ID_SISTEMA-$VERSAO-$BUILD.iso"
rm -f "$ID_SISTEMA-$VERSAO"-*.iso "$ID_SISTEMA-$VERSAO"-*.sha256 "$ID_SISTEMA"-amd64*.iso
lb config
lb build
iso=$(ls -1 "$ID_SISTEMA"-amd64*.iso 2>/dev/null | head -1 || true)
[ -n "$iso" ] || erro "a ISO não foi gerada. Veja o fim do arquivo build.log."
mv "$iso" "$final"
sha256sum "$final" > "$final.sha256"
[ -z "${SUDO_UID:-}" ] || chown "$SUDO_UID:$SUDO_GID" "$final" "$final.sha256"
echo; echo "Identidade: $IDENTIDADE   Build: $BUILD"; echo "Pronto: $PWD/$final ($(du -h "$final" | cut -f1))"
