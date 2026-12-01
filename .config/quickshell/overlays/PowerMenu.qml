import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// Power menu (Super+X): every action is press-and-hold. The key's charge rule fills as you hold;
// let go early and it drains away. Longer holds for heavier actions.
//   mouse: hold the button      keyboard: hold the underlined letter
PanelWindow {
    id: menu
    required property var modelData
    screen: modelData

    visible: false
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-power"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string home: Quickshell.env("HOME")

    // hold = milliseconds to hold before the action fires
    readonly property var actions: [
        { key: Qt.Key_L, letter: "L", label: "Lock",      icon: "lock",     hold: 400,  cmd: [home + "/.config/hypr/scripts/lock"] },
        { key: Qt.Key_U, letter: "U", label: "Sleep",     icon: "dnd",      hold: 800,  cmd: ["systemctl", "suspend"] },
        { key: Qt.Key_E, letter: "E", label: "Depart",    icon: "exit",     hold: 1200, cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
        { key: Qt.Key_R, letter: "R", label: "Rebirth",   icon: "cycle",    hold: 1800, cmd: ["systemctl", "reboot"] },
        { key: Qt.Key_S, letter: "S", label: "Shut down", icon: "power",    hold: 2200, cmd: ["systemctl", "poweroff"] }
    ]

    property int heldIndex: -1

    function open()  { heldIndex = -1; visible = true; focusItem.forceActiveFocus(); }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    function fire(i) {
        const a = actions[i];
        close();
        // let the overlay fade before the screen locks / session ends
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; exec \"$@\"", "sh"].concat(a.cmd));
    }

    onVisibleChanged: {
        if (visible) return;
        heldIndex = -1;
        for (let i = 0; i < actions.length; i++) rep.itemAt(i)?.reset();
    }

    Item {
        id: focusItem
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) { menu.close(); event.accepted = true; return; }
            if (event.isAutoRepeat) { event.accepted = true; return; }
            for (let i = 0; i < menu.actions.length; i++) {
                if (event.key === menu.actions[i].key) {
                    menu.heldIndex = i;
                    rep.itemAt(i).beginHold();
                    event.accepted = true;
                    return;
                }
            }
        }
        Keys.onReleased: event => {
            if (event.isAutoRepeat) return;
            for (let i = 0; i < menu.actions.length; i++) {
                if (event.key === menu.actions[i].key) {
                    rep.itemAt(i).cancelHold();
                    event.accepted = true;
                    return;
                }
            }
        }

        // veil
        Rectangle {
            id: veil
            anchors.fill: parent
            color: Theme.night
            opacity: menu.visible ? 0.93 : 0
            Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: menu.close() }
        }
        Label {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: row.top; bottomMargin: 48 }
            role: "title"; color: Theme.limestone; font.letterSpacing: 8
            text: "Hold to confirm"
        }
        Rectangle { anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 34 } width: row.width; height: 1; color: Theme.rule }
        Label { anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 46 } role: "tag"; text: "esc to stand down" }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 14
            Repeater {
                id: rep
                model: menu.actions
                delegate: Item {
                    id: btn
                    required property var modelData
                    required property int index
                    width: 164
                    height: 214
                    property real progress: 0
                    readonly property bool holding: anim.running || mouse.pressed
                    readonly property bool hot: mouse.containsMouse || menu.heldIndex === index

                    function reset() { anim.stop(); drain.stop(); progress = 0; }
                    function beginHold() { anim.stop(); anim.from = progress; anim.to = 1; anim.duration = modelData.hold * (1 - progress); anim.start(); }
                    function cancelHold() {
                        anim.stop();
                        drain.from = progress; drain.to = 0; drain.duration = 350; drain.start();
                        menu.heldIndex = -1;
                    }

                    NumberAnimation { id: anim; target: btn; property: "progress"; easing.type: Easing.Linear
                        onFinished: { if (btn.progress >= 1) menu.fire(btn.index); } }
                    NumberAnimation { id: drain; target: btn; property: "progress"; easing.type: Easing.OutCubic }

                    readonly property color tint: index === 4 ? Theme.alarm : Theme.amber

                    Chamfer {
                        anchors.fill: parent; cut: 12
                        fill: btn.hot || btn.holding ? Theme.graphite : Theme.slate
                        stroke: btn.hot || btn.holding ? Theme.alpha(btn.tint, 0.7) : Theme.rule
                    }
                    Registration { anchors.fill: parent; anchors.margins: 7 }
                    Sign {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 44 + (mouse.pressed ? 2 : 0)
                        kind: btn.modelData.icon; size: 52; weight: 0.8
                        color: btn.hot || btn.holding ? Theme.ivory : Theme.limestone
                        accent: btn.tint
                    }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 124; role: "title"; color: btn.hot || btn.holding ? Theme.ivory : Theme.limestone; text: btn.modelData.label }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 148; role: "tag"
                        color: btn.progress > 0.02 ? btn.tint : Theme.dust
                        text: btn.progress > 0.02 ? Math.max(0, btn.modelData.hold * (1 - btn.progress) / 1000).toFixed(1) + " s"
                            : "hold " + btn.modelData.letter + " · " + (btn.modelData.hold / 1000).toFixed(1) + " s"
                    }
                    // charge rule: twenty cells fill as you hold
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 180; spacing: 2
                        Repeater {
                            model: 20
                            Rectangle { required property int index; width: 4; height: 14; color: index < Math.round(btn.progress * 20) ? btn.tint : Theme.rule }
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: btn.beginHold()
                        onReleased: btn.cancelHold()
                        onCanceled: btn.cancelHold()
                    }
                }
            }
        }
    }
}
