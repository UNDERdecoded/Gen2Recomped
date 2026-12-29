-- Levels past 100: the patched ROM's experience curves have 256 entries, and battles (0x21CFA) and Rare Candies (0x41834)
-- stop at 255; only the day care (0x45648) stops at 100.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = require("tests.love_stub")
local GameVersion = require("src.core.GameVersion"); GameVersion.set("adventure_red")
local Data = require("src.core.Data"); Data:load()
local Pokemon, Growth, Experience = require("src.pokemon.Pokemon"), require("src.pokemon.Growth"), require("src.battle.Experience")
local ItemEffects, DayCare = require("src.inventory.ItemEffects"), require("src.pokemon.DayCare")
local checks, failed = 0, 0
local function same(what, got, want)
  checks = checks + 1
  if got == want then print("ok " .. what) else failed = failed + 1; print(("FAIL %s: got %s, wanted %s"):format(what, tostring(got), tostring(want))) end
end
same("level cap", Data.constants.levelCap, 255)
for rate, want in pairs({ MEDIUM_FAST = { 1000000, 1030000, 9610052 }, MEDIUM_SLOW = { 1059860, 1093117, 12091060 }, SLOW = { 1250000, 1287627, 12965700 }, FAST = { 800000, 824261, 10409100 }, ERRATIC = { 600000, 618500, 9435000 }, FLUCTUATING = { 1619537, 1708616, 18261716 } }) do
  for i, level in ipairs({ 100, 101, 255 }) do same(rate .. " " .. level, Growth.expForLevel(rate, level), want[i]) end
end
local foe = Data.pokemon.SNORLAX
local mon = Pokemon.new(Data, "SNORLAX", 100); same("level 100 exp", mon.exp, 1250000)
mon.exp = 1287626; Experience.apply(Data, mon, foe, 100, true, 1)
same("101 after a fight", mon.level, 101)
local top = Pokemon.new(Data, "SNORLAX", 255); local hp = top.stats.hp
same("level 255 HP", hp, math.floor((2 * foe.baseStats.hp + top.ivs.hp) * 255 / 100) + 255 + 10)
Experience.apply(Data, top, foe, 255, true, 1); same("255 stays", top.level, 255)
local candy = Pokemon.new(Data, "SNORLAX", 254)
local save = { party = { candy }, bag = {}, inventory = {}, options = {}, flags = {}, player = { name = "RED" }, pokedex = { seen = {}, owned = {} }, badges = {} }
same("a candy at 254", ItemEffects.use(Data, save, "RARE_CANDY", candy), "consumed"); same("one level", candy.level, 255)
same("none at 255", ItemEffects.use(Data, save, "RARE_CANDY", candy), "failed")
local function boarded(level, steps) local m = Pokemon.new(Data, "SNORLAX", level); return (DayCare.pendingLevel(Data, { mon = m, steps = steps })) end
same("day care stops at 100", boarded(99, 3000000), 100); same("and leaves a 160 alone", boarded(160, 5000000), 160); same("day care below", boarded(50, 0), 50)
print(("%s: %d checks, %d failed"):format(failed == 0 and "PASS" or "FAIL", checks, failed))
if failed > 0 then os.exit(1) end
