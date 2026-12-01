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

    visible: here && Notifs.popups.length > 0
    color: "transparent"
    anchors { top: true; right: true }
    margins { top: Theme.gap; right: Theme.gap }
    implicitWidth: 380
    implicitHeight: Math.max(1, Math.min(640, col.implicitHeight))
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
                width: col.width
                height: slip.implicitHeight + 2

                Item {
                    id: card
                    width: parent.width; height: parent.height
                    Component.onCompleted: if (Theme.motion) slideIn.start()
                    NumberAnimation { id: slideIn; target: card; property: "x"; from: wrap.width; to: 0; duration: Theme.durShutter; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeDecel }

                    Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.95); border.width: 1; border.color: wrap.critical ? Theme.alarm : Theme.rule }
                    NoteSlip { id: slip; width: parent.width; notif: wrap.modelData; popup: true; onClosed: Notifs.dismissPopup(wrap.modelData) }

                    // time remaining (restarts with the timer after hovering)
                    Rectangle {
                        id: left
                        visible: Theme.motion && !wrap.critical
                        x: 1; y: parent.height - 2; height: 1
                        width: parent.width - 10
                        color: Theme.brass
                        NumberAnimation on width {
                            running: left.visible && !hover.hovered
                            from: card.width - 10; to: 0; duration: wrap.life
                        }
                    }
                    HoverHandler { id: hover }
                }
                // low 4 s, normal 7 s; critical stays until dismissed; paused while hovered
                Timer {
                    interval: wrap.life
                    running: !wrap.critical && !hover.hovered
                    onTriggered: Notifs.dismissPopup(wrap.modelData)
                }
            }
        }
    }
}
