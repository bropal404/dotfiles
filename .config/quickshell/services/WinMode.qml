pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Window mode of the focused workspace: master | dwindle | scrolling | float.
// Layouts are per workspace (SetLayout in conf/layouts.lua); float-only comes from FloatState.
// Only reads Hyprland while `watching` (a panel showing the buttons is open).
Singleton {
    id: wm
    property bool watching: false
    property string tiled: ""
    readonly property bool floating: FloatState.workspaces.includes(Hyprland.focusedWorkspace?.id ?? -1)
    readonly property string mode: floating ? "float" : tiled

    function refresh() { if (!getter.running) getter.running = true; }
    function set(m) {
        Quickshell.execDetached(["hyprctl", "eval", m === "float" ? "ToggleFloatWorkspace(true)"
            : "ToggleFloatWorkspace(false) SetLayout('" + m + "')"]);
        if (m !== "float") tiled = m;
        settle.restart();
    }
    onWatchingChanged: if (watching) refresh()

    Process {
        id: getter
        command: ["hyprctl", "activeworkspace", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { wm.tiled = JSON.parse(text).tiledLayout ?? ""; } catch (e) {} }
        }
    }
    Timer { id: settle; interval: 600; onTriggered: wm.refresh() }
    Connections { target: Hyprland; enabled: wm.watching; function onFocusedWorkspaceChanged() { wm.refresh(); } }
}
