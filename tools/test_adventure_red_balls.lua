-- Adventure Red's catches use the ROM's own sum (0802D508-0802D760), not Gen 1's: the importer must find the ball table and the
-- switch at FireRed's addresses, and the Dive Ball must know the seabed by the map's type.
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local constants = dofile(os.getenv("POKEPORT_DATA_DIR") .. "/constants.lua")
local rec = assert(constants.gen3Balls, "no ball table was imported")
local Catching, records = require("src.battle.Catching"), {}
Catching.registerInto({ get = function(_, k) return records[k] end, register = function(_, k, v) records[k] = v end,
  override = function(_, k, v) records[k] = v end }, { constants = constants }, "test")
local function odds(ball, ctx) return require("src.battle.Gen3Catching").odds(rec, ball, ctx) end
local krabby = { catchRate = 225, maxHP = 58, hp = 58, level = 30, targetDef = { types = { "WATER" } } }
assert(odds("POKE_BALL", krabby) == 75 and odds("GREAT_BALL", krabby) == 112 and odds("ULTRA_BALL", krabby) == 150)
assert(odds("NET_BALL", krabby) == 225 and odds("DIVE_BALL", krabby) == 75 and odds("PREMIER_BALL", krabby) == 75)
krabby.underwater = true; assert(odds("DIVE_BALL", krabby) == 262)
-- through the battle's own door: on the seabed the Dive Ball never fails, on land the worst roll makes it fail
local mon, def = { species = "KRABBY", level = 30, hp = 58, stats = { hp = 58 } }, { catchRate = 225, types = { "WATER" } }
local function throw(ball, mapType)
  local battle = { game = { save = {}, overworld = { map = { def = { mapType = mapType } } } } }
  return (Catching.attempt(ball, mon, def, function(_, hi) return hi end, nil, { ballDef = records[ball], battle = battle }))
end
assert(throw("DIVE_BALL", "UNDERWATER") == true and throw("DIVE_BALL", "ROUTE") == false and throw("MASTER_BALL", "ROUTE") == true)
print("PASS adventure red balls")
