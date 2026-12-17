-- Round 146: the rest of ROCK_PROJECTILE (src/projectile/rockProjectile.c) -- round 145's SIMPLIFIED parts.
--
-- CARTRIDGE BEHAVIOUR:
--   * RockProjectile_Action1: after a free ProcessMovement3 step, IsProjectileOffScreen (src/projectileUtils.c:
--     x - origin_x > width or y - origin_y > height, unsigned -- off any edge of the ROOM, not the screen) deletes
--     the rock.  The port's rock flew on past the room's edge until its 48 frames ran out.
--   * RockProjectile_Action3: on BOUNCE_INIT_NEXT (a landing that bounces again) sub_0800442E (asm/src/
--     code_080043E8.s): GetTileHazardType's act tile under the rock -> CreatePitFallFx / CreateDrownFx /
--     CreateLavaDrownFx / CreateSwampDrownFx (FX_FALL_DOWN / FX_WATER_SPLASH / FX_LAVA_SPLASH / FX_GREEN_SPLASH, then
--     DeleteEntity) -- a rock bouncing into water splashes and is gone.  The port bounced it on over the water.
--     The hazard table is Bomb96's (the same sub_0800442E).
-- Wraps Rock145.rockStep at require time; listed in R27A.MODULES after Rock145.  No ROM data here; no R27A hook
-- names are exported.
local R = require("src.zelda.tmc.Rock145")

local M = {}
M.OFF = false
M.stats = { offscreen = 0, hazard = 0 }

-- IsProjectileOffScreen (room coordinates)
function M.offRoom(f, e)
  local r = f.room
  if not (r and r.width and r.height) then return false end
  return e.x < 0 or e.y < 0 or e.x > r.width or e.y > r.height
end

local step0 = R.rockStep
M.step0 = step0
function M.rockStep146(E, e)
  local act = e.r145
  local b0 = R.stats.bounces
  step0(E, e)
  if M.OFF or e.deleted then return end
  local f = E.field
  if act == 1 and e.r145 == 1 and M.offRoom(f, e) then
    e.deleted = true
    M.stats.offscreen = M.stats.offscreen + 1
    return
  end
  if act == 3 and R.stats.bounces > b0 then
    local B96 = require("src.zelda.tmc.Bomb96")
    local fx = B96.hazard(f, e)
    if fx then
      if f.addFx then f:addFx(e.x, e.y, B96.SPECIAL_FX, fx) end
      e.deleted = true
      M.stats.hazard = M.stats.hazard + 1
    end
  end
end
R.rockStep = M.rockStep146

return M
