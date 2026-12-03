-- Monitor rules.

-- Primary/Internal Laptop Display (eDP-1 placed at bottom/auto)
hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
    vrr      = 1, -- adaptive sync on the 120Hz panel (2 = fullscreen only, if you see flicker)
})

-- External monitor positioned on TOP of laptop screen
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "preferred",
    position = "auto-up",
    scale    = "1",
})

hl.monitor({
    output   = "DP-1",
    mode     = "preferred",
    position = "auto-up",
    scale    = "auto",
})

hl.monitor({
    output   = "DP-2",
    mode     = "preferred",
    position = "auto-up",
    scale    = "auto",
})

-- Generic fallback for any other external display (always placed on top)
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto-up",
    scale    = "auto",
})
