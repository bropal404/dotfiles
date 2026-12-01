import QtQuick
import qs.services
import qs.ui

// Storage as a geological core: used space is sediment piled from the bedrock up,
// open air above; one core per mounted filesystem, depth ruler on the first.
Plate {
    id: p
    readonly property var cores: Telemetry.sample?.mounts ?? []
    readonly property var main: cores[0] ?? null
    title: "Storage"
    note: main ? Fmt.bytes(main.free) + " free on " + main.path : ""
    readout: main ? Math.round(100 * main.used / (main.used + main.free)) + "%" : "—"
    readoutColor: main && main.used / (main.used + main.free) > 0.9 ? Theme.alarm : Theme.ivory

    Row {
        anchors.fill: parent
        spacing: 12
        // depth ruler
        Item {
            width: 30; height: parent.height - 14
            Repeater {
                model: 5
                Item {
                    required property int index
                    y: Math.round(index / 4 * (parent.height - 1))
                    Rectangle { x: 22; width: 8; height: 1; color: Theme.rule }
                    Label { anchors.verticalCenter: parent.top; role: "tag"; font.letterSpacing: 0; text: (100 - index * 25) + "" }
                }
            }
        }
        Repeater {
            model: p.cores.length
            Column {
                id: core
                required property int index
                readonly property var d: p.cores[index] ?? ({ total: 1, used: 0, free: 1, path: "" })
                readonly property real frac: d.used / Math.max(1, d.used + d.free)
                width: index === 0 ? 150 : 62
                spacing: 3
                Item {
                    width: parent.width; height: core.parent.height - 14
                    Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.rule }
                    Item {
                        id: soil
                        anchors.bottom: parent.bottom
                        width: parent.width; height: parent.height * core.frac; clip: true
                        // strata: bands of alternating density, darker toward bedrock
                        Repeater {
                            model: 5
                            Rectangle {
                                required property int index
                                readonly property var share: [0.14, 0.24, 0.18, 0.26, 0.18]
                                y: soil.height * share.slice(0, index).reduce((a, b) => a + b, 0)
                                width: soil.width; height: soil.height * share[index] + 1
                                color: Theme.alpha([Theme.amber, Theme.ember, Theme.brass, Theme.ember, Theme.brass][index], [0.8, 0.62, 0.72, 0.42, 0.45][index])
                                Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.night, 0.8) }
                                Repeater {
                                    model: index % 2 ? Math.min(8, Math.floor(parent.height / 5)) : 0
                                    Rectangle { required property int index; y: index * 5 + 4; x: index % 2 * 6; width: parent.width - 6; height: 1; color: Theme.alpha(Theme.night, 0.45) }
                                }
                            }
                        }
                    }
                    Rectangle { y: parent.height - soil.height - 1; width: parent.width + 4; x: -2; height: 1; color: Theme.ivory }
                    Label { visible: core.index === 0; x: 8; y: Math.max(3, parent.height - soil.height - 16); role: "data"; font.pixelSize: 10; text: Fmt.bytes(core.d.used) }
                }
                Label { width: parent.width; role: "tag"; font.letterSpacing: 0; text: core.d.path + " · " + Fmt.bytes(core.d.total) }
            }
        }
    }
}
