-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY r86: REALGAM TOWER'S COME-NEAR LIFTS FIRE ON ANY MOVE THAT TOUCHES THEM (no arm rule).  -- r86
--
-- FROM CODE (start.dol USA): the come-near list (method 2) is built by 0x8011163C (from, to, out, radius) on every
-- moving frame of the character mover (0x8018E9B4): no move (|to - from| = 0) lists nothing; otherwise the move is
-- sub-stepped by the radius and the sphere at each sample (0x80111470) lists the planes it touches (up to 4). There is
-- no "entered" test and no arm state: a Wes who stands inside the zone lists the plane again as soon as he moves, and
-- native 31 runs the row from the room loop (no script running). So after riding a Realgam lift down, the first step
-- next to the lift calls it again (function 12's ride).
-- THE PORT kept round 5's touch + ARM rule for these rows (field/Round42 hands them on as warps, near42; field/Cross69
-- leaves them to the touch rule since r84): arriving inside the zone (the ride's walk-out ends there) the row stayed
-- unarmed until Wes stood clear of every plane - l85a: the lift back up did not answer.
-- Now a near42 row fires when Wes MOVED this frame and his body touches its plane, with the field free (no lift ride,
-- no scene - FieldEvents.afterMove's own guards run before this). Other rows keep their rules.

local M = {}
M.ON = true
M.MIN_MOVE = 1e-3
M.stats = { fired = 0 }

-- FieldEvents.afterMove, before the arm test: true when a come-near lift row ran
function M.pass(ev, touching)
  if not M.ON or not (ev and ev.f) then return false end
  local f = ev.f
  local okL, LD = pcall(require, "src.colosseum.models.LiftDoors")
  if okL and LD.busy and LD.busy(f) then return false end
  local s = ev._c69seg
  if type(s) ~= "table" then return false end
  for i = 1, 6 do if type(s[i]) ~= "number" then return false end end
  local dx, dy, dz = s[4] - s[1], s[5] - s[2], s[6] - s[3]
  if dx * dx + dy * dy + dz * dz < M.MIN_MOVE * M.MIN_MOVE then return false end
  if not touching or #touching == 0 then return false end
  local links = ev:links(f.rec)
  for _, t in ipairs(touching) do
    for _, k in ipairs(links) do
      if k.near42 and k.t == t.id and k.k == "warp" and k.to then
        M.stats.fired = M.stats.fired + 1
        ev:startWarp(k)
        return true
      end
    end
  end
  return false
end

return M
