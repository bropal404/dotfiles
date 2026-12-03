-- Window actions: fullscreen, pin, float presets, scaling, gaps, ALT+TAB. Returns { toggle_pin_window }.

local p = require("conf.programs")
local mainMod       = p.mainMod
local u = require("conf.util")
local toast = u.toast

-- Window state
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({}))

-- Pin active window to all workspaces (auto-floats tiled windows since Hyprland requires floating to pin)
local function toggle_pin_window()
    local win = hl.get_active_window()
    if not win then return end
    if win.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = win }))
        toast("Window", "Unpinned", "󰤱")
    else
        if not win.floating then
            hl.dispatch(hl.dsp.window.float({ action = "enable", window = win }))
        end
        hl.dispatch(hl.dsp.window.pin({ window = win }))
        toast("Window", "Pinned to all workspaces", "󰐃")
    end
end
hl.bind(mainMod .. " + Y", toggle_pin_window)
hl.bind(mainMod .. " + SHIFT + P", toggle_pin_window)

-- Floating presets: float + resize + center (old SHIFT+V / B / N)
local function float_preset(w, h)
    return function()
        hl.dispatch(hl.dsp.window.float({ action = "enable" }))
        hl.dispatch(hl.dsp.window.resize({ x = w, y = h }))
        hl.dispatch(hl.dsp.window.center({}))
    end
end
hl.bind(mainMod .. " + SHIFT + V", float_preset(900, 500))
hl.bind(mainMod .. " + SHIFT + B", float_preset(1200, 700))
hl.bind(mainMod .. " + SHIFT + N", float_preset(1600, 900))

-- SUPER+= / SUPER+- : grow / shrink the focused floating window around its centre, keeping its shape
function ScaleWindow(factor, w) -- w defaults to the focused window
    w = w or hl.get_active_window()
    if not w then return end
    if not w.floating then
        toast("Scale window", "Float it first (Super+V)", "󰖲")
        return
    end
    local function xy(v) return v.x or v[1], v.y or v[2] end
    local x, y = xy(w.at)
    local cw, ch = xy(w.size)
    local mon, r = w.monitor, w.monitor.reserved
    local mx, my = mon.x + r.left, mon.y + r.top
    local mw = math.floor(mon.width / mon.scale) - r.left - r.right
    local mh = math.floor(mon.height / mon.scale) - r.top - r.bottom
    -- limit the factor (not each side) so the aspect ratio survives
    local f = factor > 1 and math.max(1, math.min(factor, mw / cw, mh / ch))
        or math.min(1, math.max(factor, 320 / cw, 200 / ch))
    local nw, nh = math.floor(cw * f + 0.5), math.floor(ch * f + 0.5)
    -- same centre, nudged back inside the screen if it would stick out
    local nx = math.max(mx, math.min(math.floor(x + (cw - nw) / 2), mx + mw - nw))
    local ny = math.max(my, math.min(math.floor(y + (ch - nh) / 2), my + mh - nh))
    hl.dispatch(hl.dsp.window.resize({ x = nw, y = nh, window = w }))
    hl.dispatch(hl.dsp.window.move({ x = nx, y = ny, window = w }))
end

hl.bind(mainMod .. " + equal", function() ScaleWindow(1.1) end, { repeating = true })
hl.bind(mainMod .. " + minus", function() ScaleWindow(1 / 1.1) end, { repeating = true })

-- Gaps: SUPER+G = no gaps, SUPER+SHIFT+G = compact gaps, SUPER+CTRL+G = default
hl.bind(mainMod .. " + G", function() hl.config({ general = { gaps_in = 0, gaps_out = 0 } }) end)
hl.bind(mainMod .. " + SHIFT + G", function() hl.config({ general = { gaps_in = 3, gaps_out = 5 } }) end)
hl.bind(mainMod .. " + CTRL + G", function() hl.config({ general = { gaps_in = 5, gaps_out = 10 } }) end)

-- ALT+TAB / ALT+SHIFT+TAB: switch windows on the current workspace, most recently used first.
-- The order is frozen while ALT is held, so one tap flips to the previous window and
-- further taps walk further back; releasing ALT commits.
local altList, altIndex = nil, 1

function AltTab(step)
    local ws = hl.get_active_workspace()
    if not ws then return end
    if not altList or altList.ws ~= ws.id then
        local wins = {}
        for _, w in ipairs(hl.get_windows({ workspace = ws.id })) do
            if w.mapped and not w.hidden then wins[#wins + 1] = w end
        end
        table.sort(wins, function(a, b) return a.focus_history_id < b.focus_history_id end)
        altList, altIndex = { ws = ws.id }, 1
        for i, w in ipairs(wins) do altList[i] = w.address end
    end
    if #altList < 2 then return end
    altIndex = (altIndex - 1 + step) % #altList + 1
    FloatFocus(altList[altIndex]) -- focus and raise (works tiled or floating)
end

hl.bind("ALT + TAB", function() AltTab(1) end, { repeating = true })
hl.bind("ALT + SHIFT + TAB", function() AltTab(-1) end, { repeating = true })
hl.bind("ALT + Alt_L", function() altList = nil end,
    { release = true, ignore_mods = true, non_consuming = true, transparent = true })

return { toggle_pin_window = toggle_pin_window }
