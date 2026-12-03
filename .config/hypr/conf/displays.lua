-- External display modes, driven by the Quickshell OSD (overlays/Displays.qml, SUPER+CTRL+P).
-- Global SetDisplay(ext, mode, dir, scale):
--   mode  = "extend" | "mirror" | "external" (laptop off) | "internal" (external off)
--   dir   = "up" | "down" | "left" | "right"  (where the external sits, extend mode)
--   scale = external scale, e.g. "1", "1.25", "1.5", "2"
-- Direction and scale survive reboots; the mode only lasts the session (a reboot starts extended,
-- so an "external only" setup can never leave you with a dark laptop and no monitor).

local mainMod = require("conf.programs").mainMod

local INTERNAL = "eDP-1"
local HOME = os.getenv("HOME")
local prefsFile = (os.getenv("XDG_STATE_HOME") or HOME .. "/.local/state") .. "/hypr-display"
local modeFile = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/"
    .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "default") .. "/display-mode"

local st = { ext = "HDMI-A-1", mode = "extend", dir = "up", scale = "1" }

local function read_kv(path)
    local f = io.open(path, "r")
    if not f then return end
    for line in f:lines() do
        local k, v = line:match("^(%w+)=(%S+)$")
        if k and st[k] then st[k] = v end
    end
    f:close()
end

local function save()
    local f = io.open(prefsFile, "w")
    if f then f:write("ext=", st.ext, "\ndir=", st.dir, "\nscale=", st.scale, "\n"); f:close() end
    f = io.open(modeFile, "w")
    if f then f:write("mode=", st.mode, "\n"); f:close() end
end

local function apply()
    local laptop = { output = INTERNAL, mode = "preferred", position = "auto", scale = "auto", vrr = 1 }
    local ext = { output = st.ext, mode = "preferred", scale = st.scale }
    if st.mode == "mirror" then
        ext.position, ext.mirror = "auto", INTERNAL
    elseif st.mode == "external" then
        laptop = { output = INTERNAL, disabled = true }
        ext.position = "0x0"
    elseif st.mode == "internal" then
        ext = { output = st.ext, disabled = true }
    else
        ext.position = "auto-" .. st.dir
    end
    -- whichever screen stays on goes first, so there is never a moment with no screen
    if st.mode == "external" then hl.monitor(ext); hl.monitor(laptop)
    else hl.monitor(laptop); hl.monitor(ext) end
end

-- restore: prefs always, mode only within this session (survives `hyprctl reload`)
read_kv(prefsFile)
read_kv(modeFile)
apply()

function SetDisplay(ext, mode, dir, scale)
    st.ext = ext ~= "" and ext or st.ext
    st.mode = mode or st.mode
    st.dir = dir or st.dir
    st.scale = tostring(scale or st.scale)
    save()
    apply()
end

-- plugging a screen in opens the OSD; unplugging it while the laptop is off turns the laptop back on
hl.on("monitor.added", function(m)
    if m and m.name ~= INTERNAL then
        hl.timer(function() hl.exec_cmd("qs ipc call displays open") end, { timeout = 1200, type = "oneshot" })
    end
end)
hl.on("monitor.removed", function(m)
    if m and m.name == st.ext and st.mode ~= "extend" then
        st.mode = "extend"
        save()
        hl.monitor({ output = INTERNAL, mode = "preferred", position = "auto", scale = "auto", vrr = 1 })
    end
end)

hl.bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd("qs ipc call displays toggle"))
