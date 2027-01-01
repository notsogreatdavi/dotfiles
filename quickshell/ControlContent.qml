// Painel de controle: ligar, ajustar e trocar sem abrir outra janela
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "panel.js" as Logic

Item {
    id: root
    required property var density

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var linked: Bluetooth.devices.values.find(device => device.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(network => network.connected) ?? null
    readonly property var battery: UPower.displayDevice

    readonly property var layouts: [
        { id: "extend", label: "Estender" },
        { id: "mirror", label: "Espelhar" },
        { id: "external", label: "Só externo" },
        { id: "internal", label: "Só notebook" }
    ]
    readonly property var power: [
        { id: "lock", code: 0xF033E },
        { id: "suspend", code: 0xF0904 },
        { id: "reboot", code: 0xF0709 },
        { id: "poweroff", code: 0xF0425 }
    ]

    readonly property var disabled: {
        const list = []
        if (!wifi) list.push("wifi")
        if (!adapter) list.push("bluetooth")
        if (!source?.audio) list.push("mic")
        if (!sink?.audio) list.push("volume", "output")
        if (!Brightness.available || Displays.mode === "external") list.push("brightness")
        for (const layout of layouts)
            if (!Displays.available(layout.id)) list.push(layout.id)
        return list
    }

    property string current: Logic.first(disabled)
    onDisabledChanged: if (disabled.includes(current)) current = Logic.first(disabled)

    function usable(id) {
        return !disabled.includes(id)
    }

    // mesmos textos do menu de energia (polybar/scripts/powermenu.sh)
    function confirmed(title, message, action, verb) {
        return ["sh", "-c", 'confirm "$1" "$2" "$3" && systemctl "$4"', "sh", title, message, action, verb]
    }

    function activate(id) {
        if (!usable(id)) return
        current = id
        const lost = "Janelas abertas vão fechar sem salvar."
        switch (id) {
        case "wifi": Networking.wifiEnabled = !Networking.wifiEnabled; break
        case "bluetooth": adapter.enabled = !adapter.enabled; break
        case "dnd": Dunst.togglePause(); break
        case "mic": source.audio.muted = !source.audio.muted; break
        case "volume": sink.audio.muted = !sink.audio.muted; break
        case "brightness": break
        case "output": open(id); break
        case "lock": Control.run(["lock"]); break
        case "suspend": Control.run(confirmed("Suspender?", "O sistema entra em suspensão.", "suspender", "suspend")); break
        case "reboot": Control.run(confirmed("Reiniciar?", lost, "reiniciar", "reboot")); break
        case "poweroff": Control.run(confirmed("Desligar?", lost, "desligar", "poweroff")); break
        default:
            if (Displays.mode === id) break
            Control.close(true)
            Displays.apply(id)
        }
    }

    function open(id) {
        const menu = { wifi: "wifi", bluetooth: "bluetooth", output: "mixer" }[id]
        if (menu && usable(id)) Control.menu(menu)
    }

    function adjust(id, direction) {
        if (!usable(id)) return
        current = id
        if (id === "volume") sink.audio.volume = Logic.volumeStep(sink.audio.volume, direction)
        else Brightness.set(Brightness.level + direction * 0.05)
    }

    function key(code, text) {
        if (code === Qt.Key_Escape) Control.close(true)
        else if (code === Qt.Key_Return || code === Qt.Key_Enter || code === Qt.Key_Space) activate(current)
        else if (text === "o") open(current)
        else {
            const result = Logic.press(current, text, disabled)
            if (!result) return
            if (result.adjust) adjust(current, result.adjust)
            else current = result.focus
        }
    }

    implicitWidth: density.panelWidth
    implicitHeight: card.height

    Component.onCompleted: Displays.refresh()

    Connections {
        target: Control
        function onKeyPressed(code, text) { root.key(code, text) }
    }

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    // as teclas de brilho continuam valendo com o painel aberto
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: Brightness.refresh()
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.textPrimary
        font.family: Theme.fontSans
        font.pixelSize: root.density.text
    }

    component Data: Text {
        textFormat: Text.PlainText
        color: Theme.textSecondary
        font.family: Theme.fontMono
        font.pixelSize: root.density.textSmall
    }

    component SquareButton: PanelButton {
        id: square
        required property int code
        property color tint: Theme.textPrimary

        width: root.density.control
        height: width
        base: Theme.darkElevated

        Icon {
            anchors.centerIn: parent
            code: square.code
            size: root.density.icon
            color: square.tint
        }
    }

    RectangularShadow {
        anchors.fill: card
        offset.y: 8
        blur: 24
        radius: Theme.radiusRound
        color: Qt.alpha(Theme.darkBackground, 0.55)
    }

    Rectangle {
        id: card
        width: parent.width
        height: content.implicitHeight
        radius: Theme.radiusRound
        color: Qt.alpha(Theme.darkSurface, Theme.opacityFloat)
        border { width: 1; color: Theme.darkBorderFloat }

        // clique no painel não chega à janela de fundo, que o fecharia
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        }

        Column {
            id: content
            width: parent.width

            Item {
                width: parent.width
                height: root.density.panelHeader

                Image {
                    anchors { fill: parent; leftMargin: Theme.radiusRound; rightMargin: Theme.radiusRound; topMargin: 1 }
                    source: "assets/topography.png"
                    fillMode: Image.Tile
                    horizontalAlignment: Image.AlignLeft
                    verticalAlignment: Image.AlignTop
                    smooth: false
                    opacity: 0.35
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 1
                    color: Theme.darkBorder
                }
                Label {
                    x: Theme.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Controle"
                    font.pixelSize: root.density.textTitle
                    font.weight: Font.DemiBold
                }
                SquareButton {
                    anchors { right: parent.right; rightMargin: Theme.spacingMd; verticalCenter: parent.verticalCenter }
                    code: 0xF0156
                    tint: Theme.textSecondary
                    onTriggered: Control.close(true)
                }
            }

            Column {
                id: body
                width: parent.width
                padding: Theme.spacingMd
                spacing: Theme.spacingMd
                readonly property real inner: width - 2 * padding

                Grid {
                    columns: 2
                    spacing: Theme.spacingBase
                    readonly property real cell: (body.inner - spacing) / 2

                    Tile {
                        width: parent.cell
                        density: root.density
                        enabled: root.usable("wifi")
                        focused: root.current === "wifi"
                        on: Networking.wifiEnabled && root.wifi !== null
                        code: on ? 0xF05A9 : 0xF05AA
                        title: "Wi-Fi"
                        sub: !root.wifi ? "sem placa" : !on ? "desligado" : root.network?.name ?? "sem rede"
                        more: true
                        onTriggered: root.activate("wifi")
                        onOpened: root.open("wifi")
                    }
                    Tile {
                        width: parent.cell
                        density: root.density
                        enabled: root.usable("bluetooth")
                        focused: root.current === "bluetooth"
                        on: root.adapter?.enabled ?? false
                        code: !on ? 0xF00B2 : root.linked ? 0xF00B1 : 0xF00AF
                        title: "Bluetooth"
                        sub: !root.adapter ? "sem adaptador" : !on ? "desligado" : root.linked?.name ?? "ligado"
                        more: true
                        onTriggered: root.activate("bluetooth")
                        onOpened: root.open("bluetooth")
                    }
                    Tile {
                        width: parent.cell
                        density: root.density
                        focused: root.current === "dnd"
                        on: Dunst.paused
                        code: on ? 0xF009B : 0xF009A
                        title: "Não perturbe"
                        sub: on ? "ligado" : "desligado"
                        onTriggered: root.activate("dnd")
                    }
                    Tile {
                        width: parent.cell
                        density: root.density
                        enabled: root.usable("mic")
                        focused: root.current === "mic"
                        on: enabled && !(root.source?.audio?.muted ?? true)
                        code: on ? 0xF036C : 0xF036D
                        title: "Microfone"
                        sub: !enabled ? "sem microfone" : on ? "ligado" : "mudo"
                        onTriggered: root.activate("mic")
                    }
                }

                Column {
                    spacing: Theme.spacingBase

                    LevelSlider {
                        readonly property bool muted: root.sink?.audio?.muted ?? false

                        width: body.inner
                        density: root.density
                        enabled: root.usable("volume")
                        focused: root.current === "volume"
                        dimmed: muted
                        code: muted ? 0xF0581 : 0xF057E
                        level: root.sink?.audio?.volume ?? 0
                        label: muted ? "mudo" : Math.round(level * 100) + "%"
                        onMoved: value => {
                            root.current = "volume"
                            if (root.sink?.audio) root.sink.audio.volume = value
                        }
                        onStepped: direction => root.adjust("volume", direction)
                    }
                    LevelSlider {
                        width: body.inner
                        density: root.density
                        enabled: root.usable("brightness")
                        focused: root.current === "brightness"
                        code: 0xF00DF
                        level: Brightness.level
                        onMoved: value => {
                            root.current = "brightness"
                            Brightness.set(value)
                        }
                        onStepped: direction => root.adjust("brightness", direction)
                    }
                }

                PanelButton {
                    width: body.inner
                    height: root.density.control + Theme.spacingBase
                    enabled: root.usable("output")
                    focused: root.current === "output"
                    base: Theme.darkBackground
                    onTriggered: root.activate("output")

                    Icon {
                        id: speaker
                        x: Theme.spacingBase
                        anchors.verticalCenter: parent.verticalCenter
                        code: 0xF057E
                        size: root.density.icon
                        color: Theme.textSecondary
                    }
                    Label {
                        anchors {
                            left: speaker.right
                            leftMargin: Theme.spacingBase
                            right: more.left
                            rightMargin: Theme.spacingBase
                            verticalCenter: parent.verticalCenter
                        }
                        elide: Text.ElideRight
                        color: parent.enabled ? Theme.textPrimary : Theme.textMuted
                        text: {
                            if (!root.sink) return "Sem saída de áudio"
                            const internal = root.sink.properties["device.form_factor"] === "internal"
                            return "Saída: " + (internal ? "alto-falantes internos" : root.sink.description || root.sink.name)
                        }
                    }
                    Icon {
                        id: more
                        anchors { right: parent.right; rightMargin: Theme.spacingBase; verticalCenter: parent.verticalCenter }
                        code: 0xF0142
                        size: root.density.icon
                        color: Theme.textSecondary
                    }
                }

                Column {
                    spacing: Theme.spacingBase

                    Label {
                        text: "Monitores"
                        color: Theme.textSecondary
                        font.pixelSize: root.density.textSmall
                        font.weight: Font.Medium
                    }
                    Rectangle {
                        width: body.inner
                        height: root.density.control + 2 * Theme.spacingMicro
                        radius: Theme.radiusDefault
                        color: Theme.darkBackground

                        Row {
                            id: segments
                            x: Theme.spacingMicro
                            y: Theme.spacingMicro
                            spacing: Theme.spacingMicro

                            Repeater {
                                model: root.layouts

                                PanelButton {
                                    id: segment
                                    required property var modelData
                                    readonly property bool chosen: Displays.mode === modelData.id

                                    width: (body.inner - 5 * Theme.spacingMicro) / 4
                                    height: root.density.control
                                    enabled: root.usable(modelData.id)
                                    focused: root.current === modelData.id
                                    base: chosen ? Theme.darkElevated : Qt.alpha(Theme.darkElevated, 0)
                                    onTriggered: root.activate(modelData.id)

                                    Label {
                                        anchors.centerIn: parent
                                        text: segment.modelData.label
                                        color: !segment.enabled ? Theme.textMuted
                                            : segment.chosen || segment.pressed ? Theme.textPrimary
                                            : Theme.textSecondary
                                        font.pixelSize: root.density.textSmall
                                        font.weight: segment.chosen ? Font.Medium : Font.Normal
                                    }
                                    Rectangle {
                                        visible: segment.chosen
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: parent.height - 6
                                        width: 16
                                        height: 2
                                        color: Theme.accentPrimary
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: body.inner
                    height: 1
                    color: Theme.darkBorder
                }

                Item {
                    width: body.inner
                    height: root.density.control

                    Row {
                        visible: root.battery.isPresent
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingMicro

                        readonly property int percent: Math.round(root.battery.percentage * 100)
                        readonly property bool charging: root.battery.state === UPowerDeviceState.Charging
                        readonly property string remaining: Logic.duration(
                            charging ? root.battery.timeToFull : root.battery.timeToEmpty)

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            code: Logic.batteryIcon(parent.percent, parent.charging)
                            size: root.density.icon
                            color: Theme.textSecondary
                        }
                        Data {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.percent + "%" + (!parent.remaining ? ""
                                : " · " + parent.remaining + (parent.charging ? " até 100%" : ""))
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: Theme.spacingBase

                        Repeater {
                            model: root.power

                            SquareButton {
                                required property var modelData
                                code: modelData.code
                                tint: modelData.id === "poweroff" ? Theme.statusError : Theme.textPrimary
                                focused: root.current === modelData.id
                                onTriggered: root.activate(modelData.id)
                            }
                        }
                    }
                }

                Data {
                    width: body.inner
                    elide: Text.ElideRight
                    text: Logic.hint(root.current)
                }
            }
        }
    }
}
