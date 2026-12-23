-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY r80: A LOCKED BUILDING DOOR IS SOLID.  -- r80
--
-- A COLOSSEUM+ building (assets/Buildings, `_bld`) keeps its door panel (hm/HmDoor) on its wall, shut, while the
-- door's `when` does not hold (an E2 cell before the intel names it, a gym before its circuit opens). The shell's
-- doorway is a hole in the wall with a dark face behind the panel, and nothing in the room's collision stood in it:
-- walking up to a locked cell (Pyrite's ICE HOUSE by Miror B.'s hideout, played r80) Wes walked on into the doorway,
-- through the shut panel, and stood inside the wall. As the game's shut doors do (a door row's collision object stands
-- in the doorway until the door opens), the panel's plane now holds him: while the door is locked, Wes is kept
-- `M.KEEP` u in front of the panel inside the doorway's width. Open doors are untouched (HmDoor opens them at 26 u,
-- DoorStepB walks him in).
-- The door's outward direction is the warp point's side of the panel (Buildings puts the warp 4 u out, the panel 0.9).

local M = {}
M.ON = true
M.KEEP = 4.5        -- u from the panel's plane (Wes's radius 4 + a margin)
M.HALF = 9          -- u either side of the doorway's centre (the 12-16 u doorways + their frames)
M.stats = { held = 0 }

-- pure: (px, pz) kept out of a shut door at panel (ax, az) whose outside is toward (wx, wz); returns x, z, moved
function M.keepOut(px, pz, ax, az, wx, wz, keep, half)
  local nx, nz = wx - ax, wz - az
  local l = math.sqrt(nx * nx + nz * nz)
  if l < 1e-3 then return px, pz, false end
  nx, nz = nx / l, nz / l
  local tx, tz = -nz, nx
  local dx, dz = px - ax, pz - az
  local s, t = dx * nx + dz * nz, dx * tx + dz * tz
  keep, half = keep or M.KEEP, half or M.HALF
  if math.abs(t) >= half or s >= keep or s < -12 then return px, pz, false end
  return ax + nx * keep + tx * t, az + nz * keep + tz * t, true
end

-- HmDoor.update, per locked building door (e = its list entry: a, def, px, py, pz)
function M.hold(f, e, d)
  if not (M.ON and f and f.player and e and d and d.x and d.z) then return end
  local p = f.player
  if math.abs((p.y or 0) - (e.py or 0)) > 20 then return end
  local x, z, moved = M.keepOut(p.x, p.z, e.px, e.pz, d.x, d.z)
  if moved then p.x, p.z = x, z; M.stats.held = M.stats.held + 1 end
end

return M
