// Botão com texto dos diálogos de duas respostas
import QtQuick

PanelButton {
    id: root
    required property var density
    required property string text

    width: caption.implicitWidth + 2 * Theme.spacingMd
    height: density.control
    base: Theme.darkBackground
    border { width: 1; color: Theme.darkBorder }

    Label {
        id: caption
        density: root.density
        anchors.centerIn: parent
        text: root.text
        font.weight: Font.Medium
    }
}
