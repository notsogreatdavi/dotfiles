// Barra contínua colada no topo: marca e workspaces, título, status
import QtQuick
import Quickshell

PanelWindow {
    id: bar

    // monitor desta barra, dado pelo Variants. Nada aqui pode derivar de "screen": ele muda
    // enquanto o i3 posiciona o dock, e com alturas diferentes isso vira laço entre os dois
    required property var modelData
    readonly property string output: modelData.name
    // density.internal na tela do notebook
    readonly property var density: Theme.density(output.startsWith("eDP"))
    readonly property int edge: Theme.spacingBase + Theme.spacingMicro

    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: density.barHeight
    color: Qt.alpha(Theme.darkBackground, Theme.opacityDesktop)

    component Divider: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 16
        color: Theme.darkBorder
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Theme.darkBorder
    }

    Row {
        id: left
        x: bar.edge
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingBase

        Image {
            anchors.verticalCenter: parent.verticalCenter
            source: "assets/cloud-" + bar.density.cloud + ".png"

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/rofi/launchers/type-7/launcher.sh"])
            }
        }
        Divider {}
        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            output: bar.output
            density: bar.density
        }
    }

    Text {
        anchors.centerIn: parent
        // centralizado no monitor, sem invadir o lado mais largo
        width: Math.max(0, Math.min(640, bar.width - 2 * (Math.max(left.width, right.width) + bar.edge + Theme.spacingMd)))
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: I3State.outputs[bar.output]?.title ?? ""
        color: Theme.textSecondary
        font.family: Theme.fontSans
        font.pixelSize: bar.density.text
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: bar.edge; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingMd

        Status {
            density: bar.density
        }
        Divider {}
        Indicator {
            density: bar.density
            code: Dunst.paused ? 0xF009B : 0xF009A
            iconColor: Dunst.paused ? Theme.textSecondary : Theme.textPrimary
            onClicked: button => button === Qt.RightButton ? Dunst.togglePause() : Dunst.history()
        }
        Clock {
            density: bar.density
        }
    }
}
