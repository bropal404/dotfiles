import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import QtQuick
import qs.services
import qs.ui
import qs.panels.pages

// CONSOLE — the quick panel: eight tiles, two sliders, transport; submenus behind the chevrons.
PanelFrame {
    id: win
    name: "console"
    edge: "bottom"
    anchors { right: true; bottom: true }
    margins { right: Theme.gap; bottom: Theme.gap }
    origin: "right"                               // where the morph between the two is pinned

    property string page: Panels.page
    Connections { target: Panels; function onPageChanged() { win.page = Panels.page; } }
    // the submenu stays loaded while it slides away
    property string shownPage: ""
    property real depth: page === "" ? 0 : 1      // 0 main … 1 submenu
    Behavior on depth { id: slide; enabled: false; NumberAnimation { duration: Theme.durShutter; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeDecel } }
    onPageChanged: { if (page !== "") shownPage = page; view.contentY = 0; }
    // the main page's height, measured while it is laid out: a hidden Column reports a shorter one,
    // which made every submenu open at a different (smaller) height
    property real mainH: 0
    readonly property real maxHeight: (screen?.height ?? 900) - Theme.barHeight - 2 * Theme.gap

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btOn: adapter?.enabled ?? false
    readonly property int btCount: Bluetooth.devices.values.filter(d => d.connected).length
    readonly property var titles: ({ "": "Console", wifi: "Wireless", bt: "Bluetooth", vpn: "Tunnels", caffeine: "Caffeine", audio: "Audio" })

    Component.onCompleted: { if (page !== "") shownPage = page; Qt.callLater(() => slide.enabled = Qt.binding(() => Theme.motion)); Brightness.watching = true; Caffeine.watching = true; refreshLater.start(); }
    // spawning the status probes mid-slide stutters the opening: run them once it has landed
    Timer { id: refreshLater; interval: Theme.durShutter + 60; onTriggered: { PowerMode.refresh(); NightLight.refresh(); Caffeine.refresh(); Brightness.refresh(); Net.refresh(); } }
    Component.onDestruction: { Brightness.watching = false; Caffeine.watching = false; }

    function run(cmd) { Panels.close(); Quickshell.execDetached(cmd); }

    Item {
        implicitWidth: 420
        // submenus keep the main page's height (long lists scroll), so the window never jumps
        implicitHeight: Math.min(win.maxHeight, head.height + (win.mainH || main.implicitHeight) + 32)

        Item {
            id: head
            x: 16; y: 10; width: parent.width - 32; height: 34
            Key { id: back; visible: win.page !== ""; anchors.verticalCenter: parent.verticalCenter; glyph: "󰁍"; onClicked: win.page = "" }
            Label { anchors { left: parent.left; leftMargin: back.visible ? 40 : 0; verticalCenter: parent.verticalCenter } role: "title"; text: win.titles[win.page] ?? "Console" }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Key { visible: win.page === ""; sign: "grid"; text: "Overview"; pop: true; popDelay: 0; onClicked: Panels.open("cartograph") }
                Key { visible: win.page === ""; sign: "gauge"; text: "Telemetry"; pop: true; popDelay: 30; onClicked: Panels.open("observatory") }
                Key { sign: "lock"; pop: true; popDelay: 60; onClicked: win.run([Quickshell.env("HOME") + "/.config/hypr/scripts/lock"]) }
                Key { sign: "power"; danger: true; pop: true; popDelay: 90; onClicked: win.run(["qs", "ipc", "call", "power", "toggle"]) }
            }
        }

        Flickable {
            id: view
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; topMargin: 8; bottomMargin: 14 }
            clip: true
            contentHeight: win.page === "" ? main.implicitHeight : sub.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Item {
                id: body
                width: parent.width
                height: view.contentHeight

                Column {
                    id: main
                    // always laid out (opacity 0 while a submenu is open) so its height stays current
                    onImplicitHeightChanged: { if (implicitHeight > 0) win.mainH = implicitHeight; }
                    Component.onCompleted: win.mainH = implicitHeight
                    enabled: win.page === ""
                    x: -win.depth * width / 3
                    opacity: Math.max(0, 1 - win.depth * 1.8)
                    width: parent.width
                    spacing: 12

                    Reveal {
                        order: 1; width: parent.width
                        Grid {
                            id: tiles
                            columns: 2; spacing: 8
                            readonly property real cell: (main.width - spacing) / 2
                            Tile {
                                width: tiles.cell; sign: "wifi"; name: "Wi-Fi"; paged: true
                                on: Net.wifiEnabled; level: Net.ssid ? Net.signal / 100 : 0
                                status: !Net.wifiEnabled ? "Off" : Net.ssid || "Not connected"
                                onToggled: Net.setWifi(!Net.wifiEnabled); onOpened: win.page = "wifi"
                            }
                            Tile {
                                width: tiles.cell; sign: "bt"; name: "Bluetooth"; paged: true
                                on: win.btOn; status: !win.btOn ? "Off" : win.btCount ? win.btCount + " connected" : "On"
                                onToggled: { if (win.adapter) { win.adapter.enabled = !win.adapter.enabled; Toast.state("󰂯", "Bluetooth", win.adapter.enabled); } }
                                onOpened: win.page = "bt"
                            }
                            Tile {
                                width: tiles.cell; sign: "vpn"; name: "VPN"; paged: true
                                on: Net.vpnActive; status: Net.vpns.find(v => v.active)?.name ?? (Net.defaultVpn ? "Off" : "None")
                                onToggled: { const v = Net.vpns.find(v => v.active) ?? Net.defaultVpn; if (v) Net.toggleVpn(v); else win.page = "vpn"; }
                                onOpened: win.page = "vpn"
                            }
                            Tile {
                                width: tiles.cell; sign: "mic"; name: "Microphone"; paged: true
                                on: Audio.hasMic && !Audio.micMuted; muted: Audio.micMuted
                                status: !Audio.hasMic ? "None" : Audio.micMuted ? "Muted" : "Live"
                                onToggled: Audio.toggleMicMute(); onOpened: win.page = "audio"
                            }
                            Tile {
                                width: tiles.cell; sign: "dnd"; name: "Quiet"
                                on: Notifs.dnd; status: Notifs.dnd ? "Do not disturb" : "Alerts on"
                                onToggled: { Notifs.dnd = !Notifs.dnd; Toast.state(Notifs.dnd ? "󰂛" : "󰂚", "Do Not Disturb", Notifs.dnd); }
                            }
                            Tile { width: tiles.cell; sign: "sun"; name: "Night light"; on: NightLight.on; status: NightLight.on ? "Warm" : "Off"; onToggled: NightLight.toggle() }
                            Tile {
                                width: tiles.cell; sign: "cup"; name: "Caffeine"; paged: true
                                on: Caffeine.on; status: Caffeine.on ? Caffeine.status : "Off"
                                onToggled: Caffeine.toggle(); onOpened: win.page = "caffeine"
                            }
                            Tile {
                                width: tiles.cell; sign: "bolt"; name: "Power mode"
                                on: PowerMode.override !== "auto"; status: PowerMode.override === "auto" ? "Auto · " + (PowerMode.saving ? "battery" : "AC") : PowerMode.override === "saver" ? "Saver" : "Performance"
                                onToggled: PowerMode.cycle()
                            }
                            Tile {
                                width: tiles.cell; sign: "display"; name: "Displays"
                                on: Quickshell.screens.length > 1
                                status: Quickshell.screens.length > 1 ? Quickshell.screens.length + " screens" : "Laptop only"
                                onToggled: win.run(["qs", "ipc", "call", "displays", "open"])
                            }
                            Tile {
                                // lock, but hold caffeine so the machine never idles to sleep (agents keep running)
                                readonly property string dur: !UPower.onBattery ? "∞" : Battery.level > 0.5 ? "1 h" : "30 min"
                                width: tiles.cell; glyph: "󰌾 󰐕 󰙴"; name: "Lock awake"
                                status: "Agents run · " + dur
                                onToggled: win.run([Quickshell.env("HOME") + "/.config/hypr/scripts/agentlock"])
                            }
                        }
                    }

                    Reveal {
                        order: 2; width: parent.width
                        Column {
                            width: main.width
                            spacing: 4
                            Fader {
                                width: parent.width; sign: "vol"; value: Audio.vol; muted: Audio.muted; paged: true
                                caption: Audio.sink?.description ?? "Output"
                                onMoved: v => Audio.setVol(v); onSignClicked: Audio.toggleMute(); onOpened: win.page = "audio"
                            }
                            Fader {
                                visible: Brightness.available
                                width: parent.width; sign: "sun"; value: Brightness.value; caption: "Brightness"; enterDelay: 70
                                onMoved: v => Brightness.set(v); onSignClicked: Brightness.set(Brightness.value > 0.5 ? 0.2 : 0.8)
                            }
                        }
                    }

                    Reveal { order: 3; width: parent.width; MediaDeck { width: main.width } }

                    Reveal {
                        order: 4; width: parent.width
                        visible: Battery.present
                        Item {
                            width: main.width; height: 18
                            readonly property var dev: Battery.device
                            function dur(s) { const m = Math.round(s / 60); return Math.floor(m / 60) + "h " + String(m % 60).padStart(2, "0") + "m"; }
                            Section {
                                anchors.fill: parent
                                title: "cell " + Math.round(Battery.level * 100) + "%"
                                note: (Math.abs(parent.dev?.changeRate ?? 0)).toFixed(1) + " W"
                                    + (Battery.charging ? (parent.dev?.timeToFull > 0 ? " · full in " + parent.dur(parent.dev.timeToFull) : " · charging")
                                       : parent.dev?.timeToEmpty > 0 ? " · " + parent.dur(parent.dev.timeToEmpty) + " left" : "")
                            }
                        }
                    }
                }

                Loader {
                    id: sub
                    width: parent.width
                    x: (1 - win.depth) * width / 3
                    opacity: Math.max(0, win.depth * 1.8 - 0.8)
                    enabled: win.page !== ""
                    active: win.page !== "" || win.depth > 0
                    visible: active
                    sourceComponent: win.shownPage === "wifi" ? wifi : win.shownPage === "bt" ? bt : win.shownPage === "vpn" ? vpn
                        : win.shownPage === "caffeine" ? caf : win.shownPage === "audio" ? audio : null
                    Component { id: wifi; WifiPage {} }
                    Component { id: bt; BluetoothPage {} }
                    Component { id: vpn; VpnPage {} }
                    Component { id: caf; CaffeinePage {} }
                    Component { id: audio; AudioPage {} }
                }
            }
        }
    }
}
