import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.ui

// The Caravan: workspaces and running apps as one strip. Each workspace is a settlement —
// a numeral followed by the icons of the apps living there. One spice tick marks the
// focused app and travels between icons (and between workspaces). Event-driven only.
Item {
    id: c
    required property var screenName
    required property var barWindow

    readonly property int cell: 22
    readonly property int maxIcons: 4

    readonly property var wins: Hyprland.toplevels.values.filter(t => (t.workspace?.id ?? -1) > 0 && c.appOf(t) !== "")
    readonly property var wsList: {
        const live = (Hyprland.workspaces?.values ?? []).map(w => w.id).filter(id => id > 0);
        return Array.from(new Set([1, 2, 3, 4, 5, ...live])).sort((a, b) => a - b);
    }
    readonly property int focusedWs: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var activeWin: Hyprland.activeToplevel

    function appOf(t) { return t.wayland?.appId || t.lastIpcObject?.class || ""; }
    function addr(t) { return "0x" + String(t.address).replace(/^0x/, ""); }
    function winsOf(ws, app) {
        return wins.filter(t => t.workspace.id === ws && (app === undefined || appOf(t) === app))
                   .sort((a, b) => String(a.address).localeCompare(String(b.address)));
    }

    // layout is computed from data (not measured), so segment and tick positions are exact
    readonly property var layout: {
        let x = 0;
        const out = {};
        for (const ws of wsList) {
            const apps = Array.from(new Set(winsOf(ws).map(t => appOf(t))));
            let shown = apps.slice(0, maxIcons);
            const af = activeWin && activeWin.workspace?.id === ws ? appOf(activeWin) : "";
            if (af && apps.includes(af) && !shown.includes(af)) shown[maxIcons - 1] = af;
            const extra = apps.length - shown.length;
            const w = 24 + (shown.length ? shown.length * cell + 4 : 0) + (extra > 0 ? 18 : 0);
            out[ws] = { x: x, w: w, apps: shown, extra: extra };
            x += w + 3;
        }
        out.total = Math.max(0, x - 3);
        return out;
    }
    implicitWidth: layout.total

    readonly property real tickX: {
        const t = activeWin;
        if (!t || t.workspace?.id !== focusedWs) return -1;
        const seg = layout[focusedWs];
        const i = seg ? seg.apps.indexOf(appOf(t)) : -1;
        return i < 0 ? -1 : seg.x + 24 + i * cell + cell / 2;
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + (w.angleDelta.y > 0 ? "e-1" : "e+1") + "\" })")
    }

    Repeater {
        model: ScriptModel { values: c.wsList }
        delegate: Item {
            id: seg
            required property int modelData
            readonly property var info: c.layout[modelData] ?? { x: 0, w: 24, apps: [], extra: 0 }
            readonly property bool focused: c.focusedWs === modelData
            readonly property bool floating: FloatState.workspaces.includes(modelData)
            x: info.x
            width: info.w
            height: c.height
            Behavior on x { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutExpo } }
            Behavior on width { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutExpo } }

            Chamfer {
                anchors { fill: parent; topMargin: 5; bottomMargin: 5 }
                cut: Theme.chamferS
                fill: seg.focused ? Theme.graphite : seg.info.apps.length ? Theme.alpha(Theme.slate, 0.8) : "transparent"
                stroke: seg.focused ? Theme.alpha(Theme.brass, 0.8) : seg.info.apps.length ? Theme.rule : "transparent"
            }
            // numeral
            Item {
                width: 24; height: parent.height
                Label {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1      // level with the app icons
                    role: "title"
                    font.pixelSize: 12; font.letterSpacing: 0
                    text: seg.modelData
                    color: seg.focused ? Theme.ivory : seg.info.apps.length ? Theme.limestone : Theme.dust
                }
                // empty settlement: a dot
                Rectangle {
                    visible: !seg.info.apps.length
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 9
                    width: 2; height: 2
                    color: seg.focused ? Theme.amber : Theme.rule
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + seg.modelData + " })")
                }
            }
            // float-only workspace marker
            Rectangle {
                visible: seg.floating
                x: 3; y: 8; width: 4; height: 4; rotation: 45
                color: "transparent"; border.width: 1; border.color: Theme.signal
            }

            Row {
                x: 24; height: parent.height
                Repeater {
                    model: ScriptModel { values: seg.info.apps }
                    delegate: Item {
                        id: app
                        required property string modelData
                        readonly property var group: c.winsOf(seg.modelData, modelData)
                        readonly property var desktop: DesktopEntries.heuristicLookup(modelData)
                        readonly property bool current: group.includes(c.activeWin)
                        width: c.cell; height: parent.height

                        // launch: the icon draws in with a settle
                        // (rests at 1: only the animation ever shrinks it)
                        Component.onCompleted: if (Theme.motion) born.start()
                        NumberAnimation { id: born; target: app; property: "scale"; from: 0.35; to: 1; duration: Theme.durMedium; easing.type: Easing.OutBack }

                        IconImage {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: am.containsMouse ? -2 : -1
                            implicitSize: 16
                            source: Quickshell.iconPath(app.desktop?.icon || app.modelData, "application-x-executable")
                            opacity: seg.focused ? (app.current || am.containsMouse ? 1 : 0.82) : (am.containsMouse ? 0.95 : 0.48)
                            Behavior on anchors.verticalCenterOffset { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
                        }
                        // several windows: one pip each (max 3)
                        Row {
                            visible: app.group.length > 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 6
                            spacing: 2
                            Repeater {
                                model: Math.min(3, app.group.length)
                                Rectangle { width: 2; height: 2; color: seg.focused ? Theme.limestone : Theme.dust }
                            }
                        }
                        MouseArea {
                            id: am
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onContainsMouseChanged: containsMouse ? hover.enter(app, seg.modelData, app.modelData) : hover.leave()
                            onClicked: m => {
                                const g = app.group;
                                if (!g.length) return;
                                const i = g.indexOf(c.activeWin);
                                if (m.button === Qt.MiddleButton) (i >= 0 ? g[i] : g[0]).wayland?.close();
                                else if (m.button === Qt.RightButton) hover.showNow(app, seg.modelData, app.modelData);
                                else {
                                    hover.dismiss();
                                    Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("' + c.addr(g[(i + 1) % g.length]) + '")']);
                                }
                            }
                        }
                    }
                }
                Label {
                    visible: seg.info.extra > 0
                    width: 18; height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    role: "tag"; text: "+" + seg.info.extra
                }
            }
        }
    }

    // the travelling focus tick
    Rectangle {
        id: tick
        property real target: c.tickX
        property real held: 0
        onTargetChanged: if (target >= 0) held = target
        Component.onCompleted: if (target >= 0) held = target
        visible: target >= 0
        width: 12; height: 2
        x: held - width / 2
        y: c.height - 7
        color: Theme.amber
        Behavior on x { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp; epsilon: 0.25 } }
    }

    // open the card for a workspace's first app (programmatic access)
    function showCard(ws) {
        const seg = layout[ws];
        if (seg?.apps.length) hover.showNow(c, ws, seg.apps[0]);
    }

    // contextual window card (created only while shown)
    QtObject {
        id: hover
        property var item: null
        property int ws: 0
        property string app: ""
        property bool shown: false
        property bool overCard: false
        function enter(i, w, a) {
            leaveTimer.stop();
            if (shown && item === i) return;
            item = i; ws = w; app = a;
            if (shown) { shown = false; }
            dwell.restart();
        }
        function showNow(i, w, a) { leaveTimer.stop(); dwell.stop(); item = i; ws = w; app = a; Hyprland.refreshToplevels(); shown = true; }
        function leave() { dwell.stop(); leaveTimer.restart(); }
        function dismiss() { dwell.stop(); leaveTimer.stop(); shown = false; }
    }
    Timer { id: dwell; interval: 350; onTriggered: if (hover.item) hover.showNow(hover.item, hover.ws, hover.app) }
    Timer { id: leaveTimer; interval: 220; onTriggered: if (!hover.overCard) hover.shown = false }

    LazyLoader {
        active: hover.shown && hover.item !== null && c.winsOf(hover.ws, hover.app).length > 0
        HoverCard {
            anchorWindow: c.barWindow
            anchorX: hover.item ? hover.item.mapToItem(null, hover.item.width / 2, 0).x : 0
            caravan: c
            ws: hover.ws
            app: hover.app
            onEntered: { hover.overCard = true; leaveTimer.stop(); }
            onExited: { hover.overCard = false; leaveTimer.restart(); }
            onDone: hover.dismiss()
            Component.onDestruction: hover.overCard = false
        }
    }
}
