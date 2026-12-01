import QtQuick
import qs.services

// A list row: leading glyph or sign, title, status line, trailing content.
Item {
    id: r
    property string glyph: ""
    property string title: ""
    property string status: ""
    property bool active: false
    property color tint: Theme.amber
    default property alias trailing: tail.data
    signal clicked()
    implicitHeight: 40
    implicitWidth: 360

    Rectangle { anchors.fill: parent; color: r.active ? Theme.alpha(r.tint, 0.12) : ma.containsMouse ? Theme.slate : "transparent" }
    Rectangle { width: 2; height: parent.height; color: r.tint; visible: r.active }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
    Glyph { x: 10; width: 20; anchors.verticalCenter: parent.verticalCenter; text: r.glyph; color: r.active ? r.tint : Theme.limestone }
    Column {
        anchors { left: parent.left; right: tail.left; leftMargin: 40; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; color: r.active ? Theme.ivory : Theme.limestone; text: r.title }
        Label { width: parent.width; visible: text !== ""; role: "tag"; font.letterSpacing: 0.6; text: r.status }
    }
    Row { id: tail; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 6 }
    Rectangle { anchors.bottom: parent.bottom; x: 40; width: parent.width - 40; height: 1; color: Theme.alpha(Theme.rule, 0.55) }
}
