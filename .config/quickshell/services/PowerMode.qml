pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Desktop power mode (see ~/.config/hypr/scripts/powermode).
//   override:  "auto" (follow the charger) | "saver" | "performance"
//   effective: "battery" | "ac"  — what the desktop is actually set to
Singleton {
    id: pm

    property string override: "auto"
    // live: follows the charger through UPower (event-driven), so Theme.motion never goes stale
    readonly property string effective: override === "saver" ? "battery"
        : override === "performance" ? "ac"
        : UPower.onBattery ? "battery" : "ac"
    readonly property bool saving: effective === "battery"
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/powermode"

    function refresh() { getter.running = true; }
    function set(mode) {
        override = mode;
        Quickshell.execDetached([script, "set", mode]);
        settle.restart();
    }
    // auto → saver → performance → auto
    function cycle() { set(override === "auto" ? "saver" : override === "saver" ? "performance" : "auto"); }

    Process {
        id: getter
        command: [pm.script, "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ");
                if (p.length === 2) pm.override = p[0];
            }
        }
    }
    Timer { id: settle; interval: 1500; onTriggered: pm.refresh() }
    Component.onCompleted: refresh()
}
