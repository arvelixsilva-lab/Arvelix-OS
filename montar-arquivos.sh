#!/usr/bin/env bash
# Copia sistema/ para a pasta de destino trocando @NOME@ etc. e instala a arte.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
. ./distro.conf
D="${1:?uso: montar-arquivos.sh DESTINO}"
[ ! -e "$D" ] || { echo "ERRO: $D já existe; use uma pasta nova." >&2; exit 1; }
case "$IDENTIDADE" in
    cruzeiro) COR_MARCA='#0b2450'; COR_REALCE='#2fd3c6' ;;
    arara)    COR_MARCA='#0a3fa8'; COR_REALCE='#ffc61a' ;;
    *) echo "ERRO: IDENTIDADE em distro.conf deve ser cruzeiro ou arara." >&2; exit 1 ;;
esac
mkdir -p "$D"; cp -a sistema/. "$D/"
grep -rlIE '@(NOME|VERSAO|CODINOME|SITE|ID_SISTEMA|IDENTIDADE|COR_MARCA|COR_REALCE)@' "$D" | while read -r f; do
    sed -i "s|@NOME@|$NOME|g; s|@VERSAO@|$VERSAO|g; s|@CODINOME@|$CODINOME|g; s|@SITE@|$SITE|g; s|@ID_SISTEMA@|$ID_SISTEMA|g; s|@IDENTIDADE@|$IDENTIDADE|g; s|@COR_MARCA@|$COR_MARCA|g; s|@COR_REALCE@|$COR_REALCE|g" "$f"
done
# foto ORIGEM DESTINO [escurecer]: recorta em 16:9, ajusta para 4K e apaga os metadados
foto() {
    local larg extra=()
    larg=$(identify -format '%w' "$1[0]")
    [ "$larg" -ge 1920 ] || echo "AVISO: $1 tem só $larg px de largura e pode ficar borrada." >&2
    [ "${3:-}" != escurecer ] || extra=(-modulate '100,75' -channel RGB -evaluate multiply 0.5 +channel -fill '#0a1838' -colorize 25)
    convert "$1[0]" -auto-orient -resize 3840x2160^ -gravity center -extent 3840x2160 "${extra[@]}" -strip -quality 84 "$2"
}
# Uma foto sua em marca/fotos tem preferência sobre a baixada
achar() { find marca/fotos marca/fotos/baixadas -maxdepth 1 -type f -iregex ".*/$1\.\(jpe?g\|png\|webp\)" | head -1; }
credito() { grep "^$1|" marca/fotos/lista.conf || true; }
./marca/fotos/baixar.sh

# Sem site próprio, as linhas de endereço (opcionais) ficam de fora
case "$SITE" in *example.*) sed -i '/_URL=/d' "$D/usr/share/distro/os-release"; echo "AVISO: SITE em distro.conf ainda é de exemplo." >&2 ;; esac

# Temas: um papel de parede, uma miniatura e um "tema global" do Plasma para cada modo
install -Dm644 marca/temas.conf "$D/usr/share/distro/temas.conf"
mkdir -p "$D/usr/share/distro/temas"
while IFS='|' read -r id nome grupo _ _; do
    case "$id" in ''|\#*) continue ;; esac
    for modo in claro escuro; do
        if [ $modo = claro ]; then icones=breeze; sf='#f3f6fb'; st='#3a4456'; else icones=breeze-dark; sf='#0b1220'; st='#d5dcec'; fi
        W="$D/usr/share/wallpapers/distro-$id-$modo"
        mkdir -p "$W/contents/images"
        propria=$(achar "$id-$modo"); clara=$(achar "$id-claro"); I="$W/contents/images/3840x2160"
        if [ -n "$propria" ]; then foto "$propria" "$I.jpg"; I="$I.jpg"
        elif [ -n "$clara" ]; then foto "$clara" "$I.jpg" escurecer; I="$I.jpg"
        else cp "marca/fundos/$id-$modo.png" "$I.png"; I="$I.png"; fi
        # autor e licença aparecem nas configurações de papel de parede
        c=$(credito "$id-$modo"); [ -n "$c" ] || c=$(credito "$id-claro")
        IFS='|' read -r _ _ autor licenca _ _ <<< "${c:-||$NOME|CC-BY-SA-4.0||}"
        printf '{"KPlugin":{"Id":"distro-%s-%s","Name":"%s %s","Authors":[{"Name":"%s"}],"License":"%s"}}\n' "$id" $modo "$nome" $modo "$autor" "$licenca" > "$W/metadata.json"
        # As Configurações exigem o nome .png; o conteúdo é JPEG, que fica nítido em 960 px sem pesar (o formato é lido do conteúdo)
        convert "$I" -resize 960x540! -strip -quality 88 "jpeg:$D/usr/share/distro/temas/$id-$modo.png"
        L="$D/usr/share/plasma/look-and-feel/distro.$id.$modo"
        mkdir -p "$L"; cp -r modelos/tema/. "$L/"
        mkdir -p "$L/contents/previews"; cp "$D/usr/share/distro/temas/$id-$modo.png" "$L/contents/previews/preview.png"
        sed -i "s|@TEMA@|$id|g; s|@MODO@|$modo|g; s|@TITULO@|$nome $modo|g; s|@GRUPO@|$grupo|g; s|@CORES@|Distro-$id-$modo|g; s|@ICONES@|$icones|g; s|@SPLASH_FUNDO@|$sf|g; s|@SPLASH_TEXTO@|$st|g; s|@NOME@|$NOME|g; s|@VERSAO@|$VERSAO|g" \
            "$L/metadata.json" "$L/contents/defaults" "$L/contents/splash/Splash.qml"
        # Tela de apresentação: o papel de parede suavizado, e a miniatura que as Configurações mostram
        mkdir -p "$L/contents/splash/images"
        recorte=(); [ "$id" != "$IDENTIDADE" ] || recorte=(-crop 1920x1080+40+560 +repage)   # sem a constelação atrás do logotipo
        convert "$I" "${recorte[@]}" -resize 1920x1080! -fill "$sf" -colorize 38 -strip -quality 82 "$L/contents/splash/images/fundo.jpg"
        convert "$L/contents/splash/images/fundo.jpg" -resize 960x540! \( "marca/logos/$IDENTIDADE.png" -resize 133x \) -gravity center -geometry +0-21 -composite \
            -fill "$st" -draw "roundrectangle 400,362 560,369 3,3" -strip -quality 90 "jpeg:$L/contents/previews/splash.png"
    done
