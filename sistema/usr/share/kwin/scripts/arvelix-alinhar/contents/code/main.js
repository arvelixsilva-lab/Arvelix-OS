// No Wayland, duas barras na mesma borda são empilhadas, mesmo que caibam lado a lado. Este script, que só o perfil
// Dock com a hora embaixo liga, desce a que ficou em cima. Ela não reserva espaço: quem reserva é a dos programas.
const vistas = [];

function barras() {
    return workspace.windowList().filter(w => w.dock && !w.deleted && String(w.resourceClass).indexOf("plasmashell") >= 0);
}

function alinhar() {
    const todas = barras();
    for (const b of todas) {
        const g = b.frameGeometry, t = b.output.geometry;
        const fundo = t.y + t.height;
        // só a barra curta, encostada no canto direito e fora do fundo
        if (g.width > t.width / 2 || g.height > t.height / 4 || Math.abs(g.x + g.width - t.x - t.width) > 24 || g.y + g.height >= fundo || g.y < t.y + t.height / 2)
            continue;
        const ocupado = todas.some(o => o !== b && o.output === b.output && o.frameGeometry.y + o.frameGeometry.height > g.y + g.height &&
            o.frameGeometry.x < g.x + g.width && o.frameGeometry.x + o.frameGeometry.width > g.x);
        if (!ocupado)
            b.frameGeometry = { x: g.x, y: fundo - g.height, width: g.width, height: g.height };
    }
}

function acompanhar(w) {
    if (!w.dock || vistas.indexOf(w) >= 0)
        return;
    vistas.push(w);
    w.frameGeometryChanged.connect(alinhar);
    alinhar();
}

workspace.windowAdded.connect(acompanhar);
workspace.windowRemoved.connect(w => {
    const i = vistas.indexOf(w);
    if (i >= 0)
        vistas.splice(i, 1);
});
workspace.windowList().forEach(acompanhar);
