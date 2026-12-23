import QtQuick
import "symbols.js" as Symbols

Text {
    property string name
    property real size: 18
    text: Symbols.get(name)
    color: Theme.ink
    font.family: "Desktop Symbols"
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
