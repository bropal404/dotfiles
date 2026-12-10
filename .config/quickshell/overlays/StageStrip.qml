import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.ui

// Stage Manager strip (conf/stage.lua): the waiting stages of a Stage Manager workspace, as window
// snapshots on the left edge. Click = bring that stage on stage, right click = add its windows to
// the current stage, middle click = close them. Snapshots are taken once (live captures every
// frame and heats the iGPU) and refreshed on hover.
PanelWindow {
    id: strip
    required property var modelData
    screen: modelData

    readonly property var workspace: Hyprland.monitors.values.find(m => m.name === screen?.name)?.activeWorkspace ?? null
    readonly property bool staged: workspace !== null && StageState.workspaces.includes(workspace.id)
    readonly property var waiting: staged ? (StageState.stages[workspace.id] ?? []).slice(1, 7) : []
    readonly property bool wanted: staged && waiting.length > 0

    // keeps the last list while sliding out
    property var shown: []
    onWaitingChanged: if (wanted) shown = waiting
    onWantedChanged: if (wanted) shown = waiting

    property real slide: wanted ? 1 : 0
    Behavior on slide { enabled: Theme.motion; NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }

    function norm(a) { return String(a).replace(/^0x/, ""); }
    function toplevel(addr) { return Hyprland.toplevels.values.find(t => norm(t.address) === norm(addr)) ?? null; }
    function call(fn, index) {
        if (workspace) Quickshell.execDetached(["hyprctl", "eval", fn + "(" + workspace.id + ", " + (index + 2) + ")"]);
    }

    visible: slide > 0.01
    color: "transparent"
    anchors { left: true }
    exclusiveZone: 0
    implicitWidth: 200
    implicitHeight: Math.max(1, column.implicitHeight + 24)
    mask: Region { item: column }

    WlrLayershell.namespace: "qs-stage"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: column
        x: 16 - (1 - strip.slide) * 200
        anchors.verticalCenter: parent.verticalCenter
        opacity: strip.slide
        spacing: 14
        move: Transition { enabled: Theme.motion; NumberAnimation { properties: "y"; duration: Theme.durMedium; easing.type: Easing.OutCubic } }

        Repeater {
            model: ScriptModel { values: strip.shown.map(s => s.join(",")) }
            delegate: Item {
                id: card
                required property string modelData
                required property int index
                readonly property var windows: modelData.split(",").map(a => strip.toplevel(a)).filter(t => t)
                readonly property var lead: windows.length ? windows[windows.length - 1] : null
                readonly property string appId: lead?.wayland?.appId ?? ""
                readonly property var desktop: appId ? DesktopEntries.heuristicLookup(appId) : null
                signal refresh()

                width: 168; height: 122
                scale: mouse.containsMouse ? 1.06 : 1
                Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: Theme.durShort; easing.type: Easing.OutCubic } }

                // fly in, one after another
                Component.onCompleted: if (Theme.motion) { opacity = 0; pop.start(); }
                SequentialAnimation {
                    id: pop
                    PauseAnimation { duration: 40 + card.index * 40 }
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: Theme.durMedium; easing.type: Easing.OutCubic }
                }

                // up to three snapshots, fanned back to front (last focused in front)
                Repeater {
                    model: card.windows.slice(-3)
                    delegate: Item {
                        id: shot
                        required property var modelData
                        required property int index
                        readonly property int depth: Math.min(card.windows.length, 3) - 1 - index
                        readonly property real ar: view.hasContent && view.sourceSize.height > 0
                            ? view.sourceSize.width / view.sourceSize.height : 1.6
                        readonly property real bw: 150 - depth * 14
                        readonly property real bh: 94 - depth * 10
                        width: Math.min(bw, bh * ar); height: width / ar
                        x: 6 + depth * 12 + (bw - width) / 2
                        y: 4 + (2 - depth) * 4 + (bh - height) / 2
                        z: -depth
                        opacity: 1 - depth * 0.2

                        Rectangle { anchors.fill: parent; anchors.margins: -1; color: Theme.night; border.width: 1; border.color: mouse.containsMouse && shot.depth === 0 ? Theme.amber : Theme.rule }
                        ScreencopyView {
                            id: view
                            anchors.fill: parent
                            captureSource: shot.modelData?.wayland ?? null
                            live: false
                            Connections { target: card; function onRefresh() { view.captureFrame(); } }
                        }
                    }
                }

                IconImage {
                    x: 0; y: 74
                    implicitSize: 30
                    source: Quickshell.iconPath(card.desktop?.icon || card.appId, "application-x-executable")
                }
                Rectangle {
                    visible: card.windows.length > 1
                    x: 24; y: 70; width: 16; height: 16; radius: 8
                    color: Theme.amber
                    Label { anchors.centerIn: parent; color: Theme.night; font.pixelSize: 9; text: card.windows.length }
                }
                Label {
                    x: 36; y: 104; width: 130
                    elide: Text.ElideRight
                    color: mouse.containsMouse ? Theme.ivory : Theme.limestone
                    font.pixelSize: 10
                    textFormat: Text.PlainText
                    text: card.desktop?.name || card.lead?.title || card.appId
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onContainsMouseChanged: if (containsMouse) card.refresh()
                    onClicked: m => {
                        if (m.button === Qt.MiddleButton) card.windows.forEach(t => t.wayland?.close());
                        else if (m.button === Qt.RightButton || (m.modifiers & Qt.ShiftModifier)) strip.call("StageAdd", card.index);
                        else strip.call("StageSwitch", card.index);
                    }
                }
            }
        }
    }
}
