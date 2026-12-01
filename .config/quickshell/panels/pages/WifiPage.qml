import Quickshell
import QtQuick
import qs.services
import qs.ui

// Networks, strongest first; inline password for new secured ones. Exists only while shown.
Column {
    id: root
    property string pwFor: ""
    spacing: 2
    Component.onCompleted: { Net.watching = true; if (Net.wifiEnabled) Net.scan(); }
    Component.onDestruction: Net.watching = false
    Connections { target: Net; function onWifiEnabledChanged() { if (Net.wifiEnabled) rescan.restart(); } }
    Timer { id: rescan; interval: 1500; onTriggered: Net.scan() }

    Item {
        width: parent.width; height: 32
        Section { anchors { left: parent.left; right: keys.left; rightMargin: 8; verticalCenter: parent.verticalCenter } title: !Net.wifiEnabled ? "radio off" : Net.scanning ? "scanning" : "networks"; note: Net.wifiEnabled ? Net.networks.length + " seen" : "" }
        Row {
            id: keys
            anchors.right: parent.right; spacing: 6
            Key { glyph: "󰑐"; visible: Net.wifiEnabled; onClicked: Net.scan() }
            Key { text: Net.wifiEnabled ? "On" : "Off"; active: Net.wifiEnabled; onClicked: Net.setWifi(!Net.wifiEnabled) }
        }
    }
    Label { visible: Net.lastError !== ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.alarm; text: Net.lastError }
    Repeater {
        // keyed by SSID so a rescan doesn't rebuild rows (and wipe a half-typed password)
        model: ScriptModel { values: Net.wifiEnabled ? Net.networks.slice(0, 10).map(n => n.ssid) : [] }
        delegate: Column {
            id: item
            required property string modelData
            readonly property var net: Net.networks.find(n => n.ssid === modelData) ?? ({ ssid: modelData, signal: 0 })
            width: root.width
            Row2 {
                width: parent.width
                glyph: item.net.signal > 75 ? "󰤨" : item.net.signal > 50 ? "󰤥" : item.net.signal > 25 ? "󰤢" : "󰤟"
                title: item.net.ssid
                active: item.net.active ?? false
                tint: Theme.verdigris
                status: Net.connecting === item.net.ssid ? "connecting…"
                    : (item.net.active ? "connected · " : item.net.known ? "saved · " : "") + item.net.signal + "%"
                onClicked: {
                    const n = item.net;
                    if (n.active) Net.disconnect();
                    else if (n.secure && !n.known) root.pwFor = root.pwFor === n.ssid ? "" : n.ssid;
                    else Net.connect(n);
                }
                Glyph { visible: item.net.secure ?? false; text: "󰌾"; size: 12; color: Theme.dust; height: 28; width: 20 }
            }
            Loader {
                width: parent.width
                active: root.pwFor === item.modelData
                visible: active
                sourceComponent: Item {
                    height: 40
                    Chamfer { anchors { fill: parent; margins: 4 } cut: Theme.chamferS; fill: Theme.slate; stroke: Theme.amber }
                    TextInput {
                        id: pw
                        anchors { left: parent.left; right: ok.left; leftMargin: 14; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        echoMode: TextInput.Password; clip: true
                        font.family: Theme.fData; font.pixelSize: 12; color: Theme.ivory
                        Component.onCompleted: forceActiveFocus()
                        function go() { const n = item.net; root.pwFor = ""; Net.connect(n, text); }
                        onAccepted: go()
                        Label { visible: pw.text === ""; role: "tag"; text: "passphrase" }
                    }
                    Key { id: ok; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } implicitHeight: 24; text: "Join"; onClicked: pw.go() }
                }
            }
        }
    }
}
