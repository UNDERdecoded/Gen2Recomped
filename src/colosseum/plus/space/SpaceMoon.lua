-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEOXYS round 2: THE MOON's surface look and feel (LQ14 MARE ORRIS, COLOSSEUM_PLUS.md 24). ORIGINAL geometry
-- built in code (the disc has no moon): a room's `space.moon` record, built / stepped / drawn by plus/space/SpaceLook
-- (no hook of its own):
--   moon = {
--     sun = { x, z },                   -- the low sun's ground direction (shadows fall the other way, long and hard)
--     boulders = { { x, z, r, h? } },   -- faceted grey rocks (collision = the room's ground.blocks / walls)
--     rubble = { { x, z, r, n } },      -- scatter of small stones round a point (crater rims, rille edges)
--     buggy = { x, z, f },              -- the crew's survey buggy (abandoned, its tracks lead to the dome)
--     tracks = { { pts = { { x, z }, ... }, w } },  -- tyre tracks pressed into the regolith (decal strips)
--     beacons = { { x, z } },           -- survey beacons (a post, a blinking red lamp)
--     bounce = 3.2,                     -- LOW GRAVITY: Wes's drawn body rises and settles in a slow arc each step
--                                       -- (the collision y is untouched; only the drawn model floats)
--     prints = true,                    -- FOOTPRINTS pressed where Wes walks (kept while he is in the room)
--   }
-- Pure helpers (bounceAt, printSide) are tested in tests/colosseum_deoxys2_test.lua.

local M = {}
M.stats = { builds = 0, prints = 0, puffs = 0 }
local sqrt, sin, cos, floor, min, max, abs, pi = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi
M.STEP = 9        -- u of walking between two footprints
M.MAXPRINTS = 320

local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
M.hash = hash

-- pure: the drawn lift of a low-gravity step at walk phase ph (0..1 per step): a slow, soft arc
function M.bounceAt(ph, amp)
  ph = ph % 1
  return (amp or 3) * sin(ph * pi) ^ 1.5
end
-- pure: the side offset of footprint k (left / right alternating) across facing f (deg)
function M.printSide(k, f, gap)
  local a = math.rad(f or 0)
  local s = (k % 2 == 0) and 1 or -1
  return cos(a) * (gap or 2.4) * s, -sin(a) * (gap or 2.4) * s
end

local function SL() return require("src.colosseum.plus.space.SpaceLook") end

local function floorH(f, x, z)
  local co = f and f.coll
  local base = co and (co.hmBase or co)
  if base and base.relief then
    local ok, y = pcall(require("src.colosseum.plus.polish.PolishRelief").floorH, base.relief, x, z)
    if ok and type(y) == "number" then return y end
  end
  return 0
end
M.floorH = floorH

-- a faceted boulder: an irregular 7-sided lump, its facets shaded by the low sun
local function boulder(v, x, z, r, h, y, seed)
  local L = SL()
  local n = 7
  local pts = {}
  for i = 0, n - 1 do
    local a = i / n * 2 * pi + hash(seed, i, 3) * 0.6
    local rr = r * (0.75 + 0.45 * hash(seed, i, 5))
    pts[i + 1] = { x + sin(a) * rr, z + cos(a) * rr }
  end
  local topY = y + h
  local cx, cz = x + (hash(seed, 1, 9) - 0.5) * r * 0.4, z + (hash(seed, 2, 9) - 0.5) * r * 0.4
  for i = 1, n do
    local p, q = pts[i], pts[i % n + 1]
    local mx, mz = (p[1] + q[1]) / 2 - x, (p[2] + q[2]) / 2 - z
    local ml = sqrt(mx * mx + mz * mz); if ml < 0.01 then ml = 1 end
    -- a mid ring (the rock's shoulder) then the top
    local sh = 0.62 + hash(seed, i, 7) * 0.12
    local p2 = { x + (p[1] - x) * 0.85, z + (p[2] - z) * 0.85 }
    local q2 = { x + (q[1] - x) * 0.85, z + (q[2] - z) * 0.85 }
    local k1 = max(0.25, 0.42 + 0.58 * ((mx / ml) * -0.6 + (mz / ml) * 0.5))
    local k2 = min(1.1, k1 + 0.18)
    local g = 0.5 + hash(seed, i, 11) * 0.08
    local c1 = { g * k1, g * k1, g * k1 * 1.02 }
    local c2 = { g * k2, g * k2, g * k2 * 1.02 }
    L.quadC(v, { p[1], y - 1, p[2] }, { q[1], y - 1, q[2] }, { q2[1], y + h * sh, q2[2] }, { p2[1], y + h * sh, p2[2] }, c1)
    L.triC(v, { p2[1], y + h * sh, p2[2] }, { q2[1], y + h * sh, q2[2] }, { cx, topY, cz }, c2)
  end
end
M.boulder = boulder

-- the survey buggy (original): an open chassis, four wire wheels, two seats, the antenna dish, a tool rack
local function buggy(v, b, y)
  local L = SL()
  local a = math.rad(b.f or 0)
  local ca, sa = cos(a), sin(a)
  local function P(lx, lz) return b.x + lx * ca + lz * sa, b.z - lx * sa + lz * ca end
  local function bx(lx0, ly0, lz0, lx1, ly1, lz1, c)
    -- an axis box in the buggy's frame (approximated by its rotated corners' bounds for f in steps of 90)
    local x0, z0 = P(lx0, lz0); local x1, z1 = P(lx1, lz1)
    L.box(v, min(x0, x1), y + ly0, min(z0, z1), max(x0, x1), y + ly1, max(z0, z1), c)
  end
  local SIL, DK, GOLD = { 0.72, 0.72, 0.74 }, { 0.2, 0.2, 0.22 }, { 0.8, 0.64, 0.22 }
  bx(-10, 5, -16, 10, 7, 16, SIL)
  bx(-9, 7, -4, -1, 12, 4, DK); bx(1, 7, -4, 9, 12, 4, DK)
  bx(-9, 7, 8, 9, 11, 15, GOLD)
  for _, w in ipairs({ { -12, -12 }, { 12, -12 }, { -12, 12 }, { 12, 12 } }) do
    local wx, wz = P(w[1], w[2])
    L.box(v, wx - 1.6, y, wz - 4.5, wx + 1.6, y + 9, wz + 4.5, { 0.35, 0.35, 0.37 })
  end
  local mx, mz = P(0, -14)
  L.beam(v, mx, y + 7, mz, mx, y + 24, mz, 0.4, SIL)
  L.frustum(v, mx, mz, 5, 0.6, y + 24, y + 27, 12, { 0.85, 0.85, 0.85 })
end

-- a survey beacon: a post on a tripod, a lamp housing (the blink is drawn in draw3d)
local function beacon(v, x, z, y)
  local L = SL()
  for i = 0, 2 do local a = i * 2 * pi / 3; L.beam(v, x + sin(a) * 5, y, z + cos(a) * 5, x, y + 12, z, 0.4, { 0.6, 0.6, 0.62 }) end
  L.beam(v, x, y, z, x, y + 26, z, 0.5, { 0.75, 0.75, 0.77 })
  L.box(v, x - 1.6, y + 26, z - 1.6, x + 1.6, y + 29, z + 1.6, { 0.25, 0.25, 0.27 })
end

-- polish13 (the Deoxys pass; the user: "polish the deoxys missions maps ... including the moon"): THE MOON RUNS TO THE
-- HORIZON. Past the crater walls the room's slab ended and the stars showed below it; here a wide ring of original
-- regolith terrain is built round the room's bounds (a rounded-rectangle polar grid out to R u): just past the walls
-- the crater's own RIM (rimH, under the walls' tops so they still read), then its outer flank falling away, a field of
-- smaller craters (bowls with raised rims) and far HIGHLANDS lifting to the horizon. The camera side (south) starts
-- below the room's apron (south u) so the edge's land carries on into it. Cool grey, shaded by the low sun's direction.
-- moon.horizon = false switches it off; { R, rimH, south, seed, craters } tunes it. Pure: M.horizonH / M.horizonVerts.
M.HZ_GREY = 0.36 -- polish14: the horizon terrain's grey (0.5 read as a pale band below the room's south edge)
local function hzSpec(moon, b)
  local hz = type(moon.horizon) == "table" and moon.horizon or {}
  return { R = hz.R or 3200, rimH = hz.rimH or 40, south = hz.south or -20, seed = hz.seed or 7, n = hz.craters or 70,
    cx = (b.x0 + b.x1) / 2, cz = (b.z0 + b.z1) / 2, hx = (b.x1 - b.x0) / 2, hzz = (b.z1 - b.z0) / 2 }
