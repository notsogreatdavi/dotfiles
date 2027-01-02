// Monitores pelo xrandr: layout atual, troca ao plugar e troca manual com volta automática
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
    readonly property string external: Monitors.externalName(outputs)
    readonly property string summary: Monitors.summary(outputs)
    readonly property var labels: ({
        extend: "Estender",
        mirror: "Espelhar",
        external: "Só externo",
        internal: "Só notebook"
    })
    // segundos do cartão ao plugar e da confirmação
    readonly property int timeout: 15

    // monitor recém-plugado, enquanto o cartão sem foco está na tela
    property string offer: ""
    property int offerLeft: 0
    // o mouse sobre o cartão pausa o tempo dele
    property bool hovered: false
    // o cartão espera o layout novo se refletir para aparecer
    property string newcomer: ""

    // troca manual esperando resposta
    property var pending: null
    property int left: 0

    property bool stale: false
    // tentativas seguidas de religar a tela: sem limite, um xrandr que falha rodaria em laço
    property int rescues: 0

    function available(layout) {
        return Monitors.layout(outputs, layout) !== null
    }

    function apply(layout) {
        if (pending || change.running || layout === mode) return
        const args = Monitors.layout(outputs, layout)
        if (!args) return
        const next = {
            mode: layout,
            token: Quickshell.env("XDG_RUNTIME_DIR") + "/stratus-monitors." + Date.now(),
            undo: Monitors.snapshot(outputs),
            fallback: Monitors.layout(outputs, "internal") ?? [],
            deadline: Date.now() + timeout * 1000
        }
        dismissOffer()
        // armado antes do xrandr, com folga sobre o prazo: só age se o shell cair ou travar
        Quickshell.execDetached(revertCommand(next, timeout + 3))
        left = timeout
        pending = next
        run(args)
    }

    // Só volta atrás se o arquivo da troca ainda existir: sem ele, a troca já foi decidida.
    // Por isso o shell e o processo solto podem ter o mesmo comando sem voltar duas vezes.
    // Espera 0 reaproveita o arquivo já criado; armar uma troca invalida as anteriores
    function revertCommand(next, seconds) {
        const script = '[ "$1" = 0 ] || { rm -f "${2%.*}".*; : > "$2"; sleep "$1"; }; rm "$2" 2>/dev/null || exit 0; '
            + 'xrandr $3 || xrandr $4; test -f "$HOME/.fehbg" && sh "$HOME/.fehbg"'
        return ["sh", "-c", script, "sh", String(seconds), next.token,
            next.undo.join(" "), next.fallback.join(" ")]
    }

    function keep() {
        if (!pending) return
        Quickshell.execDetached(["rm", "-f", pending.token])
        finish()
    }

    function revert() {
        if (!pending) return
        const command = revertCommand(pending, 0)
        // acompanhado, para nenhuma leitura no meio da volta acionar o resgate
        if (change.running) {
            Quickshell.execDetached(command)
        } else {
            change.command = command
            change.running = true
        }
        finish()
    }

    function finish() {
        pending = null
        settle.restart()
    }

    function dismissOffer() {
        offer = ""
        newcomer = ""
        hovered = false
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

    function read(after) {
        // no meio de uma troca o estado é passageiro: o settle consulta de novo
        // leitura vazia é falha do xrandr: não é cabo retirado nem serve de comparação
        if (change.running || !after.length) return
        const before = outputs
        outputs = after

        if (!external) {
            dismissOffer()
            // cabo retirado antes da resposta: não há para onde voltar, só desarmar
            keep()
        }

        const plugged = Monitors.arrived(before, after)
        if (plugged && !pending) {
            // monitor novo estende sozinho; os outros layouts ficam no cartão
            const args = Monitors.layout(after, "extend")
            if (args && run(args)) newcomer = plugged
            return
        }

        const args = Monitors.rescue(after)
        if (!args) rescues = 0
        else if (rescues < 3 && run(args)) rescues++

        if (newcomer && !args) lock.running = true
    }

    Component.onCompleted: refresh()

    Process {
        id: query
        // --current não manda o servidor sondar os cabos de novo, o que geraria outro evento
        command: ["xrandr", "--current", "--query"]
        stdout: StdioCollector {
            onStreamFinished: root.read(Monitors.parse(text))
        }
        onExited: {
            if (!root.stale) return
            root.stale = false
            Qt.callLater(root.refresh)
        }
    }

    Process {
        id: change
        onExited: code => {
            if (code !== 0) root.revert()
            // o papel de parede não acompanha a mudança de tamanho sozinho
            Quickshell.execDetached(["sh", "-c", 'test -f "$HOME/.fehbg" && sh "$HOME/.fehbg"'])
            settle.restart()
        }
    }

    // sobre a tela bloqueada o cartão não aparece
    Process {
        id: lock
        command: ["pgrep", "-x", "i3lock"]
        onExited: code => {
            if (!root.newcomer) return
            if (code !== 0) {
                root.offer = root.newcomer
                root.offerLeft = root.timeout
            }
            root.newcomer = ""
        }
    }

    // o servidor leva um instante para refletir o layout novo
    Timer {
        id: settle
        interval: 1000
        // com eventos ainda chegando, quem lê é o debounce
        onTriggered: if (!debounce.running) root.refresh()
    }

    // mexer no cabo gera vários eventos, e há monitor que some e volta: só vale o que durar
    Timer {
        id: debounce
        interval: 1500
        onTriggered: root.refresh()
    }

    Timer {
        interval: 1000
        running: root.offer !== "" && !root.hovered
        repeat: true
        onTriggered: if (--root.offerLeft <= 0) root.dismissOffer()
    }

    Timer {
        interval: 250
        running: root.pending !== null
        repeat: true
        onTriggered: {
            root.left = Math.min(root.timeout, Math.ceil((root.pending.deadline - Date.now()) / 1000))
            if (root.left <= 0) root.revert()
            // a confirmação abre com o layout já aplicado, e reabre se o monitor dela sumir
            else if (!change.running && !settle.running) Panels.ask()
        }
    }

    I3IpcListener {
        subscriptions: ["output"]
        onIpcEvent: debounce.restart()
    }
}
