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
    property bool stale: false

    function available(layout) {
        return Monitors.layout(outputs, layout) !== null
    }

    function apply(layout) {
        const args = Monitors.layout(outputs, layout)
        if (args) run(args)
    }

    function run(args) {
        if (change.running) return
        change.command = ["xrandr"].concat(args)
        change.running = true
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
                if (args) root.run(args)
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
            root.refresh()
        }
    }

    I3IpcListener {
        subscriptions: ["output"]
        onIpcEvent: root.refresh()
    }
}
