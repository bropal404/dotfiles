-- Shared helpers: toast(title, body, icon) and hb(key, action, opts) = Hyper bind.

local p = require("conf.programs")

-- Transient confirmation toast via Quickshell (scripts/toast); falls back to a notification.
local function toast(title, body, icon)
    hl.exec_cmd(string.format("%s/.config/hypr/scripts/toast %q %q %q", os.getenv("HOME"), title, body or "", icon or ""))
end

local function hb(key, action, opts) hl.bind(p.hyper .. " + " .. key, action, opts) end

return { toast = toast, hb = hb }
