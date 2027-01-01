// As medidas do design system são px físicos: sem isso o Qt escala pelo Xft.dpi
//@ pragma Env QT_ENABLE_HIGHDPI_SCALING=0

import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
