import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// External display OSD (SUPER+CTRL+P, opens itself when a screen is plugged in):
// mode (extend / mirror / external only / laptop only), where the external sits, its scale.
// Changes apply live (debounced) through hyprctl eval SetDisplay(...) in conf/displays.lua.
//   keys: 1-4 mode · arrows position · [ ] scale · Enter/Esc close
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-displays"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string internalName: "eDP-1"
    readonly property var modes: [
        { id: "extend",   label: "Extend",        glyph: "󰍺" },
        { id: "mirror",   label: "Mirror",        glyph: "󰍹" },
        { id: "external", label: "External only", glyph: "󰶐" },
        { id: "internal", label: "Laptop only",   glyph: "󰌢" }
    ]
    readonly property var scales: ["1", "1.25", "1.5", "2"]

    property bool present: false     // an external display is connected
    property string ext: ""
    property string extDesc: ""
    property real extW: 1920
    property real extH: 1080
    property real lapW: 1440         // logical size of the laptop panel
    property real lapH: 900
    property string mode: "extend"
    property string dir: "up"
    property string scale: "1"

    // `shown` drives the animations; the window stays mapped until the exit has played
    property bool shown: false
    function open() { probe.running = true; unmap.stop(); visible = true; shown = true; focusItem.forceActiveFocus(); }
    function close() { shown = false; unmap.restart(); }
    function toggle() { shown ? close() : open(); }
    Timer { id: unmap; interval: Theme.durClose + 80; onTriggered: if (!win.shown) win.visible = false }

    function set(m, d, s) {
        if (!present) return;
        if (m !== undefined) mode = m;
        if (d !== undefined) { dir = d; if (mode !== "extend") mode = "extend"; }
        if (s !== undefined) scale = s;
        applyTimer.restart();
    }
    function stepScale(n) {
        const i = scales.indexOf(scale);
        set(undefined, undefined, scales[Math.max(0, Math.min(scales.length - 1, (i < 0 ? 0 : i) + n))]);
    }

    Timer {
        id: applyTimer
        interval: 350
        onTriggered: {
            Quickshell.execDetached(["hyprctl", "eval",
                `SetDisplay("${win.ext}", "${win.mode}", "${win.dir}", "${win.scale}")`]);
            if (Theme.motion) flash.restart();
            const m = win.modes.find(x => x.id === win.mode);
            Toast.show(m.glyph, "Display", m.label + (win.mode === "extend" ? " · " + win.dir : "") + " · ×" + win.scale);
        }
    }

    // read the current setup
    Process {
        id: probe
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let mons = [];
                try { mons = JSON.parse(text); } catch (e) { return; }
                const lap = mons.find(m => m.name === win.internalName);
                const e = mons.find(m => m.name !== win.internalName);
                win.present = !!e;
                if (!e) return;
                win.ext = e.name;
                win.extDesc = (e.make + " " + e.model).trim();
                win.extW = e.width; win.extH = e.height;
                if (lap) { win.lapW = lap.width / lap.scale; win.lapH = lap.height / lap.scale; }
                win.scale = String(+e.scale.toFixed(2));
                if (e.disabled) win.mode = "internal";
                else if (lap && lap.disabled) win.mode = "external";
                else if (e.mirrorOf && e.mirrorOf !== "none") win.mode = "mirror";
                else win.mode = "extend";
                if (lap && !lap.disabled && !e.disabled && win.mode === "extend") {
                    const ew = e.width / e.scale, eh = e.height / e.scale;
                    win.dir = e.y + eh <= lap.y ? "up" : e.y >= lap.y + lap.height / lap.scale ? "down"
                            : e.x + ew <= lap.x ? "left" : "right";
                }
            }
        }
    }

    Item {
        id: focusItem
        anchors.fill: parent
        focus: true

        Keys.onPressed: ev => {
            const k = ev.key;
            if (k === Qt.Key_Escape || k === Qt.Key_Return || k === Qt.Key_Enter) win.close();
            else if (k >= Qt.Key_1 && k <= Qt.Key_4) win.set(win.modes[k - Qt.Key_1].id);
            else if (k === Qt.Key_Up) win.set(undefined, "up");
            else if (k === Qt.Key_Down) win.set(undefined, "down");
            else if (k === Qt.Key_Left) win.set(undefined, "left");
            else if (k === Qt.Key_Right) win.set(undefined, "right");
            else if (k === Qt.Key_BracketLeft || k === Qt.Key_Minus) win.stepScale(-1);
            else if (k === Qt.Key_BracketRight || k === Qt.Key_Equal) win.stepScale(1);
            else return;
            ev.accepted = true;
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.night
            opacity: win.shown ? 0.45 : 0
            Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: win.shown ? Theme.durMedium : Theme.durClose; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: win.close() }
        }

        Item {
            id: card
            anchors.centerIn: parent
            width: 560; height: 330
            // opens with a springy grow from slightly below, leaves quickly downward
            opacity: win.shown ? 1 : 0
            scale: win.shown ? 1 : 0.9
            transform: Translate { y: win.shown ? 0 : 18; Behavior on y { enabled: Theme.motion; NumberAnimation { duration: win.shown ? Theme.durShutter + 100 : Theme.durClose; easing.type: win.shown ? Easing.OutExpo : Easing.InCubic } } }
            Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: win.shown ? 220 : Theme.durClose } }
            Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: win.shown ? 520 : Theme.durClose; easing.type: win.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.4 } }
            MouseArea { anchors.fill: parent }   // clicks inside don't close

            Chamfer { anchors.fill: parent; fill: Theme.alpha(Theme.night, 0.94); stroke: Theme.rule }

            Label { x: 22; y: 18; role: "title"; text: "Displays" }
            Label {
                anchors { right: parent.right; rightMargin: 22 }
                y: 20; role: "tag"
                text: win.present ? win.ext + " · " + win.extDesc : "no external display"
                width: 300; horizontalAlignment: Text.AlignRight
            }

            // ── diagram: laptop + external, live ──
            Reveal {
                order: 2; on: win.shown; x: 22; y: 52; travel: 10
            Item {
                id: diag
                width: 220; height: 180
                readonly property real k: 0.055
                readonly property real lw: win.lapW * k
                readonly property real lh: win.lapH * k
                readonly property real ew: win.extW / Math.max(0.5, +win.scale) * k
                readonly property real eh: win.extH / Math.max(0.5, +win.scale) * k
                readonly property bool side: win.mode === "extend"
                // positions relative to the diagram centre
                readonly property real gap: 4
                readonly property real totW: side && (win.dir === "left" || win.dir === "right") ? lw + ew + gap : Math.max(lw, ew)
                readonly property real totH: side && (win.dir === "up" || win.dir === "down") ? lh + eh + gap : Math.max(lh, eh)
                readonly property real ox: (width - totW) / 2
                readonly property real oy: (height - totH) / 2

                Chamfer { anchors.fill: parent; fill: Theme.slate; stroke: Theme.rule }

                Rectangle {   // external
                    id: extRect
                    visible: win.present
                    width: diag.ew; height: diag.eh
                    x: !diag.side ? (diag.width - width) / 2 + (win.mode === "mirror" ? 6 : 0)
                     : win.dir === "left" ? diag.ox : win.dir === "right" ? diag.ox + diag.lw + diag.gap : (diag.width - width) / 2
                    y: !diag.side ? (diag.height - height) / 2 - (win.mode === "mirror" ? 6 : 0)
                     : win.dir === "up" ? diag.oy : win.dir === "down" ? diag.oy + diag.lh + diag.gap : (diag.height - height) / 2
                    color: win.mode === "internal" ? "transparent" : Theme.alpha(Theme.amber, 0.18)
                    border.width: 1
                    border.color: win.mode === "internal" ? Theme.rule : Theme.amber
                    z: win.mode === "external" ? 2 : 0
                    Behavior on x { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp } }
                    Behavior on y { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp } }
                    Behavior on width { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
                    Behavior on height { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
                    Label { anchors.centerIn: parent; role: "tag"; text: "ext"; color: win.mode === "internal" ? Theme.dust : Theme.amber }
                    Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durMedium } }
                    Behavior on border.color { enabled: Theme.motion; ColorAnimation { duration: Theme.durMedium } }
                    // a pulse when a change is applied
                    Rectangle {
                        id: flashRect
                        property real spread: 3
                        anchors { fill: parent; margins: -spread }
                        color: "transparent"; border.width: 1; border.color: Theme.amber
                        opacity: 0
                        ParallelAnimation {
                            id: flash
                            NumberAnimation { target: flashRect; property: "opacity"; from: 0.9; to: 0; duration: 700; easing.type: Easing.OutCubic }
                            NumberAnimation { target: flashRect; property: "spread"; from: 1; to: 10; duration: 700; easing.type: Easing.OutCubic }
                        }
                    }
                }
                Rectangle {   // laptop
                    width: diag.lw; height: diag.lh
                    x: !diag.side ? (diag.width - width) / 2 - (win.mode === "mirror" ? 6 : 0)
                     : win.dir === "left" ? diag.ox + diag.ew + diag.gap : win.dir === "right" ? diag.ox : (diag.width - width) / 2
                    y: !diag.side ? (diag.height - height) / 2 + (win.mode === "mirror" ? 6 : 0)
                     : win.dir === "up" ? diag.oy + diag.eh + diag.gap : win.dir === "down" ? diag.oy : (diag.height - height) / 2
                    z: 1
                    color: win.mode === "external" ? "transparent" : Theme.alpha(Theme.ivory, 0.12)
                    border.width: 1
                    border.color: win.mode === "external" ? Theme.rule : Theme.ivory
                    Behavior on x { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp } }
                    Behavior on y { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp } }
                    Label { anchors.centerIn: parent; role: "tag"; text: "eDP"; color: win.mode === "external" ? Theme.dust : Theme.ivory }
                    Behavior on color { enabled: Theme.motion; ColorAnimation { duration: Theme.durMedium } }
                    Behavior on border.color { enabled: Theme.motion; ColorAnimation { duration: Theme.durMedium } }
                }
            }
            }

            // ── controls ──
            Column {
                x: 262; y: 52; width: parent.width - x - 22
                spacing: 8
                enabled: win.present

                Reveal { order: 3; on: win.shown
                Column { spacing: 8
                Label { role: "tag"; text: "mode · 1–4" }
                Grid {
                    columns: 2; spacing: 6
                    Repeater {
                        model: win.modes
                        Key {
                            required property var modelData
                            required property int index
                            width: 132
                            glyph: modelData.glyph
                            text: (index + 1) + " " + modelData.label
                            active: win.mode === modelData.id
                            onClicked: win.set(modelData.id)
                        }
                    }
                }

                } }
                Item { width: 1; height: 4 }
                Reveal { order: 4; on: win.shown
                Column { spacing: 8
                Label { role: "tag"; text: "position · arrows" }
                Row {
                    spacing: 6
                    opacity: win.mode === "extend" ? 1 : 0.45
                    Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
                    Repeater {
                        model: [["left", "󰁍"], ["up", "󰁝"], ["down", "󰁅"], ["right", "󰁔"]]
                        Key {
                            required property var modelData
                            width: 63
                            glyph: modelData[1]
                            active: win.mode === "extend" && win.dir === modelData[0]
                            onClicked: win.set(undefined, modelData[0])
                        }
                    }
                }

                } }
                Item { width: 1; height: 4 }
                Reveal { order: 5; on: win.shown
                Column { spacing: 8
                Label { role: "tag"; text: "external scale · [ ]" }
                Row {
                    spacing: 6
                    Repeater {
                        model: win.scales
                        Key {
                            required property var modelData
                            width: 63
                            text: "×" + modelData
                            active: win.scale === modelData
                            onClicked: win.set(undefined, undefined, modelData)
                        }
                    }
                }
                } }
            }

            Label {
                anchors { left: parent.left; leftMargin: 22; bottom: parent.bottom; bottomMargin: 18 }
                role: "tag"
                text: "applies live · enter / esc to close"
            }
        }
    }
}
