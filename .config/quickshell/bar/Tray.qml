import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import qs.services

Row {
    id: tray
    required property var barWindow
    spacing: 10
    visible: SystemTray.items.values.length > 0
    Repeater {
        model: SystemTray.items
        delegate: IconImage {
            id: icon
            required property var modelData
            implicitSize: 15
            opacity: m.containsMouse ? 1 : 0.7
            source: modelData.icon
            MouseArea {
                id: m
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const p = icon.mapToItem(null, 0, 0);
                    if (mouse.button === Qt.MiddleButton) icon.modelData.secondaryActivate();
                    else if (mouse.button === Qt.RightButton || icon.modelData.onlyMenu) {
                        if (icon.modelData.hasMenu) icon.modelData.display(tray.barWindow, p.x, p.y);
                    } else icon.modelData.activate();
                }
                onWheel: w => icon.modelData.scroll(w.angleDelta.y, false)
            }
        }
    }
}
