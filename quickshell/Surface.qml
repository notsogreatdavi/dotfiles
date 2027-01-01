// Superfície flutuante: painéis, avisos e OSD
import QtQuick
import QtQuick.Effects

Item {
    id: root
    default property alias content: card.data

    RectangularShadow {
        anchors.fill: card
        offset.y: 8
        blur: 24
        radius: Theme.radiusRound
        color: Qt.alpha(Theme.darkBackground, 0.55)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusRound
        color: Qt.alpha(Theme.darkSurface, Theme.opacityFloat)
        border { width: 1; color: Theme.darkBorderFloat }
    }
}
