import QtQuick
import qs.services

// Quick-settings tile, Material-style with square corners: the body toggles, the chevron
// zone (or right click / long press) opens the submenu. Active tiles fill solid.
Item {
    id: t
    property string sign: ""
    property string glyph: ""        // nerd-font icon instead of a Sign
    property real level: 1
    property bool muted: false
    property string name: ""
    property string status: ""
    property bool on: false
    property bool paged: false
    signal toggled()
    signal opened()
    implicitWidth: 190; implicitHeight: 60

    readonly property color fg: on ? Theme.night : Theme.ivory
    // press squishes, release springs back with a little wobble
    property real pressScale: ma.pressed ? 0.94 : 1
    Behavior on pressScale { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.26; epsilon: 0.0005 } }
    // entrance: pops in with a slight overshoot, staggered row by row as the panel opens
    property real popScale: Theme.motion ? 0.82 : 1
    scale: pressScale * popScale
    opacity: Theme.motion ? 0 : 1
    Timer {
        running: Theme.motion; interval: 70      // once the grid has laid out and the panel has started moving
        onTriggered: { popDelay.duration = Math.round(t.y / 68) * 45 + (t.x > 10 ? 28 : 0); popIn.start(); }
    }
    SequentialAnimation {
        id: popIn
        PauseAnimation { id: popDelay }
        ParallelAnimation {
            NumberAnimation { target: t; property: "popScale"; to: 1; duration: 560; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
            NumberAnimation { target: t; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: t.on ? Theme.amber : Theme.graphite
        Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durShort } }
    }
    // state layer
    Rectangle {
        anchors.fill: parent
        color: t.fg
        opacity: ma.pressed ? 0.14 : ma.containsMouse ? 0.07 : 0
        Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton && t.paged ? t.opened() : t.toggled()
        onPressAndHold: if (t.paged) t.opened()
    }
    Glyph {
        id: glyphIcon
        visible: t.glyph !== ""
        x: 14; anchors.verticalCenter: parent.verticalCenter
        text: t.glyph; size: 17; color: t.fg
    }
    Sign {
        visible: t.glyph === ""
        x: 14; anchors.verticalCenter: parent.verticalCenter
        kind: t.sign; size: 22; level: t.level; muted: t.muted
        accent: t.on ? Theme.night : Theme.alarm
        color: t.fg
    }
    Column {
        anchors { left: parent.left; leftMargin: t.glyph !== "" ? glyphIcon.implicitWidth + 26 : 48; right: parent.right; rightMargin: t.paged ? 38 : 10; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; color: t.fg; font.pixelSize: 13; font.weight: Font.DemiBold; text: t.name }
        Label { width: parent.width; visible: text !== ""; color: t.on ? Theme.alpha(Theme.night, 0.75) : Theme.limestone; font.pixelSize: 11; text: t.status }
    }
    Item {
        visible: t.paged
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 36
        Rectangle { anchors.fill: parent; color: t.fg; opacity: pm.containsMouse ? 0.16 : 0 }
        Rectangle { width: 1; height: parent.height - 24; anchors.verticalCenter: parent.verticalCenter; color: Theme.alpha(t.fg, 0.25) }
        Glyph { anchors.centerIn: parent; text: "󰅂"; size: 16; color: t.fg }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.opened() }
    }
}
