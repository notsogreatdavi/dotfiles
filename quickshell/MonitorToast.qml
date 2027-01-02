// Cartão ao plugar um monitor, no centro inferior do monitor em foco. PopupWindow não pega o foco
import QtQuick
import Quickshell

PopupWindow {
    id: root
    // barra do monitor, a quem a janela fica presa
    required property var host
    // espaço para a sombra; a máscara deixa o clique passar por ele
    readonly property int margin: 32

    anchor.window: host
    anchor.rect.x: (host.width - card.implicitWidth) / 2 - margin
    anchor.rect.y: host.modelData.height - 80 - card.implicitHeight - margin
    anchor.adjustment: PopupAdjustment.None
    implicitWidth: card.implicitWidth + 2 * margin
    implicitHeight: card.implicitHeight + 2 * margin
    visible: Displays.offer !== "" && I3State.focused === host.output
    color: "transparent"
    mask: Region { item: area }

    // sem isto a pausa fica presa quando a janela some com o mouse em cima
    onVisibleChanged: if (!visible) Displays.hovered = false

    Item {
        id: area
        x: root.margin
        y: root.margin
        width: card.implicitWidth
        height: card.implicitHeight

        HoverHandler {
            onHoveredChanged: Displays.hovered = hovered
        }

        MonitorCard {
            id: card
            density: root.host.density
        }
    }
}
