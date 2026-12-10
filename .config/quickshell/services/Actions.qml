pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Everything the Oracle can do besides launching apps.
Singleton {
    id: a
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"
    function run(cmd) { Quickshell.execDetached(cmd); }
    // after the palette has gone, so it is never in the shot
    function later(args) { run(["sh", "-c", "sleep 0.4; exec \"$@\"", "sh"].concat(args)); }
    readonly property var capture: [
        { name: "Screenshot area", glyph: "󰆞", keys: "capture region", run: () => later([scripts + "screenshot", "area"]) },
        { name: "Screenshot screen", glyph: "󰍹", keys: "capture full", run: () => later([scripts + "screenshot", "full"]) },
        { name: "Screenshot and annotate", glyph: "󰏫", keys: "capture edit", run: () => later([scripts + "screenshot", "edit"]) },
        { name: "Pick colour", glyph: "󰏘", keys: "color picker hex", run: () => later(["sh", "-c", "c=$(hyprpicker -a -f hex) && [ -n \"$c\" ] && \"$0\" Colour \"$c\" 󰏘", scripts + "toast"]) }
    ]
    readonly property var layouts: [
        { mode: "master", name: "Layout: Master", glyph: "󰕴", keys: "tile window", run: () => WinMode.set("master") },
        { mode: "dwindle", name: "Layout: Dwindle", glyph: "󰕰", keys: "tile window", run: () => WinMode.set("dwindle") },
        { mode: "scrolling", name: "Layout: Scrolling", glyph: "󰕭", keys: "tile window", run: () => WinMode.set("scrolling") },
        { mode: "float", name: "Layout: Float only", glyph: "󰖲", keys: "floating window", run: () => WinMode.set("float") },
        { mode: "stage", name: "Layout: Stage Manager", glyph: "󰍹", keys: "stage manager", run: () => WinMode.set("stage") }
    ]
    readonly property var all: layouts.concat(capture, [
        { name: "Cartograph: all windows", glyph: "󰕰", keys: "overview workspaces switcher map", panel: "cartograph" },
        { name: "Console", glyph: "󰒓", keys: "quick settings switches volume", panel: "console" },
        { name: "Observatory", glyph: "󰓅", keys: "system monitor cpu memory telemetry", panel: "observatory" },
        { name: "Almanac", glyph: "󰃭", keys: "calendar agenda events time", panel: "almanac" },
        { name: "Dispatches", glyph: "󰂚", keys: "notifications", panel: "dispatches" },
        { name: "Focus session: 25 minutes", glyph: "󰓾", keys: "pomodoro quiet", run: () => Focus.start(25) },
        { name: "Focus session: 50 minutes", glyph: "󰓾", keys: "pomodoro quiet deep", run: () => Focus.start(50) },
        { name: "Focus session: end", glyph: "󰓾", keys: "stop pomodoro", run: () => Focus.stop(false) },
        { name: "Toggle Do Not Disturb", glyph: "󰂛", keys: "quiet notifications", run: () => { Notifs.dnd = !Notifs.dnd; Toast.state("󰂛", "Do Not Disturb", Notifs.dnd); } },
        { name: "Toggle Night Light", glyph: "󰖔", keys: "warm blue light", run: () => NightLight.toggle() },
        { name: "Toggle Caffeine (1 hour)", glyph: "󰅶", keys: "awake idle", run: () => Caffeine.toggle() },
        { name: "Cycle power mode", glyph: "󰌪", keys: "saver performance battery", run: () => PowerMode.cycle() },
        { name: "Toggle Wi-Fi", glyph: "󰤨", keys: "network radio", run: () => Net.setWifi(!Net.wifiEnabled) },
        { name: "Toggle Bluetooth", glyph: "󰂯", keys: "radio", run: () => { const ad = Bluetooth.defaultAdapter; if (ad) { ad.enabled = !ad.enabled; Toast.state("󰂯", "Bluetooth", ad.enabled); } } },
        { name: "Mute microphone / unmute", glyph: "󰍭", keys: "mic audio", run: () => Audio.toggleMicMute() },
        { name: "Mute speakers / unmute", glyph: "󰝟", keys: "volume audio", run: () => Audio.toggleMute() },
        { name: "Sandstorm on / off", glyph: "󰖝", keys: "sand wallpaper", run: () => run(["qs", "ipc", "call", "sand", "toggle"]) },
        { name: "Clear clipboard archive", glyph: "󰆴", keys: "history delete", run: () => Clipboard.clear() },
        { name: "Audio mixer", glyph: "󰕾", keys: "pavucontrol", run: () => run(["pavucontrol"]) },
        { name: "Lock screen", glyph: "󰌾", keys: "session", run: () => run([scripts + "lock"]) },
        { name: "Suspend", glyph: "󰒲", keys: "sleep session", run: () => run(["systemctl", "suspend"]) },
        { name: "Power menu", glyph: "󰐥", keys: "shutdown reboot restart logout", run: () => run(["qs", "ipc", "call", "power", "toggle"]) }
    ])
}
