// Avisos no canto superior direito do monitor em foco. PopupWindow é override-redirect: fica
// sobre a tela cheia sem o i3 gerenciar e sem pegar o foco
import QtQuick
import Quickshell

PopupWindow {
    id: root
    // barra do monitor, a quem a janela fica presa
    required property var host
    // espaço para a sombra; a máscara deixa o clique passar por ele
    readonly property int margin: 32
    readonly property bool active: Notifications.toasts.length > 0 && I3State.focused === host.output

    anchor.window: host
    anchor.rect.x: host.width - Theme.edge - host.density.panelWidth - margin
    anchor.rect.y: host.density.barHeight + Theme.edge - margin
    anchor.adjustment: PopupAdjustment.None
    implicitWidth: host.density.panelWidth + 2 * margin
    implicitHeight: Math.max(1, column.height) + 2 * margin
    visible: active
    color: "transparent"
    mask: Region { item: column }

    // sem isto a pausa fica presa quando a janela some com o mouse em cima
    onVisibleChanged: if (!visible) Notifications.hovered = false
    Component.onDestruction: Notifications.hovered = false

    Column {
        id: column
        x: root.margin
        y: root.margin
        width: root.host.density.panelWidth
        spacing: Theme.spacingBase

        HoverHandler {
            onHoveredChanged: Notifications.hovered = hovered
        }

        Repeater {
            model: ScriptModel {
                values: root.active ? Notifications.toasts : []
                objectProp: "key"
            }

            Surface {
                id: toast
                required property var modelData

                width: column.width
                height: card.height + 2 * Theme.spacingMd

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusRound
                    color: toast.modelData.urgency === 0 ? Theme.darkBackground : "transparent"
                    border { width: 1; color: card.critical ? Theme.statusError : Theme.darkBorderFloat }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        const key = toast.modelData.key
                        const first = toast.modelData.buttons[0]
                        if (mouse.button === Qt.RightButton) Notifications.dismissShown()
                        else if (mouse.button === Qt.MiddleButton && first) Notifications.invoke(key, first.id)
                        else Notifications.dismiss(key)
                    }
                }

                Card {
                    id: card
                    x: Theme.spacingMd
                    y: Theme.spacingMd
                    width: parent.width - 2 * Theme.spacingMd
                    density: root.host.density
                    entry: toast.modelData
                    onInvoked: id => Notifications.invoke(toast.modelData.key, id)
                }
            }
        }
    }
}
