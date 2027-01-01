pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import "state.js" as State

Singleton {
    id: root

    property var outputs: ({})
    readonly property string primary: State.primaryOutput(Quickshell.screens.map(screen => screen.name))
    // evento durante uma consulta: consulta de novo em vez de adiar (títulos mudam sem parar)
    property bool stale: false

    function refresh() {
        if (query.running) stale = true
        else query.running = true
    }

    function switchTo(output, workspace) {
        I3.dispatch(State.switchCommand(output, workspace))
    }

    onPrimaryChanged: refresh()

    Process {
        id: query
        command: ["i3-msg", "-t", "get_tree"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.outputs = State.derive(JSON.parse(text), root.primary)
        }
        onExited: {
            if (!root.stale) return
            root.stale = false
            Qt.callLater(root.refresh)
        }
    }

    I3IpcListener {
        subscriptions: ["window", "workspace", "output"]
        onIpcEvent: root.refresh()
    }
}
