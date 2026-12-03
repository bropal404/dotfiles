-- Per-workspace layouts (globals LayoutOf, SetLayout) plus master and scrolling binds.

local p = require("conf.programs")
local mainMod       = p.mainMod
local hyper         = p.hyper
local u = require("conf.util")
local toast = u.toast
local hb = u.hb

-- Layout switching + master-layout controls
-- Layouts are per workspace: switching affects only the current one (everything else stays master),
-- and a workspace goes back to master once its last window is gone.
local wsLayout = {} -- workspace id -> { layout, selector }, only for non-master workspaces

function LayoutOf() -- layout of the active workspace
    local ws = hl.get_active_workspace()
    return ws and wsLayout[ws.id] and wsLayout[ws.id].layout or "master"
end

local function apply_layout(id, selector, name)
    wsLayout[id] = name ~= "master" and { layout = name, selector = selector } or nil
    hl.workspace_rule({ workspace = selector, layout = name })
end

function SetLayout(name, ws) -- ws defaults to the active workspace
    ws = ws or hl.get_active_workspace()
    if not ws then return end
    apply_layout(ws.id, ws.id > 0 and tostring(ws.id) or ws.name, name)
    toast("Workspace " .. ws.id, name:sub(1, 1):upper() .. name:sub(2), "󰕮")
end

local function reset_empty_layouts()
    for id, l in pairs(wsLayout) do
        if #hl.get_windows({ workspace = id }) == 0 then apply_layout(id, l.selector, "master") end
    end
end
-- checked a moment later, once the window has actually left the workspace
for _, event in ipairs({ "window.close", "window.destroy", "window.move_to_workspace" }) do
    hl.on(event, function() hl.timer(reset_empty_layouts, { timeout = 150, type = "oneshot" }) end)
end
hl.bind(mainMod .. " + CTRL + D", function() SetLayout("dwindle") end)
hl.bind(mainMod .. " + CTRL + SHIFT + D", function() SetLayout("master") end)
hl.bind(mainMod .. " + backslash", hl.dsp.layout("orientationnext"))
hl.bind(mainMod .. " + CTRL + backslash", hl.dsp.layout("orientationprev"))
hl.bind(mainMod .. " + SHIFT + backslash", hl.dsp.layout("mfact exact 0.5"))
hl.bind(mainMod .. " + bracketright", hl.dsp.layout("mfact +0.05"), { repeating = true })
hl.bind(mainMod .. " + bracketleft", hl.dsp.layout("mfact -0.05"), { repeating = true })
hl.bind(mainMod .. " + SHIFT + bracketright", hl.dsp.layout("addmaster"))
hl.bind(mainMod .. " + SHIFT + bracketleft", hl.dsp.layout("removemaster"))

-- Layouts: SUPER+CTRL+S = scrolling (D = dwindle, SHIFT+D = master, defined above)
hl.bind(mainMod .. " + CTRL + S", function() SetLayout("scrolling") end)
hl.bind(hyper .. " + TAB", function() -- cycle master -> dwindle -> scrolling
    local nxt = { master = "dwindle", dwindle = "scrolling", scrolling = "master" }
    SetLayout(nxt[LayoutOf()])
end)
-- Scrolling controls (HYPER+...): resize column, fit, swap columns
hb("equal", hl.dsp.layout("colresize +0.1"), { repeating = true })
hb("minus", hl.dsp.layout("colresize -0.1"), { repeating = true })
hb("B", hl.dsp.layout("colresize +conf")) -- cycle 1/3 · 1/2 · 2/3 · full
hb("V", hl.dsp.layout("fit visible"))
hb("U", hl.dsp.layout("promote"))         -- pull window into its own column

-- SUPER+SHIFT + mouse wheel steps the scrolling strip column by column
hl.bind(mainMod .. " + SHIFT + mouse_down", hl.dsp.layout("move +col"))
hl.bind(mainMod .. " + SHIFT + mouse_up", hl.dsp.layout("move -col"))