end
local function spow(c, e) return (c < 0 and -1 or 1) * math.abs(c) ^ e end
-- the terrain height at grid (angle a, scale k >= 1: 1 = the room's bounds); a = 0 east, pi / 2 south (z+)
function M.horizonH(H, a, k, craters)
  local sx = sin(a) -- (+1 = the camera side)
  local x, z = H.cx + spow(cos(a), 0.3) * H.hx * k, H.cz + spow(sin(a), 0.3) * H.hzz * k
  local d = k - 1
  -- the crater's rim and outer flank (north, east, west), the apron level (south), blended round the ring
  local wS = max(0, min(1, (sx - 0.15) / 0.5))
  local rim = H.rimH * math.exp(-d * 2.4) + 6 * math.exp(-((d - 0.35) / 0.25) ^ 2)
  local far = 140 * max(0, min(1, (d - 3.2) / 4)) ^ 1.6 -- the highlands at the horizon
  local h = rim * (1 - wS) + H.south * wS * math.exp(-d * 0.6) + far
  for _, c in ipairs(craters or {}) do
    local dx, dz = x - c[1], z - c[2]
    local q = sqrt(dx * dx + dz * dz) / c[3]
    if q < 1.6 then
      if q < 1 then h = h - c[4] * (1 - q * q) else h = h + c[4] * 0.45 * math.exp(-((q - 1.05) / 0.18) ^ 2) end
    end
  end
  return h + 3 * sin(x / 37 + z / 53) * sin(z / 29 - x / 61), x, z
end
function M.horizonVerts(v, moon, b)
  local L = SL()
  local H = hzSpec(moon, b)
  local craters = {}
  for i = 1, H.n do
    local a, kk = hash(i, H.seed, 1) * 2 * pi, 1.25 + hash(i, H.seed, 2) ^ 1.4 * 4.5
    local cx, cz = H.cx + spow(cos(a), 0.3) * H.hx * kk, H.cz + spow(sin(a), 0.3) * H.hzz * kk
    local r = 18 + hash(i, H.seed, 3) ^ 2 * 120
    craters[i] = { cx, cz, r, r * (0.16 + 0.1 * hash(i, H.seed, 4)) }
  end
  local NA, NK = 72, 26
  local kmax = H.R / max(H.hx, H.hzz)
  local P = {}
  for j = 0, NK do
    local k = 1.04 * (kmax / 1.04) ^ (j / NK) ^ 1.25
    P[j] = {}
    for i = 0, NA do
      local a = i / NA * 2 * pi
      local h, x, z = M.horizonH(H, a, k, craters)
      P[j][i] = { x, h, z }
    end
  end
  local sun = moon.sun or { 0.8, -0.35 }
  local sl = sqrt(sun[1] ^ 2 + sun[2] ^ 2)
  local lx, ly, lz = sun[1] / sl * 0.93, 0.36, sun[2] / sl * 0.93
  local function col(j, i)
    local p = P[j][i]
    local pa, pb = P[j][(i + 1) % NA] or P[j][i], P[j][(i - 1) % NA] or P[j][i]
    local pc, pd = P[min(NK, j + 1)][i], P[max(0, j - 1)][i]
    local ax, ay, az = pa[1] - pb[1], pa[2] - pb[2], pa[3] - pb[3]
    local bx, by, bz = pc[1] - pd[1], pc[2] - pd[2], pc[3] - pd[3]
    local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
    local nl = sqrt(nx * nx + ny * ny + nz * nz); if nl < 1e-6 then nl, ny = 1, 1 end
    local k = 0.34 + 0.75 * max(0, (nx * lx + ny * ly + nz * lz) / nl)
    local g = (M.HZ_GREY + 0.05 * hash(i, j, 77)) * k * (1 - 0.25 * j / NK)
    return { g * 0.9, g * 0.97, g * 1.08 } -- (polish14: as dark and cool as the lit regolith floor - the pale band at the zoomed frame's foot)
  end
  for j = 0, NK - 1 do
    for i = 0, NA - 1 do
      local a, bq, c, d = P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]
      local ca, cb, cc, cd = col(j, i), col(j, i + 1), col(j + 1, i + 1), col(j + 1, i)
      L.triC(v, a, bq, c, { (ca[1] + cb[1] + cc[1]) / 3, (ca[2] + cb[2] + cc[2]) / 3, (ca[3] + cb[3] + cc[3]) / 3 })
      L.triC(v, a, c, d, { (ca[1] + cc[1] + cd[1]) / 3, (ca[2] + cc[2] + cd[2]) / 3, (ca[3] + cc[3] + cd[3]) / 3 })
    end
  end
  M.stats.horizon = NA * NK * 2
  return NA * NK * 2
end

function M.build(s, moon, v, f)
  local L = SL()
  local m = { def = moon, prints = {}, puffs = {}, motes = {}, dist = 0, k = 0, f = f }
  s.moon = m
  local shade = {}
  if moon.horizon ~= false and M.HORIZON ~= false then -- polish13: the terrain runs to the horizon (M.horizonVerts)
    local g = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.ground
    if type(g) == "table" and g.x0 then pcall(M.horizonVerts, v, moon, { x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1 }) end
  end
  local sun = moon.sun or { 0.8, -0.35 }
  local sl = sqrt(sun[1] ^ 2 + sun[2] ^ 2); local sx, sz = -sun[1] / sl, -sun[2] / sl -- shadows fall away from the sun
  local function shadow(x, z, r, h, y)
    -- a long hard shadow: a dark strip from the rock's foot away from the low sun (3.5 x the rock's height)
    local len = (h or r) * 3.5
    local px, pz = -sz, sx
    local ax, az = x + px * r * 0.8, z + pz * r * 0.8
    local bx2, bz2 = x - px * r * 0.8, z - pz * r * 0.8
    local tip = 0.35
    L.quadA(shade, { ax, y + 0.35, az }, { bx2, y + 0.35, bz2 }, { x - px * r * tip + sx * len, floorH(f, x + sx * len, z + sz * len) + 0.35, z - pz * r * tip + sz * len },
      { x + px * r * tip + sx * len, floorH(f, x + sx * len, z + sz * len) + 0.35, z + pz * r * tip + sz * len }, { 0.01, 0.01, 0.02, 0.78 }, { 0.01, 0.01, 0.02, 0.5 })
  end
  for i, b in ipairs(moon.boulders or {}) do
    local y = floorH(f, b[1], b[2])
    local h = b[4] or b[3] * 1.1
    boulder(v, b[1], b[2], b[3], h, y, i * 3 + 1)
    shadow(b[1], b[2], b[3], h, y)
  end
  for i, r in ipairs(moon.rubble or {}) do
    for k = 1, r[4] or 8 do
      local a, d = hash(i, k, 1) * 2 * pi, sqrt(hash(i, k, 2)) * r[3]
      local x, z = r[1] + sin(a) * d, r[2] + cos(a) * d
      local rr = 1.2 + hash(i, k, 3) * 3.2
      local y = floorH(f, x, z)
      boulder(v, x, z, rr, rr * 0.9, y, 100 + i * 31 + k)
      shadow(x, z, rr, rr * 0.9, y)
    end
  end
  if moon.buggy then local y = floorH(f, moon.buggy.x, moon.buggy.z); if not (M.buggyVerts and M.buggyVerts(v, moon.buggy, y)) then buggy(v, moon.buggy, y) end; shadow(moon.buggy.x, moon.buggy.z, 14, 12, y) end -- modelsplus1: the rebuilt buggy first (plus/modelsplus/MpSpace)
  for _, b in ipairs(moon.beacons or {}) do local y = floorH(f, b[1], b[2]); if not (M.beaconVerts and M.beaconVerts(v, b[1], b[2], y)) then beacon(v, b[1], b[2], y) end; shadow(b[1], b[2], 2, 26, y) end -- modelsplus1: the rebuilt beacon first
  -- tyre tracks: two dark ribbons along each polyline
  for _, t in ipairs(moon.tracks or {}) do
    local pts, w = t.pts, t.w or 16
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = sqrt(dx * dx + dz * dz); if l > 0.01 then
        local nx, nz = -dz / l, dx / l
        for _, side in ipairs({ -1, 1 }) do
          local o = side * w / 2
          local steps = max(1, floor(l / 12))
          for k = 0, steps - 1 do
            local t0, t1 = k / steps, (k + 1) / steps
            local x0, z0 = a[1] + dx * t0 + nx * o, a[2] + dz * t0 + nz * o
            local x1, z1 = a[1] + dx * t1 + nx * o, a[2] + dz * t1 + nz * o
            local y0, y1 = floorH(f, x0, z0) + 0.3, floorH(f, x1, z1) + 0.3
            L.quadA(shade, { x0 - nx * 1.6, y0, z0 - nz * 1.6 }, { x0 + nx * 1.6, y0, z0 + nz * 1.6 }, { x1 + nx * 1.6, y1, z1 + nz * 1.6 }, { x1 - nx * 1.6, y1, z1 - nz * 1.6 },
              { 0.12, 0.12, 0.13, 0.5 }, { 0.12, 0.12, 0.13, 0.5 })
          end
        end
      end
    end
  end
  m.shade = L.meshOf(shade)
  -- floating regolith motes (they settle slowly: low gravity)
  for k = 1, 40 do m.motes[k] = { x = (hash(k, 1, 4) - 0.5) * 360, z = (hash(k, 2, 4) - 0.5) * 460, y = hash(k, 3, 4) * 20, ph = hash(k, 4, 4) * 6.28 } end
  M.stats.builds = M.stats.builds + 1
  return m
