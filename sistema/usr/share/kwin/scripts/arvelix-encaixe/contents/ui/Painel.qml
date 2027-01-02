// Os cartões com os modelos de divisão, usados pelo Win+Z e pela barra que aparece ao arrastar
import QtQuick

Grid {
    id: painel
    property var modelos: []
    property var mira: [-1, -1]     // modelo e espaço acesos pelo arrasto
    property real escala: 1
    signal escolhido(int modelo, int espaco)
    columns: 3; spacing: 14 * escala

    // Que espaço está neste ponto da janela; no arrasto o ponteiro não chega até aqui
    function sob(px, py) {
        for (let i = 0; i < cartoes.count; i++) {
            const c = cartoes.itemAt(i), p = c ? c.mapFromItem(null, px, py) : null;
            if (!p || p.x < 0 || p.y < 0 || p.x > c.width || p.y > c.height) continue;
            const fx = (p.x - 7) / (c.width - 14), fy = (p.y - 7) / (c.height - 14);
            const k = modelos[i].findIndex(e => fx >= e[0] && fx < e[0] + e[2] && fy >= e[1] && fy < e[1] + e[3]);
            if (k >= 0) return [i, k];
        }
        return [-1, -1];
    }

    Repeater {
        id: cartoes
        model: painel.modelos.length
        Rectangle {
            id: cartao
            required property int index
            width: 176 * painel.escala; height: 108 * painel.escala
            radius: 10; color: "#0a1430"; border { width: 1; color: "#243d6b" }
            Repeater {
                model: painel.modelos[cartao.index] || []
                Rectangle {
                    id: espaco
                    required property var modelData
                    required property int index
                    readonly property real lx: cartao.width - 14
                    readonly property real ly: cartao.height - 14
                    readonly property bool aceso: aponta.containsMouse || (painel.mira[0] === cartao.index && painel.mira[1] === index)
                    x: 7 + modelData[0] * lx; y: 7 + modelData[1] * ly
                    width: modelData[2] * lx - (modelData[0] + modelData[2] > .99 ? 0 : 4)
                    height: modelData[3] * ly - (modelData[1] + modelData[3] > .99 ? 0 : 4)
                    radius: 6
                    color: aceso ? "#1a9fb0" : "#26417a"
                    border { width: aceso ? 2 : 0; color: "#2fd3c6" }
                    Accessible.role: Accessible.Button
                    Accessible.name: "Modelo " + (cartao.index + 1) + ", espaço " + (index + 1)
                    MouseArea { id: aponta; anchors.fill: parent; hoverEnabled: true; onClicked: painel.escolhido(cartao.index, espaco.index) }
                }
            }
        }
    }
}
