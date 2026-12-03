import QtQuick
import qs.services

// Staggered entrance: wrap a block, give it an order. Plays once when `on` turns true.
Item {
    id: r
    property int order: 0
    property bool on: true
    property real travel: 6
    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height
    opacity: Theme.motion ? 0 : 1
    transform: Translate { id: tr; y: Theme.motion ? r.travel : 0 }

    function play() {
        if (!Theme.motion) { opacity = 1; tr.y = 0; return; }
        seq.restart();
    }
    Component.onCompleted: if (on) play()
    // turning `on` off resets it, so the entrance can replay (overlays that stay loaded)
    onOnChanged: {
        if (on) play();
        else if (Theme.motion) { seq.stop(); opacity = 0; tr.y = r.travel; }
    }

    SequentialAnimation {
        id: seq
        PauseAnimation { duration: r.order * Theme.stagger }
        ParallelAnimation {
            NumberAnimation { target: r; property: "opacity"; to: 1; duration: 240; easing.type: Easing.OutCubic }
            NumberAnimation { target: tr; property: "y"; to: 0; duration: 320; easing.type: Easing.OutExpo }
        }
    }
}
