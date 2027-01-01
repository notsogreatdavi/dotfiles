pragma Singleton

// Tokens do design system (11.06_visual-identity/design-system.md)
import QtQuick
import Quickshell

Singleton {
    readonly property color darkBackground: "#0C1018"
    readonly property color darkElevated: "#1B2637"
    readonly property color darkBorder: "#293849"
    readonly property color textPrimary: "#C8D4E3"
    readonly property color textSecondary: "#7A90A8"
    readonly property color accentPrimary: "#6BA3E8"
    readonly property color statusSuccess: "#7ABF8A"
    readonly property color statusWarning: "#E0B84A"
    readonly property color statusError: "#CC6070"

    readonly property real opacityDesktop: 0.80
    readonly property int motionFast: 120
    readonly property var motionCurve: [0.33, 1, 0.68, 1, 1, 1]

    readonly property int radiusDefault: 5
    readonly property int spacingMicro: 4
    readonly property int spacingBase: 8
    readonly property int spacingMd: 16
    // distância das bordas da tela
    readonly property int edge: spacingBase + spacingMicro

    readonly property string fontSans: "Geist"
    readonly property string fontMono: "VictorMono Nerd Font"
    // a variante Propo tem a largura certa dos glifos, sem ela o ícone sai descentralizado
    readonly property string fontIcon: "VictorMono Nerd Font Propo"

    // density.default e density.internal
    function density(internal) {
        return internal
            ? { barHeight: 40, textSmall: 14, text: 16, icon: 20, cloud: 32, chipWidth: 40, chipHeight: 32 }
            : { barHeight: 32, textSmall: 12, text: 14, icon: 16, cloud: 24, chipWidth: 32, chipHeight: 24 }
    }
}
