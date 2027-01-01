// O dunst segue entregando os avisos até a central de notificações existir
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool paused: false

    function history() {
        Quickshell.execDetached(["dunstctl", "history-pop"])
    }

    function togglePause() {
        Quickshell.execDetached(["dunstctl", "set-paused", "toggle"])
        afterToggle.restart()
    }

    Process {
        id: query
        command: ["dunstctl", "is-paused"]
        stdout: StdioCollector {
            onStreamFinished: root.paused = text.trim() === "true"
        }
    }

    // o dunstctl não avisa quando a pausa muda por fora
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: query.running = true
    }

    Timer {
        id: afterToggle
        interval: 200
        onTriggered: query.running = true
    }
}
