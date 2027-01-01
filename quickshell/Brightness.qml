// Brilho da tela do notebook, pelo mesmo "light" das teclas de brilho
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real level: 0
    property bool available: false
    // último valor pedido e ainda não escrito
    property int pending: 0

    function refresh() {
        if (!write.running) query.running = true
    }

    // nunca 0: apagaria a tela
    function set(value) {
        const percent = Math.round(Math.max(0.01, Math.min(1, value)) * 100)
        // arrastar repete o mesmo valor dezenas de vezes: um processo só quando muda
        if (percent === Math.round(level * 100)) return
        level = percent / 100
        pending = percent
        flush()
    }

    // um light por vez: em paralelo o último a terminar poderia ser um valor antigo
    function flush() {
        if (write.running || !pending) return
        write.command = ["light", "-S", String(pending)]
        pending = 0
        write.running = true
    }

    Process {
        id: write
        onExited: Qt.callLater(root.flush)
    }

    Process {
        id: query
        command: ["light", "-G"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (write.running) return
                const percent = parseFloat(text)
                root.available = !isNaN(percent)
                if (root.available) root.level = percent / 100
            }
        }
    }
}
