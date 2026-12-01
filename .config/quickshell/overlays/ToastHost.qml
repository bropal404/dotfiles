import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// Confirmation slip on the monitor focused when it fired. Click-through, ~2.2 s, bottom centre.
PanelWindow {
    id: host
    required property var modelData
    screen: modelData
    readonly property bool here: Toast.monitor === "" || Toast.monitor === screen.name
    readonly property bool on: Toast.shown && here

    visible: card.opacity > 0.01
    color: "transparent"
    anchors { bottom: true }
    margins { bottom: 56 }       // same spot as the OSD
    implicitWidth: Math.max(240, Math.min(460, row.implicitWidth + 52))
    implicitHeight: 52
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "qs-toast"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Timer { id: hideTimer; interval: 2200; onTriggered: Toast.hide() }
    Connections { target: Toast; function onSerialChanged() { hideTimer.restart(); } }

    Item {
        id: card
        anchors.fill: parent
        opacity: host.on ? 1 : 0
        Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.92); border.width: 1; border.color: Theme.rule }
        Rectangle { x: 1; anchors.verticalCenter: parent.verticalCenter; width: 2; height: host.on ? 24 : 4; color: Theme.amber
            Behavior on height { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp; epsilon: 0.25 } } }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 14
            Glyph { anchors.verticalCenter: parent.verticalCenter; text: Toast.icon; size: 20; color: Theme.amber }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Label { role: "tag"; color: Theme.limestone; text: Toast.title }
                Label { visible: Toast.body !== ""; color: Theme.ivory; font.pixelSize: 13; width: Math.min(implicitWidth, 370); text: Toast.body }
            }
        }
    }
}
