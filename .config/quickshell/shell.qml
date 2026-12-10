//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.services
import qs.bar
import qs.ui
import qs.panels
import qs.overlays

ShellRoot {
    Variants {
        id: bars
        model: Quickshell.screens
        MeridianBar {}
    }

    // drifting sand behind windows
    Variants {
        id: storms
        model: Quickshell.screens
        Sandstorm {}
    }

    // login title card
    Variants {
        id: intros
        model: Quickshell.screens
        DuneIntro {}
    }

    // power menu (hold-to-confirm): `qs ipc call power toggle`
    Variants {
        id: powers
        model: Quickshell.screens
        PowerMenu {}
    }
    IpcHandler {
        target: "power"
        function toggle(): void {
            const name = Hyprland.focusedMonitor?.name;
            for (const p of powers.instances)
                if (p.screen.name === name) p.toggle();
        }
    }

    // `qs ipc call intro play` — title card + horn
    IpcHandler {
        target: "intro"
        function play(): void {
            for (const i of intros.instances) i.play();
        }
    }

    // `qs ipc call sand toggle` / `sand gust`
    IpcHandler {
        target: "sand"
        function toggle(): void { for (const s of storms.instances) s.enabled = !s.enabled; }
        function enable(): void { for (const s of storms.instances) s.enabled = true; }
        function disable(): void { for (const s of storms.instances) s.enabled = false; }
        function gust(): void {
            for (const s of storms.instances) { s.gust = true; }
            gustEnd.restart();
        }
    }
    Timer { id: gustEnd; interval: 4500; onTriggered: { for (const s of storms.instances) s.gust = false; } }

    // find-the-cursor rings: `qs ipc call locator ping <x> <y>`
    Variants {
        id: locators
        model: Quickshell.screens
        Locator {}
    }
    IpcHandler {
        target: "locator"
        function ping(x: int, y: int): void { for (const l of locators.instances) l.ping(x, y); }
    }

    // volume / brightness toast: `qs ipc call osd volume|brightness`
    Variants {
        id: osds
        model: Quickshell.screens
        Osd {}
    }
    IpcHandler {
        target: "osd"
        function volume(): void { _show("volume"); }
        function brightness(): void { Brightness.refresh(); _show("brightness"); }
        function mic(): void { _show("mic"); }
        function _show(kind: string): void {
            const mon = Hyprland.focusedMonitor?.name;
            for (const o of osds.instances)
                if (o.screen.name === mon) o.show(kind);
        }
    }

    // external display mode / position / scale (SUPER+CTRL+P, auto on hotplug):
    // `qs ipc call displays toggle|open|close`
    Variants {
        id: displays
        model: Quickshell.screens
        Displays {}
    }
    IpcHandler {
        target: "displays"
        function toggle(): void { _focused()?.toggle(); }
        function open(): void { _focused()?.open(); }
        function close(): void { for (const d of displays.instances) d.close(); }
        function _focused(): var {
            const mon = Hyprland.focusedMonitor?.name;
            return displays.instances.find(d => d.screen.name === mon) ?? null;
        }
    }

    // centre space: grows out of the bar above the clock
    Variants {
        model: Quickshell.screens
        CentreSpace {}
    }
    // `qs ipc call centre toggle`
    IpcHandler {
        target: "centre"
        function toggle(): void { Island.toggle(); }
    }

    // drop shelf: `qs ipc call shelf add /path/to/file`
    IpcHandler {
        target: "shelf"
        function add(path: string): void { Shelf.addPath(path); }
    }

    // window dock for floating-only workspaces (SUPER+SPACE)
    Variants {
        model: Quickshell.screens
        FloatDock {}
    }

    // Stage Manager strip (SUPER+CTRL+SPACE, conf/stage.lua)
    Variants {
        model: Quickshell.screens
        StageStrip {}
    }

    Variants {
        id: toasts
        model: Quickshell.screens
        NotificationToasts {}
    }

    // transient confirmation toasts: `qs ipc call toast post <icon> <title> <body>`
    // (shell scripts: ~/.config/hypr/scripts/toast)
    Variants {
        model: Quickshell.screens
        ToastHost {}
    }
    IpcHandler {
        target: "toast"
        function post(icon: string, title: string, body: string): void { Toast.show(icon, title, body); }
    }

    // ── panels: one instance each, created on the focused monitor, destroyed after closing ──
    PanelHost { name: "console"; Console {} }
    PanelHost { name: "dispatches"; Dispatches {} }
    PanelHost { name: "observatory"; Observatory {} }
    PanelHost { name: "almanac"; Almanac {} }
    PanelHost { name: "oracle"; Oracle {} }
    PanelHost { name: "cartograph"; Cartograph {} }
    // `qs ipc call panels toggle <oracle|console|dispatches|almanac|observatory|cartograph>`
    // `qs ipc call panels open oracle "=2^10"` opens with a query
    IpcHandler {
        target: "panels"
        function toggle(name: string): void { Panels.toggle(name); }
        function open(name: string, page: string): void { Panels.open(name, page); }
        function close(): void { Panels.close(); }
    }
    IpcHandler {
        target: "startmenu"          // Super key
        function toggle(): void { Panels.toggle("oracle"); }
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { Panels.toggle("oracle", "clips"); }
    }
    // clipboard archive starts recording with the shell, not on first use
    readonly property int clips: Clipboard.entries.length
    IpcHandler {
        target: "controlcenter"      // kept for existing keybinds
        function toggle(): void { Panels.toggle("console"); }
    }

    IpcHandler {
        target: "daypanel"           // kept for compatibility
        function toggle(): void { Panels.toggle("almanac"); }
    }
}