end

-- the bounce: Wes's drawn model rides a slow arc each step (an instance override of his world(); restored on release)
local function bounceOn(m, p)
  if m.bounceP == p or not p then return end
  m.bounceP = p
  m.oldWorld = rawget(p, "world")
  local cls = getmetatable(p) and getmetatable(p).__index
  local base = m.oldWorld or (type(cls) == "table" and cls.world) or nil
  if type(base) ~= "function" then m.bounceP = nil; return end
  p.world = function(self)
    local w = base(self)
    if type(w) == "table" and m.lift then w[8] = w[8] + m.lift end
    return w
  end
end

function M.release(s, f)
  local m = s.moon
  if not m then return end
  if m.bounceP then m.bounceP.world = m.oldWorld; m.bounceP = nil end
  if m.shade then pcall(m.shade.release, m.shade) end
  s.moon = nil
end

-- THE LEAP (the rille): Wes floats from where he stands to (x, z) over secs on a high, slow arc (low gravity); the
-- script waits it out (p.moonLeap, plus/space/SpaceScene). Pure arc: M.leapAt(k, h)
function M.leapAt(k, h) k = max(0, min(1, k)); return (h or 26) * sin(k * pi) end
function M.leap(x, z, secs, h)
  local SLk = package.loaded["src.colosseum.plus.space.SpaceLook"]
  local s = SLk and SLk.state
  local m = s and s.moon
  local f = m and m.f
  local p = f and f.player
  if not p then return false end
  m.leap = { fx = p.x, fz = p.z, tx = x, tz = z, t = 0, d = secs or 2.4, h = h or 26 }
  p.facing = math.deg(math.atan2(x - p.x, z - p.z))
  pcall(function() require("src.colosseum.ColosseumAudio").play(0x44, f.cache) end)
  return true
