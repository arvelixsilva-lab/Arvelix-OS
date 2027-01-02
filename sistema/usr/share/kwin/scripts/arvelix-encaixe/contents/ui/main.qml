// Divisão de tela do Arvelix: modelos (Win+Z), setas que encaixam como no Windows e sugestão de janelas para o espaço que sobra.
import QtQuick
import QtQuick.Window
import org.kde.kwin
import org.kde.kirigami as Kirigami

Item {
    id: raiz

    // cada modelo é uma lista de espaços [x, y, largura, altura], em fração da tela
    readonly property var modelos: [
        [[0, 0, 1/2, 1], [1/2, 0, 1/2, 1]],
        [[0, 0, 2/3, 1], [2/3, 0, 1/3, 1]],
        [[0, 0, 1/3, 1], [1/3, 0, 1/3, 1], [2/3, 0, 1/3, 1]],
        [[0, 0, 1/2, 1], [1/2, 0, 1/2, 1/2], [1/2, 1/2, 1/2, 1/2]],
        [[0, 0, 1/2, 1/2], [1/2, 0, 1/2, 1/2], [0, 1/2, 1/2, 1/2], [1/2, 1/2, 1/2, 1/2]],
        [[0, 0, 1/4, 1], [1/4, 0, 1/2, 1], [3/4, 0, 1/4, 1]]
    ]
    property var alvo: null          // janela que o modelo vai encaixar
    property var grupo: null         // grupo que está sendo montado
    property var usadas: []          // as que já têm lugar nesta rodada
    property var faltam: []          // espaços ainda vazios
    property rect tela: Qt.rect(0, 0, 1, 1)
    property var visiveis: modelos   // os modelos que cabem nesta tela
    property var mira: [-1, -1]      // modelo e espaço sob o ponteiro, ao arrastar

    // Um grupo são janelas que dividem a tela. xs e ys são as linhas de divisão, em fração da área; cada janela ocupa
    // o retângulo entre quatro linhas, z = [x0, x1, y0, y1]. Mover uma linha ajusta todas as que encostam nela.
    property var grupos: ({})
    property var antes: ({})         // tamanho de cada janela antes do encaixe, para devolver ao soltar
    property var arrasto: null
    property var ligadas: ({})

    readonly property var lugares: ({ e: [0, 1, 0, 2], d: [1, 2, 0, 2], ec: [0, 1, 0, 1], eb: [0, 1, 1, 2], dc: [1, 2, 0, 1], db: [1, 2, 1, 2] })

    function serve(w) {
        return w && w.normalWindow && !w.deleted && !w.fullScreen && w.moveable && w.resizeable;
    }
    function id(w) { return String(w.internalId); }
    function chave(saida) { return saida.name + "|" + Workspace.currentDesktop.id; }
    function areaDe(saida) { return Workspace.clientArea(Workspace.MaximizeArea, saida, Workspace.currentDesktop); }
    function maximizada(w) {
        const a = areaDe(w.output), g = w.frameGeometry;
        return g.width >= a.width - 2 && g.height >= a.height - 2;
    }
    function membro(g, w) { return g ? g.membros.find(m => m.w === w) : undefined; }
    function grupoDe(w) {
        for (const k in grupos) if (membro(grupos[k], w)) return grupos[k];
        return null;
    }

    function novoGrupo(saida, espacos) {
        const linhas = (i, t) => {
            const v = [0, 1];
            for (const e of espacos) for (const p of [e[i], e[i] + e[t]]) if (!v.some(q => Math.abs(q - p) < .001)) v.push(p);
            return v.sort((a, b) => a - b);
        };
        const xs = linhas(0, 2), ys = linhas(1, 3);
        if (xs.length === 3 && ys.length === 2) ys.splice(1, 0, .5);     // assim as metades aceitam virar quartos
        return { xs: xs, ys: ys, membros: [], saida: saida };
    }
    function zona(g, e) {
        const qual = (v, p) => v.findIndex(q => Math.abs(q - p) < .001);
        return [qual(g.xs, e[0]), qual(g.xs, e[0] + e[2]), qual(g.ys, e[1]), qual(g.ys, e[1] + e[3])];
    }

    // O menor tamanho em que o programa mostra tudo, contando a borda da janela
    function minimo(w) {
        const g = w.frameGeometry, c = w.clientGeometry;
        return [Math.max(320, w.minSize.width + Math.max(0, g.width - c.width)), Math.max(200, w.minSize.height + Math.max(0, g.height - c.height))];
    }
    // Posição das linhas em pixels, dando a cada janela pelo menos o mínimo dela
    function resolver(fracoes, inicio, tamanho, pedidos) {
        const p = fracoes.map(f => Math.round(inicio + tamanho * f)), n = p.length - 1;
        const regras = pedidos.slice();
        for (let i = 0; i < n; i++) regras.push([i, i + 1, 90]);
        for (let i = 1; i < n; i++) for (const r of regras) if (r[1] === i) p[i] = Math.max(p[i], p[r[0]] + r[2]);
        for (let i = n - 1; i > 0; i--) for (const r of regras) if (r[0] === i) p[i] = Math.min(p[i], p[r[1]] - r[2]);
        return p;
    }
    function linhasDe(g) {
        const a = areaDe(g.saida), ativos = g.membros.filter(m => !m.w.minimized);
        const min = ativos.map(m => minimo(m.w));
        return {
            a: a,
            x: resolver(g.xs, a.x, a.width, ativos.map((m, i) => [m.z[0], m.z[1], Math.ceil(min[i][0])])),
            y: resolver(g.ys, a.y, a.height, ativos.map((m, i) => [m.z[2], m.z[3], Math.ceil(min[i][1])]))
        };
    }
    function retangulo(l, z) { return Qt.rect(l.x[z[0]], l.y[z[2]], l.x[z[1]] - l.x[z[0]], l.y[z[3]] - l.y[z[2]]); }

    function aplicar(g, menos) {
        g.membros = g.membros.filter(m => m.w && !m.w.deleted && m.w.output === g.saida);
        const l = linhasDe(g);
        for (const m of g.membros) {
            if (m.w === menos || m.w.minimized || m.w.fullScreen || (m.cheia = maximizada(m.w))) continue;
            const r = retangulo(l, m.z), min = minimo(m.w);
            // não coube nem ajustando: a janela sobra por cima da vizinha, mas nunca para fora da tela
            if (min[0] > r.width) { r.width = Math.min(min[0], l.a.width); r.x = Math.min(r.x, l.a.x + l.a.width - r.width); }
            if (min[1] > r.height) { r.height = Math.min(min[1], l.a.height); r.y = Math.min(r.y, l.a.y + l.a.height - r.height); }
            const f = m.w.frameGeometry;
            if (f.x !== r.x || f.y !== r.y || f.width !== r.width || f.height !== r.height) m.w.frameGeometry = r;
        }
    }
    function sair(w) {
        for (const k in grupos) {
            grupos[k].membros = grupos[k].membros.filter(m => m.w !== w);
            if (!grupos[k].membros.length) delete grupos[k];
        }
    }
    function entrar(w, g, z) {
        if (!antes[id(w)] && !maximizada(w) && !w.tile) antes[id(w)] = [w.frameGeometry.width, w.frameGeometry.height];
        sair(w);
        g.membros = g.membros.filter(m => m.z[1] <= z[0] || m.z[0] >= z[1] || m.z[3] <= z[2] || m.z[2] >= z[3]);
        g.membros.push({ w: w, z: z });
        grupos[chave(g.saida)] = g;
        if (w.minimized) w.minimized = false;
        w.setMaximize(false, false);
        if (w.tile) w.tile = null;
        w.frameGeometry = retangulo(linhasDe(g), z);
        aplicar(g);
        Workspace.activeWindow = w;
    }

    function outras() {
        const lista = [];
        for (const w of Workspace.stackingOrder) {
            const aqui = w.onAllDesktops || w.desktops.length === 0 || w.desktops.indexOf(Workspace.currentDesktop) >= 0;
            if (serve(w) && !w.skipTaskbar && aqui && usadas.indexOf(w) < 0) lista.unshift(w);
        }
        return lista;
    }

    // Em que pedaço a janela está: "" solta, "max", ou lado (e, d) e altura (c, b)
    function onde(w) {
        if (maximizada(w)) return "max";
        const g = grupoDe(w);
        if (g && g.xs.length === 3 && g.ys.length === 3) {
            const z = String(membro(g, w).z);
            for (const k in lugares) if (String(lugares[k]) === z) return k;
        }
        const a = areaDe(w.output), f = w.frameGeometry;
        const perto = (p, q) => Math.abs(p - q) <= 4;
        const esq = perto(f.x, a.x), dir = perto(f.x + f.width, a.x + a.width);
        const cima = perto(f.y, a.y), baixo = perto(f.y + f.height, a.y + a.height);
        if (esq === dir) return "";
        const l = esq ? "e" : "d";
        return cima && baixo ? l : cima ? l + "c" : baixo ? l + "b" : "";
    }
    function encaixar(w, lugar, sugerir) {
        let g = grupos[chave(w.output)];
        if (!g || g.saida !== w.output || g.xs.length !== 3 || g.ys.length !== 3 || !g.membros.some(m => m.w !== w && !m.w.minimized)) g = novoGrupo(w.output, [[0, 0, 1/2, 1]]);
        entrar(w, g, lugares[lugar]);
        if (!sugerir || lugar.length > 1) return;
        // se a outra metade já tem dono, não há o que sugerir
        if (g.membros.some(m => m.w !== w && !m.w.minimized)) return;
        usadas = [w];
        grupo = g;
        tela = w.output.geometry;
        faltam = [lugares[lugar === "e" ? "d" : "e"]];
        seguinte();
    }
    function soltar(w) {
        sair(w);
        const t = antes[id(w)];
        delete antes[id(w)];
        return t;
    }

    function lado(para) {
        fechar();
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        const o = onde(w);
        if (o !== "max" && o[0] === para) {        // já está deste lado: com dois monitores, passa para o outro
            if (Workspace.screens.length > 1) { sair(w); para === "e" ? Workspace.slotWindowToPrevScreen() : Workspace.slotWindowToNextScreen(); }
            return;
        }
        encaixar(w, o.length === 2 ? para + o[1] : para, true);
    }
    function seta(para) {           // "c" para cima, "b" para baixo
        fechar();
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        const o = onde(w);
        if (o === "max") { if (para === "b") w.setMaximize(false, false); }
        else if (o === "") { if (para === "c") w.setMaximize(true, true); else w.minimized = true; }
        else if (o.length === 1) encaixar(w, o + para, false);
        else if (o[1] !== para) encaixar(w, o[0], false);
        else if (para === "c") w.setMaximize(true, true);
        else w.minimized = true;
    }

    // Como no Windows, a tela pequena recebe menos modelos: coluna estreita demais não serve para nada
    function cabem(saida) {
        const a = areaDe(saida);
        return modelos.filter(m => m.every(e => e[2] * a.width >= 400 && e[3] * a.height >= 240));
    }
    function abrir() {
        if (modelosJanela.visible || sugestoes.visible) { fechar(); return; }
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        alvo = w;
        tela = w.output.geometry;
        visiveis = cabem(w.output);
        modelosJanela.visible = true;
    }
    function fechar() {
        modelosJanela.visible = false;
        sugestoes.visible = false;
        faltam = [];
        usadas = [];
        alvo = null;
        grupo = null;
    }
    function escolher(modelo, qual) {
        const w = alvo, espacos = visiveis[modelo];
        modelosJanela.visible = false;
        if (!serve(w)) { fechar(); return; }
        grupo = novoGrupo(w.output, espacos);
        tela = w.output.geometry;
        usadas = [w];
        entrar(w, grupo, zona(grupo, espacos[qual]));
        faltam = espacos.filter((_, i) => i !== qual).map(e => zona(grupo, e));
        seguinte();
    }
    function seguinte() {
        sugestoes.visible = false;
        const lista = outras();
        if (!faltam.length || !lista.length) { fechar(); return; }
        sugestoes.janelas = lista;
        sugestoes.lugar = retangulo(linhasDe(grupo), faltam[0]);
        sugestoes.visible = true;
    }
    function preencher(w) {
        const z = faltam[0];
        faltam = faltam.slice(1);
        if (serve(w)) {
            usadas = usadas.concat([w]);
            entrar(w, grupo, z);
        }
        seguinte();
    }

    // ---------------------------------------------------------------- mouse
    function comecou(w) {
        if (!serve(w)) return;
        fechar();
        arrasto = { w: w, mudaTamanho: w.resize };
        if (w.move) { tela = w.output.geometry; visiveis = cabem(w.output); }
    }
    function andou(w, r) {
        if (!arrasto || arrasto.w !== w) return;
        if (arrasto.mudaTamanho) { puxar(w, r, w); return; }
        const s = Workspace.screenAt(Workspace.cursorPos) || w.output;
        if (tela !== s.geometry) { tela = s.geometry; visiveis = cabem(s); }
        const y = Workspace.cursorPos.y - tela.y;
        if (!barra.visible && y <= 6) barra.visible = true;
        else if (barra.visible && y > barra.height + 30) barra.visible = false;
        mira = barra.visible ? painelBarra.sob(Workspace.cursorPos.x - barra.x, Workspace.cursorPos.y - barra.y) : [-1, -1];
    }
    // A borda puxada leva a linha de divisão, e quem encosta nela acompanha
    function puxar(w, r, menos) {
        const g = grupoDe(w);
        if (!g) return;
        const z = membro(g, w).z, a = areaDe(g.saida), l = linhasDe(g);
        const leva = (v, px, i, onde_, ini, tam) => {
            if (i > 0 && i < v.length - 1 && Math.abs(onde_ - px[i]) > 1) v[i] = Math.min(.95, Math.max(.05, (onde_ - ini) / tam));
        };
        leva(g.xs, l.x, z[0], r.x, a.x, a.width);
        leva(g.xs, l.x, z[1], r.x + r.width, a.x, a.width);
        leva(g.ys, l.y, z[2], r.y, a.y, a.height);
        leva(g.ys, l.y, z[3], r.y + r.height, a.y, a.height);
        aplicar(g, menos);
    }
    function terminou(w) {
        if (!arrasto || arrasto.w !== w) return;
        const mudaTamanho = arrasto.mudaTamanho, m = mira;
        arrasto = null;
        mira = [-1, -1];
        barra.visible = false;
        if (mudaTamanho) { puxar(w, w.frameGeometry, null); return; }
        depois.w = w;
        depois.m = m;
        depois.restart();
    }
    Timer {     // o KWin ainda vai encaixar ou maximizar por conta própria; esperar evita uma briga
        id: depois
        property var w: null
        property var m: [-1, -1]
        interval: 60
        onTriggered: {
            const j = w;
            w = null;
            if (!raiz.serve(j)) return;
            if (m[0] >= 0) { raiz.alvo = j; raiz.escolher(m[0], m[1]); return; }
            if (j.tile) {
                raiz.sair(j);
                const o = raiz.onde(j);
                if (raiz.lugares[o]) raiz.encaixar(j, o, true);
                return;
            }
            if (raiz.maximizada(j)) { raiz.sair(j); return; }
            if (raiz.grupoDe(j)) {
                const t = raiz.soltar(j), f = j.frameGeometry, c = Workspace.cursorPos;
                if (t) j.frameGeometry = Qt.rect(Math.round(c.x - (c.x - f.x) / f.width * t[0]), f.y, t[0], t[1]);
            }
        }
    }
    function ligar(w) {
        if (!w || !w.normalWindow || ligadas[id(w)]) return;
        ligadas[id(w)] = true;
        w.interactiveMoveResizeStarted.connect(() => raiz.comecou(w));
        w.interactiveMoveResizeStepped.connect(r => raiz.andou(w, r));
        w.interactiveMoveResizeFinished.connect(() => raiz.terminou(w));
    }
    Component.onCompleted: { for (const w of Workspace.stackingOrder) ligar(w); }
    Connections {
        target: Workspace
        function onWindowAdded(w) { raiz.ligar(w); }
        function onWindowRemoved(w) {
            const g = raiz.grupoDe(w), i = raiz.id(w);
            raiz.sair(w);
            delete raiz.ligadas[i];
            delete raiz.antes[i];
            if (g && g.membros.length) raiz.aplicar(g);
        }
        // quem troca de janela por outro caminho não quer mais a sugestão
        function onWindowActivated(w) {
            if (sugestoes.visible && w && raiz.usadas.indexOf(w) < 0 && raiz.serve(w)) raiz.fechar();
        }
        function onVirtualScreenGeometryChanged() { for (const k in raiz.grupos) raiz.aplicar(raiz.grupos[k]); }
    }

    ShortcutHandler { name: "Arvelix Modelos"; text: "Dividir a tela: escolher um modelo"; sequence: "Meta+Z"; onActivated: raiz.abrir() }
    ShortcutHandler { name: "Arvelix Esquerda"; text: "Encaixar à esquerda e sugerir a outra metade"; sequence: ""; onActivated: raiz.lado("e") }
    ShortcutHandler { name: "Arvelix Direita"; text: "Encaixar à direita e sugerir a outra metade"; sequence: ""; onActivated: raiz.lado("d") }
    ShortcutHandler { name: "Arvelix Cima"; text: "Encaixar para cima ou maximizar"; sequence: ""; onActivated: raiz.seta("c") }
    ShortcutHandler { name: "Arvelix Baixo"; text: "Encaixar para baixo, restaurar ou minimizar"; sequence: ""; onActivated: raiz.seta("b") }

    component Veu: Window {
        default property alias conteudo: dentro.data
        flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        color: "transparent"
        transientParent: null    // sem isto a janela espera por uma principal, que aqui não existe
        x: raiz.tela.x; y: raiz.tela.y; width: raiz.tela.width; height: raiz.tela.height
        Rectangle {
            id: dentro
            anchors.fill: parent
            color: "#59070f26"
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: raiz.fechar() }
        }
    }
    component Caixa: Rectangle {
        color: "#f5101d40"; radius: 16; border { width: 1; color: "#35609c" }
        MouseArea { anchors.fill: parent }      // clique no vazio da caixa não fecha
    }

    Window {    // aparece ao arrastar uma janela até o topo da tela
        id: barra
        visible: false
        transientParent: null
        flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput
        color: "transparent"
        x: raiz.tela.x + Math.round((raiz.tela.width - width) / 2); y: raiz.tela.y
        width: painelBarra.width + 32; height: painelBarra.height + 32
        Rectangle { anchors { fill: parent; topMargin: -16 } color: "#f5101d40"; radius: 16; border { width: 1; color: "#35609c" } }
        Painel { id: painelBarra; modelos: raiz.visiveis; mira: raiz.mira; escala: .62; x: 16; y: 12 }
    }

    Veu {
        id: modelosJanela
        visible: false
        Caixa {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 40 }
            width: coluna.width + 48; height: coluna.height + 40
            Column {
                id: coluna
                anchors.centerIn: parent
                spacing: 16
                Text { text: "Onde fica esta janela?"; color: "#e8eefb"; font { pixelSize: 17; bold: true } }
                Painel { modelos: raiz.visiveis; onEscolhido: (m, e) => raiz.escolher(m, e) }
                Text { text: "Clique no espaço. Depois, escolha as outras janelas. Win+Z de novo fecha."; color: "#a7b7d4"; font.pixelSize: 13 }
            }
        }
    }

    Veu {
        id: sugestoes
        property var janelas: []
        property rect lugar: Qt.rect(0, 0, 1, 1)
        visible: false
        Caixa {
            x: sugestoes.lugar.x - raiz.tela.x + 10; y: sugestoes.lugar.y - raiz.tela.y + 10
            width: sugestoes.lugar.width - 20; height: sugestoes.lugar.height - 20
            Text { id: pergunta; x: 20; y: 16; text: "Qual janela fica aqui?  Clique fora para deixar vazio."; width: parent.width - 40; elide: Text.ElideRight; color: "#e8eefb"; font { pixelSize: 16; bold: true } }
            Flickable {
                anchors { left: parent.left; right: parent.right; top: pergunta.bottom; bottom: parent.bottom; margins: 16 }
                contentHeight: cartoes.height; clip: true
                Flow {
                    id: cartoes
                    width: parent.width; spacing: 12
                    Repeater {
                        model: sugestoes.visible ? sugestoes.janelas : []
                        Rectangle {
                            id: opcao
                            required property var modelData
                            width: Math.min(230, cartoes.width); height: 168; radius: 10
                            color: passa.containsMouse ? "#14466b" : "#0a1430"
                            border { width: passa.containsMouse ? 2 : 1; color: passa.containsMouse ? "#2fd3c6" : "#243d6b" }
                            // fica por baixo da miniatura, que pode não aparecer sem aceleração de vídeo
                            Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 68; width: 64; height: 64; source: opcao.modelData.icon }
                            WindowThumbnail { client: opcao.modelData; x: 10; y: 42; width: parent.width - 20; height: 116 }
                            Kirigami.Icon { id: figura; x: 10; y: 9; width: 24; height: 24; source: opcao.modelData.icon }
                            Text {
                                anchors { left: figura.right; leftMargin: 8; right: parent.right; rightMargin: 8; verticalCenter: figura.verticalCenter }
                                text: opcao.modelData.caption; color: "#e8eefb"; elide: Text.ElideRight; font.pixelSize: 13; textFormat: Text.PlainText
                            }
                            MouseArea { id: passa; anchors.fill: parent; hoverEnabled: true; onClicked: raiz.preencher(opcao.modelData) }
                        }
                    }
                }
            }
        }
    }
}
