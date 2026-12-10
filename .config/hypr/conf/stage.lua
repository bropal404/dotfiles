-- Stage Manager mode (SUPER+CTRL+SPACE), like macOS: one stage (a set of floating windows) sits
-- in the middle; the other stages wait as live thumbnails in a strip on the left
-- (quickshell overlays/StageStrip.qml). Parked windows live on the hidden workspace special:stage<id>.
-- Globals: StageMode, StageSwitch, StageAdd, StagePeel, StageRoll, StageWorkspaces.

local mainMod = require("conf.programs").mainMod
local toast   = require("conf.util").toast

local STRIP = 200   -- px kept free on the left for the strip
local EDGE  = 10    -- gap to the other edges
local FILL  = 0.88  -- share of the stage area a window gets the first time it is on stage

local stageWs   = {} -- workspace id -> true while stage mode is on
StageWorkspaces = stageWs
local stages    = {} -- workspace id -> list of stages (lists of addresses); [1] on stage, rest most recent first
local floatedBy = {} -- address -> true if stage mode (not you) floated it
local geom      = {} -- address -> last spot on stage { x, y, w, h, mon }
local ours      = 0  -- > 0 while we move windows between workspaces (move events fire synchronously)
local busy      = false
local quiet     = 0  -- > 0 shortly after we shuffle windows: focus moves then are Hyprland's fallback, not you

local stateFile = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/"
    .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "default") .. "/stagews"

local function save()
    local f = io.open(stateFile, "w")
    if not f then return end
    for id in pairs(stageWs) do
        f:write("ws ", id, "\n")
        for _, s in ipairs(stages[id] or {}) do f:write("stage ", id, " ", table.concat(s, ","), "\n") end
    end
    for a in pairs(floatedBy) do f:write("win ", a, "\n") end
    f:close()
end

