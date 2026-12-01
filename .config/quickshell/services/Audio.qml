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
}
