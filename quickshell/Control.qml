// Estado do painel de controle: em que monitor está aberto, como abre e como fecha
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

Singleton {
    id: root

    // monitor com o painel aberto; vazio quando fechado
    property string output: ""
    readonly property bool shown: output !== ""
    // foco alheio só fecha depois que o painel recebeu o dele
    property bool armed: false
    // workspace em que o painel abriu: se sair de vista, fecha
    property string workspace: ""
    // tela cheia desfeita na abertura, para devolver no fechamento
    property var restore: null
    property string pending: ""

    signal keyPressed(int key, string text)

    function toggle(name) {
        if (shown) close(true)
        else show(name)
    }

    function show(name) {
        const entry = I3State.outputs[name]
        if (!entry || leave.running) return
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

    // menus rofi que já existiam na polybar
    function menu(name) {
        run(["bash", Quickshell.env("HOME") + "/.config/polybar/custom/scripts/rofi-" + name + "-menu.sh"])
    }

    Process {
        id: leave
        onExited: root.output = root.pending
    }

    Connections {
        target: I3State
        function onOutputsChanged() {
            if (root.shown && I3State.outputs[root.output]?.visible !== root.workspace) root.close(false)
        }
    }

    // $mod+i: qs -p ~/.config/quickshell ipc call control toggle
    IpcHandler {
        target: "control"

        function toggle(): void {
            root.toggle(I3State.focused)
        }
    }
}
