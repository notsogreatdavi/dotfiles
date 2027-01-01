// Botão quadrado só com ícone
import QtQuick

PanelButton {
    id: root
    required property var density
    required property int code
    property color tint: Theme.textPrimary

    width: density.control
    height: width
    base: Theme.darkElevated

    Icon {
        anchors.centerIn: parent
        code: root.code
        size: root.density.icon
        color: root.tint
    }
}
