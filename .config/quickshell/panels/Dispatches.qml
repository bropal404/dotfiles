import Quickshell
import QtQuick
import qs.services
import qs.ui

// DISPATCHES — the notification log, grouped by sender, along a received-time rail.
PanelFrame {
    id: win
    name: "dispatches"
    edge: "right"                                 // a drawer: slides in from the right edge of the screen
    slide: 440
    zoom: false
    anchors { right: true; bottom: true }
    margins { right: Theme.gap; bottom: Theme.gap }
    origin: "right"                               // where the morph between the two is pinned
    readonly property real maxHeight: (screen?.height ?? 900) - Theme.barHeight - 2 * Theme.gap

    readonly property var apps: {
        const seen = [];
        for (const n of Notifs.list.slice().reverse()) { const a = n.appName || "system"; if (!seen.includes(a)) seen.push(a); }
        return seen;
    }
    property var collapsed: ({})
    function toggleGroup(a) { const c = Object.assign({}, collapsed); c[a] = !c[a]; collapsed = c; }
    // clear all: every slip sweeps out in a wave, then the log is emptied
    property bool sweeping: false
    function clearAll() {
        if (!Theme.motion) { Notifs.clearAll(); return; }
        sweeping = true; sweepDone.restart();
    }
    Timer { id: sweepDone; interval: 820; onTriggered: { Notifs.clearAll(); win.sweeping = false; } }
    function toggleDnd() { Notifs.dnd = !Notifs.dnd; Toast.state(Notifs.dnd ? "󰂛" : "󰂚", "Do Not Disturb", Notifs.dnd); }

    Item {
        implicitWidth: 420
        implicitHeight: Math.min(win.maxHeight, 68 + Math.max(90, list.implicitHeight) + 14)

        Item {
            id: head
            x: 16; y: 10; width: parent.width - 32; height: 34
            Label { anchors.verticalCenter: parent.verticalCenter; role: "title"; text: "Dispatches" }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Key { sign: "dnd"; text: "Quiet"; active: Notifs.dnd; tint: Theme.signal; onClicked: win.toggleDnd() }
                Key { text: "Clear all"; enabled: Notifs.count > 0; onClicked: win.clearAll() }
            }
        }
        Section { x: 16; y: 46; width: parent.width - 32; title: Notifs.count + (Notifs.count === 1 ? " message" : " messages") }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter; y: 94 + (Notifs.count === 0 ? 0 : 8)
            opacity: Notifs.count === 0 ? 1 : 0
            Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutExpo } }
            role: "tag"; text: "the channel is quiet"
        }

        Flickable {
            anchors { fill: parent; topMargin: 68; leftMargin: 10; rightMargin: 10; bottomMargin: 12 }
            clip: true
            contentHeight: list.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: list
                width: parent.width
                spacing: 8
                Repeater {
                    model: ScriptModel { values: win.apps }
                    delegate: Reveal {
                        id: group
                        required property string modelData
                        required property int index
                        order: Math.min(index, 6)
                        width: list.width
                        readonly property var items: Notifs.list.filter(n => (n.appName || "system") === modelData).reverse()
                        readonly property bool shut: win.collapsed[modelData] ?? false
                        property bool sweeping: false
                        function clear() {
                            if (shut || !Theme.motion) { for (const n of items.slice()) n.dismiss(); return; }
                            sweeping = true; unsweep.restart();
                        }
                        Timer { id: unsweep; interval: 1200; onTriggered: group.sweeping = false }
                        Column {
                            width: group.width
                            Item {
                                width: parent.width; height: 26
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleGroup(group.modelData) }
                                Glyph { x: 14; width: 14; anchors.verticalCenter: parent.verticalCenter; text: "󰅀"; size: 12
                                    rotation: group.shut ? -90 : 0
                                    Behavior on rotation { enabled: Theme.motion; SpringAnimation { spring: 5; damping: 0.32; epsilon: 0.05 } } }
                                Label { x: 52; anchors.verticalCenter: parent.verticalCenter; role: "caps"; color: Theme.ivory; text: group.modelData + "  ·  " + group.items.length }
                                Key { anchors { right: parent.right; verticalCenter: parent.verticalCenter } framed: false; implicitHeight: 22; text: "Clear"; onClicked: group.clear() }
                            }
                            Repeater {
                                model: ScriptModel { values: group.shut ? [] : group.items }
                                delegate: Item {
                                    id: entry
                                    required property var modelData
                                    required property int index
                                    width: group.width
                                    // simple fade: no height or position animation, so the window never has to
                                    // follow a moving layout
                                    property bool leaving: false
                                    height: slip.implicitHeight
                                    // timeline entrance: the rail draws down, the marker pops onto it, the tick
                                    // reaches out, then the time and the slip fade in; entries follow one another
                                    // top to bottom. Only small decorations animate: the layout never moves.
                                    property real draw: Theme.motion ? 0 : 1
                                    Component.onCompleted: { if (Theme.motion) enter.start(); }
                                    SequentialAnimation {
                                        id: enter
                                        PauseAnimation { duration: 150 + Math.min(entry.index, 10) * 110 }
                                        NumberAnimation { target: entry; property: "draw"; to: 1; duration: 1000; easing.type: Easing.OutCubic }
                                    }
                                    function out(done, delay) {
                                        if (leaving) return;
                                        if (!Theme.motion) { done(); return; }
                                        leaving = true; enter.stop(); exit.done = done; exitDelay.duration = delay ?? 0; exit.start();
                                    }
                                    SequentialAnimation {
                                        id: exit
                                        property var done: null
                                        PauseAnimation { id: exitDelay }
                                        NumberAnimation { target: entry; property: "opacity"; to: 0; duration: 150 }
                                        ScriptAction { script: exit.done?.() }
                                    }
                                    // group / panel clear: a wave from the top
                                    readonly property bool swept: group.sweeping || win.sweeping
                                    onSweptChanged: if (swept) { const n = modelData; out(() => { if (!win.sweeping) n.dismiss(); }, Math.min(index, 10) * 20); }
                                    // time rail
                                    Rectangle { x: 41; width: 1; height: parent.height * Math.min(1, entry.draw * 1.6); color: Theme.rule }
                                    Rectangle { x: 37; y: 14; width: 9 * Math.max(0, Math.min(1, (entry.draw - 0.2) / 0.5)); height: 1; color: Theme.amber }
                                    // marker diamond: pops in with a little overshoot
                                    Rectangle {
                                        x: 38; y: 11; width: 7; height: 7; rotation: 45; color: Theme.amber
                                        scale: entry.draw < 0.15 ? 0 : 0.6 + 0.4 * Math.min(1, (entry.draw - 0.15) / 0.5)
                                        opacity: Math.min(1, entry.draw * 3)
                                    }
                                    Label { opacity: Math.max(0, Math.min(1, (entry.draw - 0.3) / 0.5)); x: 0; y: 8; width: 34; horizontalAlignment: Text.AlignRight; role: "data"; font.pixelSize: 10; color: Theme.dust; text: slip.received ? Qt.formatTime(slip.received, "HH:mm") : "" }
                                    NoteSlip { id: slip; opacity: Math.max(0, Math.min(1, (entry.draw - 0.35) / 0.55)); x: 44; width: parent.width - 44; notif: entry.modelData; showApp: false; leave: done => entry.out(done); onActivated: Panels.close() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
