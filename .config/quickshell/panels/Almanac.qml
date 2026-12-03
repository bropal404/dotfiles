import Quickshell
import QtQuick
import qs.services
import qs.ui
import qs.viz

// ALMANAC — today on a 24 h dial (or the month), upcoming events as a list, agent quota.
PanelFrame {
    id: win
    name: "almanac"
    edge: "bottom"
    anchors { bottom: true }          // flush on the bar: it grows out of the centre card

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    Component.onCompleted: {
        morphFrom = Island.expanded && Island.screen === screen?.name ? Island.cardSize : Qt.size(360, 1);
        Agenda.refresh();
    }
    function open(cmd) { Panels.close(); Quickshell.execDetached(cmd); }

    Item {
        implicitWidth: Math.min(740, (win.screen?.width ?? 1440) - 2 * Theme.gap)
        implicitHeight: Math.min(470, (win.screen?.height ?? 900) - Theme.barHeight - 2 * Theme.gap)

        Item {
            x: 18; y: 12; width: parent.width - 36; height: 28
            Label { anchors.verticalCenter: parent.verticalCenter; role: "title"; text: "Almanac" }
            Label { anchors.centerIn: parent; role: "tag"; color: Theme.limestone; text: Qt.formatDate(win.now, "dddd · d MMMM yyyy") }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Key { glyph: "󰑐"; text: "Sync"; active: Agenda.syncing; spin: Agenda.syncing; onClicked: Agenda.sync() }
                Key { glyph: "󰏌"; text: "Calendar"; onClicked: win.open(["xdg-open", "https://calendar.google.com"]) }
            }
        }

        Reveal {
            order: 1; x: 24; y: 54
            Item {
                id: face
                property bool month: false
                width: 290; height: 290
                // dial ⇄ month: the leaving face shrinks away, the arriving one grows in
                Dial24 {
                    width: parent.width; height: parent.height
                    visible: opacity > 0.01; opacity: face.month ? 0 : 1; scale: face.month ? 0.85 : 1
                    Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    now: win.now; events: Agenda.on(win.now).filter(e => !e.allDay)
                }
                MonthGrid {
                    width: parent.width; height: parent.height
                    visible: opacity > 0.01; opacity: face.month ? 1 : 0; scale: face.month ? 1 : 1.1
                    Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    now: win.now
                }
                // in the corner the dial leaves empty
                Key {
                    anchors.right: parent.right
                    width: 24; height: 24
                    glyph: face.month ? "󰥔" : "󰃭"
                    onClicked: face.month = !face.month
                }
            }
        }
        Reveal {
            order: 2; x: 338; y: 50
            Item {
                width: win.body.width - 338 - 18; height: win.body.height - 50 - 90
                Label {
                    id: status
                    visible: text !== ""
                    width: parent.width; wrapMode: Text.Wrap; role: "tag"; color: Theme.limestone
                    text: Agenda.status
                }
                AgendaList {
                    id: upcoming
                    anchors { fill: parent; topMargin: status.visible ? status.height + 8 : 0 }
                    now: win.now
                }
                Label { anchors.centerIn: parent; visible: upcoming.count === 0 && Agenda.status === ""; role: "tag"; text: "nothing in the next two weeks" }
            }
        }

        // agent quota: two reservoirs
        Reveal {
            order: 3; x: 18; y: win.body.height - 78
            Column {
                width: win.body.width - 36; spacing: 8
                Section {
                    width: parent.width; title: "agent quota"
                    note: !Agenda.usage ? "checking…" : Agenda.usage.error ? Agenda.usage.error : Agenda.usage.day ? "24h · " + Agenda.usage.day : ""
                }
                Row {
                    width: parent.width; spacing: 24
                    Repeater {
                        model: Math.min(2, Agenda.usage?.limits?.length ?? 0)
                        Item {
                            id: res
                            required property int index
                            readonly property var info: Agenda.usage?.limits?.[index] ?? ({ label: "", used: 0, resets: "" })
                            width: (parent.width - 24) / 2; height: 38
                            // the reservoir fills from empty once the panel has landed
                            property real grow: Theme.motion ? 0 : 1
                            SequentialAnimation {
                                running: Theme.motion
                                PauseAnimation { duration: 380 + res.index * 140 }
                                NumberAnimation { target: res; property: "grow"; to: 1; duration: 1100; easing.type: Easing.OutCubic }
                            }
                            Label { color: Theme.ivory; text: res.info.label }
                            Label { anchors { right: pct.left; rightMargin: 10; verticalCenter: pct.verticalCenter } role: "tag"; font.letterSpacing: 0.3; text: res.info.resets ? "resets " + res.info.resets : "" }
                            Label { id: pct; anchors.right: parent.right; role: "display"; font.pixelSize: 12; color: res.info.used >= 85 ? Theme.alarm : Theme.ivory; text: Math.round(res.info.used * res.grow) + "%" }
                            Rectangle { y: 22; width: parent.width; height: 12; color: "transparent"; border.width: 1; border.color: Theme.rule }
                            Rectangle {
                                x: 2; y: 24; height: 8
                                width: (parent.width - 4) * Math.min(1, res.info.used / 100) * res.grow
                                color: res.info.used >= 85 ? Theme.alarm : Theme.alpha(Theme.amber, 0.8)
                                Behavior on width { enabled: Theme.motion && res.grow === 1; SpringAnimation { spring: 2.5; damping: 0.3; epsilon: 0.5 } }
                            }
                            Repeater { model: 9; Rectangle { required property int index; x: (index + 1) * res.width / 10; y: 22; width: 1; height: 12; color: Theme.alpha(Theme.night, 0.7) } }
                        }
                    }
                }
            }
        }
    }
}
