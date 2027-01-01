// Rótulo dos painéis e avisos, em Geist
import QtQuick

Text {
    required property var density

    textFormat: Text.PlainText
    color: Theme.textPrimary
    font.family: Theme.fontSans
    font.pixelSize: density.text
}
