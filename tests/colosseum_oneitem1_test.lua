-- oneitem1 + prizeline1 (user 2027-01-01): one potion heals one POKeMON; every + trainer pays and says so. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
love = love or {}; love.timer = love.timer or { getTime = os.clock }; love.graphics = love.graphics or {}
package.loaded["src.colosseum.field.GameWindows"] = setmetatable({}, { __index = function() return function() end end })
local B = require("src.colosseum.field.FieldBag")
local used = 0
local st = { bag = { [13] = 1 }, party = { { hp = 1, max = 50 }, { hp = 1, max = 50 }, { hp = 1, max = 50 } } }
local shop = { st = st }
function shop:add(id, d) local v = math.max(0, (st.bag[id] or 0) + d); st.bag[id] = v > 0 and v or nil end
local bag = setmetatable({ f = { gadget = false, cache = {}, scripts = { shop = shop } }, stats = {} }, { __index = B })
bag.useOn = function(self, id, i) used = used + 1; st.party[i].hp = 21; shop:add(id, -1); self.ui.note = "healed"; return true end
bag.party = function() return st.party end
bag.ui = { kind = "party", sel = 1, use = 13, back = {} }
bag:keypressed("return"); check(used == 1 and bag.ui.note:find("none left"), "the one potion is used: " .. tostring(bag.ui.note))
bag:keypressed("down"); bag:keypressed("return"); bag:keypressed("down"); bag:keypressed("return")
check(used == 1 and st.party[2].hp == 1 and st.party[3].hp == 1, "it heals nobody else (" .. used .. ")"); check(bag.ui.note == "None left.", "and says so")
st.bag[13] = 2; bag.ui.sel = 2; bag:keypressed("return"); bag.ui.sel = 3; bag:keypressed("return"); check(used == 3 and not st.bag[13], "two more heal two")
local H = require("src.colosseum.plus.hm.HmItems"); check(bag:hasLeft(H.idOf(1)) and not bag:hasLeft(13), "an HM disc is never used up")
-- the money
local P, PB = require("src.colosseum.battle.Prize25"), require("src.colosseum.plus.PlusBattle")
local function won(spec) local app = { f = {}, plusSpec = spec, queue = { { t = "x" }, { t = "finish" } } }; P.pay(app); return app.queue end
local q = won({ kind = "trainer", prize = 640 }); check(#q == 3 and q[2].id == P.TEXT_GOT and q[2].vars[P.CODE.MONEY] == "640" and q[3].t == "finish", "the + trainer's winnings are shown before the end")
check(#won({ kind = "trainer", prize = 0 }) == 2, "nothing won, no line")
local T = { mons = { { species = 1, level = 12 } }, prize = 0 }
check(PB.trainerSpec("p1.hand1", T).prize == 480, "a guard of the start pays by level"); check((PB.trainerSpec("light.x", T).prize or 0) == 0, "the LIGHT ritual does not")
T.prize = 700; check(PB.trainerSpec("i1.dace", T).prize == 700, "a set prize stays")
print(("colosseum_oneitem1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
