// Estado dos painéis: qual está aberto, em que monitor, como abre e como fecha
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import "state.js" as State

Singleton {
    id: root

    // monitor com o painel aberto; vazio quando fechado
    property string output: ""
    // "control", "central", "notifications", "monitors" ou "confirm"
    property string panel: "control"
    // a confirmação de monitores só sai com uma resposta
    readonly property bool sticky: panel === "confirm"
    readonly property bool shown: output !== ""
    // foco alheio só fecha depois que o painel recebeu o dele
    property bool armed: false
    // workspace em que o painel abriu: se sair de vista, fecha
    property string workspace: ""
    // tela cheia desfeita na abertura, para devolver no fechamento
    property var restore: null
    property string pending: ""

    // ramo à vista na central
    property string branch: "root"
    // o que a central mostra, para o "status" do IPC
    property string report: ""

    signal keyPressed(int key, string text, int modifiers, bool repeat)

    // pedir o outro painel com um aberto só troca o conteúdo: a tela cheia guardada continua
    function toggle(name, which) {
        if (Displays.pending) return
        const same = which === panel
        panel = which
        if (!shown) show(name)
        else if (same) close(true)
    }

    // pedir o ramo à vista fecha; outro ramo só troca
    function central(name, next) {
        if (Displays.pending) return
        const same = shown && panel === "central" && branch === next
        branch = next
        panel = "central"
        if (same) close(true)
        else if (!shown) show(name)
    }

    // name vazio: o monitor em foco
    function show(name) {
        if (probe.running || leave.running) return
        pending = name
        probe.running = true
    }

    // chamada até a confirmação estar à vista num monitor que existe
    function ask() {
        if (shown && sticky && I3State.outputs[output]) return
        if (shown && !sticky) close(true)
        output = ""
        panel = "confirm"
        show("")
    }

    function enter(outputs) {
        // respondida enquanto a árvore do i3 era lida
        if (sticky && !Displays.pending) return
        const name = outputs[pending] ? pending
            : Object.keys(outputs).find(other => outputs[other].focused) ?? I3State.primary
        const entry = outputs[name]
        if (!entry) return
        pending = name
        workspace = entry.visible
        restore = entry.fullscreen
        // o painel abriria atrás do app: só mapeia depois de o i3 sair da tela cheia
        if (restore) {
            leave.command = ["i3-msg", "[con_id=" + restore.id + "] fullscreen disable"]
            leave.running = true
        } else {
            output = name
        }
    }

    // explicit: Esc, atalho, X, clique fora ou ação do painel. Quando o fechamento vem de o
    // usuário ir para outra janela, a tela cheia não volta para não a cobrir
    function close(explicit) {
        if (!shown) return
        output = ""
        armed = false
        if (explicit && restore)
            I3.dispatch("[con_id=" + restore.id + "] fullscreen enable" + (restore.global ? " global" : ""))
        restore = null
    }

    function run(command) {
        close(true)
        Quickshell.execDetached(command)
    }

    // abre outro programa: a tela cheia não volta para não o cobrir
    function leaveTo(command) {
        close(false)
        Quickshell.execDetached(command)
    }

    // menus rofi que já existiam na polybar
    function menu(name) {
        run(["bash", Quickshell.env("HOME") + "/.config/polybar/custom/scripts/rofi-" + name + "-menu.sh"])
    }

    // o I3State pode estar um evento atrás (Esc seguido de Super+i) e esquecer a tela cheia
    // que acabou de voltar: a abertura decide com a árvore de agora
    Process {
        id: probe
        command: ["i3-msg", "-t", "get_tree"]
        stdout: StdioCollector {
            onStreamFinished: root.enter(State.derive(JSON.parse(text), I3State.primary))
        }
    }

    Process {
        id: leave
        onExited: {
            root.output = root.pending
            // a confirmação foi respondida enquanto o app saía da tela cheia
            if (root.sticky && !Displays.pending) root.close(true)
        }
    }

    Connections {
        target: I3State
        function onOutputsChanged() {
            if (root.shown && !root.sticky && I3State.outputs[root.output]?.visible !== root.workspace)
                root.close(false)
        }
    }

    Connections {
        target: Displays
        function onPendingChanged() {
            if (!Displays.pending && root.sticky) root.close(true)
        }
    }

    // $mod+p: qs -p ~/.config/quickshell ipc call monitors toggle
    IpcHandler {
        target: "monitors"

        function toggle(): void {
            Displays.dismissOffer()
            root.toggle("", "monitors")
        }

        function status(): string {
            return JSON.stringify({
                mode: Displays.mode,
                offer: Displays.offer,
                offerLeft: Displays.offerLeft,
                pending: Displays.pending?.mode ?? "",
                left: Displays.left,
                panel: root.shown ? root.panel : ""
            })
        }
    }

    // central.sh: qs -p ~/.config/quickshell ipc call central toggle <ramo> <hora em ms>
    IpcHandler {
        target: "central"

        function toggle(branch: string, asked: string): string {
            // o atalho já desistiu de esperar e abriu o menu rofi
            if (Date.now() - Number(asked) > 1800) return "late"
            root.central("", ["energy", "keys"].includes(branch) ? branch : "root")
            return "ok"
        }

        function status(): string {
            return JSON.stringify({
                panel: root.shown ? root.panel : "",
                output: root.output,
                branch: root.branch,
                view: root.report
            })
        }
    }

    // $mod+i: qs -p ~/.config/quickshell ipc call control toggle
    IpcHandler {
        target: "control"

        function toggle(): void {
            root.toggle("", "control")
        }
    }
}
