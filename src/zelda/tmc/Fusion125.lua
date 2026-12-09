-- Round 125: the world-event view drew Hyrule Town with the wrong tile graphics (port gap in Fusion32's view).
--
-- Seen in play (r125, Gina's fusion, Kinstone 66 -> world event 64, type 9 at the town's north waterfall): the view
-- showed green checker tiles, black stripes, magenta squares and a stray face round the pool, while the field's own
-- drawing of the same spot is clean (r120 room picture, `r125/shots/crop_town_we64.png`).
-- CARTRIDGE: Hyrule Town's tile graphics are swapped by region (HYRULE_TOWN_TILESET_MANAGER, the screen's region
-- picks the graphics group); the port's Field.updateTileSwap does it for the field from the camera.
-- PORT GAP: Fusion32 loads the event's room afresh (Room.load) and draws it at the event's scroll without that swap,
-- so a town event far from the default region showed the default graphics' tiles ("smeared" VRAM).
-- FIX: whenever the view's room is (re)loaded, Field.swapFor(assets, room, the view's camera, fresh groups) and
-- Room:applySwap, as Field.updateTileSwap does (with the oracle house's frame / house when slot 2 holds group 2).
-- Rooms without swap data are untouched (swapFor returns nothing).
local M = {}

-- the swap for the view's room at the view's camera (returns true when applied)
function M.apply(f, c)
  if not (f and c and c.room) then return false end
  local F = require("src.zelda.tmc.Field")
  local r = c.room
  local groups = {}
  local ok, spec = pcall(F.swapFor, f.assets, r, c.camX or 0, c.camY or 0, groups)
  c.room125 = r
  if not (ok and spec) then return false end
  if r.area == 0x02 and r.room == 0x00 and groups[2] == 2 and not r._oracleBuilt and F.buildOracleHouse then
    r._oracleBuilt = true
    pcall(F.buildOracleHouse, r, f:flag("global", F.FLAG_TATEKAKE_HOUSE), f:flag("global", F.FLAG_TATEKAKE_TOCHU))
  end
  pcall(r.applySwap, r, spec)
  return true
end

function M.install()
  local F32 = require("src.zelda.tmc.Fusion32")
  if F32._f125 then return end
  F32._f125 = true
  local start0, frame0 = F32.start, F32.frame
  M.start0, M.frame0 = start0, frame0
  F32.start = function(f, ...)
    local r = start0(f, ...)
    local c = f and f.fusion32
    if r and c and c.room and c.room125 ~= c.room then M.apply(f, c) end
    return r
  end
  F32.frame = function(f, ...)
    local r = frame0(f, ...)
    local c = f and f.fusion32
    if c and c.room and c.room125 ~= c.room then M.apply(f, c) end
    return r
  end
end

M.install()

return M
