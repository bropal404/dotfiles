import Quickshell
import QtQuick
import qs.services
import qs.ui

Column {
    id: root
    spacing: 2
    Component.onCompleted: Net.refresh()
    Section { width: parent.width; height: 32; title: "tunnels" }
    Label { visible: Net.vpns.length === 0; text: "No VPN connections configured in NetworkManager" }
    Repeater {
        model: Net.vpns
        delegate: Row2 {
            required property var modelData
            width: root.width
            tint: Theme.verdigris
            glyph: modelData.active ? "󰦝" : "󰦞"
            title: modelData.name
            active: modelData.active
            status: (modelData.type === "wireguard" ? "wireguard" : "vpn") + (modelData.active ? " · connected" : "")
            onClicked: Net.toggleVpn(modelData)
        }
    }
}
