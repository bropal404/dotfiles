import Quickshell
import QtQuick
import qs.services

// Creates its panel window only while the panel is alive (see Panels). Usage in shell.qml:
//   PanelHost { name: "console"; Console {} }
LazyLoader {
    required property string name
    active: Panels.alive.includes(name)
}
