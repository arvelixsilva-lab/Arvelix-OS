import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: apresentacao
    Timer { interval: 12000; running: apresentacao.activatedInCalamares; repeat: true; onTriggered: apresentacao.goToNextSlide() }

    component Cartao: Slide {
        property string titulo
        property string texto
        Rectangle {
            anchors.fill: parent
            color: "#f3f6fb"
            Column {
                anchors.centerIn: parent
                width: parent.width * 0.74
                spacing: 18
                Image { anchors.horizontalCenter: parent.horizontalCenter; source: "logo.png"; width: 96; height: 96; smooth: true; fillMode: Image.PreserveAspectFit }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: titulo; color: "@COR_MARCA@"; font.pixelSize: 28; font.bold: true }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: texto; color: "#3a4456"; font.pixelSize: 17; lineHeight: 1.3 }
            }
        }
    }

    Cartao { titulo: "Instalando o @NOME@"; texto: "Leva alguns minutos. Você já pode deixar o computador trabalhando." }
    Cartao { titulo: "Tudo no lugar de sempre"; texto: "Menu iniciar, barra de tarefas, Ctrl+C e Ctrl+V. A tecla Windows abre o menu e Windows+E abre seus arquivos." }
    Cartao { titulo: "Seus documentos do Office abrem aqui"; texto: "O LibreOffice já vem instalado e abre arquivos do Word, Excel e PowerPoint." }
    Cartao { titulo: "Programas em um clique"; texto: "Chrome, Spotify, Zoom e muitos outros estão no app de boas-vindas e na loja." }
    Cartao { titulo: "Deu problema? Volte atrás"; texto: "O sistema cria pontos de restauração sozinho antes das atualizações. Seus arquivos não são afetados." }
}
