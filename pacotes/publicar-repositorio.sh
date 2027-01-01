#!/usr/bin/env bash
# Monta o repositório APT assinado. Uso: publicar-repositorio.sh PASTA_DOS_DEBS PASTA_DO_SITE
# A chave privada já precisa estar no chaveiro do gpg (GNUPGHOME).
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
. ./distro.conf
DEBS=$(readlink -f "$1"); mkdir -p "$2"; S=$(readlink -f "$2"); CHAVE="$PWD/pacotes/arvelix.asc"
esperada=$(gpg --show-keys --with-colons "$CHAVE" | awk -F: '$1=="fpr"{print $10; exit}')
gpg --list-secret-keys "$esperada" >/dev/null 2>&1 || { echo "ERRO: a chave privada não corresponde a pacotes/arvelix.asc" >&2; exit 1; }
B=dists/estavel/main/binary-amd64
mkdir -p "$S/pool/main" "$S/$B"; cp "$DEBS"/*.deb "$S/pool/main/"; cd "$S"
apt-ftparchive packages pool/main > "$B/Packages"; gzip -9kf "$B/Packages"
apt-ftparchive -o APT::FTPArchive::Release::Origin=Arvelix -o APT::FTPArchive::Release::Label=Arvelix \
    -o APT::FTPArchive::Release::Suite=estavel -o APT::FTPArchive::Release::Codename=estavel \
    -o APT::FTPArchive::Release::Architectures="amd64 all" -o APT::FTPArchive::Release::Components=main \
    release dists/estavel > "$S/Release.tmp"; mv "$S/Release.tmp" dists/estavel/Release
gpg --batch --yes -u "$esperada" --clearsign -o dists/estavel/InRelease dists/estavel/Release
gpg --batch --yes -u "$esperada" -abo dists/estavel/Release.gpg dists/estavel/Release
cp "$CHAVE" arvelix.asc; touch .nojekyll
cat > index.html <<H
<!DOCTYPE html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>$NOME: atualizações</title>
<body style="font:16px/1.6 system-ui;max-width:42rem;margin:3rem auto;padding:0 1rem"><h1>$NOME</h1>
<p>Este endereço entrega as atualizações do sistema. Quem usa o $NOME não precisa fazer nada: elas aparecem no Discover.</p>
<p>Chave de assinatura: <a href="arvelix.asc">arvelix.asc</a><br><code>$esperada</code></p>
<p><a href="https://github.com/arvelixsilva-lab/Arvelix-OS">Código do projeto</a></p></body></html>
H
echo "Repositório montado com $(ls pool/main | wc -l) pacotes."
