-- canvasleak1: a draw that fails half way leaves no canvas and no push behind. Pure, with a stand-in for love.graphics.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local st, cur = {}, nil
love = { graphics = { push = function() st[#st + 1] = cur or false end, pop = function() cur = table.remove(st) or nil end,
  getStackDepth = function() return #st end, setCanvas = function(c) cur = c end, getCanvas = function() return cur end } }
local G = require("src.core.GfxStack")
local g = love.graphics
check(G.run(function() g.setCanvas("card") end) and cur == nil and #st == 0, "a good draw")
local ok, e = G.run(function() g.setCanvas("card"); g.push("all"); g.setCanvas("inner"); g.push("all"); error("no memory", 0) end)
check(not ok and e == "no memory" and cur == nil and #st == 0, "a failed draw two levels deep")
g.setCanvas("scene"); G.run(function() g.setCanvas("card"); error("x", 0) end); check(cur == "scene" and #st == 0, "the canvas that was set before is back"); g.setCanvas()
check(not G.beforePresent(), "a clean frame"); g.push("all"); g.setCanvas("left"); g.push("all"); check(G.beforePresent() and cur == nil and #st == 0, "an open one is closed before the picture is shown")
local m = io.open("main.lua", "rb"):read("*a"); check(m:find("GfxStack\").beforePresent", 1, true) ~= nil, "main.lua asks for it")
print(("gfxstack: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
