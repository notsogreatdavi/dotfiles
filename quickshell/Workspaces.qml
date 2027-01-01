import QtQuick

Row {
    id: root
    required property string output
    required property var density
    readonly property var list: I3State.outputs[output]?.workspaces ?? []

    Repeater {
        // a contagem como modelo mantém os chips vivos entre atualizações
        model: root.list.length

        Rectangle {
            id: chip
            required property int index
            readonly property var workspace: root.list[index] ?? ({ num: 0, name: "", state: "vazio" })
            readonly property string kind: workspace.state

            width: root.density.chipWidth
            height: root.density.chipHeight
            radius: Theme.radiusDefault
            color: kind === "ativo" ? Theme.darkElevated : "transparent"

            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -2
                text: chip.workspace.num < 0 ? chip.workspace.name : chip.workspace.num
                color: chip.kind === "vazio" ? Theme.textSecondary : Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: root.density.textSmall
                font.weight: chip.kind === "ativo" ? Font.DemiBold : Font.Medium
            }

            // traço de estrato
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: chip.height - 4
                height: 2
                width: ({ ativo: 16, visivel: 16, ocupado: 8, urgente: 8 })[chip.kind] ?? 0
                color: chip.kind === "ativo" ? Theme.accentPrimary
                    : chip.kind === "urgente" ? Theme.statusError
                    : Theme.textSecondary

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.motionFast
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.motionCurve
                    }
                }
            }

            // urgente não depende só da cor
            Rectangle {
                visible: chip.kind === "urgente"
                x: chip.width / 2 + 6
                y: 4
                width: 4
                height: 4
                color: Theme.statusError
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: I3State.switchTo(root.output, chip.workspace)
            }
        }
    }
}
