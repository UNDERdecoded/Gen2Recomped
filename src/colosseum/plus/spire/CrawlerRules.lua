-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 5: THE COLLECTOR's SAND-CRAWLER, pure rules (chapter E13 / LQ17, COLOSSEUM_PLUS.md 31.14).
-- The crawler is a moving fortress: it drives a closed loop over THE GLASS FLATS (plus:e13_flats) and stops only for a
-- SIGNAL POST whose lamp is lit AND whose lens faces the oncoming crawler (the driver reads a beam head-on). Parked, it
-- lowers its stern ramp; once Wes has boarded it stays parked at that post for good (the way home never closes).
--
--   crawler = { path = { { x, z }, ... } (closed loop, driven first -> last -> first), speed, len, wid,
--               posts = { { id, x, z, lens0? } }, start? (arc length at room entry) }
-- A post's PARK point is the path point nearest to it; the crawler's CENTRE stops there.
-- Its lens: 0..3 = facing north / east / south / west (+z is south). Head-on = the lens faces against the drive there.
-- Original code, no disc data.

local M = {}
M.RAMP = 34      -- the ramp's reach past the stern (u)
M.BRAKE = 60     -- the crawler stops when its centre is within this arc distance before a lit, head-on post
M.FACES = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } -- lens 0..3: north (-z), east (+x), south (+z), west (-x)
M.FACE_NAMES = { "north", "east", "south", "west" }

local sqrt, atan2, floor, abs = math.sqrt, math.atan2, math.floor, math.abs

-- the loop's segments and total length
function M.build(c)
  if c._built then return c._built end
  local pts = c.path or {}
  local segs, L = {}, 0
  for i = 1, #pts do
    local a, b = pts[i], pts[i % #pts + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = sqrt(dx * dx + dz * dz)
    segs[#segs + 1] = { a = a, b = b, l = l, s0 = L, dx = dx / math.max(l, 1e-6), dz = dz / math.max(l, 1e-6) }
    L = L + l
  end
  local B = { segs = segs, L = L }
  -- each post's park point: the arc length of the nearest point on the loop
  B.parkS = {}
  for _, p in ipairs(c.posts or {}) do B.parkS[p.id] = M.nearestS(B, p.x, p.z) end
  c._built = B
  return B
end

function M.nearestS(B, x, z)
  local best, bd = 0, 1e18
  for _, s in ipairs(B.segs) do
    local t = ((x - s.a[1]) * s.dx + (z - s.a[2]) * s.dz)
    t = math.max(0, math.min(s.l, t))
    local px, pz = s.a[1] + s.dx * t, s.a[2] + s.dz * t
    local d = (px - x) ^ 2 + (pz - z) ^ 2
    if d < bd then best, bd = s.s0 + t, d end
  end
  return best
end

-- the pose at arc length s: x, z, direction (dx, dz) and the facing in degrees (the field's convention: 0 = +z)
function M.pose(B, s)
  if B.L <= 0 then return 0, 0, 0, 1, 0 end
  s = s % B.L
  for _, g in ipairs(B.segs) do
    if s <= g.s0 + g.l + 1e-9 then
      local t = s - g.s0
      -- round the corners: blend the direction into the next segment over the last 30 u
      local dx, dz = g.dx, g.dz
      local rem = g.l - t
      if rem < 30 then
        local i = 0
        for k, q in ipairs(B.segs) do if q == g then i = k end end
        local n = B.segs[i % #B.segs + 1]
        local k = (30 - rem) / 60
        dx, dz = dx * (1 - k) + n.dx * k, dz * (1 - k) + n.dz * k
        local l = sqrt(dx * dx + dz * dz); dx, dz = dx / l, dz / l
      elseif t < 30 then
        local i = 0
        for k, q in ipairs(B.segs) do if q == g then i = k end end
        local pv = B.segs[(i - 2) % #B.segs + 1]
        local k = (30 - t) / 60
        dx, dz = dx * (1 - k) + pv.dx * k, dz * (1 - k) + pv.dz * k
        local l = sqrt(dx * dx + dz * dz); dx, dz = dx / l, dz / l
      end
      return g.a[1] + g.dx * t, g.a[2] + g.dz * t, dx, dz, math.deg(atan2(dx, dz))
    end
  end
  local g = B.segs[#B.segs]
  return g.b[1], g.b[2], g.dx, g.dz, math.deg(atan2(g.dx, g.dz))
end

-- the drive direction at a post's park point, and the lens (0..3) that faces it head-on (against the drive)
function M.headOn(B, c, post)
  local s = B.parkS[post.id] or M.nearestS(B, post.x, post.z)
  local _, _, dx, dz = M.pose(B, s)
  -- the oncoming crawler comes from -drive: the lens must point along -drive
  local bx, bz = -dx, -dz
  local best, bd = 0, -2
  for i, f in ipairs(M.FACES) do
    local d = f[1] * bx + f[2] * bz
    if d > bd then best, bd = i - 1, d end
  end
  return best
end

-- the stern ramp's foot when the crawler is parked at a post (the boarding door stands there)
function M.rampAt(B, c, post)
  local s = B.parkS[post.id] or M.nearestS(B, post.x, post.z)
  local x, z, dx, dz = M.pose(B, s)
  local back = (c.len or 220) / 2 + M.RAMP
  return x - dx * back, z - dz * back
end

-- the hull's collision circles at arc length s (centre line, radius = half the width)
function M.circles(B, c, s)
  local x, z, dx, dz = M.pose(B, s)
  local L, W = c.len or 220, c.wid or 100
  local r = W / 2
  local n = math.max(2, math.ceil(L / W) + 1)
  local out = {}
  for i = 0, n - 1 do
    local k = -L / 2 + r + (L - 2 * r) * i / (n - 1)
    out[#out + 1] = { x + dx * k, z + dz * k, r }
  end
  return out
end

-- one step of the drive: s, dt, the lit posts (id -> lens) -> s', parkedAt (post id) or nil
-- (it stops only at a lit post whose lens is head-on, once its centre comes within BRAKE before the park point)
function M.step(B, c, s, dt, lit, parked)
  if parked then return B.parkS[parked] or s, parked end
  local s1 = s + (c.speed or 30) * dt
  for _, p in ipairs(c.posts or {}) do
    local lens = lit and lit[p.id]
    if lens ~= nil and lens == M.headOn(B, c, p) then
      local ps = B.parkS[p.id]
      -- the arc distance ahead from s to the post (mod L)
      local ahead = (ps - s) % B.L
      local ahead1 = (ps - s1) % B.L
      if ahead <= M.BRAKE + (c.speed or 30) * dt or ahead1 > ahead then return ps, p.id end
    end
  end
  return s1 % B.L, nil
end

-- is (x, z) inside the hull at s (Wes run over -> pushed clear)
function M.inside(B, c, s, x, z, pad)
  for _, q in ipairs(M.circles(B, c, s)) do
    if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < (q[3] + (pad or 0)) ^ 2 then return q end
  end
  return nil
end

return M
