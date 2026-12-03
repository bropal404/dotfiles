import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.ui

// ORACLE — one query line for apps, windows, actions, clipboard, arithmetic and shell.
//   =expr  calculator    >cmd  run    :  actions    "w "  windows    "v "  clipboard
PanelFrame {
    id: win
    name: "oracle"
    edge: "bottom"
    anchors { left: true; bottom: true }
    margins { left: Theme.gap; bottom: Theme.gap }
    exclusiveKeys: true

    property string query: ""
    property int current: 0
    property var expanded: null          // app whose desktop actions are listed
    property string hint: ""
    // the first rows cascade in only while the panel is opening, not on every keystroke
    property bool fresh: Theme.motion
    Timer { running: win.fresh; interval: 700; onTriggered: win.fresh = false }

    readonly property string mode: query.startsWith("=") ? "calc" : query.startsWith(">") ? "run" : query.startsWith(":") ? "actions"
        : query.startsWith("w ") ? "windows" : query.startsWith("v ") ? "clips" : "all"
    readonly property string term: (mode === "windows" || mode === "clips" ? query.slice(2) : mode === "all" ? query : query.slice(1)).trim().toLowerCase()
    readonly property var pinned: AppUsage.top(6)
    readonly property bool showPinned: query === "" && expanded === null && pinned.length > 0

    Component.onCompleted: {
        WinMode.watching = true;
        Hyprland.refreshToplevels();
        if (Panels.page !== "") input.text = Panels.page === "clips" ? "v " : Panels.page;
        input.forceActiveFocus();
    }
    Component.onDestruction: WinMode.watching = false
    Connections { target: Panels; function onPageChanged() { if (Panels.page !== "") input.text = Panels.page === "clips" ? "v " : Panels.page; } }

    // fuzzy: prefix > word start > substring > ordered subsequence (tighter is better)
    function score(text, q) {
        if (q === "") return 1;
        const t = (text || "").toLowerCase();
        if (t.startsWith(q)) return 1000 - t.length;
        const at = t.indexOf(q);
        if (at >= 0) return (/[\s\-_.]/.test(t[at - 1]) ? 800 : 600) - at;
        if (q.length < 2) return 0;
        let j = 0, first = -1, last = 0;
        for (let i = 0; i < t.length && j < q.length; i++) if (t[i] === q[j]) { if (first < 0) first = i; last = i; j++; }
        if (j < q.length) return 0;
        const spread = last - first + 1;
        return spread > q.length * 3 ? 0 : 300 - spread * 4 - first;
    }
    function ranked(list, fn, limit) {
        return list.map((x, i) => ({ x: x, s: fn(x), i: i })).filter(r => r.s > 0)
                   .sort((a, b) => b.s - a.s || a.i - b.i).slice(0, limit).map(r => r.x);
    }
    function appRows(limit) {
        const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name));
        const list = term === "" ? apps.slice(0, limit) : ranked(apps, a => {
            const s = Math.max(score(a.name, term), score(a.genericName, term) * 0.6, ...(a.keywords || []).map(k => score(k, term) * 0.4), 0);
            return s > 0 ? s + AppUsage.scoreOf(a.id) * 40 : 0;
        }, limit);
        return list.map(a => ({ section: "apps", title: a.name, sub: a.genericName || a.comment || "", icon: a.icon, app: a,
            hint: a.actions.length ? "↵ launch  ⇥ actions" : "↵ launch", run: () => a.execute() }));
    }
    function actionRows(limit) {
        return ranked(Actions.all, a => Math.max(score(a.name, term), score(a.keys, term) * 0.5), limit).map(a => ({
            section: "actions", title: a.name, sub: "", glyph: a.glyph, hint: a.panel ? "↵ open" : "↵ do",
            panel: a.panel ?? "", run: a.run ?? null }));
    }
    function windowRows(limit) {
        const wins = Hyprland.toplevels.values.filter(t => t.workspace);
        return ranked(wins, t => Math.max(score(t.title, term), score(t.wayland?.appId, term) * 0.8), limit).map(t => ({
            section: "windows", title: t.title, sub: t.wayland?.appId ?? "", icon: DesktopEntries.heuristicLookup(t.wayland?.appId ?? "")?.icon || t.wayland?.appId,
            hint: "ws " + t.workspace.id, run: () => Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("0x' + String(t.address).replace(/^0x/, "") + '")']) }));
    }
    function clipRows(limit) {
        const all = Clipboard.entries.slice().sort((a, b) => b.pinned - a.pinned);
        const list = term === "" ? all : all.filter(e => e.text.toLowerCase().includes(term));
        return list.slice(0, limit).map(e => ({ section: "clipboard", title: e.text.slice(0, 160).replace(/\s+/g, " ").trim(),
            sub: "", glyph: e.pinned ? "󰐃" : "󰅇", clip: e, hint: "↵ copy  ^P pin  ⇧⌫ drop", run: () => Clipboard.copy(e) }));
    }
    function calcRow(expr) {
        const v = Calc.evaluate(expr);
        if (v === null) return [];
        const out = Calc.format(v);
        return [{ section: "calculate", title: "= " + out, sub: expr, glyph: "󰪚", hint: "↵ copy", run: () => Quickshell.execDetached(["wl-copy", "--", out]) }];
    }
    readonly property var results: {
        if (expanded) return [{ section: expanded.name, title: "Open " + expanded.name, icon: expanded.icon, hint: "↵ launch", run: () => expanded.execute() }]
            .concat(expanded.actions.map(a => ({ section: expanded.name, title: a.name, icon: a.icon || expanded.icon, hint: "↵ run", run: () => a.execute() })));
        switch (mode) {
        case "calc": return calcRow(term);
        case "run": return term === "" ? [] : [{ section: "shell", title: query.slice(1).trim(), glyph: "󰆍", hint: "↵ run", run: shellRun(query.slice(1)) }];
        case "actions": return actionRows(40);
        case "windows": return windowRows(40);
        case "clips": return clipRows(60);
        }
        if (term === "") return appRows(400);
        const math = /\d\s*[-+*\/%^]|^[a-z]+\(/.test(term) ? calcRow(term) : [];
        const out = math.concat(appRows(8), windowRows(4), actionRows(5), term.length > 2 ? clipRows(3) : []);
        return out.length ? out : [{ section: "shell", title: query.trim(), glyph: "󰆍", hint: "↵ run as command", run: shellRun(query) }];
    }
    function shellRun(cmd) { return () => Quickshell.execDetached(["sh", "-c", cmd]); }

    onQueryChanged: { current = 0; expanded = null; }
    onResultsChanged: if (current >= results.length) current = Math.max(0, results.length - 1)
    onCurrentChanged: list.positionViewAtIndex(current, ListView.Contain)

    function activate(r) {
        if (!r) return;
        if (r.panel) { Panels.open(r.panel); return; }
        const fn = r.run;
        Panels.close();
        fn();
    }
    function launch(app) { Panels.close(); app.execute(); }
    function move(n) { current = Math.max(0, Math.min(results.length - 1, current + n)); }

    Item {
        implicitWidth: Math.min(660, (win.screen?.width ?? 1440) - 2 * Theme.gap)
        implicitHeight: Math.min(580, (win.screen?.height ?? 900) - Theme.barHeight - 40)

        // query line
        Item {
            id: queryBox
            x: 18; y: 16; width: parent.width - 36; height: 46
            Sign { anchors.verticalCenter: parent.verticalCenter; x: 4; kind: "focus"; size: 22; color: Theme.amber }
            TextInput {
                id: input
                anchors { left: parent.left; right: tag.left; leftMargin: 40; rightMargin: 10; verticalCenter: parent.verticalCenter }
                font.family: Theme.fData; font.pixelSize: 20; color: Theme.ivory; clip: true
                selectionColor: Theme.ember
                cursorDelegate: Rectangle { width: 2; color: Theme.amber; visible: input.cursorVisible }
                onTextChanged: win.query = text
                Keys.onPressed: e => {
                    const r = win.results[win.current];
                    if ((e.modifiers & Qt.AltModifier) && e.key >= Qt.Key_1 && e.key <= Qt.Key_6) {
                        const p = win.pinned[e.key - Qt.Key_1];
                        if (p) win.launch(p);
                    }
                    else if (e.key === Qt.Key_Escape && win.expanded) { win.expanded = null; win.current = 0; }
                    else if (e.key === Qt.Key_Down) win.move(1);
                    else if (e.key === Qt.Key_Up) win.move(-1);
                    else if (e.key === Qt.Key_Tab) { if (r?.app?.actions.length) { win.expanded = r.app; win.current = 0; } else win.move(1); }
                    else if (e.key === Qt.Key_Backtab) { if (win.expanded) { win.expanded = null; win.current = 0; } else win.move(-1); }
                    else if (e.key === Qt.Key_PageDown) win.move(8);
                    else if (e.key === Qt.Key_PageUp) win.move(-8);
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.activate(r);
                    else if (r?.clip && (e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_P) Clipboard.pin(r.clip);
                    else if (r?.clip && (e.modifiers & Qt.ShiftModifier) && (e.key === Qt.Key_Backspace || e.key === Qt.Key_Delete)) Clipboard.remove(r.clip);
                    else return;
                    e.accepted = true;
                }
                Label { visible: input.text === ""; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; color: Theme.dust; text: "Seek an app, or speak a command" }
            }
            Label {
                id: tag; anchors { right: parent.right; verticalCenter: parent.verticalCenter } role: "tag"; color: Theme.amber; text: win.mode === "all" ? "" : win.mode
                onTextChanged: if (text !== "" && Theme.motion) tagPop.restart()
                NumberAnimation { id: tagPop; target: tag; property: "scale"; from: 0.5; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.rule }
            Rectangle { anchors.bottom: parent.bottom; height: 1; width: win.shutter * parent.width; color: Theme.brass }
        }

        // frequent apps, learned from what you open (right click to forget)
        Item {
            id: pins
            x: 18; width: parent.width - 36
            anchors.top: queryBox.bottom
            anchors.topMargin: 8
            height: win.showPinned ? 66 : 0
            visible: win.showPinned
            Row {
                Repeater {
                    model: win.pinned
                    delegate: Item {
                        id: pin
                        required property var modelData
                        required property int index
                        width: pins.width / 6; height: 66
                        opacity: Theme.motion ? 0 : 1
                        scale: Theme.motion ? 0.6 : 1
                        Component.onCompleted: if (Theme.motion) pinIn.start()
                        SequentialAnimation {
                            id: pinIn
                            PauseAnimation { duration: 90 + pin.index * 40 }
                            ParallelAnimation {
                                NumberAnimation { target: pin; property: "scale"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2 }
                                NumberAnimation { target: pin; property: "opacity"; to: 1; duration: 200 }
                            }
                        }
                        Chamfer { anchors { fill: parent; margins: 3 } opacity: pm.containsMouse ? 1 : 0; cut: Theme.chamferS; fill: Theme.graphite; stroke: Theme.brass
                            Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: 140 } } }
                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter; implicitSize: 28; source: Quickshell.iconPath(pin.modelData.icon, "application-x-executable")
                            // hover lifts the icon
                            y: pm.containsMouse ? 7 : 10
                            scale: pm.pressed ? 0.9 : pm.containsMouse ? 1.12 : 1
                            Behavior on y { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.3; epsilon: 0.01 } }
                            Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 6; damping: 0.28; epsilon: 0.001 } }
                        }
                        Label { x: 4; y: 46; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; text: pin.modelData.name }
                        Label { anchors { right: parent.right; rightMargin: 8 } y: 6; role: "tag"; text: pin.index + 1 }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: m => m.button === Qt.RightButton ? AppUsage.forget(pin.modelData.id) : win.launch(pin.modelData) }
                    }
                }
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: pins.bottom; bottom: footer.top; leftMargin: 18; rightMargin: 18; topMargin: 8; bottomMargin: 8 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: win.results
            currentIndex: win.current
            // one selection marker that glides from row to row
            highlightFollowsCurrentItem: false
            highlight: Item {
                width: list.width; height: 38
                visible: list.count > 0
                y: (list.currentItem?.y ?? 0) + (list.currentItem?.headed ? 22 : 0)
                Behavior on y { enabled: Theme.motion; SpringAnimation { spring: 7; damping: 0.45; epsilon: 0.25 } }
                Chamfer { anchors.fill: parent; cut: Theme.chamferS; fill: Theme.graphite; stroke: Theme.alpha(Theme.brass, 0.7) }
                Rectangle { id: mark; width: 2; height: 18; anchors.verticalCenter: parent.verticalCenter; color: Theme.amber }
            }
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool sel: index === win.current
                readonly property bool headed: index === 0 || win.results[index - 1]?.section !== modelData.section
                width: ListView.view.width
                height: (headed ? 22 : 0) + 38
                opacity: win.fresh && index < 12 ? 0 : 1
                transform: Translate { id: rowShift; y: win.fresh && row.index < 12 ? 10 : 0 }
                Component.onCompleted: if (win.fresh && index < 12) rowIn.start()
                SequentialAnimation {
                    id: rowIn
                    PauseAnimation { duration: 140 + row.index * 28 }
                    ParallelAnimation {
                        NumberAnimation { target: row; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { target: rowShift; property: "y"; to: 0; duration: 420; easing.type: Easing.OutExpo }
                    }
                }
                Section { visible: row.headed; width: parent.width; height: 20; title: row.modelData.section }
                Item {
                    y: row.headed ? 22 : 0; width: parent.width; height: 38
                    IconImage { x: 12; anchors.verticalCenter: parent.verticalCenter; implicitSize: 24; visible: !row.modelData.glyph; source: visible ? Quickshell.iconPath(row.modelData.icon || "application-x-executable", "application-x-executable") : "" }
                    Glyph { x: 12; width: 24; anchors.verticalCenter: parent.verticalCenter; visible: !!row.modelData.glyph; text: row.modelData.glyph ?? ""; size: 17; color: row.sel ? Theme.amber : Theme.limestone }
                    Label { id: ttl; x: row.sel ? 52 : 48; Behavior on x { enabled: Theme.motion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - 60 - tail.width); font.pixelSize: 13; color: row.sel ? Theme.ivory : Theme.limestone; textFormat: Text.PlainText; text: row.modelData.title }
                    Label { anchors { left: ttl.right; leftMargin: 10; right: tail.left; rightMargin: 10; verticalCenter: parent.verticalCenter } font.pixelSize: 11; color: Theme.dust; textFormat: Text.PlainText; text: row.modelData.sub ?? "" }
                    Label { id: tail; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } role: "tag"; font.letterSpacing: 0.4; text: row.sel ? row.modelData.hint : "" }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        // only real movement selects, so a list scrolling under a resting cursor doesn't steal it
                        onPositionChanged: win.current = row.index
                        onClicked: win.activate(row.modelData) }
                }
            }
            Label { anchors.centerIn: parent; visible: list.count === 0; role: "tag"; text: win.mode === "calc" ? "type an expression" : win.mode === "run" ? "type a command" : "nothing found" }
        }

        // layout · capture · session
        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; bottomMargin: 14 }
            height: 38
            Rectangle { width: parent.width; height: 1; color: Theme.rule }
            Row {
                y: 10; spacing: 4
                Repeater {
                    model: Actions.layouts
                    Key { required property var modelData; glyph: modelData.glyph; active: WinMode.mode === modelData.mode; onClicked: modelData.run(); onHoveredChanged: win.hint = hovered ? modelData.name : "" }
                }
                Item { width: 8; height: 1 }
                Repeater {
                    model: Actions.capture
                    Key { required property var modelData; glyph: modelData.glyph; onClicked: win.activate(modelData); onHoveredChanged: win.hint = hovered ? modelData.name : "" }
                }
            }
            Label { anchors { right: session.left; rightMargin: 12; verticalCenter: session.verticalCenter } role: "tag"; color: win.hint ? Theme.ivory : Theme.dust; text: win.hint || "=  >  :  w  v" }
            Row {
                id: session
                anchors.right: parent.right; y: 10; spacing: 4
                Key { glyph: "󰒓"; onClicked: { Panels.close(); Actions.run(["pavucontrol"]); } onHoveredChanged: win.hint = hovered ? "Audio mixer" : "" }
                Key { sign: "lock"; onClicked: { Panels.close(); Actions.run([Actions.scripts + "lock"]); } onHoveredChanged: win.hint = hovered ? "Lock" : "" }
                Key { sign: "power"; danger: true; onClicked: { Panels.close(); Actions.run(["qs", "ipc", "call", "power", "toggle"]); } onHoveredChanged: win.hint = hovered ? "Power menu" : "" }
            }
        }
    }
}
