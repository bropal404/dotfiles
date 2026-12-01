import QtQuick
import qs.services

// Four L-shaped registration marks in the corners (surveyor's plate corners).
Item {
    id: r
    property color color: Theme.alpha(Theme.limestone, 0.35)
    property int len: 7
    Repeater {
        model: 4
        delegate: Item {
            required property int index
            readonly property bool isRight: index % 2 === 1
            readonly property bool isBottom: index >= 2
            x: isRight ? r.width - r.len : 0
            y: isBottom ? r.height - r.len : 0
            width: r.len; height: r.len
        }
    }
}
