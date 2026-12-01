import QtQuick
import qs.services
import qs.ui

// One thing going on, in the centre space: mark, two lines, optional controls and progress rule.
Item {
    id: row
    property string glyph: ""
    property string title: ""
    property string note: ""
    property bool hot: false
    property real progress: -1                       // 0..1, hidden when negative
    default property alias controls: slot.data
    signal clicked()
    height: 44

    Rectangle { anchors.fill: parent; color: ma.containsMouse ? Theme.graphite : Theme.slate }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.clicked() }
    Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; text: row.glyph; size: 16; color: row.hot ? Theme.amber : Theme.limestone }
    Column {
        anchors { left: parent.left; leftMargin: 40; right: slot.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Label { width: parent.width; color: Theme.ivory; textFormat: Text.PlainText; text: row.title }
        Label { width: parent.width; visible: text !== ""; font.pixelSize: 10; color: row.hot ? Theme.amber : Theme.dust; textFormat: Text.PlainText; text: row.note }
    }
    Row { id: slot; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } spacing: 4 }
    Rectangle {
        visible: row.progress >= 0
        anchors { left: parent.left; bottom: parent.bottom }
        height: 2; width: parent.width * Math.max(0, Math.min(1, row.progress))
        color: Theme.amber
    }
}
