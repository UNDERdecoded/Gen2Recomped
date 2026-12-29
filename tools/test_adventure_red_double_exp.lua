-- A double battle whose LEFT player slot has fallen (self.player is nil) and whose right one knocks a foe out with a level-up:
-- awardExp used to index self.player and crash (found on Zayn's Butterfree and Beedrill, Chapter 3, 2026-12-22).
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local BattleState = require("src.battle.BattleState")
local Experience = require("src.battle.Experience")
local function mon(name, hp) return { species = "X", nickname = name, level = 5, hp = hp, exp = 0, stats = { hp = 20 }, moves = {} } end
local left, right = mon("LEFT", 0), mon("RIGHT", 12)
Experience.normalize = function() end
Experience.apply = function(_, m) m.level = 6; return { 6 }, 50, { {} } end
Experience.movesLearnedAt = function() return {} end
local data = { pokemon = { X = { name = "X", types = {} } }, items = {}, constants = {} }
local b = setmetatable({ data = data, kind = "trainer", queue = {}, participants = { [left] = true, [right] = true },
  game = { data = data, save = { party = { left, right }, inventory = {} } } }, { __index = BattleState })
b:awardExp({ mon = { level = 7 }, def = {} })
assert(right.level == 6 and b.leveledUp[right], "the partner did not get its experience")
assert(not (b.leveledUp or {})[left], "a fainted Pokemon got experience")
print("PASS adventure red double battle experience")
