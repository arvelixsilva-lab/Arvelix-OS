// Barra única embaixo: iniciar, programas fixados, bandeja, relógio e "mostrar área de trabalho".
var barra = new Panel;
barra.location = "bottom";
barra.height = 2 * Math.ceil(gridUnit * 2.5 / 2);
barra.floating = false;

// Dois espaçadores: ligados centralizam os ícones, desligados somem (ver distro-barra).
function espacador() {
    var e = barra.addWidget("org.kde.plasma.panelspacer");
    e.currentConfigGroup = ["General"];
    e.writeConfig("expanding", false);
    e.writeConfig("length", 0);
}
espacador();
var iniciar = barra.addWidget("org.kde.plasma.kickoff");
iniciar.currentConfigGroup = ["General"];
iniciar.writeConfig("icon", "distro-logo");
iniciar.currentConfigGroup = ["Shortcuts"];
iniciar.writeConfig("global", "Alt+F1");

var tarefas = barra.addWidget("org.kde.plasma.icontasks");
tarefas.currentConfigGroup = ["General"];
tarefas.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:firefox-esr.desktop",
    "applications:org.kde.discover.desktop",
    "applications:libreoffice-writer.desktop",
    "applications:libreoffice-calc.desktop"
]);

espacador();
barra.addWidget("org.kde.plasma.marginsseparator");
barra.addWidget("org.kde.plasma.systemtray");
var relogio = barra.addWidget("org.kde.plasma.digitalclock");
relogio.currentConfigGroup = ["Appearance"];
relogio.writeConfig("showDate", true);
barra.addWidget("org.kde.plasma.showdesktop");

var areas = desktopsForActivity(currentActivity());
for (var i = 0; i < areas.length; i++) {
    areas[i].wallpaperPlugin = "org.kde.image";
}
