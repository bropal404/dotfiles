import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// Level readout for volume / brightness / microphone: `qs ipc call osd volume|brightness|mic`.
// A ruler with a needle. Click-through, never takes focus, gone after 1.4 s.
PanelWindow {
    id: osd
    required property var modelData
    screen: modelData

    property string kind: "volume"
    property bool shown: false
    readonly property bool muted: kind === "volume" ? Audio.muted : kind === "mic" ? Audio.micMuted : false
    readonly property real level: kind === "volume" ? Audio.vol : kind === "mic" ? Audio.micVol : Brightness.value
    function show(k) { kind = k; shown = true; hideTimer.restart(); }

    visible: card.opacity > 0.01
    color: "transparent"
    anchors { bottom: true }
    margins { bottom: 56 }
    implicitWidth: 340
    implicitHeight: 58
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "qs-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Timer { id: hideTimer; interval: 1400; onTriggered: osd.shown = false }

    Item {
        id: card
        anchors.fill: parent
        opacity: osd.shown ? 1 : 0
        Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort } }
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.92); border.width: 1; border.color: Theme.rule }
        Sign {
            x: 18; anchors.verticalCenter: parent.verticalCenter; size: 22
            kind: osd.kind === "volume" ? "vol" : osd.kind === "mic" ? "mic" : "sun"
            level: osd.level; muted: osd.muted; accent: Theme.alarm
            color: osd.muted ? Theme.dust : Theme.ivory
        }
        Item {
            id: ruler
            x: 56; width: parent.width - 120; height: parent.height
            Label { y: 9; role: "tag"; text: (osd.kind === "mic" ? "microphone" : osd.kind) + (osd.muted ? " · muted" : "") }
            Repeater {
                model: 31
                Rectangle {
                    required property int index
                    readonly property bool major: index % 5 === 0
                    x: Math.round(index / 30 * (ruler.width - 1)); width: 1; height: major ? 14 : 8; y: 46 - height
                    color: index / 30 <= osd.level && !osd.muted ? Theme.amber : Theme.rule
                }
            }
            Item {
                x: Math.max(0, Math.min(1, osd.level)) * (ruler.width - 1)
                Behavior on x { enabled: Theme.motion && osd.shown; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp; epsilon: 0.25 } }
                Rectangle { x: -1; y: 24; width: 2; height: 26; color: Theme.ivory }
                Rectangle { x: -3; y: 22; width: 6; height: 6; rotation: 45; color: osd.muted ? Theme.dust : Theme.amber }
            }
        }
        Label {
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            role: "display"; font.pixelSize: 15
            color: osd.muted ? Theme.dust : Theme.ivory
            text: osd.muted ? "—" : Math.round(osd.level * 100)
        }
    }
}
