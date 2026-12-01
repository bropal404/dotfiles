import QtQuick
import QtQuick.Shapes
import qs.services

// Strip chart, newest at the right. Redrawn only when a sample arrives; no animation.
// "Phosphor": dim full history with the newest 12 samples bright over it.
Item {
    id: t
    property var values: []
    property real max: 100
    property int span: 120
    property color color: Theme.amber
    property bool flip: false          // draw downward from the top edge (mirrored traces)
    property var map: v => v / t.max   // value → 0..1
    property int rows: 4

    function points(from) {
        const n = values.length, out = [];
        if (n < 2 || width <= 0) return [Qt.point(0, 0), Qt.point(0, 0)];
        const dx = width / (span - 1);
        for (let i = Math.max(0, from); i < n; i++) {
            const f = Math.max(0, Math.min(1, map(values[i])));
            out.push(Qt.point(width - (n - 1 - i) * dx, flip ? f * (height - 1) : height - 1 - f * (height - 1)));
        }
        return out;
    }
    Repeater {
        model: t.rows + 1
        Rectangle { required property int index; y: Math.round(index / t.rows * (t.height - 1)); width: t.width; height: 1; color: Theme.alpha(Theme.rule, 0.6) }
    }
    Shape {
        anchors.fill: parent
        visible: t.values.length > 1
        ShapePath { strokeColor: Theme.alpha(t.color, 0.38); strokeWidth: 1; fillColor: "transparent"; PathPolyline { path: t.points(0) } }
        ShapePath { strokeColor: t.color; strokeWidth: 1.6; fillColor: "transparent"; PathPolyline { path: t.points(t.values.length - 12) } }
    }
}
