import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.ui

// The orrery rail: an icons-only dock on the left edge, shown while the monitor's workspace is floating-only.
// Lists that workspace's windows; click to focus + raise, scroll to cycle, middle click to close.
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    // looked up by name: monitorFor() inside a binding re-enters itself (binding loop)
    readonly property var workspace: Hyprland.monitors.values.find(m => m.name === screen?.name)?.activeWorkspace ?? null
    readonly property bool floating: workspace !== null && FloatState.workspaces.includes(workspace.id)
    // stable order (by address) so icons don't jump around when focus changes
    readonly property var windows: !floating ? [] : Hyprland.toplevels.values
        .filter(t => t.workspace?.id === workspace.id)
        .sort((a, b) => a.address.localeCompare(b.address))
    readonly property bool wanted: floating && windows.length > 0

    // keeps the last list while sliding out, so the dock doesn't empty before it leaves
    property var shownWindows: []
    property var hovered: null
    onWindowsChanged: if (wanted) shownWindows = windows
    onWantedChanged: if (wanted) shownWindows = windows

    property real slide: wanted ? 1 : 0
    Behavior on slide { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }

    function focusWindow(t) {
        Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("0x' + t.address.replace(/^0x/, "") + '")']);
    }
    function recascade() {
        if (workspace) Quickshell.execDetached(["hyprctl", "eval", "Recascade(" + workspace.id + ")"]);
    }
    function tile() {
        if (workspace) Quickshell.execDetached(["hyprctl", "eval", "ToggleFloatWorkspace(false, " + workspace.id + ")"]);
    }
    function cycle(step) {
        const n = shownWindows.length;
        if (n === 0) return;
        const i = shownWindows.findIndex(t => t.activated);
        focusWindow(shownWindows[((i < 0 ? 0 : i + step) + n) % n]);
    }

    visible: slide > 0.01
    color: "transparent"
    anchors { left: true }          // no top/bottom anchor: vertically centred
    exclusiveZone: 0
    implicitWidth: 330              // room for the hover tag; input is masked to the rail
    implicitHeight: Math.max(1, column.implicitHeight + 16)
    mask: Region { item: card }

    WlrLayershell.namespace: "qs-dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: card
        width: 56
        height: parent.height
        x: 6 - (1 - dock.slide) * 64
        opacity: dock.slide
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.9); border.width: 1; border.color: Theme.rule }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: w => dock.cycle(w.angleDelta.y > 0 ? -1 : 1)
        }

        // focus tick travels between windows
        Rectangle {
            readonly property int at: dock.shownWindows.findIndex(t => t.activated)
            visible: at >= 0
            x: 2; width: 2; height: 22
            y: column.y + Math.max(0, at) * 50 + 11
            color: Theme.amber
            Behavior on y { enabled: Theme.motion; SpringAnimation { spring: Theme.springK; damping: Theme.springDamp; epsilon: 0.25 } }
        }

        Column {
            id: column
            anchors.centerIn: parent
            spacing: 6
            move: Transition { enabled: Theme.motion; NumberAnimation { properties: "y"; duration: Theme.durShort; easing.type: Easing.OutCubic } }

            Repeater {
                model: ScriptModel { values: dock.shownWindows }
                delegate: Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData.activated
                    readonly property string appId: modelData.wayland?.appId ?? ""
                    readonly property var desktop: appId ? DesktopEntries.heuristicLookup(appId) : null
                    width: 44; height: 44

                    // pop in, one after another
                    Component.onCompleted: if (Theme.motion) { scale = 0; pop.start(); }
                    SequentialAnimation {
                        id: pop
                        PauseAnimation { duration: 60 + entry.index * 45 }
                        NumberAnimation { target: entry; property: "scale"; to: 1; duration: Theme.durMedium; easing.type: Easing.OutBack }
                    }

                    Chamfer {
                        anchors.fill: parent; cut: 6
                        visible: entry.current || mouse.containsMouse
                        fill: entry.current ? Theme.graphite : Theme.slate
                        stroke: entry.current ? Theme.alpha(Theme.brass, 0.8) : Theme.rule
                    }
                    IconImage {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: mouse.pressed ? 1 : 0
                        implicitSize: 28
                        opacity: entry.current || mouse.containsMouse ? 1 : 0.7
                        source: Quickshell.iconPath(entry.desktop?.icon || entry.appId, "application-x-executable")
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onContainsMouseChanged: if (containsMouse) dock.hovered = entry; else if (dock.hovered === entry) dock.hovered = null
                        onClicked: m => {
                            if (m.button === Qt.MiddleButton) entry.modelData.wayland?.close();
                            else dock.focusWindow(entry.modelData);
                        }
                        onWheel: w => dock.cycle(w.angleDelta.y > 0 ? -1 : 1)
                    }
                }
            }

            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 28; height: 1; color: Theme.rule }

            // fan the windows out again
            Item {
                width: 44; height: 44
                Chamfer { anchors.fill: parent; cut: 6; visible: cascadeMouse.containsMouse; fill: Theme.slate; stroke: Theme.amber }
                Sign { anchors.centerIn: parent; anchors.verticalCenterOffset: cascadeMouse.pressed ? 1 : 0; kind: "cascade"; size: 20; color: cascadeMouse.containsMouse ? Theme.amber : Theme.limestone }
                MouseArea {
                    id: cascadeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dock.recascade()
                }
            }

            // back to tiling
            Item {
                width: 44; height: 44
                Chamfer { anchors.fill: parent; cut: 6; visible: tileMouse.containsMouse; fill: Theme.slate; stroke: Theme.amber }
                Sign { anchors.centerIn: parent; anchors.verticalCenterOffset: tileMouse.pressed ? 1 : 0; kind: "grid"; size: 20; color: tileMouse.containsMouse ? Theme.amber : Theme.limestone }
                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dock.tile()
                }
            }
        }
    }

    // window title beside the hovered icon
    Item {
        visible: dock.hovered !== null && dock.wanted
        x: 70
        y: dock.hovered ? Math.max(0, Math.min(dock.height - height, column.y + dock.hovered.y + 9)) : 0
        width: Math.min(250, tag.implicitWidth + 20); height: 26
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.night, 0.95); border.width: 1; border.color: Theme.rule }
        Label { id: tag; x: 10; width: Math.min(implicitWidth, 230); height: parent.height; color: Theme.ivory; font.pixelSize: 11; textFormat: Text.PlainText; text: dock.hovered?.modelData.title ?? "" }
    }
}
