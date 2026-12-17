-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- RUI'S LIFT ROUTE IN 3D (models round 8, Realgam Tower 2F: Rui stood on the floor below the lift's raised ring
-- and "had no route", so the lift rode without him). No disc data here.
--
-- FROM CODE (start.dol): 0x801C9910 (the partner's lift route, called by native 197 kind 0) tests segments with
-- 0x8012B19C(slot 1, from, to, 2.0): the FROM point is the partner's position (0x800E3D98) and the TO point the
-- target, BOTH LIFTED BY 8.5 (sda2 -0x6664: half a character's height) - a 3D segment between the two bodies'
-- middles, not a line on the partner's own floor. The tests, in order: 0x8012B5E4(slot 1) (mode 0: no waypoint);
-- partner -> Wes (mode 1: one waypoint, Wes's spot, 0x80457090); else ten side steps off the midpoint of the
-- partner -> Wes segment (0.5 of it, 3D), 1.0 .. 10.0 units along the turned direction (x 0.2, normalised): the
-- partner -> side point and side point -> Wes segments (mode 2: the side point, then Wes's spot); none -> 0.
-- The partner then WALKS with the character mover (the same floors as Wes): a 10-unit rise onto the ring is a
-- step he takes, not a wall.
-- THE PORT before this: models/LiftDoors.clearLine sampled the walls at the partner's own floor height (a ring
-- 10 above him read as a wall: "no route"), and his straight walk kept his y (he rode 10 below Wes).
-- Now: the route tests are 3D segments (wall pushes sampled along the segment at its interpolated height, the
-- body 17 tall standing on the segment's height minus 8.5), and the partner's walk keeps to the floor under him
-- (a floor within 12 above or below; none -> his y is kept).
-- RECONSTRUCTED: 0x8012B19C's own collision query (0x8010F320 / 0x8010FDF8) is stood in for by the port's wall push;
-- 0x8012B5E4's mode-0 test is read as "the 3D segment to the lift spot is clear" (as round 7 did on the flat).

local M = {}
M.OFF = false
M.MID = 8.5          -- sda2 -0x6664
M.STEP_UP = 12       -- the floor the walk follows: within this above / below
M.stats = { routes = 0, direct = 0, viaWes = 0, side = 0, none = 0, floorFollows = 0 }

-- is the 3D segment between two standing bodies (feet y0 / y1) clear of walls?
function M.segClear(f, x0, y0, z0, x1, y1, z1, r)
  local coll = f and f.coll
  if not coll or not coll.pushWalls then return true end
  local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
  local d = math.sqrt(dx * dx + dz * dz)
  local n = math.max(1, math.ceil(d / 2))
  for i = 1, n do
    local t = i / n
    local x, y, z = x0 + dx * t, y0 + dy * t, z0 + dz * t
    local ok, nx, nz = pcall(coll.pushWalls, coll, x, y, z, r or 2.0, M.MID * 2)
    if ok and nx and ((nx - x) ^ 2 + (nz - z) ^ 2) > 0.25 then return false end
  end
  return true
end

-- 0x801C9910 in 3D: {} = straight to the spot, { Wes } = via Wes, { side, Wes }, nil = no route
function M.route(f, pa, p, tx, ty, tz)
  M.stats.routes = M.stats.routes + 1
  local r = 2.0 -- 0x8012B19C's radius argument (sda2 -0x5558)
  ty = ty or p.y
  if M.segClear(f, pa.x, pa.y, pa.z, tx, ty, tz, r) then M.stats.direct = M.stats.direct + 1; return {} end
  if M.segClear(f, pa.x, pa.y, pa.z, p.x, p.y, p.z, r) then M.stats.viaWes = M.stats.viaWes + 1; return { { p.x, p.z } } end
  local mx, my, mz = (pa.x + p.x) / 2, (pa.y + p.y) / 2, (pa.z + p.z) / 2
  local dx, dz = p.x - pa.x, p.z - pa.z
  local l = math.sqrt(dx * dx + dz * dz)
  if l < 1e-3 then M.stats.none = M.stats.none + 1; return nil end
  local px, pz
  if p.x > pa.x then px, pz = -dz, dx else px, pz = dz, -dx end
  px, pz = px / l, pz / l
  for k = 1, 10 do
    local cx, cz = mx + px * k, mz + pz * k
    if M.segClear(f, pa.x, pa.y, pa.z, cx, my, cz, r) and M.segClear(f, cx, my, cz, p.x, p.y, p.z, r) then
      M.stats.side = M.stats.side + 1
      return { { cx, cz }, { p.x, p.z } }
    end
  end
  M.stats.none = M.stats.none + 1
  return nil
end

-- the partner's walk keeps to the floor under him (the character mover's floors)
function M.followFloor(f, a)
  if M.OFF or not (f and f.coll and f.coll.floorAt and a) then return end
  local ok, fy = pcall(f.coll.floorAt, f.coll, a.x, a.z, a.y + M.STEP_UP, 0)
  if ok and fy and fy >= a.y - M.STEP_UP then
    if math.abs(fy - a.y) > 1e-3 then M.stats.floorFollows = M.stats.floorFollows + 1 end
    a.y = fy
  end
end

-- installs over models/LiftDoors (route + floor follow); OFF = round 7's flat test
function M.install()
  local LD = package.loaded["src.colosseum.models.LiftDoors"] or require("src.colosseum.models.LiftDoors")
  if type(LD) ~= "table" or LD._ruiRoute8 then return end
  LD._ruiRoute8 = true
  local oRoute = LD.ruiRoute
  LD.ruiRoute = function(f, pa, p, tx, tz, ty)
    if M.OFF then return oRoute(f, pa, p, tx, tz) end
    return M.route(f, pa, p, tx, ty, tz)
  end
  LD.followFloor = function(f, a) return M.followFloor(f, a) end
end

function M.hudLine()
  local s = M.stats
  return ("ruiroute8 routes %d direct %d viaWes %d side %d none %d floor %d%s"):format(s.routes, s.direct, s.viaWes, s.side, s.none, s.floorFollows, M.OFF and " OFF" or "")
end

return M
