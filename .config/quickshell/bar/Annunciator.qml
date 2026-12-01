import Quickshell.Bluetooth
import QtQuick
import qs.services
import qs.ui

// Two keys: the status pill (opens the quick panel) and the bell (opens notifications).
// Everything here is event-driven.
Row {
    id: a
    property bool panelOpen: false
    property bool bellOpen: false
    signal panel()
    signal notifications()

    readonly property bool btOn: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property int btConnected: Bluetooth.devices.values.filter(d => d.connected).length

    spacing: 6

    component Pill: Item {
        id: pill
        default property alias content: holder.data
        property bool lit: false
        signal clicked(var m)
        signal scrolled(real dy)
        implicitWidth: holder.childrenRect.width + 22; implicitHeight: 28
        scale: pm.pressed ? 0.96 : 1
        Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: parent
            color: pill.lit ? Theme.alpha(Theme.amber, 0.22) : pm.containsMouse ? Theme.graphite : Theme.slate
            border.width: 1
            border.color: pill.lit ? Theme.alpha(Theme.amber, 0.7) : Theme.rule
            Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durShort } }
        }
        Item { id: holder; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }
        MouseArea {
            id: pm
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: m => pill.clicked(m)
            onWheel: w => pill.scrolled(w.angleDelta.y)
        }
    }

    // wheel: volume · middle click: mute
    Pill {
        lit: a.panelOpen
        onClicked: m => m.button === Qt.MiddleButton ? Audio.toggleMute() : a.panel()
        onScrolled: dy => Audio.nudge(dy > 0 ? 0.05 : -0.05)
        Row {
            spacing: 12
            height: 18
            Sign {
                anchors.verticalCenter: parent.verticalCenter
                kind: Net.ethernet && !Net.ssid ? "eth" : "wifi"
                level: !Net.wifiEnabled ? 0 : !Net.ssid ? 0 : Net.signal / 100
                color: Theme.ivory; size: 16
            }
            Sign { visible: Net.vpnActive; anchors.verticalCenter: parent.verticalCenter; kind: "vpn"; color: Theme.verdigris; size: 16 }
            Sign {
                anchors.verticalCenter: parent.verticalCenter
                kind: "bt"; size: 16; color: !a.btOn ? Theme.alpha(Theme.limestone, 0.3) : a.btConnected ? Theme.signal : Theme.ivory
            }
            Row {
                spacing: 4; height: parent.height
                Sign { anchors.verticalCenter: parent.verticalCenter; kind: "vol"; muted: Audio.muted; level: Audio.vol; color: Audio.muted ? Theme.dust : Theme.ivory; size: 16 }
                Label { visible: !Audio.muted; role: "data"; text: Math.round(Audio.vol * 100); height: parent.height }
            }
            Row {
                visible: Battery.present
                spacing: 4; height: parent.height
                Sign { anchors.verticalCenter: parent.verticalCenter; kind: "bat"; level: Battery.level; charging: Battery.charging; color: Battery.low ? Theme.alarm : Theme.ivory; size: 18 }
                Label { role: "data"; text: Math.round(Battery.level * 100); color: Battery.low ? Theme.alarm : Theme.ivory; height: parent.height }
            }
        }
    }

    // middle click: Do Not Disturb
    Pill {
        lit: a.bellOpen
        implicitWidth: Math.max(36, bell.width + 22)
        onClicked: m => m.button === Qt.MiddleButton ? (Notifs.dnd = !Notifs.dnd) : a.notifications()
        Row {
            id: bell
            spacing: 5
            height: 18
            Sign { anchors.verticalCenter: parent.verticalCenter; kind: Notifs.dnd ? "dnd" : "bell"; size: 16; color: Notifs.dnd ? Theme.signal : Notifs.count ? Theme.amber : Theme.limestone }
            Label { visible: Notifs.count > 0; role: "data"; text: Notifs.count; color: Theme.amber; height: parent.height }
        }
    }
}
