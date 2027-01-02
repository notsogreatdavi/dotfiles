// Central do sistema: um menu em árvore, por teclado e mouse
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import "central.js" as Logic

Item {
    id: root
    required property var density
    // altura livre abaixo da barra
    required property real maxHeight

    readonly property string home: Quickshell.env("HOME")
    readonly property string branch: Panels.branch

    property bool searching: false
    property string query: ""
    // entrada esperando a confirmação
    property var confirming: null
    // o foco começa na saída segura
    property string answer: "back"
    property real asked: 0
    property string current: ""

    readonly property string profile: EnergyProfile.current
    readonly property bool hasProfile: profile !== ""

    readonly property var shortcuts: branch === "keys" ? Logic.shortcuts(binds.text(), sheet.text()) : []
    readonly property var rows: Logic.rows(branch, searching ? query : null, shortcuts, hasProfile)
    readonly property bool adjustable: !searching && !confirming && current === "profile"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var linked: Bluetooth.devices.values.find(device => device.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(network => network.connected) ?? null

    // o que o "status" do IPC conta
    readonly property string report: JSON.stringify({
        focus: current,
        searching: searching,
        query: query,
        confirm: confirming?.id ?? "",
        answer: answer,
        profile: profile,
        items: rows.filter(row => row.id !== undefined).length
    })
    onReportChanged: Panels.report = report

    implicitWidth: frame.implicitWidth
    implicitHeight: frame.implicitHeight

    // estado atual de cada item de Sistema
    function describe(id) {
        switch (id) {
        case "wifi": return !Networking.wifiEnabled ? "desligado" : network?.name ?? "sem rede"
        case "bluetooth": return !adapter?.enabled ? "desligado" : linked?.name ?? "ligado"
        case "audio": return !sink?.audio ? "" : sink.audio.muted ? "mudo" : Math.round(sink.audio.volume * 100) + "%"
        case "monitors": return Displays.labels[Displays.mode] ?? ""
        case "calendar": return Qt.locale("pt_BR").toString(clock.date, "ddd d MMM").replace(/\./g, "")
        }
        return ""
    }

    function go(next, focus) {
        searching = false
        query = ""
        confirming = null
        current = focus ?? ""
        Panels.branch = next
        keepFocus()
    }

    function keepFocus() {
        if (!Logic.find(rows, current)) current = Logic.first(rows)
    }

    function back() {
        if (confirming) {
            current = confirming.id
            confirming = null
            keepFocus()
        } else if (branch !== "root") {
            go("root", branch)
        }
    }

    function activate(id) {
        const entry = Logic.find(rows, id)
        // os atalhos são só consulta
        if (!entry || entry.app || entry.profile) return
        current = id
        if (entry.branch) {
            go(entry.branch)
        } else if (entry.confirm) {
            searching = false
            query = ""
            answer = "back"
            asked = Date.now()
            confirming = entry
        } else {
            execute(entry)
        }
    }

    function execute(entry) {
        if (entry.file) {
            Panels.leaveTo(["sh", "-c", 'mkdir -p "$(dirname "$1")" && exec zed "$1"', "sh", home + "/" + entry.file])
        } else if (entry.menu) {
            Panels.menu(entry.menu)
        } else if (entry.id === "monitors") {
            Displays.dismissOffer()
            Panels.toggle(Panels.output, "monitors")
        } else {
            Panels.run(entry.command)
        }
    }

    function search(text) {
        query = text
        current = Logic.first(rows)
    }

    // resposta à confirmação. O botão nasce onde estava a linha: um segundo toque rápido,
    // no Enter ou no clique duplo, não conta
    function respond(yes) {
        if (!confirming || Date.now() - asked < 400) return
        yes ? execute(confirming) : back()
    }

    function key(code, text, modifiers, repeat) {
        const command = Logic.press({ searching: searching, confirming: confirming !== null, adjustable: adjustable }, {
            code: code,
            text: text,
            repeat: repeat,
            ctrl: (modifiers & Qt.ControlModifier) !== 0,
            alt: (modifiers & Qt.AltModifier) !== 0,
            meta: (modifiers & Qt.MetaModifier) !== 0
        })
        if (!command) return
        switch (command.name) {
        case "close": Panels.close(true); break
        case "move": current = Logic.move(rows, current, command.step); break
        case "back": back(); break
        case "choose": answer = command.step < 0 ? "back" : "go"; break
        case "search": searching = true; search(""); break
        case "type": search(query + command.text); break
        case "erase": search(query.slice(0, -1)); break
        case "leaveSearch":
            searching = false
            query = ""
            keepFocus()
            break
        case "adjust": {
            const next = Logic.PROFILES[Logic.PROFILES.findIndex(option => option.id === profile) + command.step]
            if (next) EnergyProfile.set(next.id)
            break
        }
        case "enter": {
            const entry = Logic.find(rows, current)
            if (entry && (entry.branch || entry.sub)) activate(current)
            break
        }
        case "activate": confirming ? respond(answer === "go") : activate(current)
        }
    }

    // rola a lista até o item em foco, com o cabeçalho do grupo
    function reveal() {
        for (let i = 0; i < lines.count; i++) {
            const line = lines.itemAt(i)
            if (!line || line.modelData.id !== current) continue
            const above = i > 0 && rows[i - 1]?.header ? lines.itemAt(i - 1) : line
            if (above.y < list.contentY) list.contentY = above.y
            else if (line.y + line.height > list.contentY + list.height)
                list.contentY = line.y + line.height - list.height
            return
        }
    }

    onCurrentChanged: Qt.callLater(reveal)
    onRowsChanged: {
        list.contentY = 0
        keepFocus()
        Qt.callLater(reveal)
    }
    // Super+o ou Super+F1 com a central já aberta
    onBranchChanged: {
        searching = false
        query = ""
        confirming = null
    }

    Component.onCompleted: {
        keepFocus()
        Panels.report = report
        Displays.refresh()
        EnergyProfile.refresh()
    }
    Component.onDestruction: Panels.report = ""

    Connections {
        target: Panels
        function onKeyPressed(code, text, modifiers, repeat) { root.key(code, text, modifiers, repeat) }
    }

    PwObjectTracker {
        objects: [root.sink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FileView {
        id: binds
        path: root.home + "/.config/i3/config"
        blockLoading: true
    }

    FileView {
        id: sheet
        path: root.home + "/.config/i3/cola.txt"
        blockLoading: true
    }

    PanelFrame {
        id: frame
        anchors.fill: parent
        density: root.density
        title: root.confirming?.label ?? Logic.TITLES[root.branch]
        goBack: root.confirming || root.branch !== "root" ? () => root.back() : null
        bodyPadding: Theme.spacingBase
        bodySpacing: Theme.spacingMicro

        Rectangle {
            id: field
            visible: root.searching
            width: frame.inner
            height: root.density.control + Theme.spacingBase
            radius: Theme.radiusDefault
            color: Theme.darkBackground
            border { width: 2; color: Theme.accentPrimary }

            Icon {
                id: magnifier
                x: Theme.edge
                anchors.verticalCenter: parent.verticalCenter
                code: 0xF0349
                size: root.density.icon
                color: Theme.textSecondary
            }
            Mono {
                id: typed
                density: root.density
                anchors { left: magnifier.right; leftMargin: Theme.spacingBase; verticalCenter: parent.verticalCenter }
                width: Math.min(implicitWidth, parent.width - x - Theme.spacingMd)
                elide: Text.ElideLeft
                text: root.query
                color: Theme.textPrimary
                font.pixelSize: root.density.text
            }
            Rectangle {
                anchors { left: typed.right; leftMargin: 1; verticalCenter: parent.verticalCenter }
                width: 2
                height: root.density.icon
                color: Theme.accentHighlight
            }
        }

        Column {
            visible: root.confirming !== null
            width: frame.inner
            padding: Theme.spacingBase
            spacing: Theme.spacingBase

            Label {
                density: root.density
                width: parent.width - 2 * parent.padding
                wrapMode: Text.WordWrap
                text: root.confirming?.confirm.title ?? ""
                font.pixelSize: root.density.textTitle
                font.weight: Font.DemiBold
            }
            Label {
                density: root.density
                width: parent.width - 2 * parent.padding
                wrapMode: Text.WordWrap
                text: root.confirming?.confirm.text ?? ""
                color: Theme.textSecondary
            }
            Item {
                width: parent.width - 2 * parent.padding
                height: root.density.control + Theme.spacingBase

                Row {
                    anchors { right: parent.right; bottom: parent.bottom }
                    spacing: Theme.spacingBase

                    Choice {
                        density: root.density
                        text: "Voltar"
                        focused: root.answer === "back"
                        onTriggered: root.respond(false)
                    }
                    Choice {
                        density: root.density
                        text: root.confirming?.id === "logout" ? "Sair" : root.confirming?.label ?? ""
                        danger: true
                        focused: root.answer === "go"
                        onTriggered: root.respond(true)
                    }
                }
            }
        }

        Flickable {
            id: list
            visible: root.confirming === null
            width: frame.inner
            height: Math.min(stack.implicitHeight, root.maxHeight - frame.chrome - footer.height - frame.bodySpacing
                - (field.visible ? field.height + frame.bodySpacing : 0))
            contentHeight: stack.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: stack
                width: parent.width
                spacing: Theme.spacingMicro

                Repeater {
                    id: lines
                    model: root.rows

                    Loader {
                        id: line
                        required property var modelData
                        width: stack.width
                        sourceComponent: modelData.header ? headingLine
                            : modelData.divider ? dividerLine
                            : modelData.profile ? profileLine
                            : entryLine

                        Component {
                            id: headingLine

                            Item {
                                implicitHeight: root.density.control

                                Label {
                                    density: root.density
                                    x: Theme.edge
                                    anchors { bottom: parent.bottom; bottomMargin: Theme.spacingMicro }
                                    text: line.modelData.header
                                    color: Theme.textSecondary
                                    font.pixelSize: root.density.textSmall
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        Component {
                            id: dividerLine

                            Rectangle {
                                implicitHeight: 1
                                color: Theme.darkBorder
                            }
                        }

                        Component {
                            id: profileLine

                            Column {
                                padding: Theme.spacingMicro
                                leftPadding: Theme.edge
                                spacing: Theme.spacingBase

                                Label {
                                    density: root.density
                                    text: "Perfil de energia"
                                    color: Theme.textSecondary
                                    font.pixelSize: root.density.textSmall
                                    font.weight: Font.Medium
                                }
                                Segmented {
                                    width: stack.width - 2 * Theme.edge
                                    density: root.density
                                    options: Logic.PROFILES
                                    value: root.profile
                                    // o contorno de foco é um por tela
                                    border { width: root.adjustable ? 2 : 0; color: Theme.accentPrimary }
                                    onPicked: id => {
                                        root.current = "profile"
                                        EnergyProfile.set(id)
                                    }
                                }
                            }
                        }

                        Component {
                            id: entryLine

                            PanelButton {
                                id: button
                                readonly property var row: line.modelData
                                readonly property bool chosen: root.current === row.id
                                readonly property string aside: row.hint ?? root.describe(row.id)

                                implicitHeight: root.density.row
                                focused: chosen && !root.searching
                                base: chosen ? Theme.darkElevated : Qt.alpha(Theme.darkElevated, 0)
                                onTriggered: root.activate(row.id)

                                Icon {
                                    id: mark
                                    visible: button.row.icon !== undefined
                                    x: Theme.edge
                                    anchors.verticalCenter: parent.verticalCenter
                                    code: button.row.icon ?? 0
                                    size: root.density.icon
                                    color: button.row.danger ? Theme.statusError
                                        : button.chosen ? Theme.textPrimary
                                        : Theme.textSecondary
                                }
                                Label {
                                    density: root.density
                                    anchors {
                                        left: mark.visible ? mark.right : parent.left
                                        leftMargin: Theme.edge
                                        right: extra.left
                                        rightMargin: Theme.edge
                                        verticalCenter: parent.verticalCenter
                                    }
                                    textFormat: Text.StyledText
                                    text: Logic.highlight(button.row.label, root.query, "" + Theme.accentHighlight)
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    font.weight: Font.Medium
                                }
                                Row {
                                    id: extra
                                    anchors { right: parent.right; rightMargin: Theme.edge; verticalCenter: parent.verticalCenter }
                                    spacing: Theme.edge

                                    Mono {
                                        density: root.density
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(implicitWidth, button.width / 2)
                                        elide: Text.ElideRight
                                        text: button.aside
                                    }
                                    Icon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: button.row.branch !== undefined || button.row.sub === true
                                        code: 0xF0142
                                        size: root.density.icon
                                        color: Theme.textSecondary
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Column {
            id: footer
            width: frame.inner
            leftPadding: Theme.spacingBase
            topPadding: Theme.spacingMicro
            // o rodapé fica a 12px da borda; o corpo já dá 8px
            bottomPadding: Theme.spacingMicro
            spacing: Theme.spacingBase

            Rectangle {
                width: parent.width - 2 * parent.leftPadding
                height: 1
                color: Theme.darkBorder
            }
            Mono {
                density: root.density
                width: parent.width - 2 * parent.leftPadding
                elide: Text.ElideRight
                text: Logic.hint(root)
            }
        }
    }
}
