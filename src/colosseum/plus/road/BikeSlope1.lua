-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ bikeslope1 (user 2026-12-31: "make it so the bike can't climb vertical walls anymore, bike should be able to climb a
-- 60 degree angle but beyond that it shouldn't"). The bike followed the ground's height wherever it went. Now a step that goes UP
-- steeper than M.MAX degrees is refused: he slides along the face if that way is open, else he stops. Down is always free, so
-- nobody is ever stuck on a face. A JUMP (railbike/BikeTune: its height counts from the ground under him, so a hop at a cliff
-- carried him up it) clears a ledge only as high as he is in the air right then, and that height is used up.

local M = {}
M.OFF = false
M.MAX = 60
M.TAN = math.tan(math.rad(M.MAX + 0.5)) -- half a degree of play for the grid's rounding
M.LOOK = 6         -- u the climb is measured over (the ground's grid is 32 u: one face, not one pebble)
M.stats = { blocked = 0, slid = 0 }
local sqrt = math.sqrt

-- may he go from (x, z) by (dx, dz)? sample(x, z) -> height. Read every 2 u along the way and M.LOOK past its start (a fast bike's step is
-- longer than a wall is wide): no 6 u of it may climb more than the limit, and no 2 u more than that plus a kerb (a bridge deck's edge)
M.KERB = 1.3
-- roadkit1: nor may he zigzag up a wall: where the ground itself is steeper than the limit no way goes up (M.ALONG: a hand's rise along it is
-- the grid's own unevenness, not a climb)
M.ALONG = 0.12     -- u of rise a 2 u step may have on such a face
M.E = 3            -- u the ground's own slope is read over
function M.steepAt(sample, x, z)
  local e = M.E
  local gx, gz = sample(x + e, z) - sample(x - e, z), sample(x, z + e) - sample(x, z - e)
  return gx * gx + gz * gz > (2 * e * M.TAN) ^ 2
end
function M.open(sample, x, z, dx, dz)
  local d = sqrt(dx * dx + dz * dz)
  if d < 1e-6 then return true end
  local ux, uz = dx / d, dz / d
  local n = math.max(3, math.ceil(d / 2))
  local six, two = 6 * M.TAN, 2 * M.TAN + M.KERB
  local h3, h2, h1 = nil, nil, sample(x, z)
  for k = 1, n do
    local h = sample(x + ux * 2 * k, z + uz * 2 * k)
    if h - h1 > two or (h3 and h - h3 > six) then return false end
    if h - h1 > M.ALONG and M.steepAt(sample, x + ux * (2 * k - 1), z + uz * (2 * k - 1)) then return false end -- roadkit1
    h3, h2, h1 = h2, h1, h
  end
  return true
end

-- the step he may take: x, z, the share of his speed he keeps
function M.step(sample, x, z, tx, tz, jump)
  local dx, dz = tx - x, tz - z
  if M.OFF or M.open(sample, x, z, dx, dz) then return tx, tz, 1 end
  if jump and jump.h then
    local rise = sample(tx, tz) - sample(x, z)
    if rise <= jump.h then if rise > 0 then jump.h = jump.h - rise end; return tx, tz, 1 end
  end
  M.stats.blocked = M.stats.blocked + 1
  -- along the face: the way across its slope
  local e = 4
  local gx, gz = sample(x + e, z) - sample(x - e, z), sample(x, z + e) - sample(x, z - e)
  local ux, uz = dx, dz
  local d = sqrt(dx * dx + dz * dz)
  -- the wall may still be ahead of him: read its slope there
  local ax, az = x + ux / d * M.LOOK, z + uz / d * M.LOOK
  local hx, hz = sample(ax + e, az) - sample(ax - e, az), sample(ax, az + e) - sample(ax, az - e)
  if hx * hx + hz * hz > gx * gx + gz * gz then gx, gz = hx, hz end
  local g = sqrt(gx * gx + gz * gz)
  if g < 1e-6 then return x, z, 0 end
  local cx, cz = -gz / g, gx / g
  local k = dx * cx + dz * cz
  if math.abs(k) > d * 0.2 then
    local sx, sz = cx * k, cz * k
    if M.open(sample, x, z, sx, sz) then M.stats.slid = M.stats.slid + 1; return x + sx, z + sz, math.abs(k) / d end
  end
  return x, z, 0
end

-- ---- roadkit1: THE SAME LIMIT ON FOOT (user 2026-12-31: hidden valleys must not be open to walkers) -------------------------
-- the open road's own collision under whatever wraps it (hm/HmGround.proxy, assets/PiecesField), or nil: any other room
function M.landOf(coll)
  local n = 0
  while type(coll) == "table" and rawget(coll, "hmBase") and n < 6 do coll = rawget(coll, "hmBase"); n = n + 1 end
  if type(coll) == "table" and coll.circles and coll.sample and coll.stream and coll.stream.seg and not coll.stream.seg.sea then return coll end
end
-- where Wes may stand after the step (x, z) -> (nx, nz), feet at y. Only the land's own slope: on a built floor, a deck or a block's top the
-- step rule holds as before
M.FOOT = true -- (the flood-fill proof over all roads passes: tests/colosseum_roadreach_test.lua; seen in the game 2026-12-31)
M.stats.foot = 0
function M.walk(coll, x, y, z, nx, nz)
  if not M.FOOT or M.OFF then return nx, nz end
  local c = M.landOf(coll)
  if not c then return nx, nz end
  local surf = c.surfing and c.surfing()
  local function sample(ax, az)
    if surf then local h = c:floorAt(ax, az, 1e4, 0); return h end
    return (c:sample(ax, az))
  end
  local h0 = sample(x, z)
  if (y or h0) > h0 + 4 then return nx, nz end
  if nx == x and nz == z then return nx, nz end
  if M.open(sample, x, z, nx - x, nz - z) then return nx, nz end
  if coll ~= c then local ok, fy = pcall(coll.floorAt, coll, nx, nz, y or h0, 5); if ok and fy and fy > sample(nx, nz) + 2 then return nx, nz end end -- (onto a stair / a deck over the land)
  M.stats.foot = M.stats.foot + 1
  local sx, sz = M.step(sample, x, z, nx, nz)
  return sx, sz
end
-- a jump's flight along the ground (jump/JumpPhys): true = the land ahead is a wall for it
function M.wall(coll, x, z, nx, nz)
  if not M.FOOT or M.OFF then return false end
  local c = M.landOf(coll)
  if not c then return false end
  return not M.open(function(ax, az) return (c:sample(ax, az)) end, x, z, nx - x, nz - z)
end

return M
