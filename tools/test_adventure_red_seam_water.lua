-- A step over a map border onto the neighbour's water: refused on foot, open to a surfer (Pallet Town's south shore, Route 21).
package.path = "./?.lua;" .. package.path
love = love or {}
local GameVersion = require("src.core.GameVersion"); GameVersion.set("adventure_red")
local Overworld = require("src.world.OverworldController")
local cross = (Overworld.OverworldState or Overworld).crossConnection
assert(cross, "crossConnection")
-- the neighbour: water (1), dry land (3), a wall
local dest = { id = "SEA", width = 3, height = 1, collisionCells = { 0, 0, 1 }, elevationCells = { 1, 3, 0 } }
local function step(x, player, scripted)
  local entered
  local self = { player = player, connectionLanding = function() return dest, {}, x, 0, { map = "SEA" } end,
    setMap = function() entered = true; error("entered") end }
  pcall(cross, self, "down", { map = "SEA" }, scripted)
  return entered == true
end
local function red(e, surfing) return { cellX = 0, cellY = 0, elevation = e, surfing = surfing, facing = "down" } end
assert(not step(0, red(3)), "nobody walks onto the sea")
assert(step(0, red(3, true)), "Surf from the shore carries over the border")
assert(step(0, red(1, true)), "a swimmer swims on")
assert(step(1, red(3)), "land to land")
assert(step(1, red(1)), "coming ashore stays open")
assert(not step(2, red(3)), "a wall is a wall")
assert(step(0, red(3), true), "a scene goes where it likes")
GameVersion.set("firered"); assert(step(0, red(3)), "plain FireRed is left as it was")
print("PASS adventure red seam water")
