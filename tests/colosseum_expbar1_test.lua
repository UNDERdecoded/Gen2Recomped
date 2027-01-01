-- expbar1 + roomcam1 (user 2027-01-01): the EXP bar fills in the original's time; the framing camera keeps the player's own zoom. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local X, I = require("src.colosseum.battle.ExpBar1"), require("src.colosseum.SummaryImport")
check(math.abs(X.seconds(0, 100, 100) - 100 / 60) < 1e-9, "a whole bar: 100 frames"); check(X.seconds(0, 1, 1000) == 15 / 60, "at least 15 frames")
local m = { growth = 0, level = 12 }
local e10, e11, e12, e13 = I.expFor(0, 10), I.expFor(0, 11), I.expFor(0, 12), I.expFor(0, 13)
local w = X.weave(m, 10, e10 + 5, e12 + 3, { { t = "lvl19", level = 11 }, { t = "lvl19", level = 12 } })
local t = {}; for _, e in ipairs(w) do t[#t + 1] = e.t end
check(table.concat(t, " ") == "exp1bar lvl19 exp1bar lvl19 exp1bar exp1end", "two levels: " .. table.concat(t, " "))
check(w[1].from == e10 + 5 and w[1].to == e11 and w[3].from == e11 and w[3].to == e12 and w[5].from == e12 and w[5].to == e12 + 3 and w[5].lv == 12, "each bar starts where the last ended")
w = X.weave(m, 12, e12, e12 + 4, {}); check(#w == 2 and w[1].to == e12 + 4, "no level: one bar"); check(#X.weave(m, 100, 5, 9, {}) == 0, "level 100: none")
local self = { t = 2 }; local e = { mon = { growth = 0, exp1 = {} }, from = 0, to = 10, t0 = 1, secs = 2 }
check(not X.step(self, e) and e.mon.exp1.exp == 5, "half way"); self.t = 3; check(X.step(self, e) and e.mon.exp1.exp == 10, "full")
local v = X.view({ level = 12, exp = 99, hp = 7, exp1 = { lv = 11, exp = 50 } }); check(v.level == 11 and v.exp == 50 and v.hp == 7, "the box shows the old level meanwhile")
check(not X.shows({ b = { sides = { { active = {} } } } }, m), "not on the field: no bar")
print(("colosseum_expbar1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
