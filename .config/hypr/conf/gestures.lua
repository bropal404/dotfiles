-- All touchpad gestures.

-- 3-finger horizontal swipe: switch workspace (matches the horizontal slide animation)
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace"
})

-- 3-finger swipe up / down: rotate the cascade on float workspaces, cycle stages on stage
-- workspaces, else roll the master stack
hl.gesture({
    fingers   = 3,
    direction = "up",
    action    = function() if not FloatRoll(-1) and not StageRoll(-1) and LayoutOf() == "master" then hl.dispatch(hl.dsp.layout("rollnext")) end end,
})
hl.gesture({
    fingers   = 3,
    direction = "down",
    action    = function() if not FloatRoll(1) and not StageRoll(1) and LayoutOf() == "master" then hl.dispatch(hl.dsp.layout("rollprev")) end end,
})

-- 3-finger pinch: toggle fullscreen on the focused window (same as SUPER+F)
hl.gesture({
    fingers   = 3,
    direction = "pinch",
    action    = "fullscreen",
})

-- SUPER + 3-finger swipe: resize the focused window; HYPER (MOD3) + 3-finger swipe: move it
hl.gesture({ fingers = 3, direction = "swipe", mods = "SUPER", action = "resize" })
hl.gesture({ fingers = 3, direction = "swipe", mods = "MOD3", action = "move" })

-- 4-finger swipe up / down: send the current workspace to the monitor above / below
hl.gesture({
    fingers   = 4,
    direction = "up",
    action    = function() hl.dispatch(hl.dsp.workspace.move({ monitor = "u" })) end,
})
hl.gesture({
    fingers   = 4,
    direction = "down",
    action    = function() hl.dispatch(hl.dsp.workspace.move({ monitor = "d" })) end,
})

-- 4-finger pinch in: float the whole workspace; pinch out: back to tiling
hl.gesture({ fingers = 4, direction = "pinchin", action = function() ToggleFloatWorkspace(false) end })
hl.gesture({ fingers = 4, direction = "pinchout", action = function() ToggleFloatWorkspace(true) end })

-- Scroll the scrolling-layout strip:
--   4-finger horizontal swipe on the touchpad drags the strip (3-finger stays workspace switch)
--   SUPER+SHIFT + mouse wheel steps column by column
hl.gesture({ fingers = 4, direction = "horizontal", action = "scroll_move" })
