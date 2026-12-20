-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WALK-ON AFTER A HOUSE DOOR = THE "WALK INTO" TEST (story round 68, start.dol USA + DOLPHIN round 2's captures).
--
-- DOLPHIN r2 (dolphin2/sheets/G3_*_metrics.txt): after the door's clip Wes walks on 3-4 captured frames before the
-- fade when he ran in straight (Phenac house C), 7 when he came in at an angle and turned to the door (the shop).
-- Round 66 (field/DoorHold66) walked him on for a fixed 0.1 s.
-- FROM CODE: the character mover 0x8018E9B4 (char, from, to) fills native 31's three touched-plane lists on every
-- move (0x8012BAF0 (method, list, count) copies them to 0x80426BD0 +0x1A0 / +0x270 / +0x340):
--   * come near (method 2, flag 0x800): 0x8011163C sweeps the body's sphere (radius = the model's, 3.0 without one)
--     along the move - the port's sphere touch (Field.touching);
--   * walk into (method 1, flag 0x800): 0x801101B4 (from, to) takes the move's SEGMENT - both ends raised 8.5
--     (sda2 -0x5E10) - and lists a trigger triangle only when the segment CROSSES it (0x8010F4B8: the hit's t in
--     [0, 1], -0x6748 / -0x6744; 0x8010F71C: the hit inside the triangle) from its front: the triangle's normal
--     (+0x24 of the 0x34-byte record) against to - from must be < 0 (0x800A3B7C, `cror gt|eq` skips >= 0).
--   The end point is the one after the walls (0x8010F320) and the characters, so a shut door's collision stops
--   the segment short of the plane; once native 96 took the door's object away the next moves cross it.
-- So the warp of a door's plane (its method-1 row, common fn 4 = native 125 -> 0x800FF58C, the fade at once)
-- starts on the frame Wes's waist-high segment crosses the plane: a straight walk-on is short, a turn first is
-- longer - the pad decides, as in the game (no timer: a Wes who stops in the doorway does not warp).
-- PORT: DoorHold66 (after the hold) asks M.crossed each frame with Wes's last and current position; the warp row
-- is taken then. RECONSTRUCTED: when the room has no triangle of that plane, round 66's fixed walk is kept.
-- No game data here.

local M = {}
M.ON = true
M.Y = 8.5 -- sda2 -0x5E10: both segment ends raised (the body's middle)
M.stats = { tests = 0, crossed = 0, back = 0, noTris = 0 }

local function seg(ax, ay, az, bx, by, bz, t, ox, oy, oz)
  -- the segment a -> b against triangle t (part offset o): t in [0, 1] and inside; returns hit, dot(n, b - a)
  local x1, y1, z1 = t[1] + ox, t[2] + oy, t[3] + oz
  local x2, y2, z2 = t[4] + ox, t[5] + oy, t[6] + oz
  local x3, y3, z3 = t[7] + ox, t[8] + oy, t[9] + oz
  local nx, ny, nz = t.nx or 0, t.ny or 0, t.nz or 0
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local dn = nx * dx + ny * dy + nz * dz
  if math.abs(dn) < 1e-9 then return false, dn end
  local s = (nx * (x1 - ax) + ny * (y1 - ay) + nz * (z1 - az)) / dn
  if s < 0 or s > 1 then return false, dn end
  local px, py, pz = ax + dx * s, ay + dy * s, az + dz * s
  -- inside: the three edge crosses point the normal's way
  local function side(ux, uy, uz, vx, vy, vz)
    local wx, wy, wz = px - ux, py - uy, pz - uz
    local ex, ey, ez = vx - ux, vy - uy, vz - uz
    local cx, cy, cz = ey * wz - ez * wy, ez * wx - ex * wz, ex * wy - ey * wx
    return cx * nx + cy * ny + cz * nz
  end
  local s1 = side(x1, y1, z1, x2, y2, z2)
  local s2 = side(x2, y2, z2, x3, y3, z3)
  local s3 = side(x3, y3, z3, x1, y1, z1)
  local inside = (s1 >= -1e-6 and s2 >= -1e-6 and s3 >= -1e-6) or (s1 <= 1e-6 and s2 <= 1e-6 and s3 <= 1e-6)
  return inside, dn
end

-- the plane's triangles in the room (slot 3); nil when there are none
function M.tris(coll, plane)
  if not (coll and coll.slots) then return nil end
  local out = {}
  for _, P in ipairs(coll.slots[3] or {}) do
    for _, t in ipairs(P.tris or {}) do
      if t.attr and t.attr % 65536 == plane then out[#out + 1] = { t = t, P = P } end
    end
  end
  return #out > 0 and out or nil
end

-- did the move (x0, y0, z0) -> (x1, y1, z1) cross the plane from its front (the walk-into list of 0x801101B4)?
-- returns true / false, or nil when the room has no triangle of that plane
function M.crossed(coll, plane, x0, y0, z0, x1, y1, z1)
  local list = M.tris(coll, plane)
  if not list then M.stats.noTris = M.stats.noTris + 1; return nil end
  if x0 == x1 and z0 == z1 and y0 == y1 then return false end
  M.stats.tests = M.stats.tests + 1
  for _, e in ipairs(list) do
    local P = e.P
    local hit, dn = seg(x0, y0 + M.Y, z0, x1, y1 + M.Y, z1, e.t, P.dx or 0, P.dy or 0, P.dz or 0)
    if hit then
      if dn < 0 then M.stats.crossed = M.stats.crossed + 1; return true end
      M.stats.back = M.stats.back + 1
    end
  end
  return false
end
M.seg = seg

return M
