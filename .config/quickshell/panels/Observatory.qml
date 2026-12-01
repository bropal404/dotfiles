import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services
import qs.ui
import qs.viz

// OBSERVATORY — the instrument rack. Sampling starts when it opens and stops when it's destroyed.
PanelFrame {
    id: win
    name: "observatory"
    edge: "bottom"
    opaque: true
    anchors { bottom: true }
    margins.bottom: Theme.gap

    Component.onCompleted: { Telemetry.acquire(1); Hyprland.refreshToplevels(); }
    Component.onDestruction: Telemetry.release(1)
    Connections { target: Hyprland.toplevels; function onValuesChanged() { Hyprland.refreshToplevels(); } }

    property string closing: ""
    Timer { id: forget; interval: 3000; onTriggered: win.closing = "" }
    function windowsOf(app) { return Hyprland.toplevels.values.filter(t => app.pids.includes(t.lastIpcObject?.pid)); }

    Item {
        id: rack
        implicitWidth: Math.min(1180, (win.screen?.width ?? 1440) - 2 * Theme.gap)
        implicitHeight: Math.min(600, (win.screen?.height ?? 900) - Theme.barHeight - 2 * Theme.gap)
        readonly property var s: Telemetry.sample
        readonly property real cw: (width - 32 - 16) / 3
        readonly property real ch: (height - 52 - 108 - 22) / 2

        Item {
            x: 18; y: 12; width: parent.width - 36; height: 28
            Label { anchors.verticalCenter: parent.verticalCenter; role: "title"; text: "Observatory" }
            Label {
                anchors.centerIn: parent; role: "tag"; color: Theme.limestone
                text: rack.s ? "uptime " + Fmt.span(rack.s.uptime) + "   ·   load " + rack.s.load.map(v => v.toFixed(2)).join("  ") : "acquiring signal"
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Key { sign: "grid"; text: "Console"; onClicked: Panels.open("console") }
                Key { glyph: "󰅖"; onClicked: Panels.close() }
            }
        }

        Grid {
            x: 16; y: 48
            columns: 3; spacing: 8
            Reveal { order: 1; Processor { width: rack.cw; height: rack.ch } }
            Reveal { order: 2; MemoryMap { width: rack.cw; height: rack.ch } }
            Reveal { order: 3; SignalTraces { width: rack.cw; height: rack.ch } }
            Reveal { order: 4; CrossSection { width: rack.cw; height: rack.ch } }
            Reveal { order: 5; Discharge { width: rack.cw; height: rack.ch } }
            Reveal { order: 6; ThermalGpu { width: rack.cw; height: rack.ch } }
        }

        // process ledger
        Reveal {
            order: 7
            x: 16; y: parent.height - 108 - 8
            Item {
                width: rack.width - 32; height: 108
                Section { width: parent.width; title: "ledger · busiest processes"; note: "cpu share · proportional memory" }
                Grid {
                    y: 22; columns: 2; columnSpacing: 24; rowSpacing: 2; flow: Grid.TopToBottom; rows: 3
                    Repeater {
                        model: 6
                        Item {
                            id: line
                            required property int index
                            readonly property var app: rack.s?.apps[index] ?? null
                            readonly property var wins: app ? win.windowsOf(app) : []
                            readonly property bool armed: app !== null && win.closing === app.name
                            width: (rack.width - 32 - 24) / 2; height: 26
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.alpha(Theme.rule, 0.6) }
                            Label { anchors.verticalCenter: parent.verticalCenter; width: 190; color: Theme.ivory; text: line.app?.name ?? "" }
                            // cpu spark bar
                            Rectangle { x: 200; anchors.verticalCenter: parent.verticalCenter; height: 4; width: line.app ? Math.max(1, Math.min(1, line.app.cpu / 50) * (parent.width - 420)) : 0; color: Theme.amber }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 12
                                Label { width: 48; height: 22; horizontalAlignment: Text.AlignRight; role: "data"; text: line.app ? line.app.cpu.toFixed(1) + "%" : "" }
                                Label { width: 62; height: 22; horizontalAlignment: Text.AlignRight; role: "data"; color: Theme.limestone; text: !line.app ? "" : line.app.mem ? Fmt.bytes(line.app.mem) : "—" }
                                Label { width: 36; height: 22; role: "tag"; text: line.wins.length ? line.wins.length + " win" : "" }
                                Item {
                                    width: 56; height: 22
                                    Key {
                                        anchors.right: parent.right; implicitHeight: 22
                                        visible: line.wins.length > 0
                                        danger: true; active: line.armed
                                        glyph: line.armed ? "" : "󰅖"; text: line.armed ? "close" : ""
                                        onClicked: {
                                            if (!line.armed) { win.closing = line.app.name; forget.restart(); return; }
                                            for (const t of line.wins) t.wayland?.close();
                                            win.closing = "";
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