done < marca/temas.conf
echo "$IDENTIDADE" > "$D/usr/share/distro/identidade"
# Estilos do Plasma e bordas de janela próprios
python3 marca/gerar-estilos.py "$D"
# Esquemas de cores: Breeze com a cor de destaque de cada tema
C="$D/usr/share/color-schemes"; mkdir -p "$C"
cores() { # id modo nome cor base
    sed "s/61,174,233/$4/g; s/^ColorScheme=.*/ColorScheme=Distro-$1-$2/; /^Name\[/d; s/^Name=.*/Name=$3 $2/" "marca/breeze/$5.colors" > "$C/Distro-$1-$2.colors"
}
while IFS='|' read -r id nome _ claro escuro; do
    case "$id" in ''|\#*) continue ;; esac
    cores "$id" claro "$nome" "$claro" BreezeLight
    cores "$id" escuro "$nome" "$escuro" BreezeDark
done < marca/temas.conf
# As cores do tema padrão valem desde a primeira sessão, antes de o usuário escolher um tema
{ echo; echo "[General]"; echo "ColorScheme=Distro-$IDENTIDADE-claro"; echo
  awk '/^\[/ { ok = /^\[(Colors:|ColorEffects:|WM\])/ } ok' "$C/Distro-$IDENTIDADE-claro.colors"; } >> "$D/etc/xdg/kdeglobals"
# Fotos avulsas
find marca/fotos/extras -type f -iregex '.*\.\(jpe?g\|png\|webp\)' | sort | while read -r f; do
    n=$(basename "${f%.*}"); W="$D/usr/share/wallpapers/distro-foto-$(echo "$n" | tr ' ' '-')"
    mkdir -p "$W/contents/images"
    foto "$f" "$W/contents/images/3840x2160.jpg"
    printf '{"KPlugin":{"Id":"%s","Name":"%s"}}\n' "$(basename "$W")" "$(echo "$n" | tr '_-' '  ')" > "$W/metadata.json"
done
# Créditos, como pedem as licenças CC BY e CC BY-SA
mkdir -p "$D/usr/share/doc/arvelix-fotos"
{
    echo "FOTOS DO $NOME"
    echo
    echo "As fotos foram recortadas em 16:9 e redimensionadas; as versões escuras também foram escurecidas."
    echo "As versões alteradas seguem a mesma licença da foto original."
    while IFS='|' read -r id _ autor licenca titulo _; do
        case "$id" in ''|\#*) continue ;; esac
        tipo=${licenca#CC }; tipo=${tipo% *}
        printf '\n%s (tema %s)\n  Autor: %s\n  Licença: %s, https://creativecommons.org/licenses/%s/%s/\n  Original: https://commons.wikimedia.org/wiki/File:%s\n' \
            "$titulo" "${id%-*}" "$autor" "$licenca" "$(echo "$tipo" | tr '[:upper:]' '[:lower:]')" "${licenca##* }" "$(echo "$titulo" | tr ' ' '_')"
    done < marca/fotos/lista.conf
    echo; sed 1,2d marca/fotos/CREDITOS.txt
} > "$D/usr/share/doc/arvelix-fotos/CREDITOS.txt"
# Logotipo
install -Dm644 marca/logos/$IDENTIDADE.svg "$D/usr/share/icons/hicolor/scalable/apps/distro-logo.svg"
install -Dm644 marca/logos/$IDENTIDADE.png "$D/usr/share/pixmaps/distro-logo.png"
install -Dm644 marca/logos/$IDENTIDADE.png "$D/etc/calamares/branding/distro/logo.png"
convert marca/fundos/$IDENTIDADE-escuro.png -resize 1200x -gravity center -crop 1000x360+0+0 +repage \( marca/logos/$IDENTIDADE.png -resize 270x \) -gravity center -composite "$D/etc/calamares/branding/distro/capa.png"
# Abertura da Central Arvelix
convert marca/fundos/$IDENTIDADE-escuro.png -crop 3840x1300+0+450 +repage -resize 1600x -strip -quality 88 "$D/usr/share/distro/faixa.jpg"
# Fundo da apresentação do instalador: a arte escura do tema padrão, só o canto sem desenho atrás do texto
convert marca/fundos/$IDENTIDADE-escuro.png -crop 1900x1069+0+1000 +repage -resize 1280x720! -fill '#070f26' -colorize 35 -quality 88 "$D/etc/calamares/branding/distro/fundo.jpg"
convert marca/logos/$IDENTIDADE.png -resize 120x "$D/usr/share/distro/logo-inicio.png"
# Dono correto (o projeto pode estar na pasta do usuário)
[ "$(id -u)" != 0 ] || chown -R root:root "$D"
