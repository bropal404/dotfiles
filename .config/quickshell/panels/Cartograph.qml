import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Shapes
import qs.services
import qs.ui

// CARTOGRAPH — every workspace as a survey plate, windows drawn at their real positions.
//   arrows select · enter / click focus · drag to another plate to move · middle click close
//   type to filter · esc leave
PanelFrame {
    id: win
    name: "cartograph"
    edge: "none"
    exclusiveKeys: true
    chrome: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore

    property string filter: ""
    property var selected: null          // toplevel
    property var dragged: null
    property int dropWs: 0

    readonly property var wins: Hyprland.toplevels.values.filter(t => (t.workspace?.id ?? -1) > 0)
        .sort((a, b) => a.workspace.id - b.workspace.id || String(a.address).localeCompare(String(b.address)))
    readonly property var shown: wins.filter(matches)
    readonly property var wsList: {
        const top = Math.max(6, ...wins.map(t => t.workspace.id));
        const live = Array.from(new Set([1, 2, 3, 4, 5, 6, ...wins.map(t => t.workspace.id)])).sort((a, b) => a - b);
        return top > 9 ? live.slice(0, 12) : live;
    }
    readonly property int cols: wsList.length > 9 ? 4 : 3
    readonly property int focusedWs: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === screen?.name) ?? null
    readonly property real monW: monitor ? monitor.width / monitor.scale : 1440
    readonly property real monH: monitor ? monitor.height / monitor.scale : 900

    function matches(t) { const q = filter.toLowerCase(); return q === "" || (t.title + " " + (t.wayland?.appId ?? "")).toLowerCase().includes(q); }
    function addr(t) { return "0x" + String(t.address).replace(/^0x/, ""); }
    function focusWin(t) {
        if (!t) return;
        const a = addr(t);
        Panels.close();
        Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("' + a + '")']);
    }
    function focusWs(id) { Panels.close(); Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })"); }
    function moveWin(t, ws) {
        if (!t || ws < 1 || t.workspace.id === ws) return;
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + ws + ', follow = false, window = "address:' + addr(t) + '" })');
        settle.restart();
    }
    Timer { id: settle; interval: 250; onTriggered: Hyprland.refreshToplevels() }
    function step(n) {
        if (!shown.length) return;
        const i = shown.indexOf(selected);
        selected = shown[((i < 0 ? 0 : i + n) + shown.length) % shown.length];
    }
    function jump(rows) {
        if (!selected) { step(0); return; }
        let i = wsList.indexOf(selected.workspace.id);
        for (i += rows * cols; i >= 0 && i < wsList.length; i += rows * cols) {
            const t = shown.find(t => t.workspace.id === wsList[i]);
            if (t) { selected = t; return; }
        }
    }
    onFilterChanged: if (!shown.includes(selected)) selected = shown[0] ?? null

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        selected = Hyprland.activeToplevel ?? wins[0] ?? null;
        keys.forceActiveFocus();
    }

    Item {
        id: root
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.97); MouseArea { anchors.fill: parent; onClicked: Panels.close() } }

        Item {
            id: keys
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { if (win.filter !== "") win.filter = ""; else Panels.close(); }
                else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) win.step(-1);
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) win.step(1);
                else if (e.key === Qt.Key_Up) win.jump(-1);
                else if (e.key === Qt.Key_Down) win.jump(1);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.focusWin(win.selected);
                else if (e.key === Qt.Key_Backspace) win.filter = win.filter.slice(0, -1);
                else if (e.key === Qt.Key_Delete) win.selected?.wayland?.close();
                else if (win.filter === "" && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) win.focusWs(e.key - Qt.Key_0);
                else if (e.text.length === 1 && e.text >= " ") win.filter += e.text;
                else return;
                e.accepted = true;
            }
        }

        Item {
            x: 48; y: 28; width: parent.width - 96; height: 30
            Label { anchors.verticalCenter: parent.verticalCenter; role: "title"; text: "Cartograph" }
            Label { anchors.centerIn: parent; role: "data"; font.pixelSize: 15; color: Theme.amber; text: win.filter !== "" ? win.filter + "▏" : "" }
            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } role: "tag"; text: win.shown.length + " windows · arrows select · ↵ focus · drag to move · del close" }
        }
        Rectangle { x: 48; y: 64; width: parent.width - 96; height: 1; color: Theme.rule }

        Grid {
            id: grid
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 90 }
            columns: win.cols
            spacing: 24
            readonly property int rows: Math.ceil(win.wsList.length / win.cols)
            readonly property real pw: Math.min((root.width - 96 - (columns - 1) * spacing) / columns,
                                                ((root.height - 130 - rows * (spacing + 18)) / rows) * win.monW / win.monH)
            Repeater {
                id: plates
                model: ScriptModel { values: win.wsList }
                delegate: Reveal {
                    id: plate
                    required property int modelData
                    required property int index
                    readonly property bool here: modelData === win.focusedWs
                    readonly property bool target: win.dragged !== null && win.dropWs === modelData
                    readonly property Item area: land
                    order: index
                    Column {
                        spacing: 5
                        Item {
                            width: grid.pw; height: 13
                            Label { role: "tag"; color: plate.here ? Theme.amber : Theme.limestone; text: "plate " + String(plate.modelData).padStart(2, "0") + (FloatState.workspaces.includes(plate.modelData) ? " · floating" : "") }
                            Label { anchors.right: parent.right; role: "tag"; text: plate.here ? "● you are here" : "" }
                        }
                        Item {
                            id: land
                            width: grid.pw; height: grid.pw * win.monH / win.monW
                            readonly property real k: width / win.monW
                            Rectangle { anchors.fill: parent; color: plate.target ? Theme.graphite : Theme.slate; border.width: 1; border.color: plate.target ? Theme.amber : plate.here ? Theme.brass : Theme.rule }
                            // survey grid
                            Repeater { model: 7; Rectangle { required property int index; x: (index + 1) * land.width / 8; width: 1; height: land.height; color: Theme.alpha(Theme.rule, 0.45) } }
                            Repeater { model: 4; Rectangle { required property int index; y: (index + 1) * land.height / 5; height: 1; width: land.width; color: Theme.alpha(Theme.rule, 0.45) } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.focusWs(plate.modelData) }
                            Item {
                                anchors.fill: parent; clip: true
                                Repeater {
                                    model: ScriptModel { values: win.wins.filter(t => t.workspace.id === plate.modelData) }
                                    delegate: Item {
                                        id: w
                                        required property var modelData
                                        readonly property var o: modelData.lastIpcObject
                                        readonly property bool sel: win.selected === modelData
                                        readonly property bool floating: o?.floating ?? false
                                        x: ((o?.at?.[0] ?? 0) - (win.monitor?.x ?? 0)) * land.k + 1
                                        y: ((o?.at?.[1] ?? 0) - (win.monitor?.y ?? 0)) * land.k + 1
                                        width: Math.max(24, (o?.size?.[0] ?? win.monW / 2) * land.k - 2)
                                        height: Math.max(20, (o?.size?.[1] ?? win.monH / 2) * land.k - 2)
                                        z: sel ? 2 : floating ? 1 : 0
                                        opacity: win.dragged === modelData ? 0.35 : win.matches(modelData) ? 1 : 0.18
                                        Rectangle { anchors.fill: parent; color: w.sel ? Theme.mix(Theme.graphite, Theme.amber, 0.18) : Theme.graphite; border.width: w.floating ? 0 : 1; border.color: w.sel ? Theme.amber : Theme.limestone }
                                        Shape {
                                            anchors.fill: parent; visible: w.floating
                                            ShapePath {
                                                strokeColor: w.sel ? Theme.amber : Theme.limestone; strokeWidth: 1; fillColor: "transparent"
                                                strokeStyle: ShapePath.DashLine; dashPattern: [4, 3]
                                                PathPolyline { path: [Qt.point(0.5, 0.5), Qt.point(w.width - 0.5, 0.5), Qt.point(w.width - 0.5, w.height - 0.5), Qt.point(0.5, w.height - 0.5), Qt.point(0.5, 0.5)] }
                                            }
                                        }
                                        IconImage {
                                            anchors.centerIn: parent
                                            anchors.verticalCenterOffset: w.height > 56 ? -8 : 0
                                            implicitSize: Math.min(28, w.height - 8, w.width - 8)
                                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(w.modelData.wayland?.appId ?? "")?.icon || w.modelData.wayland?.appId || "", "application-x-executable")
                                        }
                                        Label { visible: w.height > 56; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 } horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; textFormat: Text.PlainText; color: w.sel ? Theme.ivory : Theme.limestone; text: w.modelData.title }
                                        MouseArea {
                                            id: wm
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            preventStealing: true
                                            cursorShape: win.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                            property point from
                                            onEntered: if (!win.dragged) win.selected = w.modelData
                                            onPressed: m => from = Qt.point(m.x, m.y)
                                            onPositionChanged: m => {
                                                if (!(pressedButtons & Qt.LeftButton)) return;
                                                if (!win.dragged && Math.hypot(m.x - from.x, m.y - from.y) < 8) return;
                                                win.dragged = w.modelData;
                                                const p = mapToItem(root, m.x, m.y);
                                                ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2;
                                                let over = 0;
                                                for (let i = 0; i < plates.count; i++) {
                                                    const it = plates.itemAt(i);
                                                    if (it && it.area.contains(mapToItem(it.area, m.x, m.y))) over = it.modelData;
                                                }
                                                win.dropWs = over;
                                            }
                                            onReleased: m => {
                                                const t = win.dragged;
                                                if (t) { const ws = win.dropWs; win.dragged = null; win.dropWs = 0; win.moveWin(t, ws); }
                                                else if (containsMouse) { if (m.button === Qt.MiddleButton) w.modelData.wayland?.close(); else win.focusWin(w.modelData); }
                                            }
                                            onCanceled: { win.dragged = null; win.dropWs = 0; }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: ghost
            visible: win.dragged !== null
            width: 180; height: 30
            color: Theme.night; border.width: 1; border.color: Theme.amber
            Label { anchors { fill: parent; margins: 8 } textFormat: Text.PlainText; color: Theme.ivory; text: win.dragged?.title ?? "" }
        }
    }
}
