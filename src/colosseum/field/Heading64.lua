-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A NATIVE-61 WALK KEEPS ITS HEADING (round 64, start.dol USA).
--
-- FROM CODE:
--   * native 61's start 0x8018AACC: f30 = atan2(target - position) (0x800E0168, 0x800CE2D8) and, once, +0x40 = that
--     yaw (0x8018AE84), +0x22 = 1 (the turn flag; mode 0 clears it, round 63).
--   * every frame 0x80185AAC: the distance to the target (+0x5C) BEFORE; 0x80188214 moves the walker along +0x40
--     (RotY(+0x40) x (0, 0, speed), the step 0x8018E9B4 with the word's collision); the distance AFTER; when after >
--     before (the walker went past, or was pushed off its line) it is put on the target (0x8018FC74), stepped there
--     once (0x8018E9B4) and the walk ends.
--   * nothing in the walk re-aims +0x40. (Native 165, 0x80187A60, also writes +0x40, so a 165 given DURING a walk
--     would turn its direction - NOT modelled: no scene found that does it, and the port's turnTo is also set by its
--     own look / talk-turn code, which must not steer a walk.)
-- The port re-aimed every step at the target (a walker pushed aside curved back to its mark).
-- PORT: FieldCutscene's N.WALK stores the yaw at the start (a.move.h64), moveActor steps along it and applies the
-- distance test after the step; a turn armed before the walk is dropped (the walk's yaw replaces it).
-- RECONSTRUCTED: the last step - when the target is within one step the port puts the walker on it at once (the game
-- goes past by less than a step for one frame, then places it): the same end point, a frame sooner.
-- M.ON = false restores the re-aiming walk.
-- No game data here.

local M = {}
M.ON = true
M.stats = { started = 0, overshoot = 0 }

-- at native 61: the yaw from the walker to its target (degrees, the port's facing convention)
function M.start(who)
  local mv = who and who.move
  if not (M.ON and mv) then return end
  local dx, dz = (mv.x or 0) - (who.x or 0), (mv.z or 0) - (who.z or 0)
  if dx * dx + dz * dz < 1e-12 then return end
  mv.h64 = math.deg(math.atan2(dx, dz))
  -- a turn armed BEFORE the walk (a talk's turn, 165) is replaced: 0x8018AACC writes +0x40 itself (the body then turns
  -- to the walk's yaw, the port's facing code below); only a turn armed during the walk changes its direction
  who.turnTo = nil
  M.stats.started = M.stats.started + 1
end

-- the step direction (unit x, z) and the yaw the body turns to, or nil (re-aim as before)
function M.dir(a)
  local mv = a and a.move
  if not (M.ON and mv and mv.h64) then return nil end
  local r = math.rad(mv.h64)
  return math.sin(r), math.cos(r), mv.h64
end

-- after the step: farther from the target than before -> on the target, the walk ends (0x80185B2C)
function M.after(cut, a, tgt, before)
  local mv = a and a.move
  if not (M.ON and mv and mv.h64 and tgt == mv) then return false end
  local dx, dz = tgt.x - a.x, tgt.z - a.z
  if math.sqrt(dx * dx + dz * dz) <= before then return false end
  if cut and cut.log then cut:log(("scripted walk %.2f from its target after the step (%.2f before): placed (0x80185B2C)"):format(math.sqrt(dx * dx + dz * dz), before)) end
  a.x, a.z = tgt.x, tgt.z
  if cut and cut.floorY and not a.noFloor53 then a.y = cut:floorY(a.x, a.y, a.z) end
  M.stats.overshoot = M.stats.overshoot + 1
  return true
end

function M.install(C)
  if not C then return end
  if M.ON then C.heading64 = M else C.heading64 = nil end
end

return M
