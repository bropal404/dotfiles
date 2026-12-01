pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Caffeine (keeps the screen awake, optionally on a timer) — state lives in ~/.config/hypr/scripts/caffeine, which also shows the toast.
Singleton {
    id: root
    property bool on: false
    property string end: ""            // unix seconds, or "inf"
    property string chosen: ""         // running timer's duration in minutes ("30", "60", … "inf")
    property bool watching: false      // set while the panel is open, to keep the countdown fresh
    property double now: Date.now()
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/caffeine"
    readonly property string status: {
        if (!on) return "Off";
        if (end === "inf") return "Until turned off";
        if (end === "") return "On";
        const m = Math.max(1, Math.ceil((Number(end) - now / 1000) / 60));
        return (m >= 60 ? Math.floor(m / 60) + "h " + (m % 60 ? (m % 60) + "m" : "") : m + "m").trim() + " left";
    }

    function refresh() { now = Date.now(); if (!getter.running) getter.running = true; }
    function start(minutes) { chosen = minutes; end = minutes === "inf" ? "inf" : ""; on = true; run(["on", minutes]); }
    function toggle() {
        if (on) { on = false; chosen = ""; run(["off"]); }
        else start("60");
    }
    function run(args) {
        Quickshell.execDetached([script].concat(args));   // state above is optimistic; re-read once the script has run
        settle.restart();
    }

    Process {
        id: getter
        command: [root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ");
                root.now = Date.now();
                root.end = p[1] ?? "";
                root.on = p[0] === "on";
                root.chosen = p[2] ?? "";
            }
        }
    }
    Timer { id: settle; interval: 700; onTriggered: root.refresh() }
    Timer { interval: 5000; repeat: true; running: root.watching; onTriggered: root.refresh() }
    Component.onCompleted: refresh()
}
