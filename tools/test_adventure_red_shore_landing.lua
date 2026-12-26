-- A swimmer may step ashore, but not onto somebody standing there: he is at elevation 1 and they at 3, so the plain "is
-- anybody here" question said no and Red walked onto Tate on Route 21.  CanStopSurfing asks it at the shore's own level.
package.path = "./?.lua;" .. package.path
local GameVersion = require("src.core.GameVersion"); GameVersion.set("adventure_red")
local Collision = require("src.world.Collision")
local map = { inBounds = function(_, x, y) return x >= 0 and x < 3 and y == 0 end, isWaterCell = function(_, x) return x == 0 end,
  isWalkableCell = function(_, x) return x > 0 end, cellElevation = function(_, x) return x == 0 and 1 or 3 end,
  elevationBlocks = function(self, e, x) return e ~= self:cellElevation(x) end, cellTile = function() return 0 end }
local red = { cellX = 0, cellY = 0, elevation = 1, surfing = true }
local tate = { cellX = 1, cellY = 0, elevation = 3 }
assert(Collision.mayEnter(map, { red }, red, 1, 0, "right"), "an empty shore")
local ok, why = Collision.mayEnter(map, { red, tate }, red, 1, 0, "right")
assert(not ok and why == "entity", tostring(why))
tate.cellX = 2; assert(Collision.mayEnter(map, { red, tate }, red, 1, 0, "right"), "somebody further along")
-- plain FireRed is left as it was
GameVersion.set("firered"); tate.cellX = 1; assert(Collision.mayEnter(map, { red, tate }, red, 1, 0, "right"), "firered")
print("PASS adventure red shore landing")
