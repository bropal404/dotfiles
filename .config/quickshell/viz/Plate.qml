import QtQuick
import qs.services
import qs.ui

// An instrument bay: chamfered well, tag line, big readout top right.
Item {
    id: p
    property string title: ""
    property string note: ""
    property string readout: ""
    property color readoutColor: Theme.ivory
    default property alias content: body.data
    readonly property Item bodyItem: body

    Chamfer { anchors.fill: parent; fill: Theme.slate; stroke: Theme.rule; tr: true; br: false; tl: false; bl: true }
    Label { x: 14; y: 9; role: "title"; font.pixelSize: 10; text: p.title }
    Label { x: 14; y: 27; width: parent.width - 28 - big.width; role: "tag"; font.letterSpacing: 0.8; text: p.note }
    Label { id: big; anchors { right: parent.right; rightMargin: 14 } y: 8; role: "display"; font.pixelSize: 18; color: p.readoutColor; text: p.readout }
    Item { id: body; anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 46; bottomMargin: 10 } }
}
