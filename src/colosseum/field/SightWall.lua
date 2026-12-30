-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A TRAINER'S SIGHT STOPS AT WALLS (PLAYTEST C2, -- pt_c2; user bug: "In the mirror b hideout bandana guy loba can see
-- me through a wall and battles me" / "Other trainers also see me through walls ... a game wide issue").
--
-- From code (start.dol USA): native 169 = 0x80186284. After its distance test and its facing-cone test it calls
-- 0x8010F188(trainer position, player position, 0, radius = the character model's value, 0x8018F5E4): a sphere of that
-- radius stepped along the segment (step = radius / length, 0x800A3C00 the length), each step through the wall push
-- 0x8010EFE4 (the same push the walk uses, field/Walls58); any push = a hit -> 169 answers 0 (not seen). The port's
-- 169 (field/FieldScene8) and the + trainers' sight (plus/PlusField:updateSight) had the distance + cone only, so a
-- trainer saw Wes through any wall within range.
-- PORT: M.blocked marches the segment with the port's own wall push (FieldCollision:pushWalls - Walls58's one-sided
-- walls on disc floors) and reports a hit when a sample is pushed.
-- RECONSTRUCTED: the radius (M.RADIUS: 0x8018F5E4's model value not read per character) and the samples within
-- M.RADIUS of either end are skipped (a trainer or Wes standing against a wall is not "behind" it).
-- No game data here.

local M = {}
M.ON = true
M.RADIUS = 3.0
M.STEP = 0.75 -- of the radius per sample
M.EPS = 0.05
M.stats = { tests = 0, blocked = 0, clear = 0 }

-- is the line from (ax, ay, az) to (bx, bz) blocked by the room's walls? (coll = FieldCollision; h = the body height)
function M.blocked(coll, ax, ay, az, bx, bz, h, r)
  if not (M.ON and coll and coll.pushWalls) then return false end
  r = r or M.RADIUS
  h = h or 16
  local dx, dz = bx - ax, bz - az
  local len = math.sqrt(dx * dx + dz * dz)
  M.stats.tests = M.stats.tests + 1
  if len <= 2 * r then M.stats.clear = M.stats.clear + 1; return false end
  local step = r * M.STEP
  local s = r
  while s <= len - r do
    local x, z = ax + dx * s / len, az + dz * s / len
    local ok, nx, nz = pcall(coll.pushWalls, coll, x, ay, z, r, h)
    if ok and nx and ((nx - x) ^ 2 + (nz - z) ^ 2) > M.EPS * M.EPS then
      M.stats.blocked = M.stats.blocked + 1
      M.lastHit = { x = x, z = z }
      return true
    end
    s = s + step
  end
  M.stats.clear = M.stats.clear + 1
  return false
end

-- the field form: character `who` (x, y, z) looking at the player
function M.blockedFor(f, who, p)
  if not (f and who and p) then return false end
  return M.blocked(f.coll, who.x, who.y or p.y, who.z, p.x, p.z, p.height or 16)
end

return M
