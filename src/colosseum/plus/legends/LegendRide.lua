-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 7: the RIDE CAMERA of a long mine-cart ride (chapter I3 Rustgate's haulage shaft,
-- COLOSSEUM_PLUS.md 9 #5 "mine-cart ride"). A GymMech14 `rider` may carry
--
--   cam = { dist = 70, pitch = 0.42, clamp = 75, ease = 3 }
--
-- and while it rides the field camera swings in BEHIND the cart (its heading + 180 deg), lower and closer than the
-- room's own camera, easing round the bends; `clamp` keeps the yaw within that many degrees of the room's camera
-- (yaw 0, from the south) so the ride never looks out of the room's open south side. When the ride ends the camera
-- goes back to the yaw / pitch / distance it had before. Called from GymMech14's ride step (two "-- legends r7" lines).
-- Original code; no disc data.

local M = {}
M.stats = { rides = 0, frames = 0 }

local rad, exp, max, min, pi = math.rad, math.exp, math.max, math.min, math.pi

-- pure: the wanted yaw (radians) for a heading (degrees) and a clamp (degrees around yaw 0)
function M.wantYaw(h, clamp)
  local a = ((h + 180) % 360 + 360) % 360
  if a > 180 then a = a - 360 end
  local lim = clamp or 75
  return rad(max(-lim, min(lim, a)))
end

-- pure: one eased step of an angle toward a target (shortest way round)
function M.ease(cur, want, k)
  local d = (want - cur + pi) % (2 * pi) - pi
  return cur + d * k
end

function M.step(f, d, h, r, dt)
  local c = d and d.cam
  if type(c) ~= "table" or not (f and r) then return false end
  if not r.cam0 then
    r.cam0 = { f.camYaw or 0, f.camPitch or 0.85, f.camDist or 80 }
    M.stats.rides = M.stats.rides + 1
  end
  local k = 1 - exp(-(dt or 1 / 60) * (c.ease or 3))
  f.camYaw = M.ease(f.camYaw or 0, M.wantYaw(h or 0, c.clamp), k)
  f.camPitch = (f.camPitch or 0.85) + ((c.pitch or 0.42) - (f.camPitch or 0.85)) * k
  f.camDist = (f.camDist or 80) + ((c.dist or 70) - (f.camDist or 80)) * k
  M.stats.frames = M.stats.frames + 1
  return true
end

function M.finish(f, r)
  if not (f and r and r.cam0) then return false end
  f.camYaw, f.camPitch, f.camDist = r.cam0[1], r.cam0[2], r.cam0[3]
  r.cam0 = nil
  return true
end

return M
