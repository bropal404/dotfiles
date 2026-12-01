import QtQuick
import qs.services
import qs.ui

// RAM as a survey map: one strip of land divided into used / cache / free, the biggest
// tenants plotted inside "used" by their proportional set size; swap as a lower stratum.
Plate {
    id: p
    readonly property var m: Telemetry.sample?.mem ?? null
    readonly property real used: m ? m.total - m.available : 0
    readonly property real cache: m ? Math.max(0, m.available - m.free) : 0
    readonly property var tenants: {
        const apps = (Telemetry.sample?.apps ?? []).slice().sort((a, b) => b.mem - a.mem);
        let left = used; const out = [];
        for (const a of apps) { const b = Math.min(a.mem, left); if (b > 0) out.push({ name: a.name, mem: b }); left -= b; if (out.length === 4) break; }
        return out;
    }
    title: "Memory"
    note: m ? Fmt.bytes(used) + " of " + Fmt.bytes(m.total) : ""
    readout: m ? Math.round(100 * used / m.total) + "%" : "—"
    readoutColor: m && used / m.total > 0.9 ? Theme.alarm : Theme.ivory

    Column {
        width: parent.width; spacing: 7
        Item {
            id: land
            width: parent.width; height: 58
            readonly property real k: p.m ? width / p.m.total : 0
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.rule }
            // used
            Rectangle { width: p.used * land.k; height: parent.height; color: Theme.alpha(Theme.amber, 0.22) }
            Row {
                height: parent.height
                Repeater {
                    model: p.tenants.length
                    Rectangle {
                        required property int index
                        readonly property var a: p.tenants[index] ?? ({ name: "", mem: 0 })
                        width: a.mem * land.k; height: land.height
                        color: Theme.alpha(Theme.amber, 0.78 - index * 0.15)
                        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.night }
                        Label { visible: parent.width > 34; x: 4; y: 4; width: parent.width - 6; role: "tag"; font.letterSpacing: 0; color: index < 2 ? Theme.night : Theme.ivory; text: a.name }
                    }
                }
            }
            // cache: ruled lines
            Item {
                x: p.used * land.k; width: p.cache * land.k; height: parent.height; clip: true
                Repeater { model: Math.floor(parent.height / 5); Rectangle { required property int index; y: index * 5 + 2; width: parent.width; height: 1; color: Theme.alpha(Theme.verdigris, 0.75) } }
                Rectangle { width: 1; height: parent.height; color: Theme.verdigris }
            }
        }
        Row {
            spacing: 14
            Repeater {
                model: [ { c: Theme.amber, t: "used " + Fmt.bytes(p.used) }, { c: Theme.verdigris, t: "cache " + Fmt.bytes(p.cache) }, { c: Theme.rule, t: "free " + Fmt.bytes(p.m?.free) } ]
                Row { required property var modelData; spacing: 5
                    Rectangle { width: 6; height: 6; anchors.verticalCenter: parent.verticalCenter; color: modelData.c }
                    Label { role: "tag"; font.letterSpacing: 0.5; text: modelData.t } }
            }
        }
        // swap stratum
        Item {
            width: parent.width; height: 26
            visible: (p.m?.swapTotal ?? 0) > 0
            Label { role: "tag"; text: "swap " + Fmt.bytes(p.m?.swapUsed) + " / " + Fmt.bytes(p.m?.swapTotal) }
            Rectangle { y: 16; width: parent.width; height: 6; color: Theme.alpha(Theme.rule, 0.5) }
            Rectangle { y: 16; height: 6; width: p.m && p.m.swapTotal ? parent.width * p.m.swapUsed / p.m.swapTotal : 0; color: Theme.ember }
        }
    }
}
