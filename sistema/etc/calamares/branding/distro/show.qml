/* Apresentação do instalador: o usuário navega por assuntos enquanto os arquivos são copiados.
   Sem clique nenhum, ela anda sozinha; quem clica ganha tempo para ler. Só usa QtQuick, que o instalador já tem. */
import QtQuick

Rectangle {
    id: raiz
    color: "#070f26"
    property int atual: 0
    property color marca: "#ffffff"
    property color corTexto: "#c9d6ea"
    property color acao: "#1a7f95"
    property color realce: "@COR_REALCE@"
    property var assuntos: ["Início", "Vindo do Windows", "Aparência", "Programas", "Segurança", "Trabalho", "Depois"]

    Image { anchors.fill: parent; source: "fundo.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true }

    // chamadas pelo Calamares quando a instalação começa e termina
    function onActivate() { relogio.restart() }
    function onLeave() { relogio.stop() }
    function ir(i) { atual = (i + assuntos.length) % assuntos.length; relogio.stop(); pausa.restart() }

    Timer { id: relogio; interval: 15000; repeat: true; onTriggered: raiz.atual = (raiz.atual + 1) % raiz.assuntos.length }
    Timer { id: pausa; interval: 60000; onTriggered: relogio.restart() }

    component Botao: Rectangle {
        property alias rotulo: r.text
        property bool marcado: false
        signal clicado()
        implicitWidth: r.implicitWidth + 24
        implicitHeight: 30
        radius: 15
        color: marcado ? raiz.acao : m.containsMouse ? "#2b4674" : "#1a2c52"
        border.color: marcado ? raiz.realce : "#35507f"
        Text { id: r; anchors.centerIn: parent; color: parent.marcado ? "white" : raiz.marca; font.pixelSize: 13 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicado() }
        Accessible.role: Accessible.Button
        Accessible.name: rotulo
        Accessible.onPressAction: clicado()
    }
    component Titulo: Text { width: parent.width; wrapMode: Text.WordWrap; color: raiz.marca; font.pixelSize: 25; font.bold: true }
    component Corpo: Text { width: parent.width; wrapMode: Text.WordWrap; color: raiz.corTexto; font.pixelSize: 15; lineHeight: 1.25 }
    component Pagina: Column {
        property int indice
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 14
        opacity: raiz.atual === indice ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }

    // assuntos no alto
    Flow {
        id: topo
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 18 }
        spacing: 7
        Repeater { model: raiz.assuntos; Botao { rotulo: modelData; marcado: raiz.atual === index; onClicado: raiz.ir(index) } }
    }

    Item {
        id: area
        anchors { top: topo.bottom; bottom: rodape.top; left: parent.left; right: parent.right; leftMargin: 34; rightMargin: 34; topMargin: 8; bottomMargin: 4 }

        Pagina {
            indice: 0
            Image { source: "logo.png"; width: 84; height: 84; smooth: true; mipmap: true; fillMode: Image.PreserveAspectFit }
            Titulo { text: "Instalar e usar" }
            Corpo { text: "O @NOME@ foi feito no Brasil com um objetivo: dar a qualquer pessoa um computador fácil, seguro e bonito, sem pagar licença e sem precisar entender de Linux." }
            Corpo { text: "Ele é baseado no Debian, um dos sistemas livres mais antigos e estáveis do mundo. A instalação leva alguns minutos: enquanto isso, clique nos assuntos acima para conhecer o sistema." }
        }

        Pagina {
            indice: 1
            id: windows
            property int item: 0
            property var pares: [
                ["Explorador de Arquivos", "Dolphin", "Aperte Windows+E, como sempre. Documentos, Downloads e pendrives ficam na lateral."],
                ["Word, Excel e PowerPoint", "LibreOffice", "Já vem instalado e abre os arquivos do Office. Documentos com formatação complexa podem mudar um pouco."],
                ["Painel de Controle", "Configurações", "Procure pelo que você quer mudar: tela, som, impressora, Wi-Fi."],
                ["Microsoft Store", "Discover", "A loja de programas. Ela também mostra as atualizações."],
                ["Outlook", "Thunderbird", "E-mail e agenda, com Gmail, Outlook e contas da empresa."],
                ["Programas .exe", "Central Arvelix", "Nem todos funcionam. Ao abrir um .exe, o sistema mostra as alternativas."]
            ]
            Titulo { text: "O que você usava, e onde fica agora" }
            Corpo { text: "Clique no que você usava no Windows:" }
            Flow {
                width: parent.width
                spacing: 7
                Repeater { model: windows.pares; Botao { rotulo: modelData[0]; marcado: windows.item === index; onClicado: { windows.item = index; raiz.ir(1) } } }
            }
            Rectangle {
                width: parent.width; height: 108; radius: 12; color: "#0f1f42"; border.color: "#35507f"
                Column {
                    anchors { fill: parent; margins: 16 }
                    spacing: 6
                    Text { text: windows.pares[windows.item][1]; color: raiz.realce; font.pixelSize: 20; font.bold: true }
                    Corpo { text: windows.pares[windows.item][2] }
                }
            }
        }

        Pagina {
            indice: 2
            id: aparencia
            property string tema: "cruzeiro"
            property bool escuro: false
            property var temas: [["cruzeiro", "Cruzeiro"], ["guanabara", "Guanabara"], ["lencois", "Lençóis"], ["cataratas", "Cataratas"], ["tucano", "Tucano"], ["onca", "Onça"], ["araravermelha", "Arara-vermelha"], ["aurora", "Aurora"]]
            Titulo { text: "Com a sua cara, e a cara do Brasil" }
            Row {
                width: parent.width
                spacing: 20
                Image {
                    id: amostra
                    width: Math.min(parent.width * 0.52, (area.height - 90) * 16 / 9); height: width * 9 / 16
                    source: "file:///usr/share/distro/temas/" + aparencia.tema + (aparencia.escuro ? "-escuro.png" : "-claro.png")
                    asynchronous: true; smooth: true; fillMode: Image.PreserveAspectCrop
                    Rectangle {   // barra de tarefas de mentira, para dar a ideia da tela
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 20; color: aparencia.escuro ? "#1b2027" : "#f1f4f7"; opacity: 0.93
                        Row {
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 7 }
                            spacing: 6
                            Repeater { model: ["#1467e6", "#3daee9", "#ff7139", "#27ae60"]; Rectangle { width: 11; height: 11; radius: 3; color: modelData } }
                        }
                    }
                }
                Column {
                    width: parent.width - amostra.width - 20
                    spacing: 10
                    Flow {
                        width: parent.width; spacing: 7
                        Repeater { model: aparencia.temas; Botao { rotulo: modelData[1]; marcado: aparencia.tema === modelData[0]; onClicado: { aparencia.tema = modelData[0]; raiz.ir(2) } } }
                    }
                    Row {
                        spacing: 7
                        Botao { rotulo: "Claro"; marcado: !aparencia.escuro; onClicado: { aparencia.escuro = false; raiz.ir(2) } }
                        Botao { rotulo: "Escuro"; marcado: aparencia.escuro; onClicado: { aparencia.escuro = true; raiz.ir(2) } }
                    }
                    Corpo { font.pixelSize: 13; text: "São mais de vinte temas, com fotos reais. Escolha o seu depois, na Central Arvelix > Aparência." }
                }
            }
        }

        Pagina {
            indice: 3
            Titulo { text: "Seus programas em um clique" }
            Corpo { text: "<b>Já vêm prontos:</b> Firefox, LibreOffice, Thunderbird, VLC, leitor de PDF, fotos, câmera e scanner." }
            Corpo { text: "<b>Para instalar quando quiser:</b> Chrome, WhatsApp, Spotify, Zoom, Telegram, AnyDesk, Discord, Steam e milhares de outros, pela loja ou na Central Arvelix > Programas." }
            Corpo { text: "Nada de procurar instalador na internet: a loja baixa de um lugar conhecido e mantém tudo atualizado." }
        }

        Pagina {
            indice: 4
            Titulo { text: "Deu problema? Volte atrás" }
            Corpo { text: "<b>Pontos de restauração:</b> criados sozinhos antes de mudanças no sistema. Voltar a um deles não apaga seus arquivos. Se o computador não ligar, aperte F4 várias vezes ao iniciar e escolha um ponto no menu." }
            Corpo { text: "<b>Atualizações de segurança:</b> entram sozinhas, sem reiniciar o computador no meio do seu trabalho." }
            Corpo { text: "<b>Firewall ligado</b> desde o começo. E um lembrete: ponto de restauração não é backup. Guarde uma cópia do que é importante em outro lugar." }
        }

        Pagina {
            indice: 5
            Titulo { text: "Pronto para o trabalho" }
            Corpo { text: "<b>Usuário da empresa:</b> entre no domínio, seja Active Directory ou Samba, sem usar o terminal." }
            Corpo { text: "<b>Pastas da rede:</b> as do servidor aparecem ao lado das suas." }
            Corpo { text: "<b>Inventário:</b> o agente do GLPI é instalado com um clique." }
            Corpo { text: "Tudo fica na Central Arvelix > Conectar à empresa. Em casa, você pode ignorar essa página." }
        }

        Pagina {
            indice: 6
            Titulo { text: "Quando terminar" }
            Corpo { text: "<b>1.</b> Clique em Concluir, reinicie e retire o pendrive quando a tela apagar." }
            Corpo { text: "<b>2.</b> Entre com a senha que você criou. A Central Arvelix abre sozinha." }
            Corpo { text: "<b>3.</b> Escolha um tema, instale seus programas e confira a impressora." }
            Corpo { text: "<b>Atalhos que continuam iguais:</b> tecla Windows abre o menu, Windows+E os arquivos, Windows+V a área de transferência, Windows+L bloqueia e Print Screen captura a tela." }
        }
    }

    Item {
        id: rodape
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14; leftMargin: 34; rightMargin: 34 }
        height: 30
        Botao { anchors.left: parent.left; rotulo: "Anterior"; onClicado: raiz.ir(raiz.atual - 1) }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Repeater { model: raiz.assuntos.length; Rectangle { width: raiz.atual === index ? 20 : 8; height: 8; radius: 4; color: raiz.atual === index ? raiz.realce : "#3b5280"; Behavior on width { NumberAnimation { duration: 180 } } } }
        }
        Botao { anchors.right: parent.right; rotulo: "Próximo"; onClicado: raiz.ir(raiz.atual + 1) }
    }
}
