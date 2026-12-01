pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Ref-counted stream from scripts/sysmon. The process exists only while somebody holds it;
// histories are cleared on release so stale data is never drawn as if it were continuous.
//   Component.onCompleted: Telemetry.acquire(1)   Component.onDestruction: Telemetry.release(1)
Singleton {
    id: t
    readonly property int span: 120          // samples kept
    property var holders: []                 // requested intervals, seconds
    readonly property real interval: holders.length ? Math.min(...holders) : 0
    property var sample: null
    property var cpuHist: []
    property var gpuHist: []
    property var downHist: []
    property var upHist: []

    function acquire(rate) { holders = [...holders, rate]; }
    function release(rate) {
        const i = holders.indexOf(rate);
        if (i >= 0) holders = holders.filter((_, k) => k !== i);
        if (!holders.length) { sample = null; cpuHist = []; gpuHist = []; downHist = []; upHist = []; }
    }
    function push(a, v) { const b = a.length >= span ? a.slice(a.length - span + 1) : a.slice(); b.push(v); return b; }

    onIntervalChanged: {
        proc.running = false;
        if (interval > 0) Qt.callLater(() => {
            if (t.interval <= 0) return;
            proc.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/sysmon", "--interval", String(t.interval)];
            proc.running = true;
        });
    }
    Process {
        id: proc
        stdout: SplitParser {
            onRead: line => {
                if (!t.holders.length) return;      // late output after release
                let s;
                try { s = JSON.parse(line); } catch (e) { return; }
                t.sample = s;
                t.cpuHist = t.push(t.cpuHist, s.cpu);
                t.gpuHist = t.push(t.gpuHist, s.gpu?.busy ?? 0);
                t.downHist = t.push(t.downHist, s.down);
                t.upHist = t.push(t.upHist, s.up);
            }
        }
    }
}
