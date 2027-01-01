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
        command(name, "floating enable, border none, resize set " + screen.width + " px " + screen.height + " px, "
            + "move absolute position " + screen.x + " px " + screen.y + " px")
        command(Control.output, "focus")
    }

    // um app em tela cheia em outro monitor fica acima da janela e pega o foco no hover
    function coversAnother(id) {
        return Object.keys(I3State.outputs).some(name =>
            name !== Control.output && I3State.outputs[name].fullscreen?.id === id)
    }

    I3IpcListener {
        subscriptions: ["window"]
        onIpcEvent: event => {
            if (!Control.shown) return
            const data = JSON.parse(event.data)
            const name = data.container.name ?? ""
            const own = name.startsWith(root.prefix)

            if (own && data.change === "new") root.place(name.slice(root.prefix.length))
            else if (own && data.change === "focus" && name === root.prefix + Control.output) Control.armed = true
            else if (!own && data.change === "focus" && Control.armed && !root.coversAnother(data.container.id))
                Control.close(false)
        }
    }

    Variants {
        model: Control.shown ? I3State.screens : []

        FloatingWindow {
            id: overlay
            required property var modelData
            readonly property bool target: modelData.name === Control.output
            readonly property var density: Theme.density(modelData.name.startsWith("eDP"))

            screen: modelData
            title: root.prefix + modelData.name
            implicitWidth: modelData.width
            implicitHeight: modelData.height
            color: "transparent"

            // fechada pelo i3 ($mod+Shift+q)
            onClosed: Control.close(true)

            Item {
                anchors.fill: parent
                focus: true
                // o teclado pode estar na janela de outro monitor: vale para o painel do mesmo jeito
                Keys.onPressed: event => {
                    event.accepted = true
                    // segurar só repete a navegação: um Enter segurado ligaria e desligaria em série
                    if (event.isAutoRepeat && !"hjkl".includes(event.text)) return
                    Control.keyPressed(event.key, event.text)
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: Control.close(true)
                }

                Loader {
                    active: overlay.target
                    anchors {
                        top: parent.top
                        right: parent.right
                        topMargin: overlay.density.barHeight + Theme.edge
                        rightMargin: Theme.edge
                    }
                    sourceComponent: ControlContent {
                        density: overlay.density
                    }
                }
            }
        }
    }
}
