import QtQuick
import Quickshell

Item {
    id: root
    required property var density

    implicitWidth: content.implicitWidth
    implicitHeight: density.barHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingBase

        Text {
            anchors.baseline: time.baseline
            // o locale abrevia com ponto ("qui.")
            text: Qt.locale("pt_BR").toString(clock.date, "ddd d MMM").replace(/\./g, "")
            color: Theme.textSecondary
            font.family: Theme.fontSans
            font.pixelSize: root.density.textSmall
            font.weight: Font.Medium
        }
        Text {
            id: time
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: root.density.text
            font.weight: Font.Medium
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/polybar/custom/scripts/rofi-calendar-menu.sh"])
    }
}
