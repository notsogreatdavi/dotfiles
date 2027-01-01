pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import "state.js" as State

Singleton {
    id: root

    property var outputs: ({})
    readonly property string primary: State.primaryOutput(Object.keys(outputs))
    // onde aparecem os avisos e o OSD
    readonly property string focused: Object.keys(outputs).find(name => outputs[name].focused) ?? primary
    // uma barra e uma janela do painel por monitor do i3, não por tela do Qt
    readonly property var screens: Quickshell.screens.filter(screen => outputs[screen.name] !== undefined)
    // evento durante uma consulta: consulta de novo em vez de adiar (títulos mudam sem parar)
    property bool stale: false

    function refresh() {
        if (query.running) stale = true
        else query.running = true
    }

    function switchTo(output, workspace) {
        I3.dispatch(State.switchCommand(output, workspace))
    }

    Connections {
        target: Quickshell
        function onScreensChanged() { root.refresh() }
    }

    Process {
        id: query
        command: ["i3-msg", "-t", "get_tree"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const tree = JSON.parse(text)
                root.outputs = State.derive(tree, State.primaryOutput(State.outputNames(tree)))
            }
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
