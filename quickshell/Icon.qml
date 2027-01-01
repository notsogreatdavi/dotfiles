// Glifo Material da Nerd Font numa caixa quadrada
import QtQuick

Text {
    required property int code
    required property int size

    width: size
    height: size
    text: String.fromCodePoint(code)
    color: Theme.textPrimary
    font.family: Theme.fontIcon
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
