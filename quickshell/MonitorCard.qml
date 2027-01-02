// Cartão de monitores: aviso sem foco ao plugar, escolha pelo teclado e confirmação da troca
import QtQuick

PanelFrame {
    id: root
    // em janela com teclado ($mod+p e confirmação); sem isso é o aviso ao plugar
    property bool keyboard: false
    property bool confirm: false

    readonly property var choices: Object.keys(Displays.labels).filter(layout => Displays.available(layout))
    readonly property bool empty: !confirm && !Displays.external
    property string cursor: Displays.mode
    // o foco começa na saída segura
    property string answer: "revert"
    property real opened: Date.now()

    implicitWidth: density.monitorWidth
    title: confirm ? "Manter este layout?" : Displays.external ? Displays.external + " conectado" : "Monitores"
    closer: () => dismiss()

    function dismiss() {
        if (confirm && Displays.pending) Displays.revert()
        else if (keyboard) Panels.close(true)
        else Displays.dismissOffer()
    }

    // escolher o layout atual é ficar com ele
    function choose(layout) {
        if (!Displays.available(layout)) return
        if (layout === Displays.mode) {
            dismiss()
            return
        }
        if (keyboard) Panels.close(true)
        Displays.apply(layout)
    }

    function key(code, text) {
        // o Enter que escolheu o layout não pode já responder à confirmação
        if (confirm && Date.now() - opened < 300) return
        const enter = code === Qt.Key_Return || code === Qt.Key_Enter || code === Qt.Key_Space
        const step = text === "h" ? -1 : text === "l" ? 1 : 0
        if (code === Qt.Key_Escape) dismiss()
        else if (confirm) {
            if (step) answer = step < 0 ? "revert" : "keep"
            else if (enter) answer === "keep" ? Displays.keep() : Displays.revert()
        } else if (step) {
            const next = choices.indexOf(cursor) + step
            if (next >= 0 && next < choices.length) cursor = choices[next]
        } else if (enter) {
            choose(cursor)
        }
    }

    component Choice: PanelButton {
        id: choice
        property var density
        property string text

        width: caption.implicitWidth + 2 * Theme.spacingMd
        height: density.control
        base: Theme.darkBackground
        border { width: 1; color: Theme.darkBorder }

        Label {
            id: caption
            density: choice.density
            anchors.centerIn: parent
            text: choice.text
            font.weight: Font.Medium
        }
    }

    Connections {
        target: Panels
        enabled: root.keyboard
        function onKeyPressed(code, text) { root.key(code, text) }
    }

    // sem monitor externo não há o que escolher
    Column {
        visible: root.empty
        width: root.inner
        spacing: Theme.spacingMd

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "assets/cloud-pixel.png"
            width: 96
            height: 56
            smooth: false
        }
        Label {
            density: root.density
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Nenhum monitor externo"
            color: Theme.textSecondary
        }
    }

    Row {
        visible: !root.empty
        spacing: Theme.spacingMd

        Icon {
            code: 0xF0379
            size: 32
            color: Theme.accentPrimary
        }
        Mono {
            density: root.density
            anchors.verticalCenter: parent.verticalCenter
            text: root.confirm
                ? (Displays.labels[Displays.pending?.mode] ?? "") + " · volta em " + Displays.left + " s"
                : Displays.summary
        }
    }

    LayoutSwitcher {
        visible: !root.empty && !root.confirm
        density: root.density
        width: root.inner
        cursor: root.keyboard ? root.cursor : ""
        onPicked: layout => root.choose(layout)
    }

    Row {
        visible: root.confirm
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacingMd
        spacing: Theme.spacingBase

        Choice {
            density: root.density
            text: "Voltar"
            focused: root.answer === "revert"
            onTriggered: Displays.revert()
        }
        Choice {
            density: root.density
            text: "Manter"
            focused: root.answer === "keep"
            onTriggered: Displays.keep()
        }
    }

    Column {
        visible: !root.keyboard && !root.empty
        spacing: Theme.spacingBase

        Rectangle {
            width: root.inner
            height: 8
            radius: Theme.radiusDefault
            color: Theme.darkBorder

            Rectangle {
                width: parent.width * Displays.offerLeft / Displays.timeout
                height: parent.height
                radius: parent.radius
                color: Theme.accentPrimary
            }
        }
        Mono {
            density: root.density
            text: "Mantém " + (Displays.labels[Displays.mode] ?? "") + " em " + Displays.offerLeft + " s"
        }
    }

    Mono {
        density: root.density
        width: root.inner
        elide: Text.ElideRight
        text: root.confirm ? "h l escolher · Enter confirmar"
            : !root.keyboard ? "$mod+p escolher pelo teclado · clique para trocar"
            : root.empty ? "Esc fechar"
            : "h l escolher · Enter aplicar · Esc fechar"
    }
}
