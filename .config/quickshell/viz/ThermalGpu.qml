import QtQuick
import qs.services
import qs.ui

// Thermal field: one zone per sensor, colour interpolated between neighbours.
// Below it, the graphics core: busy trace, memory strata and clock.
Plate {
    id: p
    readonly property var zones: Telemetry.sample?.thermals ?? []
    readonly property var g: Telemetry.sample?.gpu ?? null
    readonly property real hottest: zones.length ? Math.max(...zones.map(z => z.temp)) : 0
    title: "Thermal · Graphics"
    note: Telemetry.sample ? (Telemetry.sample.fan === null ? "" : Telemetry.sample.fan > 0 ? "fan " + Telemetry.sample.fan + " rpm" : "fan idle") + (g?.clock ? " · gpu " + g.clock.toLowerCase() : "") : ""
    readout: zones.length ? hottest + "°" : "—"
    readoutColor: hottest > 85 ? Theme.alarm : Theme.ivory

    // 30° umber → 65° spice → 90° alarm
    function heat(c) {
        const x = Math.max(0, Math.min(1, (c - 30) / 35));
        return c <= 65 ? Theme.mix(Theme.primaryContainer, Theme.amber, x) : Theme.mix(Theme.amber, Theme.alarm, Math.min(1, (c - 65) / 25));
    }
    function zoneColor(i) { const n = zones.length; return n ? heat(zones[Math.min(n - 1, i)].temp) : Theme.slate; }
    function zonePos(i) { const n = zones.length; return n > 1 ? (Math.min(n - 1, i) + 0.5) / n : 0.5; }

    Column {
        width: parent.width; spacing: 5
        Rectangle {
            width: parent.width; height: 26
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: p.zonePos(0); color: p.zoneColor(0) }
                GradientStop { position: p.zonePos(1); color: p.zoneColor(1) }
                GradientStop { position: p.zonePos(2); color: p.zoneColor(2) }
                GradientStop { position: p.zonePos(3); color: p.zoneColor(3) }
                GradientStop { position: p.zonePos(4); color: p.zoneColor(4) }
                GradientStop { position: p.zonePos(5); color: p.zoneColor(5) }
            }
        }
        Row {
            width: parent.width
            Repeater {
                model: p.zones.length
                Item {
                    required property int index
                    readonly property var zone: p.zones[index] ?? ({ label: "", temp: 0 })
                    width: parent.width / p.zones.length; height: 24
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -5; width: 1; height: 5; color: Theme.limestone }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; role: "data"; font.pixelSize: 10; text: parent.zone.temp + "°" }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 12; role: "tag"; font.letterSpacing: 0.3; text: parent.zone.label }
                }
            }
        }
        Item {
            visible: p.g !== null
            width: parent.width; height: Math.max(30, p.bodyItem.height - 60)
            Trace { width: parent.width - 126; height: parent.height - 2; rows: 2; values: Telemetry.gpuHist; color: Theme.signal }
            Column {
                anchors.right: parent.right; width: 114; spacing: 3
                Label { role: "data"; font.pixelSize: 10; color: Theme.signal; text: "gpu " + (p.g?.busy ?? 0) + "%" }
                Repeater {
                    model: [["vram", p.g?.vramUsed, p.g?.vramTotal], ["gtt", p.g?.gttUsed, p.g?.gttTotal]]
                    Item {
                        required property var modelData
                        width: parent.width; height: 20
                        Label { role: "tag"; font.letterSpacing: 0; text: modelData[0] + " " + Fmt.bytes(modelData[1]) }
                        Rectangle { y: 14; width: parent.width; height: 4; color: Theme.alpha(Theme.rule, 0.6) }
                        Rectangle { y: 14; height: 4; width: modelData[2] ? parent.width * modelData[1] / modelData[2] : 0; color: Theme.alpha(Theme.signal, 0.8) }
                    }
                }
            }
        }
    }
}
