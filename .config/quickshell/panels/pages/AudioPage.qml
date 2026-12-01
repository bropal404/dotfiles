import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.services
import qs.ui

// Audio routing: pick the default output and input.
Column {
    id: root
    spacing: 2
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    PwObjectTracker { objects: root.devices }
    function label(n) { return n.description || n.nickname || n.name; }

    Section { width: parent.width; height: 28; title: "output" }
    Repeater {
        model: ScriptModel { values: root.devices.filter(n => n.isSink) }
        delegate: Row2 {
            required property var modelData
            width: root.width
            glyph: /head(set|phone)|bluez/i.test(modelData.name) ? "󰋋" : /hdmi/i.test(modelData.name) ? "󰍹" : "󰓃"
            title: root.label(modelData)
            active: modelData === Audio.sink
            status: active ? "default" : ""
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }
    Section { width: parent.width; height: 28; title: "input" }
    Fader {
        visible: Audio.hasMic
        width: parent.width; sign: "mic"; value: Audio.micVol; muted: Audio.micMuted
        onMoved: v => { if (Audio.source?.audio) { Audio.source.audio.muted = false; Audio.source.audio.volume = v; } }
        onSignClicked: Audio.toggleMicMute()
    }
    Repeater {
        model: ScriptModel { values: root.devices.filter(n => !n.isSink) }
        delegate: Row2 {
            required property var modelData
            width: root.width
            glyph: "󰍬"
            title: root.label(modelData)
            active: modelData === Audio.source
            status: active ? "default" : ""
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }
    Key { text: "Mixer"; glyph: "󰒓"; onClicked: { Quickshell.execDetached(["pavucontrol"]); Panels.close(); } }
}
