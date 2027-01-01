// Base do que recebe foco nos painéis: contorno de foco, hover, pressionado e clique
import QtQuick

Rectangle {
    id: root
    property bool focused: false
    property color base: Qt.alpha(Theme.darkElevated, 0)
    readonly property alias pressed: area.pressed

    signal triggered()

    radius: Theme.radiusDefault
    color: pressed ? Theme.darkBorder : area.containsMouse ? Theme.darkElevated : base

    Behavior on color {
        ColorAnimation {
            duration: Theme.motionFast
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionCurve
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }

    // por cima do conteúdo, que é declarado por quem usa o componente
    Rectangle {
        anchors.fill: parent
        z: 1
        visible: root.focused
        radius: parent.radius
        color: "transparent"
        border { width: 2; color: Theme.accentPrimary }
    }
}
