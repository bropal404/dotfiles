pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Clipboard archive: text only, newest first, kept in $XDG_RUNTIME_DIR (memory-backed,
// gone at logout). One blocked `wl-paste --watch`; entries flagged by password managers
// and entries over 64 KB are never recorded.
Singleton {
    id: c
    readonly property int keep: 60
    readonly property int maxLen: 65536
    property var entries: []                 // [{text, t, pinned}]

    function add(text) {
        if (!text || !text.trim() || text.length > maxLen) return;
        const old = entries.find(e => e.text === text);
        const next = [{ text: text, t: Date.now(), pinned: old?.pinned ?? false }, ...entries.filter(e => e.text !== text)];
        let loose = 0;
        entries = next.filter(e => e.pinned || ++loose <= keep);
        save.restart();
    }
    function copy(e) { Quickshell.execDetached(["wl-copy", "--", e.text]); add(e.text); }
    function remove(e) { entries = entries.filter(x => x.text !== e.text); save.restart(); }
    function pin(e) { entries = entries.map(x => x.text === e.text ? { text: x.text, t: x.t, pinned: !x.pinned } : x); save.restart(); }
    function clear() { entries = []; save.restart(); }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-clipboard.json"
        blockLoading: true; printErrors: false; atomicWrites: true
        onLoaded: { try { c.entries = JSON.parse(text()); } catch (e) {} }
    }
    Timer { id: save; interval: 500; onTriggered: file.setText(JSON.stringify(c.entries)) }

    Process {
        id: watch
        running: true
        // pdeathsig: never leave an orphaned watcher behind if the shell is killed
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch", "sh", "-c",
            "if [ \"$CLIPBOARD_STATE\" = sensitive ] || wl-paste --list-types 2>/dev/null | grep -q x-kde-passwordManagerHint; then cat >/dev/null; exit 0; fi; " +
            "exec python3 -I -c 'import sys,json; print(json.dumps(sys.stdin.buffer.read(262145).decode(\"utf-8\",\"replace\")))'"]
        stdout: SplitParser { onRead: line => { try { c.add(JSON.parse(line)); } catch (e) {} } }
        onExited: retry.start()
    }
    Timer { id: retry; interval: 10000; onTriggered: watch.running = true }
}
