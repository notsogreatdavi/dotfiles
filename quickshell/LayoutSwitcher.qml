// Os quatro layouts de monitor, no painel de controle e no cartão de monitores
import QtQuick

Rectangle {
    id: root
    required property var density
    // layout com o foco do teclado; vazio quando não há
    property string cursor: ""

    signal picked(string layout)

    height: density.control + 2 * Theme.spacingMicro
    radius: Theme.radiusDefault
    color: Theme.darkBackground

    Row {
        x: Theme.spacingMicro
        y: Theme.spacingMicro
        spacing: Theme.spacingMicro

        Repeater {
            model: Object.keys(Displays.labels)

            PanelButton {
                id: segment
                required property string modelData
                readonly property bool chosen: Displays.mode === modelData

                width: (root.width - 5 * Theme.spacingMicro) / 4
                height: root.density.control
                enabled: Displays.available(modelData)
                focused: root.cursor === modelData
                base: chosen ? Theme.darkElevated : Qt.alpha(Theme.darkElevated, 0)
                onTriggered: root.picked(modelData)

                Label {
                    density: root.density
                    anchors.centerIn: parent
                    text: Displays.labels[segment.modelData]
                    color: !segment.enabled ? Theme.textMuted
                        : segment.chosen || segment.pressed ? Theme.textPrimary
                        : Theme.textSecondary
                    font.pixelSize: root.density.textSmall
                    font.weight: segment.chosen ? Font.Medium : Font.Normal
                }
                Rectangle {
                    visible: segment.chosen
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 6
                    width: 16
                    height: 2
                    color: Theme.accentPrimary
                }
            }
        }
    }
}
