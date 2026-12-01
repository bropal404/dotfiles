pragma Singleton
import Quickshell
import QtQuick

// Focus session: quiets notifications for N minutes, counts down beside the bar clock.
// Restores Do Not Disturb only if the session was what turned it on.
Singleton {
    id: f
    property double until: 0
    property int left: 0                 // whole minutes remaining
    readonly property bool active: until > 0
    property bool setDnd: false

    function start(minutes) {
        if (!active) setDnd = !Notifs.dnd;
        Notifs.dnd = true;
        until = Date.now() + minutes * 60000;
        left = minutes;
        Toast.show("󰓾", "Focus", minutes + " minutes · notifications quiet");
    }
    function stop(done) {
        if (!active) return;
        until = 0; left = 0;
        if (setDnd) Notifs.dnd = false;
        setDnd = false;
        Toast.show("󰓾", "Focus", done ? "session complete" : "ended early");
        if (done) Sfx.play("notify", 0.8);
    }
    // ticks only while a session runs
    Timer {
        interval: 5000; repeat: true; running: f.active
        onTriggered: {
            const ms = f.until - Date.now();
            if (ms <= 0) f.stop(true); else f.left = Math.ceil(ms / 60000);
        }
    }
}
