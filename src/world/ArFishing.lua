-- ADVENTURE RED'S FISHING ROD.
-- One rod (item 264), and the ROM calls it a Super Rod: gItems[264] has secondaryId 2 and the ordinary rod routine as its field
-- use, so it rolls slots 6-10 of the map's own fishing list, half of all casts bite, and it may be used while surfing.
local M = {}
M.ITEM = "FISHING_ROD"
local ROD = "SUPER_ROD"

function M.active() return require("src.core.GameVersion").get() == "adventure_red" end
function M.isRod(id) return id == M.ITEM and M.active() end

-- what this cast hooks: { species, level }, or nil for not even a nibble
function M.roll(data, mapDef, mapId, save, rng)
  rng = rng or love.math.random
  local Encounter = require("src.world.Encounter")
  local def = Encounter.forMap(data, mapDef, mapId, nil, save)
  local fish = def and def.fish
  local rod = fish and fish.rods and fish.rods[ROD]
  if not (rod and fish.slots) or rng(0, 1) == 1 then return nil end
  local r = rng(0, (fish.rodSpan or 100) - 1)
  for i, upto in ipairs(rod.buckets) do
    if r < upto then
      local slot = fish.slots[rod.first + i - 1]
      if slot and data.pokemon[slot.species] then return Encounter.fromSlot(slot, rng) end   -- (an empty slot holds 0)
      return nil
    end
  end
end

return M
