import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import QtQuick
import qs.services
import qs.ui

// Notification slips, top right of the focused monitor. A hairline shows the time left.
PanelWindow {
    id: toasts
    required property var modelData
    screen: modelData
    readonly property bool here: (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name

    // Fixed-size surface for the whole run: resizing a layer surface on every frame of the fold
    // animation (and creating one per notification) was the stutter. Only the slips take clicks.
    visible: here
    mask: Region { item: col }
    color: "transparent"
    anchors { top: true; right: true }
    margins { top: Theme.gap; right: Theme.gap }
    implicitWidth: 380
    implicitHeight: 640
    exclusiveZone: 0
    WlrLayershell.namespace: "qs-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: col
        width: parent.width
        spacing: 8
        move: Transition { enabled: Theme.motion; NumberAnimation { properties: "y"; duration: Theme.durMedium; easing.type: Easing.OutExpo } }

        Repeater {
            model: ScriptModel { values: toasts.here ? Notifs.popups : [] }
            delegate: Item {
                id: wrap
                required property var modelData
                readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                readonly property int life: modelData.urgency === NotificationUrgency.Low ? 4000 : 7000
                // 0 … 1: the slot opens as the slip arrives and closes after it leaves, so the
                // others glide instead of jumping
                property real fold: Theme.motion ? 0 : 1
                property bool leaving: false
                width: col.width
                height: (slip.implicitHeight + 2) * fold
                clip: true

                // slide out to the right, then close the gap; `done` dismisses
                function out(done) {
                    if (leaving) return;
                    if (!Theme.motion) { done(); return; }
                    leaving = true; exit.done = done; exit.start();
                }
                SequentialAnimation {
                    id: exit
                    property var done: null
                    ParallelAnimation {
                        NumberAnimation { target: card; property: "x"; to: wrap.width * 0.6; duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeAccel }
                        NumberAnimation { target: card; property: "opacity"; to: 0; duration: 220 }
                    }
                    NumberAnimation { target: wrap; property: "fold"; to: 0; duration: 220; easing.type: Easing.InOutCubic }
                    ScriptAction { script: exit.done?.() }
                }

                Item {
                    id: card
                    width: parent.width; height: slip.implicitHeight + 2
                    Component.onCompleted: if (Theme.motion) slideIn.start()
                    SequentialAnimation {
                        id: slideIn
                        ParallelAnimation {
                            NumberAnimation { target: wrap; property: "fold"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
                            NumberAnimation { target: card; property: "x"; from: wrap.width; to: 0; duration: Theme.durShutter + 80; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
                        }
                        // critical ones rattle once on arrival
                        SequentialAnimation {
                            loops: 2
                            NumberAnimation { target: card; property: "x"; to: wrap.critical ? -6 : 0; duration: wrap.critical ? 50 : 0 }
                            NumberAnimation { target: card; property: "x"; to: wrap.critical ? 6 : 0; duration: wrap.critical ? 70 : 0 }
                            NumberAnimation { target: card; property: "x"; to: 0; duration: wrap.critical ? 50 : 0 }
                        }
                    }

                    Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.95); border.width: 1; border.color: wrap.critical ? Theme.alarm : Theme.rule }
                    NoteSlip { id: slip; width: parent.width; notif: wrap.modelData; popup: true; leave: done => wrap.out(done); onClosed: wrap.out(() => Notifs.dismissPopup(wrap.modelData)) }

                    // time remaining (restarts with the timer after hovering)
                    Rectangle {
                        id: left
                        visible: Theme.motion && !wrap.critical
                        x: 1; y: parent.height - 2; height: 1
                        width: parent.width - 10
                        color: Theme.brass
                        NumberAnimation on width {
                            running: left.visible && !hover.hovered && !wrap.leaving
                            from: card.width - 10; to: 0; duration: wrap.life
                        }
                    }
                    HoverHandler { id: hover }
                }
                // low 4 s, normal 7 s; critical stays until dismissed; paused while hovered
                Timer {
                    interval: wrap.life
                    running: !wrap.critical && !hover.hovered && !wrap.leaving
                    onTriggered: wrap.out(() => Notifs.dismissPopup(wrap.modelData))
                }
            }
        }
    }
}
