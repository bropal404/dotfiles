pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Which workspaces are in floating-only mode. Written by conf/float.lua (save_float_state).
Singleton {
    id: root
    property var workspaces: []

    // Quickshell doesn't update each monitor's activeWorkspace when a workspace changes monitor,
    // which leaves the dock behind: ask Hyprland again.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "moveworkspacev2") return;
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/floatws"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.workspaces = text().split("\n").filter(l => l.startsWith("ws ")).map(l => parseInt(l.slice(3)))
    }
}
