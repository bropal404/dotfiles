pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Live Claude Code sessions, fed by scripts/claude-sessions (prints only on change).
Singleton {
    id: s
    property var all: []
    readonly property var active: all.filter(x => x.status === "busy" || x.status === "waiting")
    readonly property var waiting: all.find(x => x.status === "waiting") ?? null

    Process {
        running: true
        command: [Quickshell.shellDir + "/scripts/claude-sessions"]
        stdout: SplitParser { onRead: line => { try { s.all = JSON.parse(line); } catch (e) {} } }
    }
}
