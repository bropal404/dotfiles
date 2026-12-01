import QtQuick
import qs.services
import qs.ui

// CPU: oscilloscope strip of total load over a comb of per-thread teeth.
Plate {
    id: p
    readonly property var s: Telemetry.sample
    title: "Processor"
    note: s ? (s.freq / 1000).toFixed(2) + " ghz avg · peak " + (s.freqMax / 1000).toFixed(2) + " · " + s.cores.length + " threads" : "waiting for first sample"
    readout: s ? Math.round(s.cpu) + "%" : "—"
    readoutColor: s && s.cpu > 85 ? Theme.alarm : Theme.ivory

    Trace { width: parent.width; height: parent.height - 46; values: Telemetry.cpuHist }
    Item {
        id: comb
        anchors.bottom: parent.bottom
        width: parent.width; height: 38
        readonly property int n: p.s?.cores.length ?? 16
        Repeater {
            model: comb.n
            Item {
                required property int index
                readonly property real v: (p.s?.cores[index] ?? 0) / 100
                x: index * comb.width / comb.n; width: comb.width / comb.n - 3; height: comb.height
                Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.rule, 0.35) }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width; height: Math.max(1, parent.v * parent.height)
                    color: parent.v > 0.85 ? Theme.alarm : Theme.mix(Theme.brass, Theme.amber, parent.v)
                    Behavior on height { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp; epsilon: 0.25 } }
                }
            }
        }
    }
}
