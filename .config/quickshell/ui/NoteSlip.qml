import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import qs.services

// One notification: urgency lamp, source, summary, body, actions.
// Left click opens (default action + raise sender), middle click dismisses.
Item {
    id: n
    required property var notif
    property bool popup: false
    property bool showApp: true
    signal closed()
    signal activated()
    // the holder can play an exit before the notification is dismissed
    property var leave: done => done()

    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property var received: Notifs.times[notif?.id] ?? null
    readonly property string art: notif?.image ?? ""
    implicitHeight: col.implicitHeight + 16
    implicitWidth: 360

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => {
            if (m.button === Qt.MiddleButton) { const x = n.notif; n.leave(() => x.dismiss()); return; }
            n.activated();
            Notifs.activate(n.notif);
            n.closed();
        }
    }

    Rectangle { anchors.fill: parent; visible: !n.popup; color: Theme.slate; opacity: ma.containsMouse ? 1 : 0
        Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } } }

    Item {
        id: pic
        x: 10; y: 10; width: 28; height: 28
        Image { id: img; anchors.fill: parent; visible: n.art !== ""; source: n.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(56, 56) }
        IconImage {
            anchors.centerIn: parent; implicitSize: 24
            visible: n.art === "" && (n.notif?.appIcon ?? "") !== ""
            source: visible ? Quickshell.iconPath(n.notif.appIcon, "dialog-information") : ""
        }
        Sign { anchors.centerIn: parent; visible: n.art === "" && (n.notif?.appIcon ?? "") === ""; kind: "bell"; size: 18 }
    }
    Column {
        id: col
        x: 48; y: 8; width: parent.width - 58
        spacing: 2
        Item {
            width: parent.width; height: 12
            visible: n.showApp
            Lamp { id: lamp; x: -3; anchors.verticalCenter: parent.verticalCenter; size: 4; on: true; color: n.critical ? Theme.alarm : n.notif?.urgency === NotificationUrgency.Low ? Theme.dust : Theme.amber }
            Label { x: 10; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; role: "tag"; text: n.notif?.appName || "system" }
            Label { anchors { right: parent.right; rightMargin: n.popup ? 20 : 0; verticalCenter: parent.verticalCenter } role: "tag"; text: n.received ? Qt.formatTime(n.received, "HH:mm") : "" }
        }
        Label { width: parent.width - (n.popup || n.showApp ? 0 : 20); color: Theme.ivory; font.weight: Font.Medium; text: n.notif?.summary ?? "" }
        Label {
            width: parent.width
            visible: text !== ""
            text: n.notif?.body ?? ""
            textFormat: Text.StyledText
            wrapMode: Text.Wrap; maximumLineCount: n.popup ? 3 : 5
            font.pixelSize: 11
        }
        Flow {
            width: parent.width; spacing: 6; topPadding: 4
            visible: rep.count > 0
            Repeater {
                id: rep
                model: (n.notif?.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")
                Key { required property var modelData; implicitHeight: 22; text: modelData.text; onClicked: modelData.invoke() }
            }
        }
    }
    Item {
        anchors { right: parent.right; top: parent.top; rightMargin: 4; topMargin: 4 }
        width: 20; height: 20
        readonly property bool on: ma.containsMouse || xm.containsMouse
        opacity: on ? 1 : 0
        scale: on ? (xm.pressed ? 0.8 : 1) : 0.6
        Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: 140 } }
        Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.3; epsilon: 0.001 } }
        Glyph { anchors.centerIn: parent; rotation: xm.containsMouse ? 90 : 0; text: "󰅖"; size: 12; color: xm.containsMouse ? Theme.alarm : Theme.dust
            Behavior on rotation { enabled: Theme.motion; NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
            Behavior on color { enabled: Theme.motion; ColorAnimation { duration: 140 } } }
        MouseArea { id: xm; anchors.fill: parent; enabled: parent.on; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const x = n.notif; n.leave(() => x.dismiss()); } }
    }
}
