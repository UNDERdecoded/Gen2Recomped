-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S BATTLE AXES IN THE PORT'S BATTLE (fx round 3, user report: "the
-- camera during moves is still wrong for many moves").
--
-- FROM CODE (start.dol): the battlers are placed by 0x801C3430 (its loop from
-- 0x801C371C): a POKeMON at x = -40 s (side flag set) / +40 s (clear), z = -30 s
-- x its slot sign, y turned +pi/2 / -pi/2 (0x800E43A4 / 0x800E4170; s = the
-- stage kind's scale 1 / 1.1 / 1.2 / 1.4); the side flag is the side number
-- (0x801F72B0 -> 0x801F7858: 1 = the foe), and it is also the handler's +0x76
-- = -1 that makes 0x801D30BC mirror a sequence's camera animation (mirror bits 4
-- = world z, applied AFTER the turn: 0x801786F4 negates the turned eye / target
-- components, then adds the position). So the GAME's battle runs along world
-- X, and its far-side mirror flips the world Z (the slot axis).
-- The port's battle (BattleApp, RECONSTRUCTED there) runs along Z: the player
-- at +z turned 180, the foe at -z turned 0 - exactly the game's layout turned by
-- R = RotY(-90) (game +x -> port +z, game +z -> port -x; turns +(-90)). Round
-- 36's camera kept the game's numbers: (a) the far side's camera animations
-- were mirrored across the port's Z - the FIELD axis - instead of the slot axis
-- (the far battler's shots came from the wrong side of the field, often from
-- behind the near battlers); (b) world-placed camera animations (sequence flag
-- 4: the snag's land / shake / miss, weather "_all", the colosseum intros) and
-- world-placed scenes (Place2's scale-only / unplaced records) used the game's
-- axes unturned while the battlers stand on the port's.
-- Here: a mirror bit is moved to the port's axis (game z -> port x, game x ->
-- port z; y stays), and a world-placed animation gets R before its own turn.
-- Place2 turns world-placed scenes by the same R (M.worldMatrix). Battler-placed
-- animations need nothing else (they turn with their battler).
-- NOT CHANGED: the port's battler places themselves (BattleApp: 22 / 36 / 78 units
-- along x / z, not 30 s / 40 s / 65 s along z / x) - see FORMATS "fx round 3".

local M = {}
M.OFF = false
M.stats = { mirrors = 0, worlds = 0 }
M.R_YAW = -math.pi / 2 -- port = RotY(-90) x game

local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end

-- game mirror bits (1 x, 2 y, 4 z) -> the port's
function M.mirrorBits(m)
  m = m or 0
  local out = 0
  if has(m, 1) then out = out + 4 end -- game x (field) = port z
  if has(m, 2) then out = out + 2 end
  if has(m, 4) then out = out + 1 end -- game z (slots) = port x
  return out
end

-- R x a 3 x 4 row-major matrix (12 numbers): turned about the world y by R_YAW
function M.worldMatrix(m)
  if M.OFF then return m end
  local c, s = math.cos(M.R_YAW), math.sin(M.R_YAW)
  -- RotY(t) = { c, 0, s; 0, 1, 0; -s, 0, c }
  local o = {}
  for col = 1, 4 do
    local x, y, z = m[col], m[4 + col], m[8 + col]
    o[col] = c * x + s * z
    o[4 + col] = y
    o[8 + col] = -s * x + c * z
  end
  return o
end

function M.install()
  local Cam = require("src.colosseum.battle.BattleCam36")
  if Cam._fx3axes then return end
  Cam._fx3axes = true
  local world = false
  local oShot = Cam.shot
  Cam.shot = function(D, cam, h, seq, ...)
    world = seq and seq.cam and has(seq.flags, 4) or false
    local ok, a, b = pcall(oShot, D, cam, h, seq, ...)
    world = false
    if not ok then error(a, 0) end
    return a, b
  end
  local C = Cam.Cam
  local oPlay = C.playAnim
  function C:playAnim(camAnim, pos, rot, scale, mirror, ...)
    if not M.OFF then
      if (mirror or 0) ~= 0 then mirror = M.mirrorBits(mirror); M.stats.mirrors = M.stats.mirrors + 1 end
      if world then
        rot = { rot and rot[1] or 0, (rot and rot[2] or 0) + M.R_YAW, rot and rot[3] or 0 }
        M.stats.worlds = M.stats.worlds + 1
      end
    end
    return oPlay(self, camAnim, pos, rot, scale, mirror, ...)
  end
end

return M
