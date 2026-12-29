-- Which tiles start a wild battle, and from which list, is the ROM's own marking per metatile (attribute bits 24-26).  The
-- seabed under Route 19 rolls the WATER list on foot, and a tileset without the marking must keep the old rules (nil).
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local Map = require("src.world.Map")
local ids = { [0] = 0, 1, 2 }
local m = setmetatable({ tileset = { encounterKinds = "012" }, inBounds = function(_, x) return x >= 0 and x < 4 end,
  blockAt = function(_, x) return ids[x] or 9 end }, Map)
assert(m:encounterKind(0, 0) == false and m:encounterKind(1, 0) == "grass" and m:encounterKind(2, 0) == "water")
assert(m:encounterKind(3, 0) == false, "a block past the table has no wild Pokemon")
assert(m:encounterKind(-1, 0) == false, "nothing off the map")
m.tileset = {}; assert(m:encounterKind(1, 0) == nil, "no marking: the old rules answer")
-- the imported data itself: digits only (3-7 come from entries past a table's end and mean "none", as in the ROM), both lists present
local sets = dofile(os.getenv("POKEPORT_DATA_DIR") .. "/tilesets.lua"); local n, land, sea = 0, 0, 0
for _, t in pairs(sets) do
  local k = type(t) == "table" and t.encounterKinds
  if k then n = n + 1; assert(not k:find("[^0-7]")); if k:find("1") then land = land + 1 end; if k:find("2") then sea = sea + 1 end end
end
assert(n > 50 and land > 10 and sea > 10, n .. " " .. land .. " " .. sea)
print("PASS adventure red encounter kinds " .. n .. " " .. land .. " " .. sea)
