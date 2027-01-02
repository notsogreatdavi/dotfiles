// Luz noturna pelo redshift, em modo de um disparo: a cor fica até ser desfeita
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property bool on: false
    // temperatura de cor, em kelvin
    readonly property int temperature: 4500
    // marca que sobrevive ao restart do i3, como a própria cor
    readonly property string flag: Quickshell.env("XDG_RUNTIME_DIR") + "/stratus-nightlight"
    // pedido que chegou com um redshift ainda rodando
    property bool again: false

    function refresh() {
        query.running = true
    }

    function toggle() {
        if (!available) return
        on = !on
        Quickshell.execDetached(on ? ["touch", flag] : ["rm", "-f", flag])
        apply()
    }

    function apply() {
        if (applying.running) {
            again = true
            return
        }
        applying.command = on ? ["redshift", "-P", "-O", String(temperature)] : ["redshift", "-x"]
        applying.running = true
    }

    Process {
        id: applying
        onExited: {
            if (!root.again) return
            root.again = false
            Qt.callLater(root.apply)
        }
    }

    // sem saída: não há redshift
    Process {
        id: query
        command: ["sh", "-c", 'command -v redshift >/dev/null || exit 0; test -e "$1" && echo on || echo off',
            "sh", root.flag]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.trim()
                root.available = state !== ""
                root.on = state === "on"
                if (root.on) root.apply()
            }
        }
    }

    // o xrandr zera a correção de cor das telas que religa
    I3IpcListener {
        subscriptions: ["output"]
        onIpcEvent: if (root.on) settle.restart()
    }

    Timer {
        id: settle
        interval: 2000
        onTriggered: root.apply()
    }
}
