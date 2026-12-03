-- Hyper (Caps Lock) layer.

local p = require("conf.programs")
local terminal      = p.terminal
local menu          = p.menu
local scripts       = p.scripts
local u = require("conf.util")
local toast = u.toast
local hb = u.hb
local toggle_pin_window = require("conf.windows").toggle_pin_window

-- Dune
hb("W", hl.dsp.exec_cmd("qs ipc call sand toggle")) -- drifting sand on/off
hb("G", hl.dsp.exec_cmd("qs ipc call sand gust"))   -- summon a gust
hb("I", hl.dsp.exec_cmd("qs ipc call intro play"))  -- replay title card
hb("M", hl.dsp.exec_cmd(scripts .. "/sfx toggle"))  -- mute sound effects

-- Master layout (as in the old config): Hyper+D swap focused window with master,
-- Hyper+F / Hyper+Shift+F roll focus through the stack, Hyper+A jump to master
hb("D", hl.dsp.layout("swapwithmaster"))
hb("F", hl.dsp.layout("rollnext"))
hb("SHIFT + F", hl.dsp.layout("rollprev"))
hb("A", hl.dsp.layout("focusmaster"))

-- Fresh starts: terminal / launcher on a new empty workspace
hb("RETURN", function()
    hl.dispatch(hl.dsp.focus({ workspace = "empty" }))
    hl.exec_cmd(terminal)
end)
hb("SPACE", function()
    hl.dispatch(hl.dsp.focus({ workspace = "empty" }))
    hl.exec_cmd(menu)
end)

-- Toggles
hb("O", function()
    hl.config({ animations = { enabled = false } })
    toast("Animations", "Off", "󰑙")
end)
hb("P", function()
    hl.config({ animations = { enabled = true } })
    toast("Animations", "On", "󰑙")
end)
hb("L", hl.dsp.exec_cmd(scripts .. "/caffeine")) -- caffeine: screen stays awake for 1h (press again = off)

-- Windows & workspaces
-- Hyper + number moves active window to that workspace (1-10)
for i = 1, 10 do
    local key = tostring(i % 10)
    hb(key, hl.dsp.window.move({ workspace = i }))
end

hb("Y", toggle_pin_window)                                   -- pin window to all workspaces
hb("T", hl.dsp.group.toggle({}))                             -- tab group
hb("bracketleft", hl.dsp.window.move({ workspace = "-1" }))  -- carry window to prev workspace
hb("bracketright", hl.dsp.window.move({ workspace = "+1" })) -- carry window to next workspace
hb("backslash", hl.dsp.window.move({ workspace = "empty" }))
hb("SHIFT + up", hl.dsp.workspace.move({ monitor = "u" }))   -- push workspace to monitor above
hb("SHIFT + down", hl.dsp.workspace.move({ monitor = "d" })) -- push workspace to laptop below
-- Move the focused window around (swaps with the neighbour / moves between columns)
hb("left", hl.dsp.window.move({ direction = "left" }))
hb("right", hl.dsp.window.move({ direction = "right" }))
hb("up", hl.dsp.window.move({ direction = "up" }))
hb("down", hl.dsp.window.move({ direction = "down" }))
-- Master layout: cycle focus through the windows
hb("S", hl.dsp.layout("cyclenext"))
hb("SHIFT + S", hl.dsp.layout("cycleprev"))

hb("N", hl.dsp.exec_cmd(scripts .. "/nightlight"))

-- Colour picker: HYPER+C -> click a pixel, hex goes to the clipboard
hb("C",
    hl.dsp.exec_cmd("sh -c 'command -v hyprpicker >/dev/null || { " ..
        scripts ..
        "/toast \"hyprpicker missing\" \"sudo pacman -S hyprpicker\"; exit; }; c=$(hyprpicker -a -f hex) && " ..
        scripts .. "/toast Colour \"$c\" 󰏘'"))

-- Find the cursor: HYPER+E pulses rings around it (Quickshell Locator.qml)
hb("E", hl.dsp.exec_cmd("sh -c 'qs ipc call locator ping $(hyprctl cursorpos | tr -d \" \" | tr , \" \")'"))
