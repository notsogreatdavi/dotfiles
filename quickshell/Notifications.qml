// Servidor de avisos: guarda o histórico, decide o que vai para a tela e alimenta o OSD
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "notifications.js" as Logic

Singleton {
    id: root

    // mais novo primeiro. São objetos simples; o Notification vivo, que tem as ações, fica em "live"
    property var entries: []
    property var live: ({})
    // esperando saber se a tela está bloqueada
    property var queued: []
    property bool dnd: false
    property bool locked: false
    // o mouse sobre os avisos pausa o tempo deles
    property bool hovered: false
    property var osd: null
    // o atalho das ações pede o foco no primeiro aviso com botão
    property bool wantsAction: false
    property real now: Date.now()
    // chave própria: o id do D-Bus recomeça do 1 a cada subida do shell
    property real serial: Date.now()

    // o que está na tela; com painel aberto ou tela bloqueada, os avisos esperam
    readonly property var toasts: locked || Panels.shown ? [] : Logic.visible(entries, dnd)
    readonly property bool unseen: entries.some(entry => !entry.seen)
    readonly property bool pending: entries.some(entry => entry.toast)
    // a central está aberta
    readonly property bool reading: Panels.shown && Panels.panel === "notifications"

    function find(key) {
        return entries.find(entry => entry.key === key) ?? null
    }

    // muda campos de alguns itens; a lista é outra para os bindings perceberem
    function change(matches, fields) {
        entries = entries.map(entry => matches(entry) ? Object.assign({}, entry, fields) : entry)
    }

    // tira o Notification vivo. Sai do mapa antes, para o "closed" dele não voltar aqui
    function release(key, expired) {
        const notification = live[key]
        delete live[key]
        if (!notification) return
        if (expired) notification.expire()
        else notification.dismiss()
    }

    function dismiss(key, expired) {
        queued = queued.filter(entry => entry.key !== key)
        entries = entries.filter(entry => entry.key !== key)
        release(key, expired)
    }

    function dismissNewest() {
        const entry = Logic.newest(toasts)
        if (entry) dismiss(entry.key)
    }

    // o passageiro não fica na central: sai assim que deixa de ter lugar na tela
    function sweep() {
        entries.filter(entry => entry.transient && !entry.toast).forEach(entry => dismiss(entry.key, true))
    }

    function dismissShown() {
        toasts.forEach(entry => dismiss(entry.key))
    }

    function clear() {
        entries.forEach(entry => dismiss(entry.key))
    }

    function invoke(key, id) {
        const notification = live[key]
        const action = notification?.actions.find(action => action.identifier === id)
        if (!action) {
            dismiss(key)
            return
        }
        // o invoke() já encerra o aviso que não é residente
        if (!notification.resident) {
            delete live[key]
            entries = entries.filter(entry => entry.key !== key)
        }
        action.invoke()
    }

    function toggleDnd() {
        dnd = !dnd
        if (dnd) change(entry => entry.urgency !== NotificationUrgency.Critical, { toast: false })
    }

    // a central foi aberta: tudo visto, nada mais precisa aparecer na tela
    function read() {
        now = Date.now()
        change(() => true, { seen: true, toast: false })
    }

    function describe(notification, key) {
        const hints = notification.hints
        const icon = notification.appIcon
        const source = notification.image
            || (icon === "" ? "" : icon.startsWith("/") || icon.startsWith("file:") ? icon : Quickshell.iconPath(icon, true))
        const glyph = Logic.glyph(source)
        const urgent = notification.urgency === NotificationUrgency.Critical
        return {
            key: key,
            app: Logic.appName(notification.appName),
            title: Logic.plain(notification.summary),
            text: Logic.plain(notification.body),
            urgency: notification.urgency,
            stack: hints["x-dunst-stack-tag"] ?? hints["x-canonical-private-synchronous"] ?? "",
            glyph: glyph,
            image: glyph ? "" : source,
            buttons: Logic.buttons(notification.actions.map(action => ({ identifier: action.identifier, text: action.text }))),
            transient: notification.transient,
            remaining: Logic.timeout(notification.urgency, notification.expireTimeout),
            time: Date.now(),
            toast: !dnd || urgent,
            seen: false
        }
    }

    function admit(entry) {
        queued = queued.filter(other => other.key !== entry.key).concat([entry])
        lockProbe.running = true
    }

    function flush() {
        const arrived = queued
        queued = []
        arrived.forEach(entry => {
            const result = Logic.add(entries, reading ? Object.assign(entry, { seen: true, toast: false }) : entry)
            entries = result.list
            result.dropped.forEach(other => release(other.key))
        })
        now = Date.now()
    }

    function receive(notification) {
        // bin/osd: só o retorno na tela. Sem "tracked", o aviso já se encerra
        if (notification.appName === "osd") {
            osd = Logic.level(notification.summary, notification.body,
                notification.hints["value"] ?? 0, notification.image || notification.appIcon)
            osdTimer.restart()
            return
        }

        notification.tracked = true
        const key = ++serial
        live[key] = notification

        // replaces_id muda o mesmo objeto, sem novo "onNotification". O antigo fica na lista até
        // o novo entrar no lugar, para o aviso não piscar nem o foco da central mudar. Repetição
        // sem nenhuma mudança não emite sinal e não volta à tela
        const update = () => {
            if (live[key] === notification) admit(describe(notification, key))
        }
        const changed = () => Qt.callLater(update)
        for (const signal of [notification.summaryChanged, notification.bodyChanged, notification.actionsChanged,
                notification.urgencyChanged, notification.appIconChanged, notification.imageChanged,
                notification.hintsChanged, notification.expireTimeoutChanged])
            signal.connect(changed)

        // fechado pelo próprio app: o aviso não vale mais
        notification.closed.connect(reason => {
            if (live[key] !== notification) return
            delete live[key]
            if (reason !== NotificationCloseReason.CloseRequested) return
            queued = queued.filter(entry => entry.key !== key)
            entries = entries.filter(entry => entry.key !== key)
        })

        admit(describe(notification, key))
    }

    // os avisos restaurados voltam só como texto: as ações morreram com o processo anterior
    function save() {
        const kept = entries.filter(entry => !entry.transient).map(entry => Object.assign({}, entry, {
            buttons: [],
            toast: false,
            image: entry.image.startsWith("image://qsimage") ? "" : entry.image
        }))
        store.setText(JSON.stringify({ dnd: dnd, entries: kept }))
    }

    function restore() {
        try {
            const saved = JSON.parse(store.text())
            dnd = saved.dnd === true
            entries = saved.entries ?? []
        } catch (error) {
            // primeira subida da sessão: ainda não há arquivo
        }
    }

    onReadingChanged: if (reading) read()
    onEntriesChanged: Qt.callLater(save)
    onDndChanged: Qt.callLater(save)
    Component.onCompleted: restore()

    // em tmpfs: sobrevive ao "i3 restart", some no logout
    FileView {
        id: store
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/stratus-notifications.json"
        blockLoading: true
        printErrors: false
    }

    NotificationServer {
        keepOnReload: false
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: notification => root.receive(notification)
    }

    // o i3lock não esconde janelas novas: sem isto o aviso aparece sobre a tela bloqueada
    Process {
        id: lockProbe
        command: ["pgrep", "-x", "i3lock"]
        onExited: code => {
            root.locked = code === 0
            root.flush()
        }
    }

    Timer {
        interval: 1000
        running: root.pending || root.locked
        repeat: true
        onTriggered: lockProbe.running = true
    }

    Timer {
        interval: 200
        running: root.toasts.length > 0 && !root.hovered
        repeat: true
        onTriggered: {
            const over = []
            root.toasts.forEach(entry => {
                // 0 espera ser dispensado
                if (entry.remaining > 0 && (entry.remaining -= interval) <= 0) over.push(entry)
            })
            if (!over.length) return
            root.change(entry => over.some(other => other.key === entry.key), { toast: false })
            // o passageiro não fica na central
            over.filter(entry => entry.transient).forEach(entry => root.dismiss(entry.key, true))
        }
    }

    Timer {
        interval: 15000
        running: root.entries.length > 0
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        id: osdTimer
        interval: 2000
        onTriggered: root.osd = null
    }

    // qs -p ~/.config/quickshell ipc call notifications <função>
    IpcHandler {
        target: "notifications"

        function dismiss(): void {
            root.dismissNewest()
        }

        function toggle(): void {
            Panels.toggle("", "notifications")
        }

        function actions(): void {
            root.wantsAction = true
            if (!root.reading) Panels.toggle("", "notifications")
        }

        function dnd(): void {
            root.toggleDnd()
        }

        function status(): string {
            return JSON.stringify({
                dnd: root.dnd,
                locked: root.locked,
                unseen: root.unseen,
                entries: root.entries.map(entry => entry.title),
                toasts: root.toasts.map(entry => entry.title),
                osd: root.osd
            })
        }
    }
}
