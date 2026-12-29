-- The special floors of Adventure Red (the importer used to stop before them): ice slides, some tiles are walls from one side,
-- counters are talked across, and a hole is no door.  Behaviour numbers are the hack's own, after the manifest's remap (its ice is $23 -> $20).
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local sets = dofile(os.getenv("POKEPORT_DATA_DIR") .. "/tilesets.lua"); local maps = dofile(os.getenv("POKEPORT_DATA_DIR") .. "/maps.lua")
local n, cells = 0, 0
for id, t in pairs(sets) do if type(t) == "table" and t.collision then
  n = n + 1; assert(t.iceBehaviours and #t.iceBehaviours == 1 and t.iceBehaviours[1] == 0x20, id)
  assert(next(t.sideWalls or {}) and next(t.counterTiles or {}), id); assert(t.warpHoleBehaviours[1] == 0x66, id)
end end
assert(n > 60, n)
-- the passage of Seafoam (1.87) has the sliding floor; its first ice cell from the west exit is (12,21) (measured in the original)
local m = maps.MAP_G01_N87; local ts = sets[m.tileset]
local function behaviour(x, y) local i = (y * m.width + x) * 2; local lo, hi = m.blocks:byte(i + 1, i + 2); return ts.collision[(hi * 256 + lo) % 1024 + 1] end
assert(behaviour(12, 21) == 0x20 and behaviour(12, 22) == 0)
for y = 0, m.height - 1 do for x = 0, m.width - 1 do if behaviour(x, y) == 0x20 then cells = cells + 1 end end end
assert(cells > 100, cells)
print("PASS adventure red special floors " .. n .. " " .. cells)
