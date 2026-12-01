import QtQuick
import QtQuick.Shapes
import qs.services
import qs.ui

// Battery: an analog wattmeter (needle = real power draw / charge rate) with cell readouts.
Plate {
    id: p
    readonly property var b: Telemetry.sample?.battery ?? null
    readonly property bool charging: b?.status === "Charging"
    readonly property real full: Math.max(30, Math.ceil((b?.watts ?? 0) / 15) * 15)
    title: "Power Cell"
    note: !b ? (Telemetry.sample ? "no battery" : "") : b.status.toLowerCase() + (eta ? " · " + eta : "")
    readonly property string eta: {
        if (!b || !b.watts || b.watts < 0.5 || b.energy === null) return "";
        if (b.status === "Discharging") return Fmt.span(b.energy / b.watts * 3600) + " left";
        if (b.status === "Charging" && b.full) return Fmt.span(Math.max(0, b.full - b.energy) / b.watts * 3600) + " to full";
        return "";
    }
    readout: b ? b.capacity + "%" : "—"
    readoutColor: b && !charging && b.capacity <= 15 ? Theme.alarm : Theme.ivory

    Item {
        visible: p.b !== null
        anchors.fill: parent
        Item {
            id: dial
            width: 180; height: parent.height
            readonly property real r: Math.min(78, height - 26)
            readonly property real cx: width / 2
            readonly property real cy: height - 18
            // ±70° sweep, 0° = straight up
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Theme.verdigris; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: dial.cx; centerY: dial.cy; radiusX: dial.r; radiusY: dial.r; startAngle: 200; sweepAngle: 56 } }
                ShapePath { strokeColor: Theme.amber; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: dial.cx; centerY: dial.cy; radiusX: dial.r; radiusY: dial.r; startAngle: 258; sweepAngle: 48 } }
                ShapePath { strokeColor: Theme.alarm; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: dial.cx; centerY: dial.cy; radiusX: dial.r; radiusY: dial.r; startAngle: 308; sweepAngle: 32 } }
            }
            Repeater {
                model: 15
                Item {
                    required property int index
                    x: dial.cx; y: dial.cy; rotation: -70 + index * 10
                    Rectangle { x: -0.5; y: -dial.r - (parent.index % 7 === 0 ? 10 : 7); width: 1; height: parent.index % 7 === 0 ? 7 : 4; color: Theme.limestone }
                }
            }
            Label { x: dial.cx - dial.r - 12; y: dial.cy - 20; role: "tag"; text: "0" }
            Label { x: dial.cx + dial.r - 2; y: dial.cy - 20; role: "tag"; text: p.full }
            Item {
                id: needle
                x: dial.cx; y: dial.cy
                rotation: -70 + 140 * Math.max(0, Math.min(1, (p.b?.watts ?? 0) / p.full))
                Behavior on rotation { enabled: Theme.motion; SpringAnimation { spring: 2.6; damping: 0.22; epsilon: 0.3 } }
                Rectangle { x: -1; y: -dial.r + 3; width: 2; height: dial.r - 3; color: Theme.ivory }
            }
            Rectangle { x: dial.cx - 4; y: dial.cy - 4; width: 8; height: 8; rotation: 45; color: Theme.amber }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: dial.cy + 4; role: "data"; text: p.b?.watts != null ? p.b.watts.toFixed(1) + " W " + (p.charging ? "in" : "out") : "—" }
        }
        Column {
            anchors { left: dial.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 5
            Repeater {
                model: !p.b ? [] : [
                    ["energy", p.b.energy != null ? p.b.energy.toFixed(1) + " Wh" : "—"],
                    ["full", p.b.full ? p.b.full.toFixed(1) + " Wh" : "—"],
                    ["design", p.b.design ? p.b.design.toFixed(1) + " Wh" : "—"],
                    ["health", p.b.full && p.b.design ? Math.round(100 * p.b.full / p.b.design) + " %" : "—"],
                    ["cycles", p.b.cycles != null ? String(p.b.cycles) : "—"],
                    ["mode", PowerMode.override]
                ]
                Item {
                    required property var modelData
                    width: parent.width; height: 13
                    Label { role: "tag"; text: modelData[0] }
                    Label { anchors.right: parent.right; role: "data"; font.pixelSize: 10; text: modelData[1] }
                }
            }
        }
    }
}
