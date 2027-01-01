// Hora e data no centro do papel de parede, atrás de todas as janelas
import QtQuick
import Quickshell

// Janela do Qt que o i3 não gerencia: um PanelWindow viraria dock
Window {
    id: root
    required property var modelData

    // a regra do picom casa pelo nome
    title: "stratus-wallclock"
    // sem receber o mouse, o foco que segue o ponteiro continua funcionando no desktop vazio
    flags: Qt.X11BypassWindowManagerHint | Qt.FramelessWindowHint
        | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput
    color: "transparent"
    visible: true
    width: 680
    height: 224
    x: modelData.x + Math.round((modelData.width - width) / 2)
    y: modelData.y + Math.round((modelData.height - height) / 2)

    // uma janela nova nasce no topo da pilha; só dá para baixar depois que ela existe no X
    Component.onCompleted: Qt.callLater(root.lower)

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.centerIn: parent

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            // antialiasing subpixel em janela transparente deixa franja colorida
            renderType: Text.CurveRendering
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.pixelSize: 144
            font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("pt_BR").toString(clock.date, "dddd, d 'de' MMMM")
            renderType: Text.CurveRendering
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.pixelSize: 20
            font.weight: Font.Medium
        }
    }
}
