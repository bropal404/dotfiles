import QtQuick
import qs.services

// Typographic roles:  display · title · body · data · tag · caps
Text {
    property string role: "body"
    readonly property bool _upper: role === "title" || role === "tag" || role === "caps"
    color: role === "tag" ? Theme.dust : role === "body" || role === "caps" ? Theme.limestone : Theme.ivory
    font.family: role === "display" || role === "title" ? Theme.fDisplay
               : role === "data" || role === "tag" ? Theme.fData
               : role === "caps" ? Theme.fCaps : Theme.fBody
    font.pixelSize: role === "display" ? Theme.sDisplay : role === "title" ? Theme.sTitle
                  : role === "data" ? Theme.sData : role === "tag" ? Theme.sTag
                  : role === "caps" ? 11 : Theme.sBody
    font.letterSpacing: role === "title" ? 2.6 : role === "tag" ? 1.5 : role === "caps" ? 1.2 : role === "display" ? 1 : 0
    font.capitalization: _upper ? Font.AllUppercase : Font.MixedCase
    font.weight: role === "caps" ? Font.Medium : Font.Normal
    font.features: role === "data" || role === "tag" || role === "display" ? { "tnum": 1 } : ({})
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering
}
