import QtQuick
import qs.services

// A chamfered key. Content: `sign` (Sign kind) and/or `glyph` (nerd font) and/or `text`.
// Hover lights the background; press sinks 1px. `active` lights it in spice.
Item {
    id: k
    property string sign: ""
    property string glyph: ""
    property string text: ""
    property bool active: false
    property bool danger: false
    property bool framed: true
    property color tint: danger ? Theme.alarm : Theme.amber
    readonly property bool hovered: ma.containsMouse
    readonly property bool pressed: ma.pressed
    signal clicked(var mouse)
    opacity: enabled ? 1 : 0.35

    implicitWidth: Math.max(28, row.implicitWidth + (text ? 20 : 12))
    implicitHeight: 28

    Chamfer {
        anchors.fill: parent
        visible: k.framed || k.active || k.hovered
        cut: Theme.chamferS
        fill: k.active ? Theme.alpha(k.tint, 0.16) : k.hovered ? Theme.graphite : (k.framed ? Theme.slate : "transparent")
        stroke: k.active ? Theme.alpha(k.tint, 0.55) : Theme.rule
    }
    Row {
        id: row
        anchors.centerIn: parent
        anchors.verticalCenterOffset: k.pressed ? 1 : 0
        spacing: 6
        Sign {
            visible: k.sign !== ""
            anchors.verticalCenter: parent.verticalCenter
            kind: k.sign; size: 14
            color: k.active ? k.tint : k.hovered ? Theme.ivory : Theme.limestone
        }
        Glyph {
            visible: k.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: k.glyph; size: 14
            color: k.active ? k.tint : k.hovered ? Theme.ivory : Theme.limestone
        }
        Label {
            visible: k.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            role: "tag"; text: k.text
            color: k.active ? k.tint : k.hovered ? Theme.ivory : Theme.limestone
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => k.clicked(m)
    }
}
