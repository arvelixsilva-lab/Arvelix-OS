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
# Galeria: as miniaturas que o próprio sistema usa
G=$(mktemp -d); dpkg-deb -x pool/main/arvelix-temas_*.deb "$G"; dpkg-deb -x pool/main/arvelix-fotos_*.deb "$G"
mkdir -p temas; cp "$G"/usr/share/distro/temas/*.png temas/; cp "$G/usr/share/doc/arvelix-fotos/CREDITOS.txt" creditos-fotos.txt
galeria=$(grep -v '^#' "$G/usr/share/distro/temas.conf" | while IFS='|' read -r id nome _; do
    [ -z "$id" ] || for m in claro escuro; do echo "<figure><img loading=\"lazy\" src=\"temas/$id-$m.png\" alt=\"Tema $nome, $m\"><figcaption>$nome, $m</figcaption></figure>"; done; done)
rm -rf "$G"
botao=; [ -z "$BAIXAR" ] || botao="<p><a class=\"b\" href=\"$BAIXAR\">Baixar o $NOME</a></p>"
cat > index.html <<H
<!DOCTYPE html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>$NOME: atualizações</title>
<body style="font:16px/1.6 system-ui;max-width:62rem;margin:3rem auto;padding:0 1rem"><style>.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(14rem,1fr));gap:1rem}figure{margin:0}.b{display:inline-block;padding:.7rem 1.4rem;border-radius:.6rem;background:#14708c;color:#fff;text-decoration:none;font-weight:600}img{width:100%;border-radius:.6rem;display:block}</style><h1>$NOME</h1>
$botao
<p>Este endereço entrega as atualizações do sistema. Quem usa o $NOME não precisa fazer nada: elas aparecem no Discover.</p>
<p>Chave de assinatura: <a href="arvelix.asc">arvelix.asc</a><br><code>$esperada</code></p>
<p><a href="https://github.com/arvelixsilva-lab/Arvelix-OS">Código do projeto</a></p>
<h2>Temas</h2><div class="g">$galeria</div>
<p><a href="creditos-fotos.txt">Créditos e licenças das fotos</a></p></body></html>
H
echo "Repositório montado com $(ls pool/main | wc -l) pacotes."
