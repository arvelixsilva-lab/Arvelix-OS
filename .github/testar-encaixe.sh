#!/bin/bash
# Sobe o KWin do Debian 13 numa tela virtual e confere a divisão de tela e os atalhos do Arvelix.
set -u
export XDG_RUNTIME_DIR=/tmp/wl HOME=/tmp/casa XDG_CURRENT_DESKTOP=KDE XDG_SESSION_TYPE=wayland KWIN_COMPOSE=Q LIBGL_ALWAYS_SOFTWARE=1
mkdir -p $XDG_RUNTIME_DIR $HOME/.config; chmod 700 $XDG_RUNTIME_DIR
kwin_wayland --virtual --width 1600 --height 900 --no-lockscreen --socket wayland-9 > /tmp/kwin.log 2>&1 &
sleep 8
WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland kcalc > /dev/null 2>&1 &
sleep 6
acoes=$(gdbus call --session --dest org.kde.kglobalaccel --object-path /component/kwin --method org.kde.kglobalaccel.Component.shortcutNames)
for n in Modelos Esquerda Direita Cima Baixo; do
    case "$acoes" in *"Arvelix $n"*) ;; *) echo "::error::a extensão não registrou Arvelix $n"; tail -40 /tmp/kwin.log; exit 1 ;; esac
done
distro-atalhos windows || echo "(sem o plasmashell e o krunner aqui, parte dos atalhos não existe)"
n=0
ver() {
    gdbus call --session --dest org.kde.kglobalaccel --object-path /component/kwin --method org.kde.kglobalaccel.Component.invokeShortcut "Arvelix $1" > /dev/null; sleep 2
    n=$((n + 1)); echo "const g = workspace.activeWindow.frameGeometry; print('ARV$n', g.x, g.y, g.width, g.height);" > /tmp/v$n.js
    gdbus call --session --dest org.kde.KWin --object-path /Scripting --method org.kde.kwin.Scripting.loadScript /tmp/v$n.js v$n > /dev/null
    gdbus call --session --dest org.kde.KWin --object-path /Scripting --method org.kde.kwin.Scripting.start > /dev/null; sleep 1
    tem=$(grep -a -o "ARV$n .*" /tmp/kwin.log | cut -d' ' -f2-); echo "$1: $tem"
    [ "$tem" = "$2" ] || { echo "::error::$1 devia dar $2"; tail -40 /tmp/kwin.log; exit 1; }
}
ver Esquerda "0 0 800 900"; ver Cima "0 0 800 450"; ver Direita "800 0 800 450"; ver Baixo "800 0 800 900"; ver Baixo "800 450 800 450"
if grep -a 'arvelix-encaixe.*\(Error\|error\|is not\)' /tmp/kwin.log; then exit 1; fi
kill %1 %2 2> /dev/null; exit 0