do -- survive a config reload
    local f = io.open(stateFile, "r")
    if f then
        for line in f:lines() do
            local kind, rest = line:match("^(%a+) (.+)$")
            local id, list = (rest or ""):match("^(%d+) ?(.*)$")
            id = tonumber(id)
            if kind == "ws" and id then
                stageWs[id], stages[id] = true, stages[id] or {}
            elseif kind == "stage" and id and stages[id] then
                local s = {}
                for a in list:gmatch("[^,]+") do s[#s + 1] = a end
                stages[id][#stages[id] + 1] = s
            elseif kind == "win" then
                floatedBy[rest] = true
            end
        end
        f:close()
    end
end

local function xy(v) return v.x or v[1], v.y or v[2] end
local function act(d) pcall(function() hl.dispatch(d) end) end
local function win(a)
    local ok, w = pcall(hl.get_window, "address:" .. a)
    return ok and w or nil
end
local function later(ms, f) hl.timer(function() pcall(f) end, { timeout = ms, type = "oneshot" }) end
local function hush()
    quiet = quiet + 1
    later(700, function() quiet = quiet - 1 end)
end
local function activeId() local ws = hl.get_active_workspace(); return ws and ws.id end
local function monOf(id) local ws = hl.get_workspace(id); return ws and ws.monitor or hl.get_monitor_at_cursor() end

-- Workspace id of a window, and whether it is parked (on special:stage<id>).
local function where(w)
    local ok, name, id = pcall(function() return w.workspace.name, w.workspace.id end)
    if not ok or not name then return nil end
    local parked = name:match("^special:stage(%d+)$")
    if parked then return tonumber(parked), true end
    return id, false
end

local function find(a) -- -> workspace id, stage index, position
    for id, list in pairs(stages) do
        for i, s in ipairs(list) do
            for j, x in ipairs(s) do if x == a then return id, i, j end end
        end
    end
end

-- Usable rectangle of a monitor right of the strip.
local function area(mon)
    local r = mon.reserved
    return mon.x + r.left + STRIP, mon.y + r.top + EDGE,
        math.floor(mon.width / mon.scale) - r.left - r.right - STRIP - EDGE,
        math.floor(mon.height / mon.scale) - r.top - r.bottom - 2 * EDGE
end

local function moveTo(a, ws)
    hush()
    ours = ours + 1
    act(hl.dsp.window.move({ workspace = ws, follow = false, window = "address:" .. a }))
    ours = ours - 1
end

local function float(a)
    local w = win(a)
    if w and not w.floating then
        floatedBy[a] = true
        act(hl.dsp.window.float({ action = "enable", window = "address:" .. a }))
    end
end

-- Put a window on stage: its last spot, or centred (stage-mates step down-right).
local function place(a, i, mon)
    local w = win(a)
    if not w then return end
    local ax, ay, aw, ah = area(mon)
    local g = geom[a]
    local x, y, ww, hh
    if g and g.mon == mon.name then
        x, y, ww, hh = g.x, g.y, g.w, g.h
    else
        ww, hh = math.floor(aw * FILL), math.floor(ah * FILL)
        x = ax + math.floor((aw - ww) / 2) + (i - 1) * 40
        y = ay + math.floor((ah - hh) / 2) + (i - 1) * 40
    end
    ww, hh = math.min(ww, aw), math.min(hh, ah)
    x = math.max(ax, math.min(x, ax + aw - ww))
    y = math.max(ay, math.min(y, ay + ah - hh))
    local sel = "address:" .. a
    act(hl.dsp.window.resize({ x = ww, y = hh, window = sel }))
    act(hl.dsp.window.move({ x = x, y = y, window = sel }))
end

-- Park position: just off the monitor's left edge, so nothing parked sits under the cursor.
local function offscreen(a, mon)
    local w = win(a)
    if not w then return end
    local ww = xy(w.size)
    local _, y = xy(w.at)
    act(hl.dsp.window.move({ x = mon.x + mon.reserved.left - ww - 40, y = y, window = "address:" .. a }))
end

-- Slide a stage off to the left (towards the strip), then hide it.
local function park(id, s, mon)
    for _, a in ipairs(s) do
        local w = win(a)
        if w then
            local x, y = xy(w.at)
            local ww, hh = xy(w.size)
            geom[a] = { x = x, y = y, w = ww, h = hh, mon = mon.name }
            offscreen(a, mon)
        end
    end
    later(170, function()
        -- still parked-to-be? (it may have been brought back meanwhile)
        local list = stages[id]
        if not list or list[1] == s then return end
        for _, a in ipairs(s) do moveTo(a, "special:stage" .. id) end
    end)
end

-- Bring a stage in from the left and focus its last window. skip = windows already on stage.
local function bring(id, s, mon, skip)
    for i, a in ipairs(s) do
        moveTo(a, tostring(id))
        offscreen(a, mon) -- start from the left edge, then glide in
        later(20, function() place(a, i + (skip or 0), mon) end)
    end
    -- focusing a parked window opens its special workspace (on any monitor): close it
    for _, m in ipairs(hl.get_monitors()) do
        local sp = m.active_special_workspace
        if sp and sp.name == "special:stage" .. id then pcall(function() m:set_special_workspace(nil) end) end
    end
    if #s > 0 then later(60, function() act(hl.dsp.focus({ window = "address:" .. s[#s] })) end) end
end

local function prune(id)
    local list = stages[id] or {}
    for i = #list, 1, -1 do
        for j = #list[i], 1, -1 do
            if not win(list[i][j]) then table.remove(list[i], j) end
        end
        if #list[i] == 0 then table.remove(list, i) end
    end
end

-- Remove a window from its stage; if the stage on stage empties, the next one comes forward.
local function forget(a)
    local id, i, j = find(a)
    if not id then return end
    local list = stages[id]
    table.remove(list[i], j)
    if #list[i] == 0 then
        table.remove(list, i)
        if i == 1 and list[1] then bring(id, list[1], monOf(id)) end
    end
end

function StageSwitch(id, idx)
    id = id or activeId()
    if not stageWs[id] or busy then return end
    prune(id)
    local list = stages[id]
    if idx <= 1 or idx > #list then return end
    busy = true
    later(300, function() busy = false end)
    local mon = monOf(id)
    local incoming = table.remove(list, idx)
    table.insert(list, 1, incoming) -- the old stage is now [2], the top of the strip
    if list[2] then park(id, list[2], mon) end
    bring(id, incoming, mon)
    save()
end

-- Move a parked stage's windows onto the current stage.
function StageAdd(id, idx)
    id = id or activeId()
    if not stageWs[id] then return end
    prune(id)
    local list = stages[id]
    if idx <= 1 or idx > #list then return end
    local s = table.remove(list, idx)
    if not list[1] then table.insert(list, 1, {}) end
    local n = #list[1]
    for k, a in ipairs(s) do list[1][n + k] = a end
    bring(id, s, monOf(id), n)
    save()
end

-- Take the focused window off the current stage, into its own stage at the top of the strip.
function StagePeel()
    local w = hl.get_active_window()
    local id = w and where(w)
    if not (id and stageWs[id]) then return end
    local _, i, j = find(w.address)
    local list = stages[id]
    if i ~= 1 or #list[1] < 2 then return toast("Stage", "Only window on stage", "󰍹") end
    local s = { table.remove(list[1], j) }
    table.insert(list, 2, s)
    -- the stage gets parked in park()'s timer only if it is no longer [1]
    park(id, s, monOf(id))
    save()
end

-- Gestures: step -1 brings the top of the strip (previous stage), step 1 the bottom one.
function StageRoll(step)
    local id = activeId()
    if not stageWs[id] then return false end
    prune(id)
    local n = #stages[id]
    if n > 1 then StageSwitch(id, step < 0 and 2 or n) end
    return true
end

-- A new window starts its own stage; dialogs (already floating by rule) join the current one.
hl.on("window.open", function(w)
    local id, parked = where(w)
    if not (id and stageWs[id]) or parked then return end
    local a, dialog = w.address, w.floating
    later(80, function()
        if find(a) or not win(a) then return end
        local list = stages[id]
        float(a)
        if dialog and list[1] then
            list[1][#list[1] + 1] = a
        else
            local mon = monOf(id)
            table.insert(list, 1, { a })
            if list[2] then park(id, list[2], mon) end
            place(a, 1, mon)
            act(hl.dsp.focus({ window = "address:" .. a }))
        end
        save()
    end)
end)

for _, ev in ipairs({ "window.close", "window.destroy" }) do
    hl.on(ev, function()
        later(60, function()
            for id in pairs(stageWs) do
                local front = stages[id][1]
                prune(id)
                if front and stages[id][1] and stages[id][1] ~= front then bring(id, stages[id][1], monOf(id)) end
            end
            for a in pairs(floatedBy) do if not win(a) then floatedBy[a] = nil end end
            save()
        end)
    end)
end

hl.on("window.move_to_workspace", function(w)
    if ours > 0 or not w then return end
    local a = w.address
    local id, parked = where(w)
    forget(a)
    if id and stageWs[id] then
        float(a)
        local list = stages[id]
        if parked then
            offscreen(a, monOf(id))
            table.insert(list, 2, { a })
        else
            table.insert(list, 1, { a })
            if list[2] then park(id, list[2], monOf(id)) end
            later(60, function() place(a, 1, monOf(id)) end)
        end
    elseif floatedBy[a] then -- left for a normal workspace: tile it again
        floatedBy[a] = nil
        act(hl.dsp.window.float({ action = "disable", window = "address:" .. a }))
    end
    save()
end)

-- Focusing a parked window (alt-tab, notification, special workspace) brings its stage forward.
-- Focusing one fires a burst of events (the special workspace's last window first), so act on the last.
local wanted
hl.on("window.active", function(w)
    if quiet > 0 then return end
    local id, parked = where(w)
    if not (parked and stageWs[id]) then return end
    if not wanted then
        -- shut the special workspace at once, so nothing in it can grab focus meanwhile
        for _, m in ipairs(hl.get_monitors()) do
            local sp = m.active_special_workspace
            if sp and sp.name == "special:stage" .. id then pcall(function() m:set_special_workspace(nil) end) end
        end
        later(80, function()
            local a = wanted
            wanted = nil
            local wid, i = find(a)
            if wid and i > 1 then StageSwitch(wid, i) end
        end)
    end
    wanted = w.address
end)

hl.on("workspace.move_to_monitor", function(ws)
    local id = ws and ws.id
    if not (id and stageWs[id] and stages[id][1]) then return end
    later(150, function()
        for i, a in ipairs(stages[id][1]) do place(a, i, monOf(id)) end
    end)
end)

-- want: true = on, false = off, nil = toggle. id defaults to the active workspace.
function StageMode(want, id)
    id = id or activeId()
    if not id or id < 1 then return end
    if want == (stageWs[id] == true) then return end
    if stageWs[id] then
        prune(id)
        for i, s in ipairs(stages[id]) do
            for _, a in ipairs(s) do
                if i > 1 then moveTo(a, tostring(id)) end
                if floatedBy[a] then
                    floatedBy[a] = nil
                    act(hl.dsp.window.float({ action = "disable", window = "address:" .. a }))
                end
            end
        end
        stageWs[id], stages[id] = nil, nil
        toast("Workspace " .. id, "Tiling", "󰕮")
    else
        if FloatWorkspaces[id] then ToggleFloatWorkspace(false, id) end
        local wins = hl.get_windows({ workspace = id })
        table.sort(wins, function(x, y) return x.focus_history_id < y.focus_history_id end)
        local list, mon = {}, monOf(id)
        for i, w in ipairs(wins) do
            list[i] = { w.address }
            float(w.address)
        end
        stageWs[id], stages[id] = true, list
        for i = 2, #list do
            offscreen(list[i][1], mon)
            moveTo(list[i][1], "special:stage" .. id)
        end
        if list[1] then later(60, function() place(list[1][1], 1, mon) end) end
        toast("Workspace " .. id, "Stage Manager", "󰍹")
    end
    save()
end

hl.bind(mainMod .. " + CTRL + SPACE", function() StageMode() end)
hl.bind(mainMod .. " + CTRL + SHIFT + SPACE", StagePeel)
hl.bind(mainMod .. " + CTRL + TAB", function() StageRoll(-1) end)
