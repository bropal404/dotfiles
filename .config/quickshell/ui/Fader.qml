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
    property int enterDelay: 0       // entrance: the fill sweeps out to its value, staggered
    implicitHeight: 52
    implicitWidth: 360
    readonly property real shown: Math.max(0, Math.min(1, value))

    // entrance: the fill sweeps from the sign out to the value while the number counts up
    property real grow: Theme.motion ? 0 : 1
    SequentialAnimation {
        running: Theme.motion
        PauseAnimation { duration: 120 + f.enterDelay }
        NumberAnimation { target: f; property: "grow"; to: 1; duration: 720; easing.type: Easing.OutExpo }
    }
    // press squishes the bar, release springs back
    property real pressScale: drag.pressed ? 0.975 : 1
    Behavior on pressScale { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.26; epsilon: 0.0005 } }

    Item {
        id: bar
        anchors { left: parent.left; right: more.left; rightMargin: f.paged ? 6 : 0; verticalCenter: parent.verticalCenter }
        height: 44
        scale: f.pressScale

        Rectangle { anchors.fill: parent; color: Theme.graphite }
        // hover lifts the track a touch
        Rectangle { anchors.fill: parent; color: Theme.ivory; opacity: drag.containsMouse && !drag.pressed ? 0.05 : 0; Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } } }
        // the fill starts as a square under the sign, so the sign always sits on it
        Rectangle {
            id: fill
            height: parent.height
            width: height + f.shown * f.grow * (parent.width - height)
            color: f.muted ? Theme.dust : Theme.amber
            Behavior on width { enabled: Theme.motion && !drag.pressed && f.grow === 1; NumberAnimation { duration: Theme.durShort; easing.type: Easing.OutCubic } }
            Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durShort } }
        }
        Label {
            id: num
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            role: "display"; font.pixelSize: 11
            color: fill.width > bar.width - width - 18 ? Theme.night : Theme.ivory
            text: f.muted ? "—" : Math.round(f.shown * f.grow * 100)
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
            hoverEnabled: true
            function set(mx) { f.moved(Math.max(0, Math.min(1, (mx - height) / (width - height)))); }
            onPressed: m => set(m.x)
            onPositionChanged: m => { if (pressed) set(m.x); }
            onWheel: w => f.moved(Math.max(0, Math.min(1, f.shown + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
        // sign: its own click target (mute / presets)
        Item {
            width: parent.height; height: parent.height
            Rectangle { anchors.fill: parent; color: Theme.night; opacity: im.containsMouse ? 0.15 : 0 }
            Sign {
                id: icon
                anchors.centerIn: parent
                property real bump: 1
                scale: bump * (im.pressed ? 0.85 : 1)
                Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 7; damping: 0.22; epsilon: 0.0005 } }
                kind: f.sign; level: f.shown; muted: f.muted; accent: Theme.night; size: 20; color: Theme.night
            }
            // mute toggles: the sign kicks
            Connections { target: f; function onMutedChanged() { if (Theme.motion) kick.restart(); } }
            SequentialAnimation {
                id: kick
                NumberAnimation { target: icon; property: "rotation"; to: -14; duration: 70; easing.type: Easing.OutQuad }
                NumberAnimation { target: icon; property: "rotation"; to: 0; duration: 520; easing.type: Easing.OutElastic; easing.amplitude: 1.4; easing.period: 0.35 }
            }
            MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.signClicked() }
        }
    }
    Item {
        id: more
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        visible: f.paged
        width: f.paged ? 36 : 0; height: 44
        Rectangle { anchors.fill: parent; color: Theme.graphite }
        Rectangle { anchors.fill: parent; color: Theme.ivory; opacity: mm.containsMouse ? 0.1 : 0; Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } } }
        // the chevron nudges toward the submenu on hover
        Glyph { anchors.centerIn: parent; anchors.horizontalCenterOffset: mm.containsMouse ? 3 : 0; text: "󰅂"; size: 16; color: Theme.ivory
            Behavior on anchors.horizontalCenterOffset { enabled: Theme.motion; SpringAnimation { spring: 5; damping: 0.3; epsilon: 0.01 } } }
        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.opened() }
    }
}
