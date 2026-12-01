import QtQuick
import QtQuick.Shapes
import qs.services

// Polygon with 45° cut corners. Static geometry: triangulated once, re-built only on resize.
Shape {
    id: s
    property color fill: Theme.night
    property color stroke: Theme.rule
    property real strokeWidth: Theme.hair
    property real cut: Theme.chamfer
    // which corners are cut (default: top-left + bottom-right, the Bureau's diagonal)
    property bool tl: true
    property bool tr: false
    property bool br: true
    property bool bl: false

    preferredRendererType: Shape.CurveRenderer
    readonly property real h: strokeWidth / 2
    readonly property var pts: {
        const a = h, b = h, w = width - h, ht = height - h, c = cut;
        const p = [];
        p.push(Qt.point(a + (tl ? c : 0), b));
        p.push(Qt.point(w - (tr ? c : 0), b));
        if (tr) p.push(Qt.point(w, b + c));
        p.push(Qt.point(w, ht - (br ? c : 0)));
        if (br) p.push(Qt.point(w - c, ht));
        p.push(Qt.point(a + (bl ? c : 0), ht));
        if (bl) p.push(Qt.point(a, ht - c));
        p.push(Qt.point(a, b + (tl ? c : 0)));
        p.push(p[0]);
        return p;
    }
    ShapePath {
        fillColor: s.fill
        strokeColor: s.strokeWidth > 0 ? s.stroke : "transparent"
        strokeWidth: 0
        joinStyle: ShapePath.MiterJoin
        PathPolyline { path: s.pts }
    }
}
