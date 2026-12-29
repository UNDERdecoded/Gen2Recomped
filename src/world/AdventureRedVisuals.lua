-- Visual corrections read from the patched Adventure Red cartridge.
--
-- These are map-cell state corrections, not replacement art.  The live
-- cartridge bedroom tilemap uses metatiles 655 and 663 for the two upper TV
-- cells on MAP_G04_N01; the exported layout contains the grass states 654 and
-- 662 in those slots.  Keep the source IDs and expected originals beside the
-- patch so a future extractor can remove it once it preserves that state.

local M = {}

local MAP_PATCHES = {
  MAP_G04_N01 = {
    { x = 6, y = 4, from = 654, to = 655 },
    { x = 7, y = 4, from = 662, to = 663 },
  },
}

function M.apply(map)
  local patches = map and MAP_PATCHES[map.id]
  if not patches then return 0 end
  map.gen3LayerOverrides = map.gen3LayerOverrides or {}
  local changed = 0
  for _, p in ipairs(patches) do
    if map:blockAt(p.x, p.y) == p.from then
      -- The cartridge's TV metatiles carry only the upper casing layer; the
      -- exported layout lost that state and left the floor metatiles there.
      -- Keep the cartridge metatile for collision/behaviour, but tell the
      -- compositor to draw the original floor first and the cartridge TV
      -- layer over it.  The TV roof and the transparent pixels share the
      -- cartridge's bottom layer, so replacing that layer outright either
      -- loses the roof or exposes the black map backdrop.
      map.gen3LayerOverrides[p.x .. ":" .. p.y] = {
        bottom = p.from,
        bottomOverlay = p.to,
        top = p.from,
      }
      map:setBlock(p.x, p.y, p.to)
      changed = changed + 1
    end
  end
  return changed
end

return M
