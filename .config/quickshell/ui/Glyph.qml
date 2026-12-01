import QtQuick
import qs.services

// Nerd-font glyph (lists and menus; the bar uses Sign)
Text {
    property int size: 15
    color: Theme.limestone
    font.family: Theme.iconFont
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering
}
