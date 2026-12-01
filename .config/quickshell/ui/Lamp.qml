import QtQuick
import qs.services

// Indicator lamp: a small diamond. Lit = colour + faint halo. No animation loops.
Item {
    id: l
    property bool on: false
    property color color: Theme.amber
    property real size: 5
    implicitWidth: size + 4; implicitHeight: size + 4
    Rectangle {
        anchors.centerIn: parent
        width: l.size * 2.2; height: width; rotation: 45
        color: Theme.alpha(l.color, 0.18)
        visible: l.on
    }
    Rectangle {
        anchors.centerIn: parent
        width: l.size; height: l.size; rotation: 45
        color: l.on ? l.color : "transparent"
        border.width: l.on ? 0 : 1
        border.color: Theme.rule
        Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durShort } }
    }
}
