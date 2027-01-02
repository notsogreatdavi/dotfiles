// Moldura dos painéis: superfície, cabeçalho com a textura topográfica e corpo em coluna
import QtQuick

Surface {
    id: root
    required property var density
    required property string title
    // botões do cabeçalho antes do fechar
    property alias actions: extra.data
    // o que o botão fechar faz
    property var closer: () => Panels.close(true)
    default property alias items: body.data
    readonly property real inner: body.width - 2 * body.padding
    // altura que o corpo não pode usar quando o painel tem lista rolável
    readonly property real chrome: density.panelHeader + 2 * body.padding

    implicitWidth: density.panelWidth
    implicitHeight: content.implicitHeight

    // clique no painel não chega à janela de fundo, que o fecharia
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }

    Column {
        id: content
        width: parent.width

        Item {
            width: parent.width
            height: root.density.panelHeader

            Image {
                anchors { fill: parent; leftMargin: Theme.radiusRound; rightMargin: Theme.radiusRound; topMargin: 1 }
                source: "assets/topography.png"
                fillMode: Image.Tile
                horizontalAlignment: Image.AlignLeft
                verticalAlignment: Image.AlignTop
                smooth: false
                opacity: 0.35
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 1
                color: Theme.darkBorder
            }
            Label {
                density: root.density
                x: Theme.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                font.pixelSize: root.density.textTitle
                font.weight: Font.DemiBold
            }
            Row {
                anchors { right: parent.right; rightMargin: Theme.spacingMd; verticalCenter: parent.verticalCenter }
                spacing: Theme.spacingBase

                Row {
                    id: extra
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingBase
                }
                SquareButton {
                    density: root.density
                    code: 0xF0156
                    tint: Theme.textSecondary
                    onTriggered: root.closer()
                }
            }
        }

        Column {
            id: body
            width: parent.width
            padding: Theme.spacingMd
            spacing: Theme.spacingMd
        }
    }
}
