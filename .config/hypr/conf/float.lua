-- Floating-only workspace mode (SUPER+SPACE). Globals: FloatFocus, Recascade, ToggleFloatWorkspace.

local p = require("conf.programs")
local mainMod       = p.mainMod
local u = require("conf.util")
local toast = u.toast

-- Floating-only workspace (SUPER+SPACE): turns the *current workspace* into a classic stacking
-- desktop. Windows float, are resized and cascaded evenly from the top left to the bottom right, new
-- windows join the cascade, and a Quickshell icon dock (FloatDock.qml) appears on the left.
-- Toggling off tiles back only the windows this mode floated.
local floatWs              = {}        -- workspace id -> true while float mode is on
FloatWorkspaces            = floatWs   -- (global, for debugging: hyprctl eval "FloatWorkspaces[20]=true")
local floatedBy            = {}        -- window address -> true if float mode (not you) floated it

local DOCK_SPACE           = 72        -- px kept free on the left for the dock
local EDGE                 = 6         -- gap to the other screen edges (= gaps_out)
local CASCADE_W, CASCADE_H = 1200, 700 -- cascaded window size (logical px, shrunk if the screen is smaller)
local CASCADE_SIZE         = { ["HDMI-A-1"] = { 1400, 820 } } -- per-monitor override (external is bigger)

-- State file: read by the dock, and re-read here so float mode survives a config reload.
local floatState = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/"
    .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "default") .. "/floatws"

local function save_float_state()
    local f = io.open(floatState, "w")
    if not f then return end
    for id in pairs(floatWs) do f:write("ws ", tostring(id), "\n") end
    for addr in pairs(floatedBy) do f:write("win ", addr, "\n") end
    f:close()
end

do
    local f = io.open(floatState, "r")
    if f then
        for line in f:lines() do
            local kind, v = line:match("^(%a+) (%S+)$")
            if kind == "ws" and tonumber(v) then
                floatWs[math.tointeger(tonumber(v))] = true
            elseif kind == "win" then
                floatedBy[v] = true
            end
        end
        f:close()
    end
    save_float_state()
end

local function wsOf(w)
    local ok, id = pcall(function() return w.workspace and w.workspace.id end)
    return ok and id or nil
end

local function float_window(w)
    local ok, fl = pcall(function() return w.floating end)
    if not ok or fl then return end
    floatedBy[w.address] = true
    hl.dispatch(hl.dsp.window.float({ action = "enable", window = w }))
end

-- Usable rectangle of a monitor (logical px) and the cascade window size inside it.
local function cascade_area(mon)
    local r = mon.reserved
    local x = mon.x + r.left + DOCK_SPACE
    local y = mon.y + r.top + EDGE
    local aw = math.floor(mon.width / mon.scale) - r.left - r.right - DOCK_SPACE - EDGE
    local ah = math.floor(mon.height / mon.scale) - r.top - r.bottom - 2 * EDGE
    local size = CASCADE_SIZE[mon.name] or { CASCADE_W, CASCADE_H }
    return x, y, aw, ah, math.min(size[1], aw), math.min(size[2], ah)
end

-- Put window at fraction t (0 = top left, 1 = bottom right) of the cascade and raise it.
local function cascade_one(w, t, keepOrder)
    pcall(function()
        local x, y, aw, ah, pw, ph = cascade_area(w.monitor)
        hl.dispatch(hl.dsp.window.resize({ x = pw, y = ph, window = w }))
        hl.dispatch(hl.dsp.window.move({ x = x + math.floor((aw - pw) * t), y = y + math.floor((ah - ph) * t), window = w }))
        if not keepOrder then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w })) end
    end)
end

