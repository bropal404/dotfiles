-- Look (DUNE): gaps, borders, decoration, blur, animation curves, group tab bar.

-----------------------
---- LOOK AND FEEL ----  DUNE: Arrakis at dusk
-----------------------
-- Palette (also used by Quickshell, hyprlock, kitty, rofi, wlogout):
--   night sky #161924   charcoal #1f1917   deep #0d0b0a
--   spice     #d98a4e   sand     #a96033   dune  #56331d
--   pale sand #eac5b2   ibad blue #8ec9ff (Fremen eyes, used sparingly)

hl.config({
    general = {
        gaps_in          = 3,
        gaps_out         = 6,

        border_size      = 1,

        -- Thin "eclipse flare" border: pale light fading into spice and dusk.
        -- The angle slowly rotates (borderangle loop below) like light moving over dunes.
        col              = {
            active_border   = { colors = { "rgba(eac5b2ee)", "rgba(d98a4ecc)", "rgba(56331d55)", "rgba(d98a4ecc)" }, angle = 30 },
            inactive_border = "rgba(1f191766)",
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "master", -- master | dwindle  (Super+Ctrl+D / Super+Ctrl+Shift+D to switch)
    },

    decoration = {
        -- Brutalist, near-square corners like Arrakeen architecture
        rounding         = 3,
        rounding_power   = 2,

        active_opacity   = 0.95,
        inactive_opacity = 0.86,
        dim_inactive     = true,
        dim_strength     = 0.12,
        dim_special      = 0.45,

        -- Long, low, warm shadow — like the sun setting behind a dune crest
        shadow           = {
            enabled        = true,
            range          = 34,
            render_power   = 3,
            offset         = { 0, 10 },
            color          = "rgba(0a0604b0)",
            color_inactive = "rgba(0a060450)",
        },

        -- Hazy sandstorm glass: warm, desaturated, gritty
        blur             = {
            enabled           = true,
            size              = 9,
            passes            = 3,
            vibrancy          = 0.12,
            vibrancy_darkness = 0.30,
            noise             = 0.045, -- sand grain
            contrast          = 0.95,
            brightness        = 0.78,
            new_optimizations = true,
            ignore_opacity    = true,
            xray              = true, -- false re-blurs stacked windows every frame: ~55 W iGPU, 98 °C
            popups            = true,

            -- Cursor stirs ripples through blurred glass (custom build feature): slow, heavy, like sand
            water             = {
                strength = 14,
                radius   = 28,
                speed    = 0.45,
                duration = 6,
                damping  = 0.965,
            },
        },

        -- Wobble (jelly windows while dragging) is off
        wobble           = { enabled = false },
    },

    animations = {
        enabled = true,
    },
})

-- Motion language: light and continuous, like macOS. Things travel on springs and fade softly.
-- Things that travel ride springs (speed is ignored for those, the spring sets
-- the timing); things that only fade use short soft beziers.
hl.curve("smooth", { type = "spring", mass = 1, stiffness = 195, dampening = 28 })   -- no overshoot: workspaces, panels
hl.curve("glide", { type = "spring", mass = 1, stiffness = 210, dampening = 29 })   -- slow, no overshoot: cascade rotation (float.lua)
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 195, dampening = 24 })   -- a hint of overshoot: windows
hl.curve("sheet", { type = "bezier", points = { { 0.32, 0.72 }, { 0, 1 } } })        -- iOS sheet: quick start, long settle
hl.curve("ease", { type = "bezier", points = { { 0.25, 0.1 }, { 0.25, 1 } } })       -- Core Animation default
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 4, bezier = "sheet" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "ease" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 100, bezier = "linear", style = "loop" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "snappy", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.5, bezier = "sheet", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "snappy" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2.5, bezier = "ease" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2, bezier = "ease" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, spring = "smooth", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 3, bezier = "sheet", style = "slide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, spring = "smooth", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 5, spring = "smooth", style = "slidevert" })

-- Tab bar in the Dune style: square slabs, the lit tab in ochre, small wide Michroma titles
hl.config({
    group = {
        col = {
            border_active          = { colors = { "rgba(eac5b2ee)", "rgba(d98a4ecc)", "rgba(56331d55)", "rgba(d98a4ecc)" }, angle = 30 },
            border_inactive        = "rgba(1f191766)",
            border_locked_active   = "rgba(c2452dcc)",
            border_locked_inactive = "rgba(56331d66)",
        },
        groupbar = {
            font_family          = "Michroma",
            font_size            = 8,
            height               = 20,
            gradients            = true, -- filled tabs
            indicator_height     = 0,
            indicator_gap        = 0,
            gaps_in              = 3,
            gaps_out             = 3,
            keep_upper_gap       = false,
            rounding             = 0,
            gradient_rounding    = 3,
            gradient_round_only_edges = false,
            text_color           = "rgba(1a0e06ff)",
            text_color_inactive  = "rgba(8a7d70ff)",
            text_color_locked_active   = "rgba(fff4ecff)",
            text_color_locked_inactive = "rgba(8a7d70ff)",
            col = {
                active          = "rgba(d98a3cf2)",
                inactive        = "rgba(161310d9)",
                locked_active   = "rgba(c2452df2)",
                locked_inactive = "rgba(161310d9)",
            },
        },
    },
})
