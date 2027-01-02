pragma Singleton

// Tokens do design system (11.06_visual-identity/design-system.md)
import QtQuick
import Quickshell

Singleton {
    readonly property color darkBackground: "#0C1018"
    readonly property color darkSurface: "#131B28"
    readonly property color darkElevated: "#1B2637"
    readonly property color darkBorder: "#293849"
    readonly property color darkBorderFloat: "#4A5A70"
    readonly property color textPrimary: "#C8D4E3"
    readonly property color textSecondary: "#7A90A8"
    readonly property color textMuted: "#4A5A70"
    readonly property color accentPrimary: "#6BA3E8"
    readonly property color accentHighlight: "#45C4C4"
    readonly property color statusSuccess: "#7ABF8A"
    readonly property color statusWarning: "#E0B84A"
    readonly property color statusError: "#CC6070"

    readonly property real opacityDesktop: 0.80
    readonly property real opacityFloat: 0.95
    readonly property int motionFast: 120
    readonly property var motionCurve: [0.33, 1, 0.68, 1, 1, 1]

    readonly property int radiusDefault: 5
    readonly property int radiusRound: 10
    readonly property int spacingMicro: 4
    readonly property int spacingBase: 8
    readonly property int spacingMd: 16
    readonly property int spacingLg: 32
    // distância das bordas da tela, usada pela barra e pelos painéis
    readonly property int edge: spacingBase + spacingMicro

    readonly property string fontSans: "Geist"
    readonly property string fontMono: "VictorMono Nerd Font"
    // a variante Propo tem a largura certa dos glifos, sem ela o ícone sai descentralizado
    readonly property string fontIcon: "VictorMono Nerd Font Propo"

    // density.default e density.internal
    function density(internal) {
        return internal
            ? { barHeight: 40, textSmall: 14, text: 16, textTitle: 20, icon: 20, control: 40,
                panelWidth: 480, monitorWidth: 624, panelHeader: 56, row: 56, cloud: 32, chipWidth: 40, chipHeight: 32,
                osdWidth: 416, osdHeight: 64, osdBlock: 10, osdIcon: 32 }
            : { barHeight: 32, textSmall: 12, text: 14, textTitle: 16, icon: 16, control: 32,
                panelWidth: 400, monitorWidth: 520, panelHeader: 48, row: 48, cloud: 24, chipWidth: 32, chipHeight: 24,
                osdWidth: 360, osdHeight: 56, osdBlock: 8, osdIcon: 24 }
    }
}
