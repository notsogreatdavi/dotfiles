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

    Toasts {
        host: bar
    }

    Osd {
        host: bar
    }

    MonitorToast {
        host: bar
    }

    Row {
        id: left
        x: Theme.edge
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingBase

        Image {
            anchors.verticalCenter: parent.verticalCenter
            source: "assets/cloud-" + bar.density.cloud + ".png"

            // esquerdo abre a central, direito o launcher
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => mouse.button === Qt.RightButton
                    ? Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/rofi/launchers/type-7/launcher.sh"])
                    : Panels.central(bar.output, "root")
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
        width: Math.max(0, Math.min(640, bar.width - 2 * (Math.max(left.width, right.width) + Theme.edge + Theme.spacingMd)))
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
        anchors { right: parent.right; rightMargin: Theme.edge; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingMd

        Status {
            density: bar.density
            output: bar.output
        }
        Divider {}
        Indicator {
            density: bar.density
            code: Notifications.dnd ? 0xF009B : 0xF009A
            iconColor: Notifications.dnd ? Theme.textSecondary : Theme.textPrimary
            onClicked: button => button === Qt.RightButton ? Notifications.toggleDnd()
                : Panels.toggle(bar.output, "notifications")

            // aviso ainda não visto
            Rectangle {
                visible: Notifications.unseen
                x: parent.width - width + 2
                y: (parent.height - bar.density.icon) / 2 - 2
                width: 6
                height: 6
                radius: 3
                color: Theme.accentPrimary
            }
        }
        Clock {
            density: bar.density
        }
    }
}
