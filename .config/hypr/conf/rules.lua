-- Layer rules (shell blur / no_anim) and window rules. Global: OPACITY_RULES (scripts/powermode).

----------------------------------
---- BLURRY SHELL LAYER RULES ----
----------------------------------

-- Quickshell UI frosted blur layer rules
hl.layer_rule({ name = "qs-bar-blur", match = { namespace = "^qs-bar$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "qs-oracle-blur", match = { namespace = "^qs-oracle$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ name = "qs-console-blur", match = { namespace = "^qs-console$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ name = "qs-dispatches-blur", match = { namespace = "^qs-dispatches$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ name = "qs-almanac-blur", match = { namespace = "^qs-almanac$" }, blur = true, ignore_alpha = 0, no_anim = true })
-- the clock popup animates itself; a compositor slide would show it sinking behind the almanac
hl.layer_rule({ name = "qs-centre-noanim", match = { namespace = "^qs-centre$" }, no_anim = true })
-- opaque bodies, no blur (their graphs redraw every second); they animate themselves
hl.layer_rule({ name = "qs-instruments-noanim", match = { namespace = "^qs-(observatory|cartograph)$" }, no_anim = true })
hl.layer_rule({ name = "qs-osd-blur", match = { namespace = "^qs-osd$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "qs-displays-blur", match = { namespace = "^qs-displays$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "qs-toast-blur", match = { namespace = "^qs-toast$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "qs-stage-blur", match = { namespace = "^qs-stage$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ name = "qs-dock-blur", match = { namespace = "^qs-dock$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ name = "qs-notifications-blur", match = { namespace = "^qs-notifications$" }, blur = true, ignore_alpha = 0 })

-- App Finder & Power Dialog blur
hl.layer_rule({ name = "rofi-blur", match = { namespace = "^rofi$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "wofi-blur", match = { namespace = "^wofi$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ name = "wlogout-blur", match = { namespace = "^wlogout$" }, blur = true, ignore_alpha = 0 })
-- slurp (screenshot area picker): its dim overlay must vanish instantly, or grim captures it mid-fade
hl.layer_rule({ name = "slurp-noanim", match = { namespace = "^selection$" }, no_anim = true })
hl.layer_rule({ name = "notifs-blur", match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0 })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Glassy Translucency for Core Applications
OPACITY_RULES = {} -- global: toggled by scripts/powermode (opaque windows when blur is off)
OPACITY_RULES[#OPACITY_RULES + 1] = hl.window_rule({
    name    = "kitty-opacity",
    match   = { class = "^(kitty|Alacritty)$" },
    opacity = 0.88,
})

OPACITY_RULES[#OPACITY_RULES + 1] = hl.window_rule({
    name    = "dolphin-opacity",
    match   = { class = "^(org.kde.dolphin|dolphin)$" },
    opacity = 0.90,
})

-- Suppress maximize requests
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix XWayland dragging
hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Pavucontrol Floating
hl.window_rule({
    name  = "pavucontrol-float",
    match = { class = "pavucontrol|org.pulseaudio.pavucontrol" },
    float = true,
    size  = "720 520",
})

-- Window rules from old config
hl.window_rule({
    name = "float-utils",
    match = { class = "^(blueman-manager|CachyOSHello|zenity|org.kde.polkit-kde-authentication-agent-1|hyprpolkitagent|vlc)$" },
    float = true
})
hl.window_rule({
    name = "float-portals",
    match = { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|xdg-desktop-portal-hyprland)$" },
    float = true
})
hl.window_rule({
    name = "float-file-dialogs",
    match = { class = "^$", title = "^(Save File|Open File)$" },
    float = true
})
hl.window_rule({
    name = "pip-float",
    match = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float = true,
    pin = true,
    no_dim = true
})
hl.window_rule({
    name = "htop-float",
    match = { class = "^htop-float$" },
    float = true,
    center = true,
    size = "1200 800"
})
hl.window_rule({
    name = "no-dim-media",
    match = { class = "^(firefox|librewolf|zen|chromium|google-chrome|vlc|mpv|imv)$" },
    no_dim = true
})
OPACITY_RULES[#OPACITY_RULES + 1] = hl.window_rule({
    name = "editor-opacity",
    match = { class = "^(dev.zed.Zed|code)$" },
    opacity = 0.92
})

-- Intro and sand layers: no blur, no layer animation (they animate themselves)
hl.layer_rule({ name = "qs-intro-noanim", match = { namespace = "^qs-(intro|sandstorm)$" }, no_anim = true })

