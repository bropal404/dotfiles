import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs.services
import qs.ui

// Paired first, then discovered. Discovery stops when this page is destroyed.
Column {
    id: root
    spacing: 2
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: Bluetooth.devices.values
        .filter(d => d.paired || (d.deviceName || "") !== "")
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    Item {
        width: parent.width; height: 32
        Section { anchors { left: parent.left; right: keys.left; rightMargin: 8; verticalCenter: parent.verticalCenter } title: !root.on ? (root.adapter ? "radio off" : "no adapter") : root.adapter.discovering ? "searching" : "devices" }
        Row {
            id: keys
            anchors.right: parent.right; spacing: 6
            Key { visible: root.on; text: root.adapter?.discovering ? "Stop" : "Search"; active: root.adapter?.discovering ?? false; onClicked: root.adapter.discovering = !root.adapter.discovering }
            Key { visible: root.adapter !== null; text: root.on ? "On" : "Off"; active: root.on
                onClicked: { root.adapter.enabled = !root.adapter.enabled; Toast.state("󰂯", "Bluetooth", root.adapter.enabled); } }
        }
    }
    Repeater {
        model: ScriptModel { values: root.on ? root.devices.slice(0, 10) : [] }
        delegate: Row2 {
            id: dev
            required property var modelData
            readonly property var d: modelData
            width: root.width
            tint: Theme.signal
            active: d.connected
            title: d.name
            glyph: {
                const i = d.icon || "";
                return i.includes("headset") || i.includes("headphone") ? "󰋋" : i.includes("audio") ? "󰓃"
                    : i.includes("mouse") ? "󰍽" : i.includes("keyboard") ? "󰌌" : i.includes("phone") ? "󰄜"
                    : i.includes("computer") ? "󰟀" : i.includes("game") ? "󰊴" : "󰂯";
            }
            status: d.pairing ? "pairing…"
                : d.state === BluetoothDeviceState.Connecting ? "connecting…"
                : d.state === BluetoothDeviceState.Disconnecting ? "disconnecting…"
                : d.connected ? "connected" + (d.batteryAvailable ? " · " + Math.round(d.battery * 100) + "%" : "")
                : d.paired ? "paired" : "new"
            onClicked: {
                if (d.connected) d.disconnect();
                else if (d.paired) d.connect();
                else { d.trusted = true; d.pair(); }
            }
            Key { visible: dev.d.paired && !dev.d.connected; framed: false; glyph: "󰆴"; danger: true; onClicked: dev.d.forget() }
        }
    }
}
