import Quickshell
import QtQuick
import qs.services
import qs.ui

// Upcoming events as a list, grouped by day: today and the following two weeks.
ListView {
    id: l
    property date now: new Date()
    property int days: 14
    readonly property var rows: {
        const out = [];
        for (let i = 0; i < days; i++) {
            const day = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i);
            const label = i === 0 ? "Today" : i === 1 ? "Tomorrow" : Qt.formatDate(day, "dddd d MMM");
            for (const e of Agenda.on(day)) out.push({ day: label, event: e, today: i === 0, from: day.getTime() });
        }
        return out;
    }
    model: rows
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    section.property: "modelData.day"
    spacing: 4

    delegate: Item {
        id: row
        required property var modelData
        required property int index
        readonly property var e: modelData.event
        readonly property bool headed: index === 0 || l.rows[index - 1]?.day !== modelData.day
        readonly property bool live: !e.allDay && e.start <= l.now.getTime() && e.end > l.now.getTime()
        readonly property bool past: !e.allDay && e.end <= l.now.getTime()
        width: ListView.view.width
        height: (headed ? 24 : 0) + 40
        Section { visible: row.headed; width: parent.width; height: 22; title: row.modelData.day }
        Item {
            y: row.headed ? 24 : 0; width: parent.width; height: 40
            opacity: row.past ? 0.45 : 1
            Rectangle { anchors.fill: parent; color: row.live ? Theme.alpha(Theme.amber, 0.18) : Theme.slate }
            Rectangle { width: 3; height: parent.height; color: row.live ? Theme.amber : Theme.brass }
            Column {
                x: 14; width: 52; anchors.verticalCenter: parent.verticalCenter
                // an event that began on an earlier day shows no start time here
                Label { role: "data"; text: row.e.allDay ? "all day" : row.e.start < row.modelData.from ? "…" : Qt.formatTime(new Date(row.e.start), "HH:mm") }
                Label { visible: !row.e.allDay; role: "data"; font.pixelSize: 10; color: Theme.dust; text: Qt.formatTime(new Date(row.e.end), "HH:mm") }
            }
            Column {
                anchors { left: parent.left; leftMargin: 76; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1
                Label {
                    width: parent.width
                    color: row.live ? Theme.ivory : Theme.limestone
                    textFormat: Text.PlainText
                    text: row.e.title
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    font.pixelSize: 10; color: Theme.dust
                    textFormat: Text.PlainText
                    text: row.e.location ?? ""
                }
            }
        }
    }
}
