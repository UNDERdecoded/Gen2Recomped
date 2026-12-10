-- Round 132: the Tektite's turn on climbable / ladder act tiles (tektite.c sub_0802F300).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/enemy/tektite.c, sub_0802F300 -- the jump, action 2):
--   after ProcessMovement0 and BounceUpdate, when the jump is not over (not BOUNCE_INIT_NEXT):
--     if (super->collisions != COL_NONE)                         sub_0800417E (bounce off the wall)
--     else if ((GetActTileAtEntity(super) & 0xf0) == 0x50)        direction = (direction + 0x10) & 0x1F
--   GetActTileAtEntity (asm/src/code_080043E8.s) is the act tile under the entity on its own layer, so the
--   whole ACT_TILE_80 .. ACT_TILE_95 row turns a jumping Tektite round: ACT_TILE_80 ($50, SURFACE_CLIMB_WALL --
--   Mt. Crenel's Grip Ring walls), ACT_TILE_83 ($53, SURFACE_LADDER) and the rest of $5x.
-- PORT: EnemyCrenel's C.tektite had the first branch (hx / hy from move0) but not the second, so a Tektite
--   jumping at Link kept going over a climb wall or a ladder instead of turning back.  EnemyCrenel calls
--   M.reverses(E, e) in that branch's place (one anchored line); this module only reads the room's tile and
--   the import's act-tile table.
-- Numbers here are engine enum values (the act-tile row $50 / mask $F0, the half turn $10, mask $1F) from the
-- decomp, not ROM data.
local bit = require("bit")
local band = bit.band

local M = {}

M.ROW, M.MASK, M.HALF_TURN = 0x50, 0xF0, 0x10

-- the act tile under (x, y) on the entity's layer (nil when unknown)
function M.actAt(f, x, y, layer)
  local r = f and f.room
  if not (r and r.tileType and f.assets and f.assets.actTile) then return nil end
  local l = (layer == 2) and 2 or 1
  local tt = r:tileType(l, math.floor(x / 16), math.floor(y / 16))
  if not tt or tt >= 0x4000 then return nil end
  return f.assets.actTile[tt]
end

-- true when the jumping Tektite stands over an ACT_TILE_80 .. 95 tile (the caller turns it round)
function M.reverses(E, e)
  local act = M.actAt(E and E.field, e.x or 0, e.y or 0, e.layer)
  return act ~= nil and band(act, M.MASK) == M.ROW
end

function M.turn(dir) return band((dir or 0) + M.HALF_TURN, 0x1F) end

return M
