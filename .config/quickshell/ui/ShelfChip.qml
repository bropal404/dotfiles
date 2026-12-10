import QtQuick
import qs.services
import qs.ui

// One thing on the drop shelf: drag it out (copy only), click to open, ✕ to take it off.
Rectangle {
    id: chip
    required property string url
    required property string name
    readonly property bool local: url.startsWith("file:")
    readonly property bool picture: local && /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(url)

    width: 98; height: 70
    color: hover.hovered ? Theme.graphite : Theme.slate

    Image {
        id: preview
        visible: chip.picture && status === Image.Ready
        x: 4; y: 4; width: parent.width - 8; height: 46
        source: chip.picture ? chip.url : ""
        sourceSize.width: 196
        fillMode: Image.PreserveAspectCrop; asynchronous: true; clip: true
    }
    Glyph {
        visible: !preview.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: 15; size: 22; color: Theme.limestone
        text: chip.local ? "󰈔" : "󰌷"
    }
    Label {
        x: 4; width: parent.width - 8; anchors { bottom: parent.bottom; bottomMargin: 3 }
        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle
        font.pixelSize: 10; textFormat: Text.PlainText; text: chip.name
    }

    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction
    Drag.proposedAction: Qt.CopyAction
    // files: a uri-list (what file managers send; browsers turn it into an upload). Links: also plain
    // text, which is what a chat box (WhatsApp Web) takes as a drop; uri-list alone it ignores
    Drag.mimeData: chip.local ? ({ "text/uri-list": chip.url + "\r\n" })
                              : ({ "text/uri-list": chip.url + "\r\n", "text/plain": chip.url, "text/x-moz-url": chip.url })
    Drag.onDragFinished: { chip.Drag.active = false; Island.dragDone(); }
    Component.onDestruction: if (Drag.active) Island.dragDone()

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: Shelf.open(chip.url) }
    DragHandler {
        target: null
        onActiveChanged: if (active) chip.grabToImage(r => {
            chip.Drag.imageSource = r.url;
            Island.dragging = true;
            chip.Drag.active = true;
        })
    }

    Rectangle {
        visible: hover.hovered
        anchors { right: parent.right; top: parent.top }
        width: 18; height: 18
        color: Theme.night
        Glyph { anchors.centerIn: parent; text: "󰅖"; size: 11; color: x.containsMouse ? Theme.alarm : Theme.limestone }
        MouseArea { id: x; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.remove(chip.url) }
    }
}
