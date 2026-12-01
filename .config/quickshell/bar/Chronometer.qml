import Quickshell
import QtQuick
import qs.services
import qs.ui

// Time, with the date on one side and what's going on on the other. Updates once a minute.
Item {
    id: c
    signal activated()
    property bool lit: false
    property bool compact: false
    property string screenName: ""
    implicitWidth: compact ? 120 : 360

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var now: clock.date

    Label {
        id: time
        anchors.centerIn: parent
        role: "display"; font.pixelSize: 14
        text: Qt.formatDateTime(c.now, "HH:mm")
    }
    Label {
        visible: !c.compact
        anchors { right: time.left; rightMargin: 16; verticalCenter: time.verticalCenter }
        role: "tag"; color: Focus.active ? Theme.amber : Theme.limestone
        text: (Focus.active ? "focus " + Focus.left + "m" : Qt.formatDateTime(c.now, "ddd d MMM"))
            // one mark after the date: a waiting shelf outranks charging
            + (Shelf.items.length ? "  󰏖" : Battery.present && Battery.charging ? "  󰂄 " + Math.round(Battery.level * 100) + "%" : "")
    }
    Label {
        visible: !c.compact && text !== ""
        anchors { left: time.right; leftMargin: 16; verticalCenter: time.verticalCenter }
        width: Math.min(implicitWidth, (c.width - time.width) / 2 - 20)
        role: "tag"; color: Island.summary.hot ? Theme.amber : Theme.limestone
        textFormat: Text.PlainText
        text: Island.summary.text
    }

    // marks the clock while the almanac is open
    Rectangle { visible: c.lit; anchors { top: parent.top; horizontalCenter: parent.horizontalCenter } height: 1; width: c.compact ? 96 : 240; color: Theme.amber }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.activated(); onContainsMouseChanged: Island.hover("bar", c.screenName, containsMouse) }
    // dragging a file or link onto the clock parks it on the drop shelf
    DropArea {
        anchors.fill: parent
        onEntered: d => d.accepted = d.hasUrls
        onContainsDragChanged: Island.drag("bar", c.screenName, containsDrag)
        onDropped: d => { Shelf.add(d.urls); d.accept(Qt.CopyAction); }
    }
}
