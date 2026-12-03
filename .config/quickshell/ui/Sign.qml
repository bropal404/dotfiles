import QtQuick
import QtQuick.Shapes
import qs.services

// The Bureau's own symbol set: thin-stroke vector glyphs on a 16-unit grid.
//   kind:  wifi eth bt vol mic bat bell dnd vpn sun cup focus lock power gauge bolt grid cascade
//   level: 0..1 (wifi bars, volume waves, battery fill)
//   on / muted / charging tune the drawing; `accent` colours the alarm/charge parts.
Item {
    id: s
    property string kind: "bell"
    property real level: 1
    property bool muted: false
    property bool charging: false
    property real size: 16
    property color color: Theme.limestone
    property color dim: Theme.alpha(Theme.limestone, 0.22)
    property color accent: Theme.amber
    property real weight: 1.35

    implicitWidth: size; implicitHeight: size

    function arc(cx, cy, r, a0, a1) {   // degrees, 0 = up, clockwise
        const rad = d => (d - 90) * Math.PI / 180;
        const x0 = cx + r * Math.cos(rad(a0)), y0 = cy + r * Math.sin(rad(a0));
        const x1 = cx + r * Math.cos(rad(a1)), y1 = cy + r * Math.sin(rad(a1));
        return `M ${x0} ${y0} A ${r} ${r} 0 ${Math.abs(a1 - a0) > 180 ? 1 : 0} 1 ${x1} ${y1}`;
    }

    // [lit, dim, accent-stroke, fill]
    readonly property var d: {
        const L = level;
        switch (kind) {
        case "wifi": {
            const n = L <= 0 ? 0 : L < 0.34 ? 1 : L < 0.67 ? 2 : 3;
            const arcs = [3.4, 6.6, 9.8].map(r => arc(8, 13.6, r, -45, 45));
            return [arcs.slice(0, n).join(" ") + " M 7.3 13.6 h 1.4",
                    arcs.slice(n).join(" "), "", ""];
        }
        case "eth":  return ["M 3 5 h 10 v 6.5 h -3 v 2 h -4 v -2 h -3 z M 6 5 v 2 M 8 5 v 2 M 10 5 v 2", "", "", ""];
        case "bt":   return ["M 4.8 5.2 L 11.2 10.8 L 8 13.6 V 2.4 L 11.2 5.2 L 4.8 10.8", "", "", ""];
        case "vol": {
            const body = "M 2 6 h 2.8 l 3.6 -3 v 10 l -3.6 -3 h -2.8 z";
            if (muted) return [body, "", "M 11 6 l 4 4 M 15 6 l -4 4", ""];
            const w1 = arc(8.4, 8, 3.4, 45, 135), w2 = arc(8.4, 8, 6, 40, 140);
            return [body + (L > 0 ? " " + w1 : "") + (L > 0.5 ? " " + w2 : ""),
                    (L > 0 ? "" : w1 + " ") + (L > 0.5 ? "" : w2), "", ""];
        }
        case "mic":
            return ["M 8 2 a 2 2 0 0 1 2 2 v 4 a 2 2 0 0 1 -4 0 v -4 a 2 2 0 0 1 2 -2 z M 4 8 a 4 4 0 0 0 8 0 M 8 12 v 2.4 M 5.6 14.4 h 4.8",
                    "", muted ? "M 2.5 2.5 L 13.5 13.5" : "", ""];
        case "bat": {
            const w = Math.max(0, Math.min(1, L)) * 9;
            return ["M 1.5 4.5 h 11.5 v 7 h -11.5 z M 13 6.5 h 1.6 v 3 h -1.6",
                    "", charging ? "M 8.4 2.2 L 6 8 h 3 l -2.2 5.8" : "",
                    w > 0.2 ? `M 3 6 h ${w} v 4 h ${-w} z` : ""];
        }
        case "bell": return ["M 4 11 V 7.2 a 4 4 0 0 1 8 0 V 11 l 1.4 1.4 H 2.6 z M 6.8 14.2 h 2.4", "", "", ""];
        case "dnd":  return ["M 10.6 2.6 A 5.6 5.6 0 1 0 13.6 11 A 4.6 4.6 0 0 1 10.6 2.6 z", "", "", ""];
        case "vpn":  return ["M 2.5 8 a 2.6 2.6 0 1 0 5.2 0 a 2.6 2.6 0 1 0 -5.2 0 M 7.7 8 h 6 M 12 8 v 2.6 M 13.7 8 v 2", "", "", ""];
        case "sun":  return ["M 2.5 11.5 h 11 M 5 11.5 a 3 3 0 0 1 6 0 M 8 4.5 v 1.8 M 3.4 6.6 l 1.2 1.2 M 12.6 6.6 l -1.2 1.2", "", "", ""];
        case "cup":  return ["M 3 6.5 h 8 v 3.5 a 3 3 0 0 1 -3 3 h -2 a 3 3 0 0 1 -3 -3 z M 11 7.5 h 1 a 1.5 1.5 0 0 1 0 3 h -1 M 5.8 2.6 v 2 M 8.2 2.6 v 2", "", "", ""];
        case "focus":return ["M 3 8 a 5 5 0 1 0 10 0 a 5 5 0 1 0 -10 0 M 8 1 v 3.4 M 8 11.6 v 3.4 M 1 8 h 3.4 M 11.6 8 h 3.4", "", "", ""];
        case "lock": return ["M 3.8 7.4 h 8.4 v 6.4 h -8.4 z M 5.4 7.4 v -2 a 2.6 2.6 0 0 1 5.2 0 v 2 M 8 10 v 1.4", "", "", ""];
        case "power":return [arc(8, 8.6, 5.4, 35, 325) + " M 8 1.8 v 6", "", "", ""];
        case "gauge":return ["M 2 12 a 6 6 0 0 1 12 0 M 8 12 L 11 7.4", "", "", ""];
        case "bolt": return ["M 9.2 1.6 L 4 9 h 4 l -1.2 5.4 L 12 7 h -4 z", "", "", ""];
        case "display": return ["M 2 2.8 h 12 v 8.2 h -12 z M 5.6 13.6 h 4.8 M 8 11 v 2.6", "", "", ""];
        case "grid": return ["M 2 2.5 h 12 v 11 h -12 z M 2 8 h 12 M 8 2.5 v 11", "", "", ""];
        case "cascade": return ["M 2 2.5 h 8 v 6 h -8 z M 10 5 h 2 v 6 h -8 v -2.5 M 12 7.5 h 2 v 6 h -8 V 11", "", "", ""];
        case "exit": return ["M 9 2.5 H 3 v 11 h 6 M 7 8 h 7.5 M 11.5 5 l 3 3 l -3 3", "", "", ""];
        case "cycle":return [arc(8, 8, 5.4, 70, 360) + " M 8 0.8 L 11 2.6 L 8 4.6", "", "", ""];
        case "sigma":return ["M 12 3 H 4 l 4.4 5 L 4 13 h 8", "", "", ""];
        }
        return ["", "", "", ""];
    }

    Shape {
        width: 16; height: 16
        scale: s.size / 16
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: s.d[1] ? s.dim : "transparent"; strokeWidth: s.weight; fillColor: "transparent"
            capStyle: ShapePath.FlatCap; joinStyle: ShapePath.MiterJoin
            PathSvg { path: s.d[1] || "M 0 0" }
        }
        ShapePath {
            strokeColor: s.color; strokeWidth: s.weight; fillColor: "transparent"
            capStyle: ShapePath.FlatCap; joinStyle: ShapePath.MiterJoin
            PathSvg { path: s.d[0] || "M 0 0" }
        }
        ShapePath {
            strokeColor: "transparent"; fillColor: s.d[3] ? (s.charging ? Theme.verdigris : s.color) : "transparent"
            PathSvg { path: s.d[3] || "M 0 0" }
        }
        ShapePath {
            strokeColor: s.d[2] ? s.accent : "transparent"; strokeWidth: s.weight + 0.25; fillColor: "transparent"
            capStyle: ShapePath.FlatCap; joinStyle: ShapePath.MiterJoin
            PathSvg { path: s.d[2] || "M 0 0" }
        }
    }
}
