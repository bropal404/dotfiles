pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Stage Manager workspaces and their stages. Written by conf/stage.lua (save).
// stages[id] = [[address, ...], ...]; [0] is on stage, the rest wait in the strip, most recent first.
Singleton {
    id: root
    property var workspaces: []
    property var stages: ({})

    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/stagews"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const ws = [], st = {};
            for (const l of text().split("\n")) {
                const m = l.match(/^(ws|stage) (\d+) ?(.*)$/);
                if (!m) continue;
                const id = parseInt(m[2]);
                if (m[1] === "ws") { ws.push(id); st[id] = st[id] ?? []; }
                else (st[id] = st[id] ?? []).push(m[3].split(",").filter(a => a));
            }
            root.workspaces = ws;
            root.stages = st;
        }
    }
}
