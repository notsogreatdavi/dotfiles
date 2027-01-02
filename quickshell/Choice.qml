// Botão com texto dos diálogos de duas respostas
import QtQuick

PanelButton {
    id: root
    required property var density
    required property string text
    // ação que não se desfaz
    property bool danger: false

    width: caption.implicitWidth + 2 * Theme.spacingMd
    height: density.control
    base: Theme.darkBackground
    border { width: danger ? 0 : 1; color: Theme.darkBorder }

    // cheio de status.error, sem o realce de hover que apagaria o texto escuro
    Binding on color {
        when: root.danger
        value: Theme.statusError
    }

    Label {
        id: caption
        density: root.density
        anchors.centerIn: parent
        text: root.text
        color: root.danger ? Theme.darkBackground : Theme.textPrimary
        font.weight: Font.Medium
    }
}
