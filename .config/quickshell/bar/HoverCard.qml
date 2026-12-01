import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.ui

// What's under the cursor in the Caravan: the app's windows, and what you can do with one.
PopupWindow {
    id: card
    required property var anchorWindow
    required property real anchorX
    required property var caravan
    required property int ws
    required property string app
    signal entered()
    signal exited()
    signal done()

    property int sel: 0
    property bool moving: false
    readonly property var group: caravan.winsOf(ws, app)
    readonly property var win: group[Math.min(sel, group.length - 1)] ?? null
    readonly property var desktop: DesktopEntries.heuristicLookup(app)

    anchor.window: anchorWindow
    anchor.rect.x: Math.max(6, Math.min(anchorX - implicitWidth / 2, anchorWindow.width - implicitWidth - 6))
    anchor.rect.y: -implicitHeight - 6
    implicitWidth: 300
    implicitHeight: col.implicitHeight + 24
    color: "transparent"
    visible: true

    function dsp(expr) { Hyprland.dispatch(expr); }

    Item {
        anchors.fill: parent
        HoverHandler { onHoveredChanged: hovered ? card.entered() : card.exited() }
        Rectangle { anchors.fill: parent; color: Theme.night; border.width: 1; border.color: Theme.rule }

        Column {
            id: col
            x: 12; y: 12
            width: parent.width - 24
            spacing: 8

            Row {
                spacing: 10
                IconImage { implicitSize: 24; source: Quickshell.iconPath(card.desktop?.icon || card.app, "application-x-executable") }
                Column {
                    width: col.width - 34
                    Label { width: parent.width; role: "title"; text: card.desktop?.name || card.app }
                    Label {
                        width: parent.width; role: "tag"
                        text: "ws " + card.ws
                            + (card.win?.lastIpcObject?.pid ? " · pid " + card.win.lastIpcObject.pid : "")
                            + (card.win?.lastIpcObject?.floating !== undefined ? (card.win.lastIpcObject.floating ? " · floating" : " · tiled") : "")
                    }
                }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.rule }

            Column {
                width: parent.width
                Repeater {
                    model: card.group
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        width: parent.width; height: 24
                        color: card.sel === index && card.group.length > 1 ? Theme.graphite : rm.containsMouse ? Theme.slate : "transparent"
                        Rectangle { visible: row.modelData === card.caravan.activeWin; width: 2; height: 12; anchors.verticalCenter: parent.verticalCenter; color: Theme.amber }
                        Label { anchors { fill: parent; leftMargin: 8; rightMargin: 6 } text: row.modelData.title || card.app; font.pixelSize: 11 }
                        MouseArea {
                            id: rm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: card.sel = row.index
                            onClicked: {
                                Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("' + card.caravan.addr(row.modelData) + '")']);
                                card.done();
                            }
                        }
                    }
                }
            }

            Row {
                visible: !card.moving
                spacing: 6
                Key { text: "Focus"; onClicked: { if (card.win) Quickshell.execDetached(["hyprctl", "eval", 'FloatFocus("' + card.caravan.addr(card.win) + '")']); card.done(); } }
                Key { text: "Move"; onClicked: card.moving = true }
                Key {
                    text: card.win?.lastIpcObject?.floating ? "Tile" : "Float"
                    onClicked: { if (card.win) card.dsp('hl.dsp.window.float({ action = "toggle", window = "address:' + card.caravan.addr(card.win) + '" })'); card.done(); }
                }
                Key { text: "Close"; danger: true; onClicked: { card.win?.wayland?.close(); card.done(); } }
            }
            Row {
                visible: card.moving
                spacing: 4
                Label { role: "tag"; text: "to"; height: 28 }
                Repeater {
                    model: [1, 2, 3, 4, 5, 6]
                    Key {
                        required property int modelData
                        text: modelData
                        active: modelData === card.ws
                        onClicked: {
                            if (card.win && modelData !== card.ws)
                                card.dsp('hl.dsp.window.move({ workspace = ' + modelData + ', follow = false, window = "address:' + card.caravan.addr(card.win) + '" })');
                            card.done();
                        }
                    }
                }
            }
        }
    }
}
