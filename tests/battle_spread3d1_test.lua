-- spread3d1 + expbar1 for another game's battle in the Colosseum UI (user 2027-01-01). Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
love = love or {}; love.timer = love.timer or { getTime = os.clock }
local S3 = require("src.battle.BattleStyle3D")
local p, m = { t = 0, xd = true }, {}
local lv, f = S3.expShown(p, m, 10, 0.5); check(lv == 10 and f == 0.5, "first seen: as it is")
S3.expShown(p, m, 11, 0.2); p.t = 0.4; lv, f = S3.expShown(p, m, 11, 0.2); check(lv == 10 and f > 0.5 and f < 1, "a level gained: the old level fills first " .. f)
p.t = 0.9; lv, f = S3.expShown(p, m, 11, 0.2); check(lv == 11 and f == 0, "then the new level from empty")
S3.expShown(p, m, 11, 0.2); p.t = 2; lv, f = S3.expShown(p, m, 11, 0.2); check(lv == 11 and math.abs(f - 0.2) < 1e-9, "and up to the real value")
lv, f = S3.expShown(p, m, 30, 0.1); check(lv == 30 and f == 0.1, "another POKeMON's far level: at once")
local Sp = require("src.colosseum.battle.fx.Spread4")
check(Sp.targetKind({ b = {}, d = { battle = { moves = { [120] = { target = 6 } } } } }, 120) == 6, "the move's kind is found in a borrowed UI")
-- hold3d1
local h, st = { n = 0 }, { p3 = { queue = { { t = "faint" } }, cur = { t = "motion" } }, ev3 = {} }
check(S3.holds(st, h), "the hits are still shown: wait"); st.p3.queue, st.p3.cur = {}, nil; check(not S3.holds(st, h), "all shown: on")
st.p3.fxDrains = { 1 }; check(S3.holds(st, h), "an HP bar still runs: wait"); st.p3.fxDrains = {}; st.ev3 = { 1 }; check(S3.holds(st, h), "a move not taken up yet: wait")
local _, fl = S3.holds({ p3 = { queue = { { t = "motion", motion = "faint" }, { t = "faint" } } } }, { n = 0 }); check(fl == true, "only falls left")
_, fl = S3.holds({ p3 = { queue = { { t = "faint" }, { t = "motion", motion = "damage" } } } }, { n = 0 }); check(fl == false, "a hit is still to come")
local k = 0; while S3.holds(st, h) and k < 5000 do k = k + 1 end; check(k <= S3.HOLD_MAX, "stuck: let go after " .. k); check(not S3.holds({}, { n = 0 }), "no 3D screen: never waits")
local s = io.open("src/battle/BattleStyle.lua", "rb"):read("*a"); check(s:find("e.targets[#e.targets + 1] = target", 1, true) ~= nil, "every target is passed on")
print(("battle_spread3d1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
