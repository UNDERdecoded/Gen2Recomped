-- Round 116: a thrown object flies over ACT_TILE_116 ($74, SURFACE_EDGE).
--
-- CARTRIDGE BEHAVIOUR (src/playerItem/playerItemHeldObject.c,
-- PlayerItemHeldObject_SubAction2): while a thrown object still has speed,
--   if GetActTileRelativeToEntity(super, gUnk_081320C4[dir >> 2],
--       gUnk_081320C4[(dir >> 2) + 1]) == ACT_TILE_116  -> LinearMoveUpdate
--       (the move ignores the tile collision);
--   else if GetCollisionDataAtEntity(super) is not COLLISION_DATA_36 / _38
--       -> ProcessMovement10 (walls stop it);
--   (and on COLLISION_DATA_36 / _38 it does not move that frame).
-- gUnk_081320C4 = { 0, -6, 6, 0, 0, 6, -6, 0 }: 6 px ahead in the throw's
-- direction (up / right / down / left).  ACT_TILE_116 is a fountain's or a
-- pool's stone rim: the Great Fairies' fountains wait for a FX_WATER_SPLASH
-- (sub_0808747C) and Link cannot walk past the rim, so the cartridge's way to
-- wake one is an object thrown over it into the water.  Before this round the
-- port's thrown bombs (Bombs.lua) and pots (PotCarry.lua) stopped at the rim.
--
-- Used from one anchored line each in Bombs.lua (carryFrame) and
-- PotCarry.lua (updateThrown).
local M = {}

M.ACT_EDGE = 0x74
M.COLL_STILL = { [0x24] = true, [0x26] = true } -- COLLISION_DATA_36 / _38
local AHEAD = 6

local function actAt(f, x, y, layer)
  local r = f.room
  if not (r and r.tileType) then return nil end
  local tx, ty = math.floor(x / 16), math.floor(y / 16)
  local ov = r.actOverride34 and r.actOverride34[(layer or 1) * 0x10000 + ty * 64 + tx]
  if ov then return ov end
  local t = r:tileType(layer or 1, tx, ty)
  if not t or t >= 0x4000 then return nil end
  return f.assets and f.assets.actTile and f.assets.actTile[t] or nil
end
M.actAt = actAt

-- the probe point 6 px ahead of (x, y) for a move of (vx, vy): the cartridge's
-- direction is one of the four throw directions, so the larger axis decides
function M.ahead(x, y, vx, vy)
  if vx == 0 and vy == 0 then return x, y end
  if math.abs(vx) >= math.abs(vy) then return x + (vx > 0 and AHEAD or -AHEAD), y end
  return x, y + (vy > 0 and AHEAD or -AHEAD)
end

-- "edge": LinearMoveUpdate (no collision), "still": no move this frame,
-- nil: the caller's ProcessMovement10
function M.moveKind(f, x, y, vx, vy, layer)
  if (vx or 0) == 0 and (vy or 0) == 0 then return nil end
  local ax, ay = M.ahead(x, y, vx, vy)
  if actAt(f, ax, ay, layer) == M.ACT_EDGE then return "edge" end
  local r = f.room
  if r and r.coll and r.tw then
    local tx, ty = math.floor(x / 16), math.floor(y / 16)
    local c = (r.coll[(layer == 2) and 2 or 1] or {})[ty * r.tw + tx]
    if c and M.COLL_STILL[c] then return "still" end
  end
  return nil
end

return M
