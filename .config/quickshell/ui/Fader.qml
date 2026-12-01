import QtQuick
import qs.services

// Thick Material-style slider with square corners: sign on the left, solid fill, value on
// the right, optional chevron for a submenu. Drag / click to set, wheel ±5 %.
Item {
    id: f
    property real value: 0
    property string sign: "vol"
    property bool muted: false
    property string caption: ""
    property bool paged: false
    signal moved(real v)
    signal signClicked()
    signal opened()
    implicitHeight: 52
    implicitWidth: 360
    readonly property real shown: Math.max(0, Math.min(1, value))

    Item {
        id: bar
        anchors { left: parent.left; right: more.left; rightMargin: f.paged ? 6 : 0; verticalCenter: parent.verticalCenter }
        height: 44

        Rectangle { anchors.fill: parent; color: Theme.graphite }
        // the fill starts as a square under the sign, so the sign always sits on it
        Rectangle {
            id: fill
            height: parent.height
            width: height + f.shown * (parent.width - height)
            color: f.muted ? Theme.dust : Theme.amber
            Behavior on width { enabled: Theme.motion && !drag.pressed; NumberAnimation { duration: Theme.durShort; easing.type: Easing.OutCubic } }
            Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durShort } }
        }
        Label {
            id: num
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            role: "display"; font.pixelSize: 11
            color: fill.width > bar.width - width - 18 ? Theme.night : Theme.ivory
            text: f.muted ? "—" : Math.round(f.shown * 100)
        }
        Label {
            visible: f.caption !== ""
            x: 52; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, bar.width - x - 52)
            font.pixelSize: 11; font.weight: Font.Medium
            // two clipped copies keep the caption readable on both sides of the fill edge
            color: Theme.limestone
            text: f.caption
        }
        Item {
            width: fill.width; height: parent.height; clip: true
            Label {
                visible: f.caption !== ""
                x: 52; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, bar.width - x - 52)
                font.pixelSize: 11; font.weight: Font.Medium
                color: Theme.night
                text: f.caption
            }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function set(mx) { f.moved(Math.max(0, Math.min(1, (mx - height) / (width - height)))); }
            onPressed: m => set(m.x)
            onPositionChanged: m => { if (pressed) set(m.x); }
            onWheel: w => f.moved(Math.max(0, Math.min(1, f.shown + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
        // sign: its own click target (mute / presets)
        Item {
            width: parent.height; height: parent.height
            Rectangle { anchors.fill: parent; color: Theme.night; opacity: im.containsMouse ? 0.15 : 0 }
            Sign { anchors.centerIn: parent; kind: f.sign; level: f.shown; muted: f.muted; accent: Theme.night; size: 20; color: Theme.night }
            MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.signClicked() }
        }
    }
    Item {
        id: more
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        visible: f.paged
        width: f.paged ? 36 : 0; height: 44
        Rectangle { anchors.fill: parent; color: Theme.graphite }
        Rectangle { anchors.fill: parent; color: Theme.ivory; opacity: mm.containsMouse ? 0.1 : 0 }
        Glyph { anchors.centerIn: parent; text: "󰅂"; size: 16; color: Theme.ivory }
        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.opened() }
    }
}
