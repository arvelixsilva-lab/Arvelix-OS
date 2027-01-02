#!/bin/bash
# Sobe a área de trabalho do Plasma do Debian 13 numa tela virtual e passa por todos os perfis.
set -u
export XDG_RUNTIME_DIR=/tmp/wlp HOME=/tmp/casa2 XDG_CURRENT_DESKTOP=KDE XDG_SESSION_TYPE=wayland KWIN_COMPOSE=Q LIBGL_ALWAYS_SOFTWARE=1 QT_QUICK_BACKEND=software
mkdir -p $XDG_RUNTIME_DIR $HOME/.config; chmod 700 $XDG_RUNTIME_DIR
kwin_wayland --virtual --width 1600 --height 900 --no-lockscreen --socket wayland-8 > /tmp/kwin2.log 2>&1 &
sleep 6; export WAYLAND_DISPLAY=wayland-8 QT_QPA_PLATFORM=wayland
plasmashell > /tmp/plasmashell.log 2>&1 &
js() { gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript "$1"; }
for _ in $(seq 30); do js 'print(1)' > /dev/null 2>&1 && break; sleep 1; done
sleep 4
# uma barra de quem já usava, com dois programas fixados
js "panels().forEach(function (p) { p.remove(); }); var p = new Panel; p.addWidget('org.kde.plasma.kickoff'); var t = p.addWidget('org.kde.plasma.icontasks');
t.currentConfigGroup = ['General']; t.writeConfig('launchers', ['applications:kcalc.desktop', 'applications:org.kde.dolphin.desktop']); p.addWidget('org.kde.plasma.notes');" > /dev/null
[ "$(distro-perfil extras)" = org.kde.plasma.notes ] || { echo "::error::não viu o item acrescentado: $(distro-perfil extras)"; exit 1; }
falhou=0
ver() { # perfil, painéis, menu, tarefas
    distro-perfil "$1" || { echo "::error::$1 não montou"; tail -20 /tmp/plasmashell.log; falhou=1; return; }
    sleep 2
    tem=$(js "var n = panels().length, x = []; panels().forEach(function (p) { p.widgets().forEach(function (w) { x.push(w.type.replace('org.kde.plasma.', ''));
        if (w.type.indexOf('tasks') > 0 || w.type.indexOf('taskmanager') > 0) { w.currentConfigGroup = ['General']; x.push('[' + w.readConfig('launchers') + ']'); } }); }); print(n + ' ' + x.join(' '));")
    echo "$1: $tem"
    case "$tem" in *"'$2 "*) ;; *) echo "::error::$1 devia ter $2 painéis"; falhou=1 ;; esac
    for q in "$3" "$4" "kcalc.desktop,applications:org.kde.dolphin" systemtray digitalclock; do case "$tem" in *"$q"*) ;; *) echo "::error::$1 sem $q"; falhou=1 ;; esac; done
}
ver classico 1 kicker taskmanager; ver moderno 1 kickoff icontasks; ver dock 2 kickoff icontasks
distro-perfil relogio baixo || falhou=1; [ "$(distro-perfil relogio)" = baixo ] || falhou=1; ver dock 2 kickoff icontasks
js "print(panels().map(function (p) { return p.location; }).join(' '))" | grep -q 'bottom bottom' || { echo '::error::a hora não foi para baixo'; falhou=1; }
distro-perfil relogio cima; js "print(panels().map(function (p) { return p.location; }).join(' '))" | grep -q top || { echo '::error::a hora não voltou para cima'; falhou=1; }
ver compacto 1 kickoff icontasks; ver arvelix 1 kickoff icontasks
[ -z "$(distro-perfil extras)" ] || falhou=1
kill %1 %2 2> /dev/null; exit $falhou
