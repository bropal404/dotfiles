pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick

// What the centre space shows. It opens only while the pointer rests on, or drags something onto,
// the clock or the card (or by `qs ipc call centre toggle`); nothing makes it appear on its own.
Singleton {
    id: i

    property string screen: ""            // the monitor showing the card
    property bool expanded: false
    property size cardSize: Qt.size(360, 0)   // the open card, where the almanac grows from
    property bool handoff: false              // card held still while the almanac appears over it
    Timer { id: handoffTimer; interval: 160; onTriggered: i.handoff = false }

    // ── calendar ──
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date today: clock.date ?? new Date()   // briefly unset during a reload
    readonly property double now: today.getTime()
    // today's timed events that haven't ended yet
    readonly property var upcoming: Agenda.on(today).filter(e => !e.allDay && e.end > now).slice(0, 5)
    readonly property var live: upcoming.find(e => e.start <= now && e.end > now) ?? null
    readonly property var soon: upcoming.find(e => e.start > now && e.start - now <= 3600000) ?? null

    // the script only goes to the network when its cache is stale
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 15 * 60000; onTriggered: Agenda.fetchEvents() }

    // ── music ──
    readonly property var playing: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property var player: playing
        ?? Mpris.players.values.find(p => p.playbackState === MprisPlaybackState.Paused && (p.trackTitle ?? "") !== "") ?? null

    // ── one line for the bar, most urgent first ──
    readonly property var summary: {
        const mins = e => Math.ceil((e.start - now) / 60000);
        if (Sessions.waiting) return { text: "● claude needs you", hot: true };
        if (live) return { text: "● " + live.title, hot: true };
        if (soon) return { text: soon.title.slice(0, 14) + " · " + mins(soon) + "m", hot: false };
        if (Sessions.active.length) return { text: "◆ claude · " + (Sessions.active.length > 1 ? Sessions.active.length + " busy" : Sessions.active[0].project), hot: false };
        if (playing) return { text: "♪ " + (playing.trackTitle ?? ""), hot: false };
        return { text: "", hot: false };
    }

    // ── hover ──
    property bool onBar: false
    property bool onCard: false
    function hover(where, screenName, inside) {
        if (inside) screen = screenName;
        if (where === "bar") onBar = inside; else onCard = inside;
        settle();
    }
    function settle() {
        if (onBar || onCard) { closeDelay.stop(); if (!expanded) openDelay.restart(); }
        else { openDelay.stop(); if (!dragging && !dragOnBar && !dragOnCard) closeDelay.restart(); }
    }

    // ── drag and drop ──
    property bool dragOnBar: false        // something is being dragged over the clock
    property bool dragOnCard: false
    property bool dragging: false         // a shelf item is on its way out
    property bool aside: false            // …and the card has stepped out of the way
    function drag(where, screenName, inside) {
        if (inside) screen = screenName;
        if (where === "bar") dragOnBar = inside; else dragOnCard = inside;
        if (inside) { closeDelay.stop(); openDelay.stop(); if (Panels.current === "") expanded = true; }
        else if (!dragging && !dragOnBar && !dragOnCard) closeDelay.restart();
    }
    // the window stays mapped (the drag starts from it); only the card is hidden
    Timer { id: asideDelay; interval: 700; onTriggered: i.aside = true }
    onDraggingChanged: if (dragging) { closeDelay.stop(); asideDelay.restart(); }
    function dragDone() {
        asideDelay.stop();
        onBar = false; onCard = false; dragOnBar = false; dragOnCard = false;   // hover reports again if still there
        expanded = false;
        dragging = false;
        aside = false;
    }
    Timer { id: openDelay; interval: 180; onTriggered: if (Panels.current === "") i.expanded = true }
    Timer { id: closeDelay; interval: 280; onTriggered: if (!i.dragging) i.expanded = false }

    function toggle() {
        if (!expanded) screen = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
        expanded = !expanded && Panels.current === "";
    }

    // a panel takes the stage
    Connections {
        target: Panels
        function onCurrentChanged() {
            if (Panels.current === "") return;
            openDelay.stop();
            if (Panels.current === "almanac" && i.expanded) { i.handoff = true; handoffTimer.restart(); }
            i.expanded = false;
        }
    }
}