end

function M.update(s, session, f, dt)
  local m = s.moon
  if not m then return end
  local p = f and f.player
  if not p then return end
  local def = m.def
  if def.bounce ~= false then bounceOn(m, p) end
  if m.leap then
    local L = m.leap
    L.t = L.t + dt
    local k = min(1, L.t / L.d)
    local e = k * k * (3 - 2 * k)
    p.x, p.z = L.fx + (L.tx - L.fx) * e, L.fz + (L.tz - L.fz) * e
    m.lift = M.leapAt(k, L.h)
    f.autoMove = nil
    if f.partner then f.partner.x, f.partner.z = p.x - 6, p.z + 6 end
    m.lastX, m.lastZ = p.x, p.z
    if k >= 1 then
      m.leap = nil
      m.puffs[#m.puffs + 1] = { x = p.x, z = p.z, y = (p.y or 0) + 1, vy = 7, age = 0, life = 3 }
      m.puffs[#m.puffs + 1] = { x = p.x + 3, z = p.z - 2, y = (p.y or 0) + 1, vy = 5, age = 0, life = 2.6 }
    end
    return
  end
  local lx, lz = m.lastX or p.x, m.lastZ or p.z
  local d = sqrt((p.x - lx) ^ 2 + (p.z - lz) ^ 2)
  m.lastX, m.lastZ = p.x, p.z
  if d > 30 then d = 0 end -- (a warp / a reset: no prints across it)
  m.dist = m.dist + d
  local moving = d > 0.02
  m.walkPh = (m.walkPh or 0) + (moving and d / (M.STEP * 2) or 0)
  local target = moving and M.bounceAt(m.walkPh * 2, def.bounce or 3.2) or 0
  m.lift = (m.lift or 0) + (target - (m.lift or 0)) * min(1, dt * (moving and 14 or 4))
  if def.prints ~= false and m.dist >= M.STEP then
    m.dist = m.dist - M.STEP
    m.k = m.k + 1
    local ox, oz = M.printSide(m.k, p.facing)
    m.prints[#m.prints + 1] = { x = p.x + ox, z = p.z + oz, y = (p.y or 0) + 0.32, f = p.facing or 0 }
    if #m.prints > M.MAXPRINTS then table.remove(m.prints, 1) end
    M.stats.prints = M.stats.prints + 1
    -- a puff of regolith that hangs, then settles slowly
    m.puffs[#m.puffs + 1] = { x = p.x + ox, z = p.z + oz, y = (p.y or 0) + 1, vy = 5, age = 0, life = 2.4 }
    M.stats.puffs = M.stats.puffs + 1
  end
  for i = #m.puffs, 1, -1 do
    local q = m.puffs[i]
    q.age = q.age + dt
    q.y = q.y + q.vy * dt; q.vy = q.vy - 2.6 * dt -- (the moon's pull: a sixth of the field's)
    if q.age > q.life then table.remove(m.puffs, i) end
  end
end

function M.draw3d(s, vp, view, rx, ry, rz, ux, uy, uz)
  local m = s.moon
  if not m then return end
  local L = SL()
  local g = love.graphics
  local shC, shT = L.shaderOf("col"), L.shaderOf("tex")
  if shC and m.shade then
    g.setShader(shC); L.sendVPOf(shC, vp); g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    g.draw(m.shade)
  end
  local v = {}
  for _, q in ipairs(m.prints) do
    local a = math.rad(q.f)
    local fx, fz = sin(a), cos(a)
    local px, pz = cos(a), -sin(a)
    local l, w = 1.9, 0.95
    L.quadRaw(v, { q.x - px * w - fx * l, q.y, q.z - pz * w - fz * l }, { q.x + px * w - fx * l, q.y, q.z + pz * w - fz * l },
      { q.x + px * w + fx * l, q.y, q.z + pz * w + fz * l }, { q.x - px * w + fx * l, q.y, q.z - pz * w + fz * l }, 0.16, 0.16, 0.17, 0.55)
  end
  if shC and #v > 0 then g.setShader(shC); L.sendVPOf(shC, vp); g.setDepthMode("lequal", false); g.setBlendMode("alpha"); L.stream(s, v, nil) end
  v = {}
  for _, q in ipairs(m.puffs) do
    local k = q.age / q.life
    L.billOf(v, q.x, q.y, q.z, rx, ry, rz, ux, uy, uz, 2 + k * 5, 0.72, 0.71, 0.7, 0.4 * (1 - k))
  end
  for _, q in ipairs(m.motes) do
    local yy = q.y + sin(s.t * 0.3 + q.ph) * 3
    local P = m.f and m.f.player
    local x, z = q.x + (P and P.x or 0), q.z + (P and P.z or 0)
    L.billOf(v, x + sin(s.t * 0.05 + q.ph) * 8, 6 + yy, z, rx, ry, rz, ux, uy, uz, 0.9, 0.8, 0.8, 0.82, 0.3)
  end
  for i, b in ipairs(m.def.beacons or {}) do
    local on = sin(s.t * 3 + i) > 0.4
    if on then L.billOf(v, b[1], floorH(m.f, b[1], b[2]) + 30, b[2], rx, ry, rz, ux, uy, uz, 3.5, 1, 0.2, 0.15, 0.95) end
  end
  if shT and #v > 0 then g.setShader(shT); L.sendVPOf(shT, vp); g.setDepthMode("lequal", false); g.setBlendMode("add"); L.stream(s, v, L.puff()) end
  g.setBlendMode("alpha")
end

return M
