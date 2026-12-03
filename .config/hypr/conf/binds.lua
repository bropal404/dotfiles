-- SUPER / ALT / media keybindings (Hyper layer is in hyper.lua).

local p = require("conf.programs")
local mainMod       = p.mainMod
local terminal      = p.terminal
local fileManager   = p.fileManager
local menu          = p.menu
local controlCenter = p.controlCenter
local search        = p.search
local exitMenu      = p.exitMenu
local lockScreen    = p.lockScreen
local scripts       = p.scripts

-- Core Application Binds
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Quickshell panels: Oracle, Console, Dispatches, Almanac, Observatory, Cartograph
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(controlCenter))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("qs ipc call panels toggle dispatches"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("qs ipc call panels toggle almanac"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("qs ipc call panels toggle observatory"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("qs ipc call panels toggle cartograph"))
hl.bind(mainMod .. " + CTRL + V", hl.dsp.exec_cmd("qs ipc call clipboard toggle"))

-- Search Finder, Lockscreen & Power Menu
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd(search))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd(lockScreen))
hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(exitMenu))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(exitMenu))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exit())

-- Focus Navigation (Arrow keys)
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Window Swapping (Super + Ctrl + Arrows)
hl.bind(mainMod .. " + CTRL + left", hl.dsp.window.swap({ direction = "l" }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.swap({ direction = "r" }))
hl.bind(mainMod .. " + CTRL + up", hl.dsp.window.swap({ direction = "u" }))
hl.bind(mainMod .. " + CTRL + down", hl.dsp.window.swap({ direction = "d" }))

----------------------------------------------------
-- MULTI-MONITOR & WORKSPACE MANAGEMENT KEYBINDINGS --
----------------------------------------------------

-- Focus monitor above / below (External monitor is on top!)
hl.bind(mainMod .. " + ALT + up", hl.dsp.focus({ monitor = "u" }))
hl.bind(mainMod .. " + ALT + down", hl.dsp.focus({ monitor = "d" }))
hl.bind(mainMod .. " + ALT + TAB", hl.dsp.focus({ monitor = "+1" }))

-- Move Active Window to Monitor Above (External) / Below (Laptop)
hl.bind(mainMod .. " + SHIFT + CTRL + up", hl.dsp.window.move({ monitor = "u" }))
hl.bind(mainMod .. " + SHIFT + CTRL + down", hl.dsp.window.move({ monitor = "d" }))

-- Move Entire Active Workspace to Monitor Above / Below / Next
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.workspace.move({ monitor = "u" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.workspace.move({ monitor = "d" }))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.workspace.move({ monitor = "+1" }))

-- Swap Active Workspaces Between Both Monitors
hl.bind(mainMod .. " + ALT + S", function()
    local mons = hl.get_monitors()
    if #mons >= 2 then
        hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = mons[1].name, monitor2 = mons[2].name }))
    end
end)

-- Workspace Switching (Super + 1-10) and Move Window to Workspace (Super + Shift + 1-10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special Scratchpad Workspace
hl.bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))

-- Mouse Wheel Workspace Scrolling
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Window Drag & Resize with Mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + SHIFT + mouse:272", hl.dsp.window.resize(), { mouse = true }) -- Super+Shift+drag also resizes (left button)

-- Laptop Multimedia & Audio Keys
hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("sh -c 'wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; qs ipc call osd volume'"),
    { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("sh -c 'wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; qs ipc call osd volume'"),
    { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("sh -c 'wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; qs ipc call osd volume'"),
    { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("sh -c 'brightnessctl set 5%+; qs ipc call osd brightness'"),
    { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'brightnessctl set 5%-; qs ipc call osd brightness'"),
    { locked = true, repeating = true })

-- Media Player Keys
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Grouping (tabbed windows): SUPER+T toggle, SUPER+ALT+left/right switch tab
hl.bind(mainMod .. " + T", hl.dsp.group.toggle({}))
hl.bind(mainMod .. " + ALT + left", hl.dsp.group.prev({}))
hl.bind(mainMod .. " + ALT + right", hl.dsp.group.next({}))

-- Workspace navigation
hl.bind(mainMod .. " + period", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + comma", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. " + CTRL + grave", hl.dsp.focus({ workspace = "empty" }))
hl.bind("mouse:276", hl.dsp.focus({ workspace = "m+1" }))
hl.bind("mouse:275", hl.dsp.focus({ workspace = "m-1" }))

-- Move window to prev/next workspace, or to a fresh empty one (follows the window)
hl.bind(mainMod .. " + CTRL + bracketleft", hl.dsp.window.move({ workspace = "-1" }))
hl.bind(mainMod .. " + CTRL + bracketright", hl.dsp.window.move({ workspace = "+1" }))
hl.bind(mainMod .. " + CTRL + period", hl.dsp.window.move({ workspace = "empty" }))

-- Keyboard resize: SUPER+CTRL+SHIFT+arrows/hjkl, plus a persistent resize mode (SUPER+CTRL+R, Esc to leave)
local step = 30
for key, d in pairs({
    left = { -step, 0 }, right = { step, 0 }, up = { 0, -step }, down = { 0, step },
    h = { -step, 0 }, l = { step, 0 }, k = { 0, -step }, j = { 0, step },
}) do
    hl.bind(mainMod .. " + CTRL + SHIFT + " .. key,
        hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
end

hl.bind(mainMod .. " + CTRL + R", hl.dsp.submap("resize"))
hl.define_submap("resize", "reset", function()
    for key, d in pairs({
        left = { -step, 0 }, right = { step, 0 }, up = { 0, -step }, down = { 0, step },
        h = { -step, 0 }, l = { step, 0 }, k = { 0, -step }, j = { 0, step },
    }) do
        hl.bind(key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
    end
    hl.bind("escape", hl.dsp.submap("reset"))
    hl.bind("Return", hl.dsp.submap("reset"))
end)

-- Screenshots (scripts/screenshot needs grim, slurp, wl-clipboard; satty/swappy for editing)
hl.bind("Print", hl.dsp.exec_cmd(scripts .. "/screenshot area"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(scripts .. "/screenshot full"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(scripts .. "/screenshot edit"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(scripts .. "/screenshot area"))

-- Suspend; external-monitor (DDC) brightness on SUPER + brightness keys
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("systemctl suspend"))
hl.bind(mainMod .. " + Z", hl.dsp.exec_cmd("systemctl suspend")) -- instant sleep (hypridle locks first)
hl.bind(mainMod .. " + XF86MonBrightnessUp", hl.dsp.exec_cmd("ddcutil setvcp 10 + 10"),
    { locked = true, repeating = true })
hl.bind(mainMod .. " + XF86MonBrightnessDown", hl.dsp.exec_cmd("ddcutil setvcp 10 - 10"),
    { locked = true, repeating = true })
