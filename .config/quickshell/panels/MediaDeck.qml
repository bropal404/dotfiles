import Quickshell.Services.Mpris
import QtQuick
import qs.services
import qs.ui

// Transport deck: art, titles, tape-counter position rule, controls. The 1 s position
// timer lives here, so it only exists while the console is open.
Item {
    id: deck
    property int idx: 0
    readonly property var players: Mpris.players.values.filter(p => p.isPlaying || (p.playbackState === MprisPlaybackState.Paused && (p.trackTitle ?? "") !== ""))
    readonly property var player: players.length === 0 ? null
        : players.find(p => p.isPlaying && idx === 0) ?? players[Math.min(idx, players.length - 1)]
    visible: player !== null
    implicitHeight: visible ? 108 : 0
    function fmt(s) { s = Math.max(0, Math.floor(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }

    Timer { running: deck.player?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: deck.player.positionChanged() }

    Chamfer { anchors.fill: parent; fill: Theme.slate }
    Item {
        x: 8; y: 8; width: 60; height: 60
        Rectangle { anchors.fill: parent; color: Theme.graphite; border.width: 1; border.color: Theme.rule }
        Glyph { anchors.centerIn: parent; text: "󰎈"; size: 22; color: Theme.dust; visible: art.status !== Image.Ready }
        Image { id: art; anchors { fill: parent; margins: 1 } source: deck.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 128 }
    }
    Column {
        x: 78; y: 9; width: parent.width - 86
        Item {
            width: parent.width; height: 14
            Label { role: "tag"; color: Theme.verdigris; text: deck.player?.identity ?? "" }
            Label {
                visible: deck.players.length > 1
                anchors.right: parent.right; role: "tag"; color: Theme.amber
                text: "source " + (deck.players.indexOf(deck.player) + 1) + "/" + deck.players.length + " ›"
                MouseArea { anchors { fill: parent; margins: -4 } cursorShape: Qt.PointingHandCursor; onClicked: deck.idx = (deck.players.indexOf(deck.player) + 1) % deck.players.length }
            }
        }
        Label { width: parent.width; color: Theme.ivory; font.pixelSize: 13; text: deck.player?.trackTitle || "Unknown title" }
        Label { width: parent.width; font.pixelSize: 11; text: deck.player?.trackArtist || "" }
    }
    Row {
        anchors { right: parent.right; rightMargin: 8 }
        y: 50; spacing: 4
        Key { implicitHeight: 24; glyph: "󰒮"; enabled: deck.player?.canGoPrevious ?? false; onClicked: deck.player.previous() }
        Key { implicitHeight: 24; implicitWidth: 44; glyph: deck.player?.isPlaying ? "󰏤" : "󰐊"; active: deck.player?.isPlaying ?? false; onClicked: deck.player.togglePlaying() }
        Key { implicitHeight: 24; glyph: "󰒭"; enabled: deck.player?.canGoNext ?? false; onClicked: deck.player.next() }
    }
    // tape counter
    Item {
        visible: deck.player?.lengthSupported ?? false
        x: 8; y: 82; width: parent.width - 16; height: 18
        readonly property real frac: deck.player && deck.player.length > 0 ? Math.min(1, deck.player.position / deck.player.length) : 0
        Label { id: a; anchors.verticalCenter: parent.verticalCenter; role: "data"; font.pixelSize: 10; text: deck.fmt(deck.player?.position ?? 0) }
        Label { id: b; anchors { right: parent.right; verticalCenter: parent.verticalCenter } role: "data"; font.pixelSize: 10; color: Theme.dust; text: deck.fmt(deck.player?.length ?? 0) }
        Item {
            id: tape
            anchors { left: a.right; right: b.left; leftMargin: 10; rightMargin: 10 }
            height: parent.height
            Repeater { model: 31; Rectangle { required property int index; x: Math.round(index / 30 * (tape.width - 1)); y: 6; width: 1; height: 6; color: index / 30 <= tape.parent.frac ? Theme.alpha(Theme.amber, 0.7) : Theme.rule } }
            Rectangle { x: tape.parent.frac * (tape.width - 2); y: 2; width: 2; height: 14; color: Theme.ivory }
            MouseArea {
                anchors.fill: parent
                enabled: deck.player?.canSeek ?? false
                cursorShape: Qt.PointingHandCursor
                onClicked: m => deck.player.position = deck.player.length * Math.max(0, Math.min(1, m.x / width))
            }
        }
    }
}
