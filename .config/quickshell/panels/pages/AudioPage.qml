import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.services
import qs.ui

// Audio routing: volume, default output (or several at once via the + ticks) and input.
Column {
    id: root
    spacing: 2
    // rows that join (an output hopping up into the group, or back down) fade and pop in with a
    // little overshoot; whatever they displace springs aside
    add: Transition {
        enabled: Theme.motion
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }
    }
    move: Transition {
        enabled: Theme.motion
        NumberAnimation { property: "y"; duration: 480; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
    }
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.name !== "qs_all")
    PwObjectTracker { objects: root.devices }
    function label(n) { return n.description || n.nickname || n.name; }

    Fader {
        visible: Audio.group.length !== 1          // one ticked output = its own bar below is the master
        width: parent.width; sign: "vol"; value: Audio.vol; muted: Audio.muted
        caption: Audio.group.length > 1 ? "All outputs" : ""
        onMoved: v => Audio.setVol(v)
        onSignClicked: Audio.toggleMute()
    }
    // ticked outputs move up here, each with its own volume and a button to drop it again
    Repeater {
        model: ScriptModel { values: root.devices.filter(n => n.isSink && Audio.inGroup(n)) }
        delegate: Row {
            required property var modelData
            width: root.width
            spacing: 6
            Fader {
                width: parent.width - 42; sign: "vol"; caption: root.label(modelData)
                value: modelData.audio?.volume ?? 0; muted: modelData.audio?.muted ?? false
                onMoved: v => { if (modelData.audio) { modelData.audio.muted = false; modelData.audio.volume = v; } }
                onSignClicked: { if (modelData.audio) modelData.audio.muted = !modelData.audio.muted; }
            }
            Item {
                width: 36; height: 44; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; color: Theme.graphite }
                Rectangle { anchors.fill: parent; color: Theme.ivory; opacity: drop.containsMouse ? 0.1 : 0 }
                Glyph { anchors.centerIn: parent; size: 16; text: "󰍴"; color: Theme.ivory }
                MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleGroup(modelData) }
            }
        }
    }
    Section { width: parent.width; height: 28; title: "output" }
    Repeater {
        model: ScriptModel { values: root.devices.filter(n => n.isSink && !Audio.inGroup(n)) }
        delegate: Row2 {
            required property var modelData
            width: root.width
            glyph: /head(set|phone)|bluez/i.test(modelData.name) ? "󰋋" : /hdmi/i.test(modelData.name) ? "󰍹" : "󰓃"
            title: root.label(modelData)
            active: Audio.group.length === 0 && modelData === Audio.sink
            status: active ? "default" : ""
            onClicked: { Audio.clearGroup(); Pipewire.preferredDefaultAudioSink = modelData; }
            // + = also play here: the output moves up with its own volume bar
            Item {
                width: 28; height: 28
                Rectangle { anchors.fill: parent; color: tick.containsMouse ? Theme.graphite : "transparent" }
                Glyph { anchors.centerIn: parent; size: 14; text: "󰐕"; color: Theme.limestone }
                MouseArea { id: tick; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleGroup(modelData) }
            }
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
