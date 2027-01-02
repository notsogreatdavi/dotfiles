// Layout dos monitores pelo xrandr
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import "monitors.js" as Monitors

Singleton {
    id: root
    property var outputs: []
    readonly property string mode: Monitors.current(outputs)
    readonly property var labels: ({
        extend: "Estender",
        mirror: "Espelhar",
        external: "Só externo",
        internal: "Só notebook"
    })
    property bool stale: false
    // tentativas seguidas de religar a tela: sem limite, um xrandr que falha rodaria em laço
    property int rescues: 0

    function available(layout) {
        return Monitors.layout(outputs, layout) !== null
    }

    function apply(layout) {
        const args = Monitors.layout(outputs, layout)
        if (args) run(args)
    }

    function run(args) {
        if (change.running) return false
        change.command = ["xrandr"].concat(args)
        change.running = true
        return true
    }

    function refresh() {
        if (query.running) stale = true
        else query.running = true
    }

    Component.onCompleted: refresh()

    Process {
        id: query
        // --current não manda o servidor sondar os cabos de novo, o que geraria outro evento
        command: ["xrandr", "--current", "--query"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.outputs = Monitors.parse(text)
                const args = Monitors.rescue(root.outputs)
                if (!args) root.rescues = 0
                else if (root.rescues < 3 && root.run(args)) root.rescues++
            }
        }
        onExited: {
            if (!root.stale) return
            root.stale = false
            Qt.callLater(root.refresh)
        }
    }

    Process {
        id: change
        onExited: {
            // o papel de parede não acompanha a mudança de tamanho sozinho
            Quickshell.execDetached(["sh", "-c", 'test -f "$HOME/.fehbg" && sh "$HOME/.fehbg"'])
            settle.restart()
        }
    }

    // o servidor leva um instante para refletir o layout novo
    Timer {
        id: settle
        interval: 1000
        onTriggered: root.refresh()
    }

    I3IpcListener {
        subscriptions: ["output"]
        onIpcEvent: root.refresh()
    }
}
