pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Calendar events. The bar only watches the cache file that scripts/agenda maintains
// (inotify, no polling).
Singleton {
    id: ag
    property var data: ({})
    readonly property var events: data.events ?? []

    // events touching the day of `date`, sorted by start
    function on(date) {
        const a = new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();
        const b = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1).getTime();
        return events.filter(e => e.start < b && e.end > a).sort((x, y) => x.start - y.start);
    }

    // ── on demand (Almanac). The processes belong to the service, so closing the panel
    //    never kills a fetch half way; requests made while one runs are merged into it. ──
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"
    property var usage: null
    readonly property bool syncing: forced.running
    readonly property bool loaded: data.events !== undefined
    readonly property string status: !loaded ? "loading…"
        : !data.configured ? "no calendar yet — put its private iCal link in ~/.config/calendar-urls"
        : data.error ?? ""
    readonly property var marked: {
        const m = {};
        for (const e of events) for (const d of e.days) m[d] = true;
        return m;
    }
    function parse(line) { try { return JSON.parse(line); } catch (e) { return null; } }
    function refresh() { if (!fetch.running && !forced.running) fetch.running = true; if (!claude.running) claude.running = true; }
    function fetchEvents() { if (!fetch.running && !forced.running) fetch.running = true; }
    function sync() { if (!forced.running) forced.running = true; }

    Process {
        id: fetch
        command: [ag.scripts + "agenda"]
        stdout: SplitParser { onRead: line => ag.data = ag.parse(line) ?? ag.data }
    }
    Process {
        id: forced
        command: [ag.scripts + "agenda", "--refresh"]
        stdout: SplitParser { onRead: line => ag.data = ag.parse(line) ?? ag.data }
    }
    Process {
        id: claude
        command: [ag.scripts + "claude-usage"]
        stdout: SplitParser { onRead: line => ag.usage = ag.parse(line) ?? ag.usage }
    }

    FileView {
        id: cache
        path: Quickshell.env("HOME") + "/.cache/dune/agenda.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { ag.data = JSON.parse(text()); } catch (e) {} }
    }
}
