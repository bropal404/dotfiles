pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Drop shelf: files and links parked on the clock, newest first, to drag out later. Kept in
// $XDG_RUNTIME_DIR, so it is gone at logout. Only locations are stored: files are never
// moved, copied or deleted.
Singleton {
    id: s
    readonly property int keep: 8
    property var items: []                   // [{url, name}]

    // a local file or web link as an encoded URL, or "" for anything else
    function clean(raw) {
        const u = String(raw).trim();
        if (u.startsWith("file://")) {
            try { return "file://" + decodeURIComponent(u.slice(7)).split("/").map(encodeURIComponent).join("/"); }
            catch (e) { return u; }
        }
        return /^https?:\/\//i.test(u) ? u.replace(/\s/g, encodeURIComponent) : "";
    }
    function nameOf(url) {
        const parts = url.replace(/[?#].*$/, "").replace(/^[a-z]+:\/\//i, "").split("/").filter(p => p !== "");
        let last = parts[parts.length - 1] ?? url;
        try { last = decodeURIComponent(last); } catch (e) {}
        return !url.startsWith("file:") && parts.length > 1 ? parts[0] + " · " + last : last;
    }

    // anything already on the shelf stays where it is, so dropping an item back changes nothing
    function add(urls) {
        const fresh = [];
        for (const raw of urls) {
            const url = clean(raw);
            if (url && !items.some(i => i.url === url) && !fresh.some(i => i.url === url))
                fresh.push({ url: url, name: nameOf(url) });
        }
        if (!fresh.length) return;
        items = [...fresh, ...items].slice(0, keep);
        save.restart();
    }
    function addPath(path) { if (path.startsWith("/")) add(["file://" + path.split("/").map(encodeURIComponent).join("/")]); }
    function remove(url) { items = items.filter(i => i.url !== url); save.restart(); }
    function clear() { items = []; save.restart(); }
    function open(url) { Quickshell.execDetached(["xdg-open", url]); }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shelf.json"
        blockLoading: true; printErrors: false; atomicWrites: true
        onLoaded: { try { s.items = JSON.parse(text()); } catch (e) {} }
    }
    Timer { id: save; interval: 300; onTriggered: file.setText(JSON.stringify(s.items)) }
}
