// Perfil de energia pelo powerprofilesctl. Fica fora da central: fechá-la não pode cortar a troca
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // vazio sem o daemon
    property string current: ""
    // último perfil pedido ao daemon
    property string applied: ""

    function refresh() {
        if (!write.running) query.running = true
    }

    function set(id) {
        current = id
        flush()
    }

    // um powerprofilesctl por vez, sempre com o último pedido
    function flush() {
        if (write.running || applied === current) return
        applied = current
        write.command = ["powerprofilesctl", "set", current]
        write.running = true
    }

    Process {
        id: write
        onExited: {
            if (root.applied !== root.current) Qt.callLater(root.flush)
            // mostra o que valeu, se o daemon recusou
            else query.running = true
        }
    }

    Process {
        id: query
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (write.running) return
                root.current = text.trim()
                root.applied = root.current
            }
        }
    }
}
