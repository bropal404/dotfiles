import QtQuick
import qs.services
import qs.ui

// A month at a glance, Monday first: today lit, a mark under every day that has an event.
// Arrows or the wheel turn the month; clicking its name returns to the current one.
Item {
    id: m
    property date now: new Date()
    property int offset: 0             // months away from the current one
    implicitWidth: 290; implicitHeight: 290
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7     // days shown from the month before
    readonly property string today: Qt.formatDate(now, "yyyy-MM-dd")
    readonly property real cell: width / 7

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        property real turned: 0        // touchpads send many small deltas
        onWheel: w => {
            turned += w.angleDelta.y;
            if (Math.abs(turned) < 120) return;
            m.offset += turned > 0 ? -1 : 1;
            turned = 0;
        }
    }
    // the right end of this row is left clear for the view switch
    Row {
        height: 24; spacing: 4
        Key { width: 24; height: 24; framed: false; glyph: "󰅁"; onClicked: m.offset-- }
        Item {
            width: 150; height: 24
            Label { anchors.centerIn: parent; role: "tag"; color: name.containsMouse && m.offset !== 0 ? Theme.amber : Theme.ivory; text: Qt.formatDate(m.first, "MMMM yyyy") }
            MouseArea { id: name; anchors.fill: parent; hoverEnabled: true; cursorShape: m.offset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: m.offset = 0 }
        }
        Key { width: 24; height: 24; framed: false; glyph: "󰅂"; onClicked: m.offset++ }
    }
    Row {
        y: 38
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                required property string modelData
                required property int index
                width: m.cell; horizontalAlignment: Text.AlignHCenter
                role: "tag"; color: index > 4 ? Theme.brass : Theme.dust
                text: modelData
            }
        }
    }
    Rectangle { y: 56; width: parent.width; height: 1; color: Theme.rule }
    Grid {
        y: 62; columns: 7
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date date: new Date(m.first.getFullYear(), m.first.getMonth(), 1 - m.lead + index)
                readonly property string key: Qt.formatDate(date, "yyyy-MM-dd")
                readonly property bool inside: date.getMonth() === m.first.getMonth()
                readonly property bool current: key === m.today
                width: m.cell; height: (m.height - 62) / 6
                opacity: inside ? 1 : 0.3
                Rectangle {
                    visible: day.current
                    anchors { fill: parent; margins: 3 }
                    color: Theme.alpha(Theme.amber, 0.18); border.width: 1; border.color: Theme.amber
                }
                Label {
                    anchors.centerIn: parent
                    role: "data"
                    color: day.current ? Theme.amber : day.index % 7 > 4 ? Theme.brass : Theme.ivory
                    text: day.date.getDate()
                }
                Rectangle {
                    visible: Agenda.marked[day.key] === true
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                    width: 4; height: 4; rotation: 45; color: Theme.amber
                }
            }
        }
    }
}
