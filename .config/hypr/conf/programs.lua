-- Shared constants: apps, commands, modifier keys. No side effects.

local terminal      = "kitty"
local fileManager   = "dolphin"
local menu          = "qs ipc call startmenu toggle"                    -- Quickshell Launcher
local controlCenter = "qs ipc call controlcenter toggle"                -- Quickshell Console
local search        = "/home/gopal/.config/rofi/launch find"            -- rofi: apps / run / windows / files
local exitMenu      = "qs ipc call power toggle"                        -- hold-to-confirm power menu (PowerMenu.qml)
local lockScreen    = os.getenv("HOME") .. "/.config/hypr/scripts/lock" -- thumper + hyprlock + wind

local mainMod = "SUPER"
local hyper = "MOD3"
local scripts = os.getenv("HOME") .. "/.config/hypr/scripts"

return {
    terminal = terminal, fileManager = fileManager, menu = menu, controlCenter = controlCenter,
    search = search, exitMenu = exitMenu, lockScreen = lockScreen,
    mainMod = mainMod, hyper = hyper, scripts = scripts,
}
