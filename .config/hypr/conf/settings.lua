-- Behaviour: dwindle/master/misc/layers options, input, scratchpad rule.

hl.config({
    dwindle = {
        preserve_split = true,
        smart_split    = false,
        smart_resizing = true,
    },
    -- Master layout (from old config): big master on the left, stack on the right.
    -- New windows join the stack (at the top) instead of taking over the master slot.
    master = {
        new_status = "slave",
        new_on_top = true,
        mfact      = 0.6,
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        background_color        = 0x0d0b0a,
    },
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})

-- Scratchpad (special:magic): windows sit inset from the edges (replaces the deprecated
-- dwindle/master special_scale_factor = 0.8)
hl.workspace_rule({ workspace = "special:magic", gaps_out = { top = 60, right = 110, bottom = 60, left = 110 } })

hl.config({
    input = {
        kb_layout    = "us",
        kb_variant   = "",
        kb_model     = "",
        kb_options   = "caps:hyper,shift:both_capslock", -- Caps Lock = Hyper (MOD3); both Shifts = Caps Lock
        kb_rules     = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad     = {
            natural_scroll = true,
        },
    },
})
