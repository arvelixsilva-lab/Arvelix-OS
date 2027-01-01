import QtQuick

Rectangle {
    id: raiz
    color: "@SPLASH_FUNDO@"
    property int stage

    Image {
        anchors.fill: parent
        source: "images/fundo.jpg"
        fillMode: Image.PreserveAspectCrop
    }
    Image {
        id: logo
        anchors.centerIn: parent
        source: "file:///usr/share/icons/hicolor/scalable/apps/distro-logo.svg"
        sourceSize: Qt.size(160, 160)
        SequentialAnimation on scale {
            loops: Animation.Infinite
            NumberAnimation { from: 1; to: 1.06; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.06; to: 1; duration: 900; easing.type: Easing.InOutSine }
        }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: logo.bottom; topMargin: 36 }
        text: "Preparando sua área de trabalho…"
        color: "@SPLASH_TEXTO@"
        font { family: "Inter"; pointSize: 13 }
    }
}
