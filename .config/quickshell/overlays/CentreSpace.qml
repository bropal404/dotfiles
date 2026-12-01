import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// CENTRE SPACE — a card that grows out of the bar above the clock: today's events, Claude
// sessions, focus, music and the drop shelf. Never takes the keyboard; hidden under fullscreen
// windows.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property bool want: Island.screen === modelData.name
        && (Island.handoff || (Island.expanded && Panels.current === ""))
    property bool wanted: false
    // applied after the binding settles: showing the window must not happen inside it
    onWantChanged: Qt.callLater(() => win.wanted = win.want)

    property real open: wanted ? 1 : 0
    Behavior on open {
        enabled: Theme.motion && Panels.current !== "almanac"   // it has morphed: don't shrink too
        NumberAnimation {
            duration: win.wanted ? Theme.durMedium : Theme.durClose
            easing.type: win.wanted ? Easing.OutBack : Easing.InCubic
            easing.overshoot: 1.2
        }
    }

    Binding {
        target: Island; property: "cardSize"; value: Qt.size(card.width, card.height)
        when: win.wanted && !Island.handoff; restoreMode: Binding.RestoreNone
    }

    visible: open > 0.001
    onVisibleChanged: if (!visible) Island.onCard = false
    color: "transparent"
    anchors { bottom: true }                 // exclusiveZone 0: sits on top of the bar
    exclusiveZone: 0
    implicitWidth: 460
    implicitHeight: 640
    readonly property bool aside: Island.aside && Island.screen === modelData.name
    mask: Region { item: win.aside ? null : card }
    WlrLayershell.namespace: "qs-centre"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function hhmm(ms) { return Qt.formatDateTime(new Date(ms), "HH:mm"); }
    function span(s) { const m = Math.max(0, Math.round(s / 60)); return m >= 60 ? Math.floor(m / 60) + "h " + String(m % 60).padStart(2, "0") + "m" : m + "m"; }
    function when(e) {
        if (e.start <= Island.now) return "now · " + span((e.end - Island.now) / 1000) + " left";
        const mins = Math.ceil((e.start - Island.now) / 60000);
        if (mins <= 60) return "in " + mins + "m · " + hhmm(e.start);
        return hhmm(e.start) + " – " + hhmm(e.end);
    }

    Item {
        id: card
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width: 360 + 60 * win.open
        height: Math.max(0, (list.implicitHeight + 16) * win.open)
        clip: true
        opacity: win.aside ? 0 : 1

        DropArea {
            anchors.fill: parent
            onEntered: d => d.accepted = d.hasUrls
            onContainsDragChanged: Island.drag("card", win.screen.name, containsDrag)
            onDropped: d => { Shelf.add(d.urls); d.accept(Qt.CopyAction); }
        }

        HoverHandler { onHoveredChanged: Island.hover("card", win.screen.name, hovered) }

        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.97); border.width: 1; border.color: Theme.rule }
        Rectangle { width: parent.width; height: 2; color: Theme.amber }

        Column {
            id: list
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: 404
            spacing: 4
            opacity: Math.min(1, win.open)

            // upcoming events
            Repeater {
                model: Island.upcoming
                IslandRow {
                    required property var modelData
                    readonly property bool running: modelData.start <= Island.now
                    width: list.width; glyph: "󰃭"
                    title: modelData.title
                    note: win.when(modelData) + (modelData.location ? " · " + modelData.location : "")
                    hot: running || modelData.start - Island.now <= 600000
                    progress: running ? (Island.now - modelData.start) / (modelData.end - modelData.start) : -1
                    onClicked: Panels.open("almanac")
                }
            }

            // Claude sessions
            Repeater {
                model: Sessions.active
                IslandRow {
                    required property var modelData
                    width: list.width; glyph: "󰚩"
                    title: "Claude · " + modelData.project
                    hot: modelData.status === "waiting"
                    note: modelData.status === "waiting" ? "needs you" + (modelData.waitingFor ? " · " + modelData.waitingFor : "")
                        : "working · " + win.span((Math.max(Island.now, modelData.since) - modelData.since) / 1000)
                }
            }

            IslandRow {
                visible: Focus.active
                width: list.width; glyph: "󰓾"
                title: "Focus"; note: Focus.left + "m left · notifications quiet"
                Key { glyph: "󰓛"; onClicked: Focus.stop(false) }
            }

            IslandRow {
                id: media
                readonly property var p: Island.player
                visible: p !== null
                width: list.width; glyph: "󰝚"
                title: p?.trackTitle ?? ""
                note: p?.trackArtist ?? ""
                progress: p && p.length > 0 ? p.position / p.length : -1
                onClicked: Panels.open("console")
                Key { glyph: "󰒮"; enabled: media.p?.canGoPrevious ?? false; onClicked: media.p.previous() }
                Key { glyph: media.p?.isPlaying ? "󰏤" : "󰐊"; onClicked: media.p.togglePlaying() }
                Key { glyph: "󰒭"; enabled: media.p?.canGoNext ?? false; onClicked: media.p.next() }
                // position is only polled while the row is on screen
                Timer { running: win.visible && media.visible && (media.p?.isPlaying ?? false); interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: media.p.positionChanged() }
            }

            // drop shelf
            Item {
                visible: Shelf.items.length > 0
                width: list.width; height: 28
                Label { x: 4; anchors.verticalCenter: parent.verticalCenter; role: "tag"; color: Theme.dust; text: "Shelf" }
                Key { anchors { right: parent.right; verticalCenter: parent.verticalCenter } implicitHeight: 22; text: "Clear"; onClicked: Shelf.clear() }
            }
            Flow {
                visible: Shelf.items.length > 0
                width: list.width; spacing: 4
                Repeater {
                    // keeps each chip alive while others come and go: one may be mid-drag
                    model: ScriptModel { values: Shelf.items; objectProp: "url" }
                    ShelfChip {
                        required property var modelData
                        url: modelData.url; name: modelData.name
                    }
                }
            }
            Label {
                visible: !Shelf.items.length && (Island.dragOnBar || Island.dragOnCard)
                width: list.width; height: 44; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: Theme.amber; text: "Drop to keep"
            }

            Label {
                visible: !Island.upcoming.length && !Sessions.active.length && !Focus.active
                    && !Island.player && !Shelf.items.length && !Island.dragOnBar && !Island.dragOnCard
                width: list.width; height: 28; horizontalAlignment: Text.AlignHCenter
                color: Theme.dust; text: "Nothing more today"
            }
        }
    }
}
