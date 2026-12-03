-- Everything launched on hyprland.start.

local p = require("conf.programs")
local scripts       = p.scripts

hl.on("hyprland.start", function()
    -- Unlock KWallet with the login password (needs pam_kwallet5 in /etc/pam.d/greetd)
    hl.exec_cmd("/usr/lib/pam_kwallet_init")

    -- Wallpaper daemon (Colorful Modern Art Wallpaper)
    hl.exec_cmd("hyprpaper")

    -- Quickshell Dune shell (~/.config/quickshell)
    hl.exec_cmd("qs")
end)

-- Idle: lock/dim/suspend (hypridle.conf), and fix slow app launches via env import
hl.on("hyprland.start", function()
    hl.exec_cmd(
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME XDG_MENU_PREFIX")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    hl.exec_cmd("hypridle")
end)

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd(scripts .. "/powermode watch") -- 48Hz + no blur/sand on battery, full eye-candy on AC
end)
