// Enquanto o painel está aberto, cada monitor ganha uma janela transparente: ela segura o
// foco quando o mouse passeia e fecha com o clique fora. O painel é desenhado na do monitor
// em que foi aberto
import QtQuick
import Quickshell
import Quickshell.I3

Scope {
    id: root

    readonly property string prefix: "stratus-panel "

    function command(name, action) {
        I3.dispatch('[title="^' + prefix + name + '$"] ' + action)
    }

    // o i3 abre a janela flutuante onde quiser: leva para o seu monitor e devolve o foco
    function place(name) {
        const screen = Quickshell.screens.find(screen => screen.name === name)
        if (!screen) return
        // flutuante mesmo sem o for_window do i3/config, que só evita o quadro lado a lado.
        // O tamanho antes da posição: o resize do i3 mexe na posição
        command(name, "floating enable, border none, " + (Panels.sticky ? "sticky enable, " : "")
            + "resize set " + screen.width + " px " + screen.height + " px, "
            + "move absolute position " + screen.x + " px " + screen.y + " px")
        command(Panels.output, "focus")
    }

    // um app em tela cheia em outro monitor fica acima da janela e pega o foco no hover
    function coversAnother(id) {
        return Object.keys(I3State.outputs).some(name =>
            name !== Panels.output && I3State.outputs[name].fullscreen?.id === id)
    }

    I3IpcListener {
        subscriptions: ["window"]
        onIpcEvent: event => {
            if (!Panels.shown) return
            const data = JSON.parse(event.data)
            const name = data.container.name ?? ""
            const own = name.startsWith(root.prefix)

            if (own && data.change === "new") root.place(name.slice(root.prefix.length))
            else if (own && data.change === "focus" && name === root.prefix + Panels.output) Panels.armed = true
            else if (!own && data.change === "focus" && Panels.armed && !Panels.sticky
                    && !root.coversAnother(data.container.id))
                Panels.close(false)
        }
    }

    Variants {
        model: Panels.shown ? I3State.screens : []

        FloatingWindow {
            id: overlay
            required property var modelData
            readonly property bool target: modelData.name === Panels.output
            readonly property var density: Theme.density(modelData.name.startsWith("eDP"))

            screen: modelData
            title: root.prefix + modelData.name
            implicitWidth: modelData.width
            implicitHeight: modelData.height
            color: "transparent"

            // fechada pelo i3 ($mod+Shift+q)
            onClosed: Panels.sticky ? Displays.revert() : Panels.close(true)

            Item {
                anchors.fill: parent
                focus: true
                // o teclado pode estar na janela de outro monitor: vale para o painel do mesmo jeito
                Keys.onPressed: event => {
                    event.accepted = true
                    // segurar só repete a navegação: um Enter segurado ligaria e desligaria em série
                    if (event.isAutoRepeat && !"hjkl".includes(event.text) && event.key !== Qt.Key_Backspace) return
                    Panels.keyPressed(event.key, event.text, event.modifiers, event.isAutoRepeat)
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: if (!Panels.sticky) Panels.close(true)
                }

                Loader {
                    // os cartões de monitor ficam embaixo, no centro; a central, sob a nuvem da barra;
                    // os outros painéis, no canto do status
                    readonly property bool low: Panels.panel === "monitors" || Panels.sticky
                    readonly property bool menu: Panels.panel === "central"

                    active: overlay.target
                    x: low ? (parent.width - width) / 2 : menu ? Theme.edge : parent.width - width - Theme.edge
                    y: low ? parent.height - height - 80 : overlay.density.barHeight + Theme.edge
                    sourceComponent: low ? monitors
                        : menu ? central
                        : Panels.panel === "notifications" ? center
                        : control
                }

                Component {
                    id: monitors

                    MonitorCard {
                        density: overlay.density
                        keyboard: true
                        confirm: Panels.sticky
                    }
                }

                Component {
                    id: control

                    ControlContent {
                        density: overlay.density
                    }
                }
                Component {
                    id: central

                    Central {
                        density: overlay.density
                        maxHeight: overlay.modelData.height - overlay.density.barHeight - 2 * Theme.edge
                    }
                }
                Component {
                    id: center

                    NotificationCenter {
                        density: overlay.density
                        maxHeight: overlay.modelData.height - overlay.density.barHeight - 2 * Theme.edge
                    }
                }
            }
        }
    }
}
