-- Offline test for FloatRoll (conf/float.lua): stubs hl, rotates 3 windows both ways,
-- checks nothing ends up off screen and that reverse undoes forward.  Run: lua tests/float_roll.lua
local src = io.open(os.getenv("HOME") .. "/.config/hypr/conf/float.lua"):read("a")
local body = src:sub(src:find("local rolls = {}", 1, true), src:find("-- want: true = float", 1, true) - 1)
local mon = { y = 0, height = 1800, scale = 2 }
local wins = {}
for i, s in ipairs({ { 80, 10, 600, 400 }, { 300, 200, 1200, 700 }, { 520, 390, 500, 300 } }) do
    wins[i] = { address = "w" .. i, at = { x = s[1], y = s[2] }, size = { x = s[3], y = s[4] }, monitor = mon }
end
local z = {}
local env = setmetatable({ floatWs = { [1] = true }, cascade_area = function() return 72, 6, 1362, 852 end,
    FloatFocus = function() end, hl = {
        get_active_workspace = function() return { id = 1 } end,
        get_windows = function() return { table.unpack(wins) } end,
        dispatch = function(f) f() end, timer = function(f) f() end, animation = function() end,
        dsp = { window = {
            move = function(a) return function() a.window.at = { x = a.x, y = a.y } end end,
            tag = function() return function() end end,
            alter_zorder = function(a) return function() z[#z + 1] = a.window.address end end } },
    } }, { __index = _G })
load(body, "roll", "t", env)()
local function roll(step)
    z = {}; env.busy = false; env.FloatRoll(step)
    for _, w in ipairs(wins) do
        assert(w.at.x >= 72 and w.at.y >= 6 and w.at.x + w.size.x <= 1434 and w.at.y + w.size.y <= 858, "offscreen")
    end
    return table.concat(z, " ")
end
local function run(step) local t = {}; for i = 1, 4 do t[i] = roll(step) end; return table.concat(t, " | ") end
print("fwd ", run(1)); print("rev ", run(-1))
local a = roll(1); roll(-1); assert(roll(1) == a, "reverse does not undo"); print("PASS")
