-- Round 146: LADDER_UP's second tile is the one ABOVE it (port bug: the port used the tile below).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/ladderUp.c, include/entity.h, src/scroll.c):
--   action 3, type2 0:
--     Link above it (player y < its y): if Link is not on a ladder (floor_type != SURFACE_LADDER) and its tile is
--       SPECIAL_TILE_23 -> SPECIAL_TILE_35 on its tile, RestorePrevTileEntity(COORD_TO_TILE_OFFSET(this, 0, 16)).
--     else: its tile not SPECIAL_TILE_23 -> SPECIAL_TILE_23 on its tile and, on COORD_TO_TILE_OFFSET(this, 0, 16),
--       SPECIAL_TILE_23 (type 0) / SPECIAL_TILE_20 (type 1).
--   COORD_TO_TILE_OFFSET(e, xOff, yOff) is TILE(x - xOff, y - yOff): the offset tile is the one 16 px ABOVE.
--   SPECIAL_TILE_20's act tile is ACT_TILE_241, one of UpdateDoorTransition's door acts (63 / 241 / 40 / 41): the
--   exit rectangle right above a ladder (e.g. Caves_Boomerang's ladders up into the four trees, (x, y - 20)) fires
--   while Link climbs through that upper tile -- no special case is needed.
--
-- The port (LadderUp.lua, round 18) wrote the second tile BELOW the ladder and made up for the missing door tile with
-- a SIMPLIFIED "Link at the ladder's top, pushing up: the area exit right above it".  In Caves_Boomerang's centre
-- (the SOUGEN_06_HASHIGO ladder to the Magic Boomerang's big chest) that sent Link back to North Hyrule Field from
-- the ladder's top: the arrival from the field ((168, 216), facing down) stood on a ladder tile with the room's wall
-- under it, every key grabbed the ladder again, and the big chest above could not be reached.  With the tile above,
-- the arrival tile is the room's own floor and the chest is walked to round the ladder; the ladder's upper tile
-- carries the door act for the way back up.
--
-- Kept from the port: the north-border exit of a ladder at the room's top edge (its y <= $30), Link pushing up at
-- the top (LadderUp.lua's branch; the cartridge's border warps take over there).
-- No ROM data here: tile ids and flags are the decomp's named constants.
local L = require("src.zelda.tmc.LadderUp")

local M = {}
M.OFF = false -- tests / before-after runs: the port's old ladder (tile below + the top exit)

local SP20, SP23, SP35 = 0x4014, 0x4017, 0x4023 -- SPECIAL_TILE_20 / 23 / 35

local old = L.update
M.old = old

local function mapName(layer) return layer == 2 and "top" or "bottom" end

-- one frame of LadderUp's action 3 (type2 0) as on the cartridge; returns true when handled
function M.ladderStep(f, e)
  if M.OFF or e.action ~= 3 or (e.type2 or 0) ~= 0 then return false end
  local r = f.room
  if not (r and r.tileType and r.setTile) then return false end
  local layer = e.layer or 1
  local tx, ty = math.floor(e.x / 16), math.floor(e.y / 16)
  local p = f.player
  -- the room's top edge: the port's north-border exit (no tile above to carry a door act)
  if e.y <= 0x30 then return false end
  local cur = r:tileType(layer, tx, ty)
  if p and math.floor(p.y) < math.floor(e.y) then
    if not p.climbing and cur == SP23 then
      r:setTile(layer, tx, ty, SP35)
      if e.prevAbove146 ~= nil then r:setTile(layer, tx, ty - 1, e.prevAbove146) end
    end
  elseif cur ~= SP23 then
    local above = r:tileType(layer, tx, ty - 1)
    if above ~= SP23 and above ~= SP20 and r.maps and r.maps[mapName(layer)] and r.tw then
      e.prevAbove146 = r.maps[mapName(layer)][(ty - 1) * r.tw + tx]
    end
    r:setTile(layer, tx, ty, SP23)
    r:setTile(layer, tx, ty - 1, (e.form or 0) == 0 and SP23 or SP20)
  end
  return true
end

L.update = function(f, e)
  if M.ladderStep(f, e) then return end
  return old(f, e)
end

return M
