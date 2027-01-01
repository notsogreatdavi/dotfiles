// Dado (hora, percentual, rede, tecla), em VictorMono
import QtQuick

Text {
    required property var density

    textFormat: Text.PlainText
    color: Theme.textSecondary
    font.family: Theme.fontMono
    font.pixelSize: density.textSmall
}
