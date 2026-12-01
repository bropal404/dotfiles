import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.ui

// MERIDIAN — the instrument rail along the bottom edge.
//   sigil · caravan (workspaces + apps)   |   chronometer   |   tray · annunciator
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { left: true; right: true; bottom: true }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "qs-bar"

    readonly property string screenName: modelData.name
    Component.onCompleted: Panels.registerBar(screenName, bar)
    Component.onDestruction: Panels.unregisterBar(screenName, bar)

    function mine(name) { return Panels.current === name && Panels.screens[name] === screenName; }
    function summon(name, page) { Panels.toggle(name, page); }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.night, 0.88)
        Rectangle { width: parent.width; height: 1; color: Theme.rule }
        // meridian marks: where the centre instrument sits
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                x: parent.width / 2 + modelData * (chrono.width / 2 + 6)
                width: 1; height: 8; color: Theme.brass
            }
        }
    }

    readonly property real sideWidth: (width - chrono.width) / 2 - 20

    Sigil { id: sigil; x: 4; height: bar.height; lit: bar.mine("oracle"); onActivated: bar.summon("oracle") }
    Item {
        anchors { left: sigil.right; leftMargin: 4 }
        width: Math.min(caravan.implicitWidth, bar.sideWidth - sigil.width - 8)
        height: bar.height
        clip: caravan.implicitWidth > width
        Caravan { id: caravan; width: implicitWidth; height: parent.height; screenName: bar.screenName; barWindow: bar }
    }

    Chronometer {
        id: chrono
        screenName: bar.screenName
        anchors.horizontalCenter: parent.horizontalCenter
        height: bar.height
        compact: bar.width < 1100
        lit: bar.mine("almanac")
        onActivated: bar.summon("almanac")
    }

    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 12
        Tray { id: tray; barWindow: bar; anchors.verticalCenter: parent.verticalCenter }
        Annunciator {
            id: annunciator
            anchors.verticalCenter: parent.verticalCenter
            panelOpen: bar.mine("console")
            bellOpen: bar.mine("dispatches")
            onPanel: bar.summon("console")
            onNotifications: bar.summon("dispatches")
        }
    }
}
