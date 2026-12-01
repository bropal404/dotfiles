pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// Which panel is open, and where. One panel instance per name (not per screen):
//   current   — the panel that should be showing ("" = none); at most one at a time
//   alive     — panels whose window exists (open, or still playing its close animation)
//   screens   — name → screen name the panel was opened on (fixed for the window's lifetime)
// A panel window is created by PanelHost when its name enters `alive`, and destroyed when
// PanelFrame calls release() after the close animation. Closed panels cost nothing.
Singleton {
    id: root

    property string current: ""
    property string page: ""            // optional sub-page for the panel being opened
    property var alive: []
    property var screens: ({})
    property var bars: ({})             // screen name → bar window (for focus grabs)
    property string previous: ""        // what was showing before the latest open()
    property var frames: ({})           // name → panel window, while it exists

    // console and dispatches share a corner, so switching between them morphs one into the other
    function siblings(a, b) {
        const corner = ["console", "dispatches"];
        return a !== b && corner.includes(a) && corner.includes(b) && screens[a] === screens[b];
    }

    function focusedScreen() { return Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""; }
    function screenFor(name) {
        const n = screens[name];
        return Quickshell.screens.find(s => s.name === n) ?? Quickshell.screens[0];
    }
    function barFor(screenName) { return bars[screenName] ?? null; }
    function registerBar(screenName, w) { const b = Object.assign({}, bars); b[screenName] = w; bars = b; }
    function unregisterBar(screenName, w) {
        if (bars[screenName] !== w) return;
        const b = Object.assign({}, bars); delete b[screenName]; bars = b;
    }

    function isOpen(name) { return current === name; }

    function toggle(name, pg) {
        const scr = focusedScreen();
        if (current === name && screens[name] === scr && (!pg || pg === page)) close();
        else open(name, pg);
    }

    function open(name, pg) {
        const scr = focusedScreen();
        previous = current;
        page = pg ?? "";
        if (alive.includes(name) && screens[name] !== scr) {
            // still alive on another monitor: drop it instantly, recreate on this one
            alive = alive.filter(n => n !== name);
            Qt.callLater(() => root._create(name, scr));
            current = name;
            return;
        }
        _create(name, scr);
        current = name;
    }

    function _create(name, scr) {
        if (alive.includes(name)) return;
        const s = Object.assign({}, screens); s[name] = scr; screens = s;
        alive = [...alive, name];
    }

    function close(name) {
        if (name === undefined || name === current) current = "";
    }

    // called by PanelFrame once its close animation has finished
    function release(name) {
        if (current === name) return;           // reopened meanwhile
        Qt.callLater(() => { if (root.current !== name) root.alive = root.alive.filter(n => n !== name); });
    }
}
