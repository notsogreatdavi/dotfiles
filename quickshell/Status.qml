// Volume, bluetooth, wi-fi e bateria: clique abre o painel de controle, botão direito o menu
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "panel.js" as Logic

Row {
    id: root
    required property var density
    required property string output
    spacing: Theme.spacingMd

    function click(button, menu) {
        if (button === Qt.RightButton) Panels.menu(menu)
        else Panels.toggle(root.output, "control")
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Indicator {
        readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
        readonly property bool muted: !audio || audio.muted
        readonly property int percent: audio ? Math.round(audio.volume * 100) : 0

        density: root.density
        code: muted ? 0xF0581 : percent >= 70 ? 0xF057E : percent >= 30 ? 0xF0580 : 0xF057F
        iconColor: muted ? Theme.textSecondary : Theme.textPrimary
        value: muted ? "mudo" : percent + "%"
        valueColor: iconColor
        onClicked: button => root.click(button, "mixer")
        onScrolled: direction => { if (audio) audio.volume = Logic.volumeStep(audio.volume, direction) }
    }

    Indicator {
        readonly property bool on: Bluetooth.defaultAdapter?.enabled ?? false
        readonly property bool linked: Bluetooth.devices.values.some(device => device.connected)

        density: root.density
        code: !on ? 0xF00B2 : linked ? 0xF00B1 : 0xF00AF
        iconColor: on ? Theme.textPrimary : Theme.textSecondary
        onClicked: button => root.click(button, "bluetooth")
    }

    Indicator {
        readonly property var device: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
        readonly property var network: device?.networks.values.find(network => network.connected) ?? null
        readonly property real signal: network?.signalStrength ?? 0

        density: root.density
        code: !Networking.wifiEnabled ? 0xF05AA
            : !network ? 0xF092F
            : signal >= 0.8 ? 0xF0928
            : signal >= 0.55 ? 0xF0925
            : signal >= 0.3 ? 0xF0922
            : 0xF091F
        iconColor: network ? Theme.textPrimary : Theme.textSecondary
        onClicked: button => root.click(button, "wifi")
    }

    Indicator {
        readonly property var battery: UPower.displayDevice
        readonly property int percent: Math.round(battery.percentage * 100)
        readonly property bool charging: battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.FullyCharged

        visible: battery.isPresent
        density: root.density
        code: Logic.batteryIcon(percent, charging)
        // sobre a barra translúcida a cor de estado fica só no ícone
        iconColor: charging ? Theme.statusSuccess
            : percent <= 10 ? Theme.statusError
            : percent <= 30 ? Theme.statusWarning
            : Theme.textPrimary
        value: percent + "%"
        onClicked: button => root.click(button, "battery")
    }
}
