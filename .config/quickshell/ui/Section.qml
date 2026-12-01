import QtQuick
import qs.services

// Section heading: tag + hairline rule running to the edge, optional trailing text.
Item {
    id: s
    property string title: ""
    property string note: ""
    implicitHeight: 16
    implicitWidth: 200
    Label { id: t; anchors.verticalCenter: parent.verticalCenter; role: "tag"; color: Theme.limestone; text: s.title }
    Rectangle { anchors { left: t.right; right: n.left; leftMargin: 8; rightMargin: s.note ? 8 : 0; verticalCenter: parent.verticalCenter } height: 1; color: Theme.rule }
    Label { id: n; anchors { right: parent.right; verticalCenter: parent.verticalCenter } role: "tag"; text: s.note }
}
