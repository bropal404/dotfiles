import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import qs.services

// Shared chrome + lifecycle for every panel.
//   opening : slides and fades in from `edge` (the side the panel is attached to), or, with
//             `morphFrom` set, grows from that size at the bottom centre (closing into the bar)
//   swapping: between siblings (see Panels) the new panel grows or shrinks from the old one's
//             size, pinned at `origin`, while the old one fades away underneath
//   open    : focus grab active (click outside closes), Esc closes, keyboard per `keys`
//   closing : grab off, keyboard off, input mask empty (clicks fall through), slide back out,
//             then Panels.release() destroys the window. Re-toggling while closing reverses.
PanelWindow {
    id: frame

    required property string name
    property string edge: "bottom"              // bottom | top | left | right | none (fade only)
    property bool exclusiveKeys: false          // Exclusive (palettes) vs OnDemand
    property bool chrome: true                  // draw the chamfered body + registration marks
    property color bodyColor: Theme.alpha(Theme.night, 0.96)
    property bool opaque: false                 // opaque body (no compositor blur rule)
    default property alias content: inner.data
    readonly property bool want: Panels.current === name
    property real shutter: 0                    // open progress: 0 closed … 1 open
    readonly property Item body: inner
    property size morphFrom: Qt.size(0, 0)
    property string origin: "centre"            // centre | right
    readonly property bool morph: morphFrom.width > 0 || (swapping && !leaving)
    readonly property bool pinned: morph || swapping   // content keeps its own size inside the window
    property bool leaving: false
    property bool swapping: false               // this opening started from a sibling's size
    property size swapSize: Qt.size(0, 0)
    property real fade: 1                       // drops to 0 when a sibling takes over
    readonly property size outlineSize: Qt.size(outline.width, outline.height)
    function between(a, b) { return a + (b - a) * shutter; }

    screen: Panels.screenFor(name)
    color: "transparent"
    exclusiveZone: 0
    // room for the content, and for a larger sibling's outline to shrink from
    implicitWidth: Math.max(1, inner.implicitWidth, swapSize.width)
    implicitHeight: Math.max(1, inner.implicitHeight, swapSize.height)

    WlrLayershell.namespace: "qs-" + name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !want ? WlrKeyboardFocus.None
        : exclusiveKeys ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    mask: want ? fullMask : noMask
    // only the visible outline takes clicks
    Region { id: fullMask; x: scope.x + outline.x; y: scope.y + outline.y; width: outline.width; height: outline.height }
    Region { id: noMask }

    HyprlandFocusGrab {
        active: frame.want
        windows: [frame, Panels.barFor(frame.screen?.name)].filter(w => w)
        onCleared: if (frame.want) Panels.close(frame.name)
    }

    // ── lifecycle ──
    Component.onCompleted: { Panels.frames[name] = frame; if (want) appear(); }
    Component.onDestruction: if (Panels.frames[name] === frame) delete Panels.frames[name]
    onWantChanged: {
        leaving = !want;
        if (want) appear();
        else if (!Theme.motion) { shutter = 0; Panels.release(name); }
        else if (Panels.siblings(name, Panels.current)) { openAnim.stop(); handOver.restart(); }
        else { openAnim.stop(); closeAnim.restart(); }
    }
    function appear() {
        const old = Panels.siblings(Panels.previous, name) ? Panels.frames[Panels.previous] : null;
        closeAnim.stop(); handOver.stop();
        fade = 1;
        swapping = !!old && Theme.motion;
        swapSize = swapping ? old.outlineSize : Qt.size(0, 0);
        if (swapping) shutter = 0;
        openAnim.restart();
    }
    NumberAnimation {
        id: handOver; target: frame; property: "fade"; to: 0; duration: 160
        onFinished: Panels.release(frame.name)
    }
    NumberAnimation {
        id: openAnim; target: frame; property: "shutter"; to: 1
        duration: frame.morph ? Theme.durMedium : Theme.durShutter
        easing.type: Easing.BezierSpline; easing.bezierCurve: frame.morph ? Theme.easeMorph : Theme.easeDecel
    }
    NumberAnimation {
        id: closeAnim; target: frame; property: "shutter"; to: 0
        duration: Theme.durClose; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeAccel
        onFinished: Panels.release(frame.name)
    }

    // ── motion: the body travels a short way in from the attached edge while fading, or morphs ──
    readonly property real travel: morph ? 0 : 56 * (1 - shutter)
    Item {
        id: clipper
        anchors.fill: parent

        FocusScope {
            id: scope
            // after a morph the window may be larger than the content: keep it at the bottom `origin`
            width: frame.pinned ? inner.implicitWidth : parent.width
            height: frame.pinned ? inner.implicitHeight : parent.height
            opacity: frame.fade * (frame.morph ? 1 : Math.min(1, frame.shutter * 1.6))
            x: (frame.origin === "right" ? parent.width - width : (parent.width - width) / 2)
                + (frame.edge === "right" ? frame.travel : frame.edge === "left" ? -frame.travel : 0)
            y: parent.height - height + (frame.edge === "bottom" ? frame.travel : frame.edge === "top" ? -frame.travel : 0)
            focus: true
            Keys.onEscapePressed: Panels.close(frame.name)

            // the visible outline: the whole window, except while morphing
            Item {
                id: outline
                clip: frame.morph
                readonly property size start: frame.leaving ? Qt.size(360, 0) : frame.swapping ? frame.swapSize : frame.morphFrom
                width: !frame.morph ? scope.width : frame.between(start.width, scope.width)
                height: !frame.morph ? scope.height : frame.between(start.height, scope.height)
                x: frame.origin === "right" ? scope.width - width : (scope.width - width) / 2
                y: scope.height - height

                Rectangle {
                    visible: frame.chrome
                    anchors.fill: parent
                    opacity: frame.morph && !frame.swapping ? Math.min(1, frame.shutter * 4) : 1
                    color: frame.opaque ? Theme.night : frame.bodyColor
                    border.width: 1
                    border.color: Theme.rule
                }

                // content keeps its final place; the outline uncovers it
                Item {
                    id: inner
                    x: -outline.x; y: -outline.y
                    width: scope.width; height: scope.height
                    opacity: frame.morph ? Math.max(0, Math.min(1, (frame.shutter - 0.35) / 0.55)) : 1
                    implicitWidth: children.length ? children[0].implicitWidth : 0
                    implicitHeight: children.length ? children[0].implicitHeight : 0
                }

                Rectangle { visible: frame.morph; width: parent.width; height: 2; color: Theme.amber }
            }
        }
    }
}
