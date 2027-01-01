// Item de status da barra: ícone, valor opcional e área de clique da altura da barra
import QtQuick

Item {
    id: root
    required property var density
    required property int code
    property color iconColor: Theme.textPrimary
    property string value: ""
    property color valueColor: Theme.textPrimary

    signal clicked(int button)
    signal scrolled(int direction)

    implicitWidth: content.implicitWidth
    implicitHeight: density.barHeight

    Row {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingMicro

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            code: root.code
            size: root.density.icon
            color: root.iconColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.value !== ""
            text: root.value
            color: root.valueColor
            font.family: Theme.fontMono
            font.pixelSize: root.density.text
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse.button)
        onWheel: wheel => {
            if (wheel.angleDelta.y !== 0) root.scrolled(wheel.angleDelta.y > 0 ? 1 : -1)
        }
    }
}
