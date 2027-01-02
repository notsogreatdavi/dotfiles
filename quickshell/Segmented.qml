// Controle segmentado: uma opção escolhida, com traço de estrato
import QtQuick

Rectangle {
    id: root
    required property var density
    // [{ id, label }]
    required property var options
    property string value: ""
    // opção com o foco do teclado; vazio quando não há
    property string cursor: ""
    // ids que não podem ser escolhidos agora
    property var disabled: []

    signal picked(string id)

    height: density.control + 2 * Theme.spacingMicro
    radius: Theme.radiusDefault
    color: Theme.darkBackground

    Row {
        x: Theme.spacingMicro
        y: Theme.spacingMicro
        spacing: Theme.spacingMicro

        Repeater {
            model: root.options

            PanelButton {
                id: segment
                required property var modelData
                readonly property bool chosen: root.value === modelData.id

                width: (root.width - (root.options.length + 1) * Theme.spacingMicro) / root.options.length
                height: root.density.control
                enabled: !root.disabled.includes(modelData.id)
                focused: root.cursor === modelData.id
                base: chosen ? Theme.darkElevated : Qt.alpha(Theme.darkElevated, 0)
                onTriggered: root.picked(modelData.id)

                Label {
                    density: root.density
                    anchors.centerIn: parent
                    text: segment.modelData.label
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
