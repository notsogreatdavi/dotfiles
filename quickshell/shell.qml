// As medidas do design system são px físicos: sem isso o Qt escala pelo Xft.dpi
//@ pragma Env QT_ENABLE_HIGHDPI_SCALING=0

import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: I3State.screens

        Bar {}
    }

    Variants {
        model: I3State.screens

        Wallclock {}
    }

    PanelHost {}

    Component.onCompleted: {
        // religa a tela do notebook se o cabo sair com ela desligada, mesmo sem o painel ter aberto
        Displays.refresh()
        // a luz noturna ligada volta depois de um restart do i3
        NightLight.refresh()
    }
}
