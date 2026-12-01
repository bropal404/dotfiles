import Quickshell
import QtQuick
import qs.services
import qs.ui

// DISPATCHES — the notification log, grouped by sender, along a received-time rail.
PanelFrame {
    id: win
    name: "dispatches"
    edge: "bottom"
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
                Key { text: "Clear all"; enabled: Notifs.count > 0; onClicked: Notifs.clearAll() }
            }
        }
        Section { x: 16; y: 46; width: parent.width - 32; title: Notifs.count + (Notifs.count === 1 ? " message" : " messages") }

        Label { visible: Notifs.count === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 94; role: "tag"; text: "the channel is quiet" }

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
                        Column {
                            width: group.width
                            Item {
                                width: parent.width; height: 26
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleGroup(group.modelData) }
                                Glyph { x: 14; width: 14; anchors.verticalCenter: parent.verticalCenter; text: group.shut ? "󰅂" : "󰅀"; size: 12 }
                                Label { x: 52; anchors.verticalCenter: parent.verticalCenter; role: "caps"; color: Theme.ivory; text: group.modelData + "  ·  " + group.items.length }
                                Key { anchors { right: parent.right; verticalCenter: parent.verticalCenter } framed: false; implicitHeight: 22; text: "Clear"; onClicked: { for (const n of group.items.slice()) n.dismiss(); } }
                            }
                            Repeater {
                                model: ScriptModel { values: group.shut ? [] : group.items }
                                delegate: Item {
                                    id: entry
                                    required property var modelData
                                    width: group.width
                                    height: slip.implicitHeight
                                    // time rail
                                    Rectangle { x: 41; width: 1; height: parent.height; color: Theme.rule }
                                    Rectangle { x: 37; y: 14; width: 9; height: 1; color: Theme.amber }
                                    Label { x: 0; y: 8; width: 34; horizontalAlignment: Text.AlignRight; role: "data"; font.pixelSize: 10; color: Theme.dust; text: slip.received ? Qt.formatTime(slip.received, "HH:mm") : "" }
                                    NoteSlip { id: slip; x: 44; width: parent.width - 44; notif: entry.modelData; showApp: false; onActivated: Panels.close() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
