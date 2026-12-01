import QtQuick
import qs.services
import qs.ui

Column {
    id: root
    spacing: 2
    Item {
        width: parent.width; height: 32
        Section { anchors { left: parent.left; right: sw.left; rightMargin: 8; verticalCenter: parent.verticalCenter } title: "keep screen awake"; note: Caffeine.status }
        Key { id: sw; anchors.right: parent.right; text: Caffeine.on ? "On" : "Off"; active: Caffeine.on; onClicked: Caffeine.toggle() }
    }
    Repeater {
        model: [
            { label: "30 minutes", value: "30" }, { label: "1 hour", value: "60" },
            { label: "3 hours", value: "180" }, { label: "6 hours", value: "360" },
            { label: "Until turned off", value: "inf" }
        ]
        delegate: Row2 {
            required property var modelData
            width: root.width
            glyph: modelData.value === "inf" ? "󰛤" : "󰔛"
            title: modelData.label
            active: Caffeine.on && Caffeine.chosen === modelData.value
            status: active && Caffeine.end !== "inf" ? Caffeine.status : ""
            onClicked: Caffeine.start(modelData.value)
        }
    }
}
