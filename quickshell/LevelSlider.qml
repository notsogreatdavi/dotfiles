// Nível de volume ou brilho: arrastar, roda do mouse ou h l
import QtQuick

Item {
    id: root
    required property var density
    required property int code
    property real level: 0
    property string label: Math.round(level * 100) + "%"
    property bool focused: false
    property bool dimmed: false

    signal moved(real level)
    signal stepped(int direction)

    readonly property real fill: Math.max(0, Math.min(1, level))
    readonly property color tint: enabled && !dimmed ? Theme.accentPrimary : Theme.textMuted

    implicitHeight: density.control

    Icon {
        id: icon
        x: Theme.spacingBase
        anchors.verticalCenter: parent.verticalCenter
        code: root.code
        size: root.density.icon
        color: root.enabled ? Theme.textSecondary : Theme.textMuted
    }

    Item {
        id: track
        anchors {
            left: icon.right
            right: value.left
            leftMargin: Theme.spacingBase
            rightMargin: Theme.spacingBase
            verticalCenter: parent.verticalCenter
        }
        height: 16

        Rectangle {
            y: 4
            width: parent.width
            height: 8
            radius: Theme.radiusDefault
            color: Theme.darkBorder
        }
        Rectangle {
            y: 4
            width: parent.width * root.fill
            height: 8
            radius: Theme.radiusDefault
            color: root.tint
        }
        Rectangle {
            x: Math.min(parent.width - width, parent.width * root.fill)
            width: 8
            height: 16
            color: root.enabled ? Theme.textPrimary : Theme.textMuted
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function pick(x) { root.moved(Math.max(0, Math.min(1, x / width))) }
            onPressed: mouse => pick(mouse.x)
            onPositionChanged: mouse => pick(mouse.x)
        }
    }

    Text {
        id: value
        anchors { right: parent.right; rightMargin: Theme.spacingBase; verticalCenter: parent.verticalCenter }
        width: root.density.control + Theme.spacingBase
        horizontalAlignment: Text.AlignRight
        text: root.enabled ? root.label : "-"
        color: root.enabled ? Theme.textSecondary : Theme.textMuted
        font.family: Theme.fontMono
        font.pixelSize: root.density.text
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y !== 0) root.stepped(wheel.angleDelta.y > 0 ? 1 : -1)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.focused
        radius: Theme.radiusDefault
        color: "transparent"
        border { width: 2; color: Theme.accentPrimary }
    }
}
