import Quickshell
import QtQuick
import qs.services
import qs.ui

// The eclipse: opens the launcher (right click: power menu).
Item {
    id: s
    property bool lit: false
    signal activated()
    implicitWidth: 46

    Eclipse {
        anchors.centerIn: parent
        ringSize: 11
        flareLength: ma.containsMouse || s.lit ? 44 : 30
        intensity: s.lit ? 1 : ma.containsMouse ? 0.95 : 0.7
        color: Theme.ivory
        Behavior on flareLength { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutExpo } }
        Behavior on intensity { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton
            ? Quickshell.execDetached(["qs", "ipc", "call", "power", "toggle"])
            : s.activated()
    }
}
