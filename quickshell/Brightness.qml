// Brilho da tela do notebook, pelo mesmo "light" das teclas de brilho
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real level: 0
    property bool available: false

    function refresh() {
        query.running = true
    }

    // nunca 0: apagaria a tela
    function set(value) {
        const percent = Math.round(Math.max(0.01, Math.min(1, value)) * 100)
        // arrastar repete o mesmo valor dezenas de vezes: um processo só quando muda
        if (percent === Math.round(level * 100)) return
        level = percent / 100
        Quickshell.execDetached(["light", "-S", String(percent)])
    }

    Process {
        id: query
        command: ["light", "-G"]
        stdout: StdioCollector {
            onStreamFinished: {
                const percent = parseFloat(text)
                root.available = !isNaN(percent)
                if (root.available) root.level = percent / 100
            }
        }
    }
}
