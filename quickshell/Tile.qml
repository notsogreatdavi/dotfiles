// Botão de liga e desliga do painel: ícone, nome, estado e, se houver, atalho para o menu
import QtQuick

PanelButton {
    id: root
    required property var density
    required property int code
    required property string title
    property string sub: ""
    property bool on: false
    property bool more: false

    signal opened()

    implicitHeight: density.control + Theme.spacingBase + Theme.spacingMd
    base: on ? Theme.darkElevated : Theme.darkBackground

    Rectangle {
        id: badge
        x: Theme.spacingBase
        anchors.verticalCenter: parent.verticalCenter
        width: root.density.control
        height: width
        radius: Theme.radiusDefault
        color: root.on ? Theme.accentPrimary : Theme.darkBorder

        Icon {
            anchors.centerIn: parent
            code: root.code
            size: root.density.icon
            color: !root.enabled ? Theme.textMuted : root.on ? Theme.darkBackground : Theme.textSecondary
        }
    }

    Column {
        anchors {
            left: badge.right
            leftMargin: Theme.spacingBase
            right: parent.right
            rightMargin: root.more ? chevron.width : Theme.spacingBase
            verticalCenter: parent.verticalCenter
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.title
            color: root.enabled ? Theme.textPrimary : Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: root.density.text
            font.weight: Font.Medium
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.sub
            // sobre dark.border o text.secondary não dá 4.5:1
            color: !root.enabled ? Theme.textMuted : root.pressed ? Theme.textPrimary : Theme.textSecondary
            font.family: Theme.fontMono
            font.pixelSize: root.density.textSmall
        }
    }

    Item {
        id: chevron
        visible: root.more
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: root.density.icon + 2 * Theme.spacingBase

        Icon {
            anchors.centerIn: parent
            code: 0xF0142
            size: root.density.icon
            color: Theme.textSecondary
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.opened()
        }
    }

    // traço de estrato: item ligado
    Rectangle {
        visible: root.on && root.enabled
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - 6
        width: 16
        height: 2
        color: Theme.accentPrimary
    }
}
