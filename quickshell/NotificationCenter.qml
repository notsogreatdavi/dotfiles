// Central de notificações: o que chegou, do mais novo ao mais antigo
import QtQuick
import Quickshell
import "notifications.js" as Logic

Item {
    id: root
    required property var density
    // altura livre abaixo da barra
    required property real maxHeight

    readonly property var entries: Notifications.entries
    // de cima para baixo: o que o j k percorre
    readonly property var items: (entries.length ? [{ id: "clear", buttons: 0 }] : [])
        .concat({ id: "dnd", buttons: 0 })
        .concat(entries.map(entry => ({ id: entry.key, buttons: entry.buttons.length })))

    // "clear", "dnd" ou a chave de um aviso; button -1 é o item inteiro
    property var cursor: ({ id: "", button: -1 })
    property int position: 0

    function at(id) {
        return items.findIndex(item => item.id === id)
    }

    function select(next) {
        cursor = next
        position = Math.max(0, at(next.id))
        Qt.callLater(reveal)
    }

    // o primeiro aviso, ou o primeiro com botão quando o atalho pede as ações
    function start() {
        const wanted = Notifications.wantsAction ? entries.find(entry => entry.buttons.length) : null
        const entry = wanted ?? entries[0]
        select({ id: entry ? entry.key : "dnd", button: wanted ? 0 : -1 })
        Notifications.wantsAction = false
    }

    // rola a lista até o aviso em foco
    function reveal() {
        const index = entries.findIndex(entry => entry.key === cursor.id)
        const card = index < 0 ? null : cards.itemAt(index)
        if (!card) return
        if (card.y < list.contentY) list.contentY = card.y
        else if (card.y + card.height > list.contentY + list.height)
            list.contentY = card.y + card.height - list.height
    }

    function activate() {
        if (cursor.id === "clear") Notifications.clear()
        else if (cursor.id === "dnd") Notifications.toggleDnd()
        else {
            const button = Notifications.find(cursor.id)?.buttons[Math.max(0, cursor.button)]
            if (button) Notifications.invoke(cursor.id, button.id)
        }
    }

    function key(code, text) {
        if (code === Qt.Key_Escape) Panels.close(true)
        else if (code === Qt.Key_Return || code === Qt.Key_Enter || code === Qt.Key_Space) activate()
        else if (text === "d") {
            if (Notifications.find(cursor.id)) Notifications.dismiss(cursor.id)
        } else select(Logic.move(items, cursor, text))
    }

    onItemsChanged: if (cursor.id !== "") select(Logic.refocus(items, cursor, position))

    implicitWidth: frame.implicitWidth
    implicitHeight: frame.implicitHeight

    Component.onCompleted: start()

    Connections {
        target: Panels
        function onKeyPressed(code, text) { root.key(code, text) }
    }

    // o atalho das ações com a central já aberta
    Connections {
        target: Notifications
        function onWantsActionChanged() {
            if (Notifications.wantsAction) root.start()
        }
    }

    PanelFrame {
        id: frame
        anchors.fill: parent
        density: root.density
        title: "Notificações"

        actions: PanelButton {
            visible: root.entries.length > 0
            width: clearLabel.implicitWidth + 2 * Theme.spacingMd
            height: root.density.control
            base: Theme.darkBackground
            border { width: 1; color: Theme.darkBorder }
            focused: root.cursor.id === "clear"
            onTriggered: Notifications.clear()

            Label {
                id: clearLabel
                density: root.density
                anchors.centerIn: parent
                text: "Limpar"
                font.weight: Font.Medium
            }
        }

        PanelButton {
            id: dnd
            width: frame.inner
            height: root.density.control + Theme.spacingBase
            base: Theme.darkBackground
            focused: root.cursor.id === "dnd"
            onTriggered: {
                root.select({ id: "dnd", button: -1 })
                Notifications.toggleDnd()
            }

            Icon {
                id: bell
                x: Theme.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                code: Notifications.dnd ? 0xF009B : 0xF009A
                size: root.density.icon
                color: Notifications.dnd ? Theme.accentPrimary : Theme.textSecondary
            }
            Label {
                density: root.density
                anchors { left: bell.right; leftMargin: Theme.spacingBase; verticalCenter: parent.verticalCenter }
                text: "Não perturbe"
            }
            Mono {
                density: root.density
                anchors { right: parent.right; rightMargin: Theme.spacingMd; verticalCenter: parent.verticalCenter }
                text: Notifications.dnd ? "ligado" : "desligado"
            }
        }

        Column {
            visible: root.entries.length === 0
            width: frame.inner
            topPadding: Theme.spacingLg
            bottomPadding: Theme.spacingLg
            spacing: Theme.spacingMd

            // cloud mark pixel em 2×
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "assets/cloud-pixel.png"
                width: 96
                height: 56
                smooth: false
            }
            Label {
                density: root.density
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nenhuma notificação"
                color: Theme.textSecondary
            }
        }

        Flickable {
            id: list
            visible: root.entries.length > 0
            width: frame.inner
            height: Math.min(contentHeight, root.maxHeight - frame.chrome - dnd.height - footer.height - 2 * Theme.spacingMd)
            contentHeight: stack.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: stack
                width: parent.width
                spacing: Theme.spacingBase

                Repeater {
                    id: cards

                    model: ScriptModel {
                        values: root.entries
                        objectProp: "key"
                    }

                    PanelButton {
                        id: item
                        required property var modelData
                        readonly property bool current: root.cursor.id === modelData.key

                        width: stack.width
                        height: card.height + 2 * Theme.spacingBase
                        base: current ? Theme.darkElevated : Theme.darkBackground
                        focused: current && root.cursor.button < 0
                        border { width: card.critical ? 1 : 0; color: Theme.statusError }
                        onTriggered: {
                            const first = modelData.buttons[0]
                            if (first) Notifications.invoke(modelData.key, first.id)
                        }

                        // direito dispensa; o esquerdo é do próprio botão
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            onClicked: Notifications.dismiss(item.modelData.key)
                        }

                        Card {
                            id: card
                            x: Theme.spacingMd
                            y: Theme.spacingBase
                            width: parent.width - 2 * Theme.spacingMd
                            density: root.density
                            entry: item.modelData
                            focusedButton: item.current ? root.cursor.button : -1
                            onInvoked: id => Notifications.invoke(item.modelData.key, id)
                        }
                    }
                }
            }
        }

        Mono {
            id: footer
            density: root.density
            width: frame.inner
            elide: Text.ElideRight
            text: Logic.hint(root.cursor.id, root.items[root.at(root.cursor.id)]?.buttons ?? 0)
        }
    }
}
