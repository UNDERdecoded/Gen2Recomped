-- arrowwide1 (user 2027-01-01): the target arrow goes with its HP box in widescreen; a later target of a move is still found. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
love = love or {}; love.timer = love.timer or { getTime = os.clock }
local H, T = require("src.colosseum.render.gfx.GfxHud10"), require("src.colosseum.front.Target8")
local W = { bounds = function(_, id) return ({ L = { x = 20, w = 150 }, R = { x = 450, w = 150 } })[id] end }
local ui = { s = 2, ox = 320, oy = 0 }
H._installed = true; H._view = { x = 0, y = 0, w = 1920, h = 960 }
check(T.shift(W, ui, "L") == -160 and T.shift(W, ui, "R") == 160, "the arrow goes out with its box")
H.mode = "game"; check(T.shift(W, ui, "L") == 0, "GAME layout: where the game put it"); H.mode = "wide"
H._view = { x = 320, y = 0, w = 1280, h = 960 }; check(T.shift(W, ui, "R") == 0, "4:3: nothing moves"); check(T.shift(W, ui, nil) == 0, "no box: nothing")
local C = require("src.colosseum.battle.Cam36Battle"); local a, b = {}, {}
check(C.moreHits({ queue = { { t = "msg" }, { t = "motion", motion = "faint", mon = a }, { t = "motion", motion = "damage", mon = b } } }, { [b] = true }), "a second target still waits after the first fainted")
check(not C.moreHits({ queue = { { t = "motion", motion = "attack", mon = a }, { t = "motion", motion = "damage", mon = b } } }, { [b] = true }), "the next move's hit is not this one's")
print(("colosseum_arrowwide1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
