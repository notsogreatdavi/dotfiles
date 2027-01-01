// Conteúdo de um aviso, na tela e na central: app, tempo, título, corpo e botões
import QtQuick
import "notifications.js" as Logic

Column {
    id: root
    required property var density
    required property var entry
    // botão em foco na central; -1 nenhum
    property int focusedButton: -1
    readonly property bool critical: entry.urgency === 2

    signal invoked(string id)

    spacing: Theme.spacingMicro

    Item {
        width: parent.width
        height: root.density.icon

        Icon {
            id: mark
            visible: picture.status !== Image.Ready
            code: root.entry.glyph || 0xF009A
            size: root.density.icon
            color: root.critical ? Theme.statusError : Theme.textSecondary
        }
        Image {
            id: picture
            width: root.density.icon
            height: width
            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectFit
            source: root.entry.image
        }
        Label {
            density: root.density
            anchors {
                left: mark.right
                leftMargin: Theme.spacingBase
                right: time.left
                rightMargin: Theme.spacingBase
                verticalCenter: parent.verticalCenter
            }
            elide: Text.ElideRight
            text: root.entry.app
            color: Theme.textSecondary
            font.pixelSize: root.density.textSmall
        }
        Mono {
            id: time
            density: root.density
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: Logic.ago(root.entry.time, Notifications.now)
        }
    }

    Label {
        density: root.density
        width: parent.width
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: root.entry.title
        font.weight: Font.DemiBold
    }

    Label {
        density: root.density
        visible: text !== ""
        width: parent.width
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
        text: root.entry.text
        color: Theme.textSecondary
    }

    Flow {
        visible: root.entry.buttons.length > 0
        width: parent.width
        topPadding: Theme.spacingMicro
        spacing: Theme.spacingBase

        Repeater {
            model: root.entry.buttons

            PanelButton {
                required property var modelData
                required property int index

                width: Math.min(root.width, name.implicitWidth + 2 * Theme.spacingMd)
                height: root.density.control
                base: Theme.darkBackground
                border { width: 1; color: Theme.darkBorder }
                focused: root.focusedButton === index
                onTriggered: root.invoked(modelData.id)

                Label {
                    id: name
                    density: root.density
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 2 * Theme.spacingBase)
                    elide: Text.ElideRight
                    text: parent.modelData.label
                    font.weight: Font.Medium
                }
            }
        }
    }
}
