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
    property var usadas: []          // as que já têm lugar nesta rodada
    property var faltam: []          // espaços ainda vazios
    property rect area: Qt.rect(0, 0, 1, 1)
    property rect tela: Qt.rect(0, 0, 1, 1)

    function serve(w) {
        return w && w.normalWindow && !w.deleted && !w.fullScreen && w.moveable && w.resizeable;
    }
    function areaDe(w) {
        return Workspace.clientArea(Workspace.MaximizeArea, w);
    }
    function espaco(e) {
        const x = Math.round(area.x + area.width * e[0]), y = Math.round(area.y + area.height * e[1]);
        return Qt.rect(x, y, Math.round(area.x + area.width * (e[0] + e[2])) - x, Math.round(area.y + area.height * (e[1] + e[3])) - y);
    }
    function colocar(w, e) {
        if (w.minimized) w.minimized = false;
        w.setMaximize(false, false);
        if (w.tile) w.tile = null;
        w.frameGeometry = espaco(e);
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

    // Em que pedaço da tela a janela está, pelas bordas que ela toca: "" solta, "max", ou lado (e, d) e altura (c, b)
    function onde(w) {
        const a = areaDe(w), g = w.frameGeometry;
        const perto = (p, q) => Math.abs(p - q) <= 4;
        const esq = perto(g.x, a.x), dir = perto(g.x + g.width, a.x + a.width);
        const cima = perto(g.y, a.y), baixo = perto(g.y + g.height, a.y + a.height);
        if (esq && dir) return cima && baixo ? "max" : "";
        if (!esq && !dir) return "";
        const l = esq ? "e" : "d";
        return cima && baixo ? l : cima ? l + "c" : baixo ? l + "b" : "";
    }
    function metade(w, l) {
        if (w.tile) w.tile = null;
        l === "e" ? Workspace.slotWindowQuickTileLeft() : Workspace.slotWindowQuickTileRight();
    }
    function quarto(w, q) {
        area = areaDe(w);
        colocar(w, [q[0] === "d" ? 1/2 : 0, q[1] === "b" ? 1/2 : 0, 1/2, 1/2]);
    }
    function lado(para) {
        fechar();
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        const o = onde(w);
        if (o[0] === para) {        // já está deste lado: com dois monitores, passa para o outro
            if (Workspace.screens.length > 1) para === "e" ? Workspace.slotWindowToPrevScreen() : Workspace.slotWindowToNextScreen();
            return;
        }
        if (o.length === 2) { quarto(w, para + o[1]); return; }
        metade(w, para);
        area = areaDe(w);
        tela = w.output.geometry;
        usadas = [w];
        // se a outra metade já tem dono, não há o que sugerir
        if (outras().some(x => !x.minimized && x.output === w.output && onde(x)[0] === (para === "e" ? "d" : "e"))) { usadas = []; return; }
        faltam = [[para === "e" ? 1/2 : 0, 0, 1/2, 1]];
        seguinte();
    }
    function seta(para) {           // "c" para cima, "b" para baixo
        fechar();
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        const o = onde(w);
        if (o === "max") { if (para === "b") w.setMaximize(false, false); }
        else if (o === "") { if (para === "c") w.setMaximize(true, true); else w.minimized = true; }
        else if (o.length === 1) quarto(w, o + para);
        else if (o[1] !== para) metade(w, o[0]);
        else if (para === "c") w.setMaximize(true, true);
        else w.minimized = true;
    }

    function abrir() {
        if (modelosJanela.visible || sugestoes.visible) { fechar(); return; }
        const w = Workspace.activeWindow;
        if (!serve(w)) return;
        alvo = w;
        area = areaDe(w);
        tela = w.output.geometry;
        modelosJanela.visible = true;
    }
    function fechar() {
        modelosJanela.visible = false;
        sugestoes.visible = false;
        faltam = [];
        usadas = [];
        alvo = null;
    }
    function escolher(modelo, qual) {
        modelosJanela.visible = false;
        if (!serve(alvo)) { fechar(); return; }
        usadas = [alvo];
        colocar(alvo, modelos[modelo][qual]);
        faltam = modelos[modelo].filter((_, i) => i !== qual);
        seguinte();
    }
    function seguinte() {
        sugestoes.visible = false;
        const lista = outras();
        if (!faltam.length || !lista.length) { fechar(); return; }
        sugestoes.janelas = lista;
        sugestoes.lugar = espaco(faltam[0]);
        sugestoes.visible = true;
    }
    function preencher(w) {
        if (serve(w)) {
            usadas = usadas.concat([w]);
            colocar(w, faltam[0]);
        }
        faltam = faltam.slice(1);
        seguinte();
    }

    // quem troca de janela por outro caminho não quer mais a sugestão
    Connections {
        target: Workspace
        function onWindowActivated(w) {
            if (sugestoes.visible && w && raiz.usadas.indexOf(w) < 0 && raiz.serve(w)) raiz.fechar();
        }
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
                Grid {
                    columns: 3; spacing: 14
                    Repeater {
                        model: raiz.modelos.length
                        Rectangle {
                            id: cartao
                            required property int index
                            width: 176; height: 108; radius: 10; color: "#0a1430"; border { width: 1; color: "#243d6b" }
                            Repeater {
                                model: raiz.modelos[cartao.index]
                                Rectangle {
                                    required property var modelData
                                    required property int index
                                    x: 7 + modelData[0] * 162; y: 7 + modelData[1] * 94
                                    width: modelData[2] * 162 - 4 + (modelData[0] + modelData[2] > .99 ? 4 : 0)
                                    height: modelData[3] * 94 - 4 + (modelData[1] + modelData[3] > .99 ? 4 : 0)
                                    radius: 6
                                    color: aponta.containsMouse ? "#1a9fb0" : "#26417a"
                                    border { width: aponta.containsMouse ? 2 : 0; color: "#2fd3c6" }
                                    Accessible.role: Accessible.Button
                                    Accessible.name: "Modelo " + (cartao.index + 1) + ", espaço " + (index + 1)
                                    MouseArea { id: aponta; anchors.fill: parent; hoverEnabled: true; onClicked: raiz.escolher(cartao.index, parent.index) }
                                }
                            }
                        }
                    }
                }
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
