-- Round 135: an enemy's tile sensors as CalculateEntityTileCollisions reads them.
--
-- Round 134 noted that the port's enemy tile test (EnemyDeepwood / Collide33 solidBox) used the hitbox's width and
-- height as a box (x - w .. x + w - 1, y - h .. y + h - 1), one pixel past the cartridge on the left and the top for
-- gHitbox_0.  The decomp shows the difference is wider than that pixel: the sensors are the Hitbox's unk2[4], not
-- width / height.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/movement.c CalculateEntityTileCollisions, include/entity.h Hitbox):
--   xMin = x + offset_x, yMin = y + offset_y; a step with an east / west part tests three points at x = xMin +- unk2[0]
--   (the side it moves toward; both sides for a step straight north / south): y = yMin, yMin + unk2[1], yMin - unk2[1];
--   a step with a north / south part tests three points at y = yMin +- unk2[3]: x = xMin, xMin + unk2[2], xMin - unk2[2]
--   (both sides for a step straight east / west).  Each point is IsTileCollision(collisionData, x, y, type).
--   unk2 = {5, 3, 3, 5} with width / height 6 (gHitbox_0, most small enemies): the box reaches x - 5 .. x + 5 and
--   y - 5 .. y + 5 around (xMin, yMin), the side points only +-3 -- the port's box was x - 6 .. x + 5, y - 6 .. y + 5 on
--   every point.  Other definitions differ more (a ChuChu {4, 3, 3, 4} with 4 x 4; the Chaser / blade traps
--   {9, 4, 4, 9} with 4 x 4; a few {0, 0, 0, 0}: every point at the centre).
-- PORT: the importer keeps unk2 in the enemy definitions' hitbox (hb.u, CACHE_VERSION 64); one anchored line in each
--   solidBox asks M.solid first.  A hitbox without u (a module's own box, an older cache) keeps the old box test.
--   Harness only: with TMC_DEV_ROM set and an older cache, the definition's unk2 is read from that ROM file (as
--   RomTables' dev path; the shipped game never sets it).
-- Code constants only.
local M = {}

M.OFF = false -- tests / harness before-after runs

local dev, devCache = nil, {}
local function devU(e)
  local path = os.getenv("TMC_DEV_ROM")
  if not path or not e.id then return nil end
  local key = e.id * 256 + (e.form or 0)
  if devCache[key] ~= nil then return devCache[key] or nil end
  local ok, u = pcall(function()
    if not dev then dev = require("src.zelda.tmc.Rom").open(path) end
    local L = require("src.zelda.tmc.Layout")
    local p = L.gEnemyDefinitions + 16 * e.id
    if dev:u16(p) == 0xFFFF then
      local sub = dev:ptr(p + 4)
      if not sub then return nil end
      p = sub + 16 * (e.form or 0)
      if dev:u16(p) == 0xFFFF then p = sub end
    end
    local hb = dev:ptr(p + 4)
    if not hb or not dev:valid(hb + 7) then return nil end
    return { dev:u8(hb + 2), dev:u8(hb + 3), dev:u8(hb + 4), dev:u8(hb + 5) }
  end)
  devCache[key] = (ok and u) or false
  return ok and u or nil
end

-- the entity's sensors {unk2[0], unk2[1], unk2[2], unk2[3]}, or nil (no sensor data: the old box)
function M.sensors(e)
  local hb = e and e.hitbox
  if not hb then return nil end
  if hb.u then return hb.u end
  if e.def and hb == e.def.hitbox and e.kind == 3 then return devU(e) end
  return nil
end

-- CalculateEntityTileCollisions' points for a step (sx / sy: the step's sign on one axis; both nil: every point);
-- isSolid(x, y) is the room's point test.  nil = no sensors (the caller's box test runs)
function M.solid(isSolid, e, x, y, sx, sy)
  if M.OFF then return nil end
  local u = M.sensors(e)
  if not u then return nil end
  local hb = e.hitbox
  local cx, cy = math.floor(x + (hb.x or 0)), math.floor(y + (hb.y or 0))
  local function side(ex) return isSolid(ex, cy) or isSolid(ex, cy + u[2]) or isSolid(ex, cy - u[2]) end
  local function edge(ey) return isSolid(cx, ey) or isSolid(cx + u[3], ey) or isSolid(cx - u[3], ey) end
  if sx and sx ~= 0 then return side(sx > 0 and cx + u[1] or cx - u[1]) and true or false end
  if sy and sy ~= 0 then return edge(sy > 0 and cy + u[4] or cy - u[4]) and true or false end
  return (side(cx + u[1]) or side(cx - u[1]) or edge(cy + u[4]) or edge(cy - u[4])) and true or false
end

return M
