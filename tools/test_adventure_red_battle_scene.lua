-- Adventure Red's battle backdrop: a leader's and a champion's own room, then the map header's scene, then the terrain
-- (GetBattleTerrainOverride 0800FC2C); and the terrain follows FireRed's BattleSetup_GetTerrainId.
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local G = require("src.battle.Gen3Battle")
local rows = { order = { "NORMAL", "GYM", "INDOOR_1" }, images = { GYM = "g", INDOOR_1 = "i", LEADER = "l", CHAMPION = "c" }, classes = { [84] = "LEADER", [90] = "CHAMPION" } }
local function game(scene, mapType) return { data = { constants = { gen3BattleScenes = rows } }, overworld = { player = {}, map = { def = { battleScene = scene, mapType = mapType } } } } end
assert(G.sceneFor(game(2), { kind = "wild" }) == "INDOOR_1")
assert(G.sceneFor(game(1), { kind = "trainer", trainer = { class = 50 } }) == "GYM")
assert(G.sceneFor(game(1), { kind = "trainer", trainer = { class = 84 } }) == "LEADER")
assert(G.sceneFor(game(0), { kind = "trainer", trainer = { class = 90 } }) == "CHAMPION")
assert(G.sceneFor(game(0), { kind = "wild" }) == nil)
assert(G.terrainFor(game(0, "INDOOR")) == "BUILDING")
assert(G.terrainFor(game(0, "ROUTE")) == "PLAIN")
-- the ground under the player decides: grass, the open sea, a pond, sand (an Adventure Red cache carries no behaviour names)
local function on(b, mapType) local g = game(0, mapType or "ROUTE"); g.overworld.player = { cellX = 1, cellY = 1 }; g.overworld.map.cellBehaviour = function() return b end; return G.terrainFor(g) end
assert(on(0x02) == "GRASS" and on(0x15) == "WATER" and on(0x10) == "POND" and on(0x21) == "SAND" and on(0x00) == "PLAIN")
assert(on(0x02, "UNDERWATER") == "GRASS" and on(0x00, "UNDERWATER") == "UNDERWATER" and on(0x08, "UNDERGROUND") == "CAVE")
print("PASS adventure red battle scene")
