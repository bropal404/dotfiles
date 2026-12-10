pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Default output + input, event-driven through Pipewire.
Singleton {
    id: a
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [a.sink, a.source].filter(o => o) }

    readonly property real vol: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool hasMic: !!source?.audio
    readonly property real micVol: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    function setVol(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }
    function nudge(d)  { if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + d)); }
    function toggleMute()    { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    function toggleMicMute() { if (source?.audio) source.audio.muted = !source.audio.muted; }

    // Several outputs at once: the chosen sinks are merged into one combined sink (qs_all), made default.
    property var group: []
    readonly property string unloadCmd: "id=$(pactl list short modules | awk '/sink_name=qs_all/{print $1}'); [ -n \"$id\" ] && pactl unload-module $id; "
    function inGroup(n) { return group.includes(n.name); }
    function clearGroup() {
        group = [];            // always unload: the module can outlive a shell reload
        Quickshell.execDetached(["sh", "-c", unloadCmd + "true"]);
    }
    function toggleGroup(n) {
        const g = inGroup(n) ? group.filter(x => x !== n.name) : group.concat([n.name]);
        group = g;
        let cmd = unloadCmd;
        if (g.length >= 2) cmd += "pactl load-module module-combine-sink sink_name=qs_all sink_properties=device.description=All\\ outputs slaves=" + g.join(",") + " && pactl set-default-sink qs_all";
        else cmd += "pactl set-default-sink " + (g.length === 1 ? g[0] : n.name);   // never leave qs_all as the default once it is unloaded
        Quickshell.execDetached(["sh", "-c", cmd]);
    }
}