-- Cascade every window on a workspace, one after another so you can watch them fan out.
-- Least recently used goes top left; the focused window ends up bottom right, on top.
local function cascade(id, shuffle)
    local wins = {}
    for _, w in ipairs(hl.get_windows({ workspace = id, floating = true })) do
        if not w.hidden then wins[#wins + 1] = w end
    end
    table.sort(wins, function(a, b) return a.focus_history_id > b.focus_history_id end)
    if shuffle and #wins > 1 then
        local front = wins[#wins]
        for i = #wins, 2, -1 do
            local j = math.random(i)
            wins[i], wins[j] = wins[j], wins[i]
        end
        -- always bring a different window to the front, so a click visibly does something
        if wins[#wins] == front then wins[1], wins[#wins] = wins[#wins], wins[1] end
        FloatFocus(wins[#wins].address)
    end
    -- restack everything up front, so no window pops above another halfway through its flight
    for _, w in ipairs(wins) do
        pcall(function() hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w })) end)
    end
    for i, w in ipairs(wins) do
        local t = #wins > 1 and (i - 1) / (#wins - 1) or 0.5
        hl.timer(function() if floatWs[id] then cascade_one(w, t, true) end end,
            { timeout = 1 + (i - 1) * 35, type = "oneshot" })
    end
end

-- A new window takes the front (bottom right) spot; the others keep their order and size and
-- move up the diagonal to make room.
local function make_room(new)
    local id = wsOf(new)
    if not floatWs[id] then return end
    local others = {}
    for _, w in ipairs(hl.get_windows({ workspace = id, floating = true })) do
        if not w.hidden and w.address ~= new.address then others[#others + 1] = w end
    end
    local function diag(w) return (w.at.x or w.at[1]) + (w.at.y or w.at[2]) end
    table.sort(others, function(a, b)
        if diag(a) ~= diag(b) then return diag(a) < diag(b) end
        return a.address < b.address
    end)
    for i, w in ipairs(others) do
        local x, y, aw, ah, pw, ph = cascade_area(w.monitor)
        local t = (i - 1) / #others
        local width, height = w.size.x or w.size[1], w.size.y or w.size[2]
        -- same diagonal as the cascade, nudged back if this window would stick out
        hl.dispatch(hl.dsp.window.move({
            x = math.floor(math.max(x, math.min(x + (aw - pw) * t, x + aw - width))),
            y = math.floor(math.max(y, math.min(y + (ah - ph) * t, y + ah - height))),
            window = w,
        }))
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w }))
    end
    cascade_one(new, #others > 0 and 1 or 0.5) -- sized, placed and raised last
end

local function on_window_arrived(w)
    if not (w and floatWs[wsOf(w)]) then return end
    float_window(w)
    save_float_state()
    -- let the app settle first
    hl.timer(function() pcall(make_room, w) end, { timeout = 80, type = "oneshot" })
end
hl.on("window.open", on_window_arrived)

-- Monitors differ in size, so positions don't carry over: after a move, lay the whole workspace out again.
local pending = {} -- workspace id -> true while a recascade is queued
local function recascade_soon(id)
    if not floatWs[id] or pending[id] then return end
    pending[id] = true
    hl.timer(function()
        pending[id] = nil
        cascade(id)
    end, { timeout = 150, type = "oneshot" }) -- let the move land first
end

hl.on("window.move_to_workspace", function(w)
    local id = w and wsOf(w)
    if not id then return end
    if not floatWs[id] then
        -- leaving for a tiled workspace: tile it again, if it was float mode (not you) that floated it
        if floatedBy[w.address] then
            floatedBy[w.address] = nil
            hl.dispatch(hl.dsp.window.float({ action = "disable", window = w }))
            save_float_state()
        end
        return
    end
    float_window(w)
    save_float_state()
    recascade_soon(id)
end)
hl.on("workspace.move_to_monitor", function(ws)
    if ws then recascade_soon(ws.id) end
end)

-- Used by the dock: focus a window and bring it to the front.
function FloatFocus(address)
    local target = "address:" .. address
    hl.dispatch(hl.dsp.focus({ window = target }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = target }))
end

-- Used by the dock button: put every window back into the cascade, in a shuffled order.
function Recascade(id)
    if not floatWs[id] then return end
    for _, w in ipairs(hl.get_windows({ workspace = id, floating = false })) do
        float_window(w) -- ones tiled by hand since float mode came on
    end
    save_float_state()
    hl.timer(function() cascade(id, true) end, { timeout = 80, type = "oneshot" })
end

-- Rotate the cascade: windows trade positions and stacking order, sizes are left alone.
-- step 1: the front (bottom right) window goes to the back (top left); step -1: the reverse.
-- Returns false if this is not a float workspace.
local rolls = {} -- workspace id -> { order, slots, placed } of the last rotation

local function xy(v) return v.x or v[1], v.y or v[2] end

-- While rotating, windows travel on the slower "glide" spring (no overshoot) instead of the
-- default bouncy "snappy" one; restored once the last rotation has settled.
local glides = 0
local busy = false -- swipes are ignored while a rotation is still playing
local function glide()
    glides = glides + 1
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "glide" })
    hl.timer(function()
        glides = glides - 1
        if glides == 0 then hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "snappy" }) end
    end, { timeout = 750, type = "oneshot" })
end

