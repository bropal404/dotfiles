pragma Singleton
import Quickshell
import QtQuick

Singleton {
    function bytes(b) {
        if (b === undefined || b === null) return "—";
        if (b >= 1073741824) return (b / 1073741824).toFixed(b >= 107374182400 ? 0 : 1) + " GB";
        if (b >= 1048576) return (b / 1048576).toFixed(b >= 104857600 ? 0 : 1) + " MB";
        return Math.round(b / 1024) + " KB";
    }
    function rate(b) { return bytes(b) + "/s"; }
    function span(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
        return (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
    }
}
