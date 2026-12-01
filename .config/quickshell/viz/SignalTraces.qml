import QtQuick
import qs.services
import qs.ui

// Network: uplink above the axis, downlink mirrored below, shared logarithmic scale.
Plate {
    id: p
    readonly property var s: Telemetry.sample
    // decade ceiling that fits the largest sample in view (floor 100 KB/s)
    readonly property real ceil: Math.pow(10, Math.max(5, Math.ceil(Math.log10(Math.max(1, ...Telemetry.downHist, ...Telemetry.upHist)))))
    readonly property var logMap: v => v <= 1024 ? 0 : Math.log10(v / 1024) / Math.log10(p.ceil / 1024)
    title: "Signal"
    note: s ? (s.iface || "offline") + (Net.ssid ? " · " + Net.ssid : "") : ""
    readout: s ? Fmt.rate(s.down) : "—"
    readoutColor: Theme.verdigris

    Column {
        width: parent.width
        Trace { width: parent.width; height: (p.bodyItem.height - 18) / 2; rows: 2; values: Telemetry.upHist; color: Theme.signal; map: p.logMap }
        Rectangle { width: parent.width; height: 1; color: Theme.limestone }
        Trace { width: parent.width; height: (p.bodyItem.height - 18) / 2; rows: 2; flip: true; values: Telemetry.downHist; color: Theme.verdigris; map: p.logMap }
        Item {
            width: parent.width; height: 16
            Label { anchors.bottom: parent.bottom; role: "tag"; font.letterSpacing: 0.3; color: Theme.signal; text: s ? "▲ " + Fmt.rate(p.s.up) : ""; readonly property var s: p.s }
            Label { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } role: "tag"; font.letterSpacing: 0.3; text: p.s ? "session ▼" + Fmt.bytes(p.s.sessionDown) + " ▲" + Fmt.bytes(p.s.sessionUp) : "" }
            Label { anchors { bottom: parent.bottom; right: parent.right } role: "tag"; font.letterSpacing: 0.3; text: "log · " + Fmt.rate(p.ceil) }
        }
    }
}
