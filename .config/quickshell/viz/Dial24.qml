import QtQuick
import QtQuick.Shapes
import qs.services
import qs.ui

// A 24-hour astronomical dial: midnight at the top, today's events as arcs on an inner
// orbit, a spice hand for now. The night sector is a fixed 19:00–06:00 band.
// Opening winds the dial up from midnight; while it stays open a comet circles once a minute.
Item {
    id: d
    property date now: new Date()
    property var events: []            // today's timed events
    property int nightFrom: 19
    property int nightTo: 6
    implicitWidth: 290; implicitHeight: 290
    readonly property real c: width / 2
    readonly property real r: width / 2 - 20
    readonly property real dayStart: new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
    function deg(ms) { return Math.max(0, Math.min(1, (ms - dayStart) / 86400000)) * 360; }
    readonly property var live: events.find(e => e.start <= now.getTime() && e.end > now.getTime()) ?? null
    readonly property var next: events.find(e => e.start > now.getTime()) ?? null

    // ── motion ──  rests fully drawn; the opening animation winds it from 0
    property real sweep: 1
    function part(from, length) { return Math.max(0, Math.min(1, (sweep - from) / length)); }
    Component.onCompleted: if (Theme.motion) intro.start()
    // winds up again when it comes back from the month view
    onVisibleChanged: if (visible && Theme.motion && !intro.running) intro.restart()
    SequentialAnimation {
        id: intro
        PropertyAction { target: d; property: "sweep"; value: 0 }
        PauseAnimation { duration: 140 }
        NumberAnimation { target: d; property: "sweep"; to: 1; duration: 1300; easing.type: Easing.InOutCubic }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // night sector
        ShapePath {
            strokeColor: "transparent"; fillColor: Theme.alpha(Theme.sky, 0.9)
            startX: d.c; startY: d.c
            PathAngleArc { centerX: d.c; centerY: d.c; radiusX: d.r; radiusY: d.r; startAngle: d.nightFrom * 15 - 90; sweepAngle: (24 - d.nightFrom + d.nightTo) * 15 * d.sweep; moveToStart: false }
            PathLine { x: d.c; y: d.c }
        }
        ShapePath { strokeColor: Theme.rule; strokeWidth: 1; fillColor: "transparent"
            PathAngleArc { centerX: d.c; centerY: d.c; radiusX: d.r; radiusY: d.r; startAngle: -90; sweepAngle: 360 * d.sweep } }
        ShapePath { strokeColor: Theme.alpha(Theme.rule, 0.7); strokeWidth: 1; fillColor: "transparent"
            PathAngleArc { centerX: d.c; centerY: d.c; radiusX: d.r - 22; radiusY: d.r - 22; startAngle: -90; sweepAngle: -360 * d.sweep } }
        // elapsed day
        ShapePath { strokeColor: Theme.brass; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: d.c; centerY: d.c; radiusX: d.r; radiusY: d.r; startAngle: -90; sweepAngle: d.deg(d.now.getTime()) * d.sweep } }
    }
    // events on the inner orbit (overlaps step inward)
    Repeater {
        model: d.events.slice(0, 12)
        Shape {
            required property var modelData
            required property int index
            readonly property real rr: d.r - 11 - (d.events.slice(0, index).filter(e => e.end > modelData.start).length % 3) * 5
            readonly property real drawn: d.part(0.35 + index * 0.03, 0.3)   // one after another
            anchors.fill: parent
            visible: drawn > 0
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: modelData === d.live ? Theme.amber : modelData.end <= d.now.getTime() ? Theme.alpha(Theme.brass, 0.45) : Theme.brass
                strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                PathAngleArc { centerX: d.c; centerY: d.c; radiusX: rr; radiusY: rr; startAngle: d.deg(modelData.start) - 90; sweepAngle: Math.max(2, d.deg(modelData.end) - d.deg(modelData.start)) * drawn }
            }
        }
    }
    Repeater {
        model: 96
        Item {
            required property int index
            readonly property bool hour: index % 4 === 0
            readonly property bool major: index % 12 === 0
            x: d.c; y: d.c; rotation: index * 3.75
            opacity: d.part(index / 96 * 0.65, 0.2)
            scale: 0.9 + 0.1 * opacity; transformOrigin: Item.TopLeft
            Rectangle { x: -0.5; y: -d.r - (parent.major ? 8 : parent.hour ? 5 : 2); width: 1; height: parent.major ? 8 : parent.hour ? 5 : 2; color: parent.major ? Theme.ivory : parent.hour ? Theme.limestone : Theme.dust }
        }
    }
    Repeater {
        model: [0, 6, 12, 18]
        Label {
            required property int modelData
            readonly property real a: modelData * 15 * Math.PI / 180
            x: d.c + Math.sin(a) * (d.r - 36) - width / 2
            y: d.c - Math.cos(a) * (d.r - 36) - height / 2
            role: "display"; font.pixelSize: 10; color: Theme.limestone
            opacity: d.part(modelData / 24 * 0.6, 0.3)
            text: String(modelData).padStart(2, "0")
        }
    }
    // seconds: a comet just outside the ticks, in step with the wall clock
    Item {
        id: comet
        x: d.c; y: d.c
        visible: Theme.motion
        opacity: d.part(0.7, 0.3)
        property real start: 0
        NumberAnimation on rotation {
            id: orbit
            running: false; loops: Animation.Infinite
            from: comet.start; to: comet.start + 360; duration: 60000
        }
        function launch() {
            const t = new Date();
            start = (t.getSeconds() + t.getMilliseconds() / 1000) * 6;
            orbit.restart();
        }
        Component.onCompleted: if (Theme.motion) launch()
        onVisibleChanged: if (visible) launch(); else orbit.stop()
        Repeater {
            model: 6
            Item {
                required property int index
                rotation: -index * 1.8
                Rectangle {
                    readonly property real size: 5 - index * 0.6
                    x: -size / 2; y: -d.r - 14 - size / 2
                    width: size; height: size; radius: size / 2
                    color: Theme.amber; opacity: 1 - index * 0.17
                }
            }
        }
    }
    // the hand: a rotating item (no path rebuild); sweeps round from midnight when opened
    Item {
        id: hand
        x: d.c; y: d.c
        rotation: d.deg(d.now.getTime()) * d.sweep
        Rectangle { x: -1; y: -d.r - 4; width: 2; height: d.r - 52; color: Theme.amber }
        Rectangle { x: -4; y: -d.r - 8; width: 8; height: 8; rotation: 45; color: Theme.amber }
        // a slow ripple from the tip
        Rectangle {
            id: ripple
            x: -4; y: -d.r - 8; width: 8; height: 8; rotation: 45
            color: "transparent"; border.width: 1; border.color: Theme.amber
            opacity: 0
            SequentialAnimation {
                running: Theme.motion && d.visible && d.sweep === 1; loops: Animation.Infinite
                onStopped: ripple.opacity = 0
                ParallelAnimation {
                    NumberAnimation { target: ripple; property: "scale"; from: 1; to: 3; duration: 1500; easing.type: Easing.OutCubic }
                    NumberAnimation { target: ripple; property: "opacity"; from: 0.8; to: 0; duration: 1500; easing.type: Easing.OutCubic }
                }
                PauseAnimation { duration: 1500 }
            }
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: 3
        Label { anchors.horizontalCenter: parent.horizontalCenter; role: "display"; font.pixelSize: 24
            // counts up with the hand while opening
            text: Qt.formatTime(new Date(d.dayStart + (d.now.getTime() - d.dayStart) * d.sweep), "HH:mm") }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            // live-event lamp: pulses only while a live event is on screen
            Lamp {
                id: pulse
                visible: d.live !== null; on: true; size: 4
                SequentialAnimation on opacity {
                    running: pulse.visible && Theme.motion; loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 900 } NumberAnimation { to: 1; duration: 900 }
                }
            }
            Label {
                width: Math.min(implicitWidth, 110); role: "tag"; color: d.live ? Theme.amber : Theme.limestone
                text: d.live ? d.live.title : d.next ? d.next.title : "clear sky"
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter; role: "tag"
            text: d.live ? "until " + Qt.formatTime(new Date(d.live.end), "HH:mm")
                : d.next ? "in " + Fmt.span((d.next.start - d.now.getTime()) / 1000) : ""
        }
    }
}
