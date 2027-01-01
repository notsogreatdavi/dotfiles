// Volume e brilho no centro inferior do monitor em foco, sem foco e sem clique. Aparece mesmo
// com a tela bloqueada: o i3lock repassa essas teclas e não há nada a esconder
import QtQuick
import Quickshell

PopupWindow {
    id: root
    // barra do monitor, a quem a janela fica presa
    required property var host
    readonly property var density: host.density
    readonly property int margin: 32
    readonly property var level: Notifications.osd

    anchor.window: host
    anchor.rect.x: (host.width - density.osdWidth) / 2 - margin
    anchor.rect.y: host.modelData.height - 80 - density.osdHeight - margin
    anchor.adjustment: PopupAdjustment.None
    implicitWidth: density.osdWidth + 2 * margin
    implicitHeight: density.osdHeight + 2 * margin
    visible: level !== null && I3State.focused === host.output
    color: "transparent"
    mask: Region {}

    Surface {
        x: root.margin
        y: root.margin
        width: root.density.osdWidth
        height: root.density.osdHeight

        Icon {
            x: Theme.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            code: root.level?.code ?? 0
            size: root.density.osdIcon
        }
        Row {
            x: 2 * Theme.spacingMd + root.density.osdIcon
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingMicro

            Repeater {
                model: 20

                Rectangle {
                    required property int index

                    width: root.density.osdBlock
                    height: width
                    color: index < (root.level?.filled ?? 0) ? Theme.accentPrimary : Theme.darkBorder
                }
            }
        }
        Mono {
            density: root.density
            anchors { right: parent.right; rightMargin: Theme.spacingMd; verticalCenter: parent.verticalCenter }
            text: root.level?.label ?? ""
            color: Theme.textPrimary
            font.pixelSize: root.density.text
        }
    }
}