function FloatRoll(step)
    local ws = hl.get_active_workspace()
    if not (ws and floatWs[ws.id]) then return false end
    local wins, byAddr = {}, {}
    for _, w in ipairs(hl.get_windows({ workspace = ws.id, floating = true })) do
        if not w.hidden then
            wins[#wins + 1] = w
            byAddr[w.address] = w
        end
    end
    if #wins < 2 or busy then return true end

    -- Nudging moves a window off its slot, so reuse the last rotation's order and slots
    -- as long as nothing has been opened, closed or moved since.
    local last = rolls[ws.id]
    local same = last ~= nil and #last.order == #wins
    for _, w in ipairs(wins) do
        local p = same and last.placed[w.address]
        local x, y = xy(w.at)
        same = p and math.abs(p.x - x) <= 2 and math.abs(p.y - y) <= 2 or false
    end

    local order, slots = {}, {} -- back to front
    if same then
        slots = last.slots
        for i, addr in ipairs(last.order) do order[i] = byAddr[addr] end
    else
        local function diag(w) local x, y = xy(w.at); return x + y end
        table.sort(wins, function(a, b)
            if diag(a) ~= diag(b) then return diag(a) < diag(b) end
            return a.address < b.address
        end)
        for i, w in ipairs(wins) do
            local x, y = xy(w.at)
            order[i], slots[i] = w, { x = x, y = y }
        end
    end

    if step > 0 then
        table.insert(order, 1, table.remove(order))
    else
        table.insert(order, table.remove(order, 1))
    end

    glide()
    -- The window making the long jump (the jumper) travels under the screen: it sinks off the
    -- bottom, slides across out of sight, and rises into its new spot. Swipe down sends the front
    -- window to the back (rises behind the others); swipe up is the exact reverse (the back window
    -- sinks from behind the others and rises into the front spot, on top).
    local jumper = step > 0 and 1 or #order

    -- restack once, up front, so nothing pops above another window halfway through its flight.
    -- The jumper keeps its layer while visible: on top when leaving the front, underneath when
    -- leaving the back. It changes layer only while it is off screen.
    for i, w in ipairs(order) do
        if i ~= jumper then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w })) end
    end
    local wait = 0 -- the others wait for the jumper to get out of the way (front only)
    if step > 0 then
        FloatFocus(order[#order].address)
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = order[1] }))
        wait = 160
    else
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "bottom", window = order[#order] }))
    end
    busy = true
    hl.timer(function() busy = false end, { timeout = 800, type = "oneshot" })
    local record = { order = {}, slots = slots, placed = {} }
    for i, w in ipairs(order) do
        -- nudge back inside the usable area if this window is too big for its new slot
        local ax, ay, aw, ah = cascade_area(w.monitor)
        local width, height = xy(w.size)
        local x = math.floor(math.max(ax, math.min(slots[i].x, ax + aw - width)))
        local y = math.floor(math.max(ay, math.min(slots[i].y, ay + ah - height)))
        if i == jumper then
            local fx = xy(w.at)
            local mon = w.monitor
            local below = mon.y + math.floor(mon.height / mon.scale) + 8
            local function act(d) pcall(function() hl.dispatch(d) end) end
            act(hl.dsp.window.move({ x = fx, y = below, window = w }))
            hl.timer(function()
                -- off screen now: switch layer
                act(hl.dsp.window.alter_zorder({ mode = step > 0 and "bottom" or "top", window = w }))
                act(hl.dsp.window.move({ x = x, y = below, window = w }))
            end, { timeout = 210, type = "oneshot" })
            hl.timer(function()
                act(hl.dsp.window.move({ x = x, y = y, window = w }))
            end, { timeout = 340, type = "oneshot" })
            -- focus the new front window only once it has landed: focusing warps the cursor to
            -- the window, and while it is below the screen that drags the cursor onto the bar
            if step < 0 then
                hl.timer(function() pcall(FloatFocus, w.address) end, { timeout = 620, type = "oneshot" })
            end
        else
            hl.timer(function()
                pcall(function() hl.dispatch(hl.dsp.window.move({ x = x, y = y, window = w })) end)
            end, { timeout = 1 + wait + math.abs(i - jumper) * 22, type = "oneshot" })
        end
        record.order[i], record.placed[w.address] = w.address, { x = x, y = y }
    end
    rolls[ws.id] = record
    return true
end

-- want: true = float, false = tile, nil = toggle
function ToggleFloatWorkspace(want, wsId) -- wsId defaults to the active workspace
    local ws = hl.get_active_workspace()
    local id = wsId or (ws and ws.id)
    if not id then return end
    if want == (floatWs[id] == true) then return end -- already there

    if floatWs[id] then
        floatWs[id] = nil
        for _, w in ipairs(hl.get_windows({ workspace = id, floating = true })) do
            if floatedBy[w.address] then
                floatedBy[w.address] = nil
                hl.dispatch(hl.dsp.window.float({ action = "disable", window = w }))
            end
        end
        toast("Workspace " .. id, "Tiling", "󰕮")
    else
        if StageWorkspaces and StageWorkspaces[id] then StageMode(false, id) end
        floatWs[id] = true
        for _, w in ipairs(hl.get_windows({ workspace = id, floating = false })) do
            float_window(w)
        end
        hl.timer(function() cascade(id) end, { timeout = 80, type = "oneshot" })
        toast("Workspace " .. id, "Floating only", "󰖲")
    end
    save_float_state()
end

hl.bind(mainMod .. " + SPACE", function() ToggleFloatWorkspace() end)
