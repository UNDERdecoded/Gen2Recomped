-- Round 142: Link's OAM priority while he climbs.  An R27A module: it wraps
-- Priority.oam when R27A loads its modules.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/player.c): SurfaceAction_Ladder,
-- SurfaceAction_AutoLadder (and through them SurfaceAction_ClimbWall /
-- _2C with the Grip Ring) set spriteRendering.b3 = 1 and collisionLayer 3
-- while Link is on the climbable surface; PlayerSetNormalAndCollide puts
-- the layer's priority back when he steps off.  The port kept the layer-1
-- priority (2), so a ladder drawn as an object at priority 2 -- the Minish
-- Village barrel's FURNITURE LADDER (cfg rendering 2) -- sorted over the
-- climbing Link by y and hid him; on the cartridge he is drawn over it.
-- No ROM data here (code constants only).
local M = {}

M.CLIMB_OAM = 1
M.OFF = false

function M.oam(e, orig)
  if not M.OFF and e and e.climbing and not e.oamPrio then return M.CLIMB_OAM end
  return orig(e)
end

do
  local P = require("src.zelda.tmc.Priority")
  if not P.climb142 then
    local orig = P.oam
    P.climb142 = orig
    P.oam = function(e) return M.oam(e, orig) end
  end
end

return M
