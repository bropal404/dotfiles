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
    property bool pop: false                 // pop in with a springy overshoot when created
    property int popDelay: 0
    property bool spin: false                // spin the glyph (busy)
    opacity: (enabled ? 1 : 0.35) * popOpacity
    // press squishes, release springs back with a little wobble
    property real pressScale: ma.pressed ? 0.88 : 1
    Behavior on pressScale { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.24; epsilon: 0.0005 } }
    property real popScale: pop && Theme.motion ? 0.6 : 1
    property real popOpacity: pop && Theme.motion ? 0 : 1
    // turning active gives a small springy bump
    property real bump: 1
    Behavior on bump { enabled: Theme.motion; SpringAnimation { spring: 7; damping: 0.25; epsilon: 0.0005 } }
    onActiveChanged: if (active && Theme.motion) { bump = 1.1; bumpBack.restart(); }
    Timer { id: bumpBack; interval: 60; onTriggered: k.bump = 1 }
    scale: pressScale * popScale * bump
    Component.onCompleted: if (pop && Theme.motion) popIn.start()
    SequentialAnimation {
        id: popIn
        PauseAnimation { duration: 70 + k.popDelay }
        ParallelAnimation {
            NumberAnimation { target: k; property: "popScale"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2 }
            NumberAnimation { target: k; property: "popOpacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
        }
    }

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
            RotationAnimation on rotation {
                running: k.spin && Theme.motion; loops: Animation.Infinite
                from: 0; to: 360; duration: 900
                onRunningChanged: if (!running) parent.rotation = 0
            }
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
