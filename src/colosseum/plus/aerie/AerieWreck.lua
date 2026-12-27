-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CPLUS-WRECK-ROUND-1 (cpwround1; USER 2026-12-26: "Yes for the wreck rooms" - the crashed AERIE's rooms get the
-- same round cutscene look as the AERIE II, but damaged). A round room (plus/aerie/AerieRound) whose `round` table carries
-- `damage = { ... }` is drawn WRECKED: the clean set stays the intro's (CpiGfx lit shader, CpiSet.C palette), and this
-- module adds the crash on top - one torn BREACH in the hull open to the dusk desert outside (the opening cinematic's crash
-- site, intro/CpiShots 4.4: sand, a low orange sun), sand spilling in through it, buckled wall panels leaning in, dead and
-- flickering neon strips, red emergency beacons, torn cable bundles hanging from the cornice with sparks at their ends,
-- tilted floor plates, floor cracks, scorch marks, a few big fallen pieces (a panel slab, a girder, a fallen light-ring
-- arc), sand drifts and the light shaft through the breach with dust in it. The capsules are drawn burst (CpiSet11's own
-- after-the-burst pieces). Kept sparse on purpose: wreckage, not clutter (densityClass scifi).
-- damage = {
--   breaches = { { deg, half } },            torn openings (the wall is skipped there: AerieRound.inGap), sky behind
--   panels = { i, ... },                       buckled panels (0..35, the ring's panel index), drawn leaning inward
--   dead = { i, ... }, flick = { i, ... },     dead / flickering vertical neon strips (0..35)
--   emer = { deg, ... },                       red emergency beacons on the wall
--   cables = { { deg, len }, ... },            torn cable bundles hanging from the cornice (spark at the end)
--   tilt = { { deg0, deg1, r0, r1, rise } },   buckled floor plates (rising toward r1)
--   cracks = { { x, z, len, deg } },           floor cracks (zigzag)
--   scorch = { { x, z, r } },                  scorch marks
--   debris = { { kind, x, z, f, s } },         kind = "slab" | "girder" | "arc"
--   sand = { { x, z, r, h } },                 sand drifts
--   sparks = { { x, y, z } },                  extra spark points
--   rails = { { x0, z0, x1, z1, h } },         low rails (drawn; the room's ground.walls collide)
-- }
-- Original code; nothing from any game. -- cpwround1

local W = {}
local sin, cos, pi, rad, max, min, sqrt, floor = math.sin, math.cos, math.pi, math.rad, math.max, math.min, math.sqrt, math.floor
W.TINT = { 0.8, 0.77, 0.76 }                    -- grime over the clean set (the cinematic's WRECK_TINT, lighter: indoors)
W.GLOW = { 0.62, 0.72, 0.78 }                   -- the wreck's neon: dimmer, half its power gone -- cpwround1
local SAND, SAND2 ={ 0.74, 0.58, 0.4 }, { 0.56, 0.43, 0.3 }
local RUST = { 0.3, 0.2, 0.14 }
W.stats = { verts = 0, particles = 0, fx = 0 }

local function h01(i, k) local s = sin(i * 12.9898 + k * 78.233) * 43758.5453; return s - floor(s) end
W.h01 = h01

local function has(list, i) for _, v in ipairs(list or {}) do if v == i then return true end end return false end
function W.gone(rd, i) return rd.damage ~= nil and has(rd.damage.panels, i) end
function W.dead(rd, i) return rd.damage ~= nil and (has(rd.damage.dead, i) or has(rd.damage.flick, i)) end
function W.inBreach(rd, a)
  for _, g in ipairs(rd.damage and rd.damage.breaches or {}) do
    local d = (math.deg(a) - g[1]) % 360
    if d > 180 then d = d - 360 end
    if math.abs(d) <= g[2] then return true end
  end
  return false
end

-- a rotation about y by a, then a move to (cx, cz) (AerieRound.place)
local function place(a, cx, cz)
  local c, s = cos(a), sin(a)
  return function(p) return { p[1] * c - p[3] * s + cx, p[2], p[1] * s + p[3] * c + cz } end
end

-- one vertex-coloured quad (per-corner colours / emissive), normal from the winding
local function cquad(geo, a, b, c, d, ca, cb, cc, cd, e)
  local Cam = require("src.colosseum.plus.intro.CpiCam")
  local n = Cam.norm(Cam.cross(Cam.sub(b, a), Cam.sub(c, a)))
  geo:vert(a, n, ca, e); geo:vert(b, n, cb, e); geo:vert(c, n, cc, e)
  geo:vert(a, n, ca, e); geo:vert(c, n, cc, e); geo:vert(d, n, cd, e)
end

-- ---- the breach: a ragged hole in the ring, ribs across it, the dusk desert behind, sand pouring in, the light shaft
local function breach(g, rd, br, C, low, fx)
  local cx, cz, R, H = rd.cx or 0, rd.cz or 0, rd.R or 200, rd.H or 110
  local deg, half = br[1], br[2]
  local n = max(6, floor(half * 2 / (low and 3 or 1.5)))
  local function at(a, r, y) return { cx + cos(a) * r, y, cz + sin(a) * r } end
  -- the torn wall: a low lip and the top band, ragged toward the hole (edge = closing in)
  for k = 0, n - 1 do
    local d0, d1 = -half + 2 * half * k / n, -half + 2 * half * (k + 1) / n
    local a0, a1 = rad(deg + d0), rad(deg + d1)
    local function lip(d, kk) local u = math.abs(d) / half; return 3 + 34 * u ^ 2.2 + 9 * h01(kk, 3) end
    local function top(d, kk) local u = math.abs(d) / half; return H - (12 + 46 * u ^ 2.2 + 12 * h01(kk, 5)) end
    local l0, l1, t0, t1 = lip(d0, k), lip(d1, k + 1), max(top(d0, k), lip(d0, k) + 6), max(top(d1, k + 1), lip(d1, k + 1) + 6)
    for _, rr in ipairs({ R + 1, R - 4 }) do
      local col = rr > R and C.dark or C.wall
      g.shell:quad(at(a0, rr, 0), at(a0, rr, l0), at(a1, rr, l1), at(a1, rr, 0), col, 0)
      g.shell:quad(at(a0, rr, t0), at(a0, rr, H), at(a1, rr, H), at(a1, rr, t1), col, 0)
    end
    -- the torn edges' thickness (the hull's cut, a rusty line on it)
    g.shell:quad(at(a0, R - 4, l0), at(a0, R + 1, l0), at(a1, R + 1, l1), at(a1, R - 4, l1), RUST, 0)
    g.shell:quad(at(a0, R + 1, t0), at(a0, R - 4, t0), at(a1, R - 4, t1), at(a1, R + 1, t1), RUST, 0)
    -- metal teeth bent inward off both edges
    if h01(k, 7) > 0.45 then
      local am = (a0 + a1) / 2
      local ln = 4 + 9 * h01(k, 8)
      g.shell:tri(at(a0, R - 4, l0), at(a1, R - 4, l1), at(am, R - 4 - ln * 0.6, (l0 + l1) / 2 + ln), C.gunmetal, 0)
    end
    if h01(k, 9) > 0.4 then
      local am = (a0 + a1) / 2
      local ln = 4 + 12 * h01(k, 10)
      g.shell:tri(at(a1, R - 4, t1), at(a0, R - 4, t0), at(am, R - 4 - ln * 0.7, (t0 + t1) / 2 - ln), C.gunmetal, 0)
    end
  end
  -- two hull ribs across the hole (one snapped and bent in)
  local S11 = require("src.colosseum.plus.intro.CpiSet11")
  local ra = rad(deg - half * 0.35)
  S11.pipe(g.shell, at(ra, R - 1, 0), at(ra, R - 1, H), 2.2, 6, C.gunmetal, 0)
  local rb = rad(deg + half * 0.4)
  S11.pipe(g.shell, at(rb, R - 1, H), at(rb, R - 1, H * 0.62), 2.2, 6, C.gunmetal, 0)
  S11.pipe(g.shell, at(rb, R - 1, H * 0.62), at(rb + rad(3), R - 26, H * 0.38), 2.0, 6, C.gunmetal, 0)
  fx[#fx + 1] = { kind = "spark", pos = at(rb + rad(3), R - 26, H * 0.38) }
  -- outside: the dusk sky (emissive band, horizon orange -> violet), the dune line, a sand floor
  local A0, A1 = rad(deg - half - 14), rad(deg + half + 14)
  local m = low and 10 or 20
  local RS = R + 110
  local rows = { { -30, { 0.2, 0.12, 0.09 } }, { 8, { 0.44, 0.26, 0.13 } }, { 40, { 0.36, 0.18, 0.15 } }, { H + 40, { 0.16, 0.09, 0.16 } }, { H + 160, { 0.05, 0.04, 0.1 } } }
  for i = 0, m - 1 do
    local b0, b1 = A0 + (A1 - A0) * i / m, A0 + (A1 - A0) * (i + 1) / m
    for j = 1, #rows - 1 do
      local y0, y1, c0, c1 = rows[j][1], rows[j + 1][1], rows[j][2], rows[j + 1][2]
      cquad(g.sky, at(b0, RS, y0), at(b0, RS, y1), at(b1, RS, y1), at(b1, RS, y0), c0, c1, c1, c0, 1)
    end
    -- the dunes: a ragged dark ridge in front of the sky, the low sun's rim on its crest
    local d0 = 10 + 26 * (0.5 + 0.5 * sin(b0 * 7.3 + 1.1)) + 6 * h01(i, 12)
    local d1 = 10 + 26 * (0.5 + 0.5 * sin(b1 * 7.3 + 1.1)) + 6 * h01(i + 1, 12)
    cquad(g.sky, at(b0, RS - 30, -30), at(b0, RS - 30, d0), at(b1, RS - 30, d1), at(b1, RS - 30, -30), { 0.12, 0.08, 0.06 }, { 0.3, 0.18, 0.1 }, { 0.3, 0.18, 0.1 }, { 0.12, 0.08, 0.06 }, 0.8)
    -- the sand floor outside (lit by the sky)
    cquad(g.sand, at(b0, R + 2, -0.6), at(b0, RS - 30, -0.6), at(b1, RS - 30, -0.6), at(b1, R + 2, -0.6), SAND, SAND2, SAND2, SAND, 0.15)
  end
  -- the low sun: a soft disc on the horizon, just off the hole's middle
  local sa = rad(deg + half * 0.2)
  local sp = at(sa, RS - 4, 22)
  local tx, tz = -sin(sa), cos(sa)
  for k = 0, 15 do
    local a0, a1 = k / 16 * 2 * pi, (k + 1) / 16 * 2 * pi
    local r = 11
    g.sky:tri(sp, { sp[1] + tx * cos(a0) * r, sp[2] + sin(a0) * r, sp[3] + tz * cos(a0) * r }, { sp[1] + tx * cos(a1) * r, sp[2] + sin(a1) * r, sp[3] + tz * cos(a1) * r }, { 0.5, 0.36, 0.2 }, 1)
  end
  -- sand pouring in: a slope of drifts from outside through the lip into the room
  for k = 0, 4 do
    local d = (h01(k, 14) - 0.5) * half * 1.2
    local rr = R + 14 - k * 13
    local s = (22 - k * 3.2) * (0.8 + 0.4 * h01(k, 15))
    local p = at(rad(deg + d), rr, 0)
    g.sand:sphere(p[1], 0, p[3], s, low and 12 or 20, low and 3 or 5, k % 2 == 0 and SAND or SAND2, 0.05, 0, pi / 2, (9 - k * 1.2) / s)
  end
  -- the light shaft: two crossed additive sheets from the hole down onto the floor
  local am = rad(deg)
  local top, bot = at(am, R, H * 0.75), at(am, R - 130, 0)
  for _, w in ipairs({ { half * 0.6, 0 }, { 0, 1 } }) do
    local ww = R * rad(half) * 0.8
    local ox, oz, oy = -sin(am) * ww, cos(am) * ww, 0
    if w[2] == 1 then ox, oz, oy = 0, 0, ww * 0.6 end
    local ca, cb = { 1.0, 0.7, 0.4 }, { 0.5, 0.3, 0.15 }
    cquad(g.shaft, { top[1] - ox, top[2] - oy, top[3] - oz }, { top[1] + ox, top[2] + oy, top[3] + oz }, { bot[1] + ox * 1.6, bot[2] + oy, bot[3] + oz * 1.6 }, { bot[1] - ox * 1.6, bot[2] - oy, bot[3] - oz * 1.6 }, ca, ca, cb, cb, 1)
  end
  for k = 0, 5 do fx[#fx + 1] = { kind = "sand", pos = at(rad(deg + (k / 5 - 0.5) * half * 1.4), R + 2, 3 + 30 * h01(k, 16)) } end
  fx[#fx + 1] = { kind = "motes", pos = at(am, R - 70, 30), r = R * rad(half) + 20 }
end

-- a leaning panel (index i of 36): turned about its foot toward the room's middle, twisted a little
local function leaning(g, rd, i, C)
  local AR = require("src.colosseum.plus.aerie.AerieRound")
  local cx, cz, R = rd.cx or 0, rd.cz or 0, rd.R or 200
  local nP = 36
  local half = R * math.tan(pi / nP) * 0.82
  local ac = (i + 0.5) / nP * 2 * pi
  local h = AR.heightAt(rd, ac)
  local tilt = rad(12 + 12 * h01(i, 21))
  local tw = rad((h01(i, 22) - 0.5) * 10)
  local ct, st, cw, sw = cos(tilt), sin(tilt), cos(tw), sin(tw)
  local base = place(ac, cx, cz)
  local fn = function(p)
    local du, y, v = p[1] - (R - 1), p[2], p[3]
    local du2, y2 = du * ct - y * st, y * ct + du * st
    local v2 = v * cw - du2 * sw
    du2 = du2 * cw + v * sw
    return base({ R - 1 + du2, y2, v2 })
  end
  local hh = max(20, h - 6) * 0.92
  g.shell:box(R - 5, 4, -half, R - 1, hh, half, C.wall, 0, fn)
  g.shell:box(R - 5.4, hh * 0.55, -half * 0.8, R - 5.0, hh * 0.55 + 0.8, half * 0.5, { 0.05, 0.05, 0.06 }, 0, fn)   -- a crack line
  -- behind it: the bare frame, two conduits
  local S11 = require("src.colosseum.plus.intro.CpiSet11")
  for _, s in ipairs({ -0.5, 0.45 }) do
    local p = base({ R - 1, 0, half * s })
    S11.pipe(g.shell, { p[1], 2, p[3] }, { p[1], h - 4, p[3] }, 1.1, 6, s < 0 and { 0.2, 0.15, 0.1 } or C.gunmetal, 0)
  end
end

-- a torn cable bundle off the cornice (deg, len): three strands drooping in, frayed ends, a spark
local function cable(g, rd, cb, C, low, fx)
  local cx, cz, R, H = rd.cx or 0, rd.cz or 0, rd.R or 200, rd.H or 110
  local S11 = require("src.colosseum.plus.intro.CpiSet11")
  local a = rad(cb[1])
  local len = min(cb[2] or 40, H - 20)
  local cols = { { 0.07, 0.07, 0.08 }, { 0.55, 0.34, 0.08 }, { 0.12, 0.15, 0.2 } }
  local tx, tz = -sin(a), cos(a)
  local endP
  for s = 1, 3 do
    local off = (s - 2) * 1.6
    local r0 = R - 15
    local function P(r, y, o) return { cx + cos(a) * r + tx * o, y, cz + sin(a) * r + tz * o } end
    local pts = { P(r0, H - 5, off), P(r0 - 7, H - 5 - len * 0.35, off * 1.3), P(r0 - 11, H - 5 - len * 0.75, off * 1.6 + s * 0.6), P(r0 - 12 + s, H - 5 - len - s * 2.5, off * 2 + s) }
    for k = 1, #pts - 1 do S11.pipe(g.shell, pts[k], pts[k + 1], 0.55, low and 4 or 6, cols[s], 0) end
    local e = pts[#pts]
    for w = 0, 2 do S11.pipe(g.shell, e, { e[1] + (h01(s, w) - 0.5) * 3, e[2] - 1.5 - 1.5 * h01(w, s), e[3] + (h01(w, s + 3) - 0.5) * 3 }, 0.15, 3, { 0.75, 0.5, 0.25 }, 0) end
    if s == 2 then endP = e end
  end
  g.shell:box(-3, -2, -3, 3, 0, 3, C.gunmetal, 0, function(p) return { cx + cos(a) * (R - 15) + p[1], H - 5 + p[2], cz + sin(a) * (R - 15) + p[3] } end)   -- the torn clamp
  fx[#fx + 1] = { kind = "spark", pos = { endP[1], endP[2] - 1, endP[3] } }
end

-- a red emergency beacon on the wall
local function beacon(g, rd, deg, C)
  local cx, cz, R = rd.cx or 0, rd.cz or 0, rd.R or 200
  local AR = require("src.colosseum.plus.aerie.AerieRound")
  local a = rad(deg)
  local y = min(AR.heightAt(rd, a) - 18, 78)
  local f = place(a, cx, cz)
  g.shell:box(R - 9, y - 5, -5, R - 5, y + 5, 5, C.gunmetal, 0, f)
  g.emer:box(R - 11, y - 3, -3.4, R - 9, y + 3, 3.4, { 1.0, 0.25, 0.15 }, 1, f)
  g.emer:box(R - 7, 0.05, -10, R - 3, 0.3, 10, { 0.9, 0.2, 0.12 }, 0.9, f)                 -- its floor strip
end

-- a buckled floor plate: an annular sector rising toward r1
local function tiltPlate(g, rd, t, C)
  local cx, cz = rd.cx or 0, rd.cz or 0
  local a0, a1, r0, r1, rise = rad(t[1]), rad(t[2]), t[3], t[4], t[5] or 6
  local n = max(3, floor(math.abs(t[2] - t[1]) / 4))
  local FL = { C.floor[1] * 1.25, C.floor[2] * 1.25, C.floor[3] * 1.25 }
  local function at(a, r, y) return { cx + cos(a) * r, y, cz + sin(a) * r } end
  for k = 0, n - 1 do
    local b0, b1 = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
    local w0, w1 = 0.4 + 0.3 * h01(k, 31), 0.4 + 0.3 * h01(k + 1, 31)
    g.floor:quad(at(b0, r0, w0), at(b0, r1, rise), at(b1, r1, rise), at(b1, r0, w1), FL, 0)
    g.floor:quad(at(b0, r1, 0), at(b0, r1, rise), at(b1, r1, rise), at(b1, r1, 0), { 0.03, 0.03, 0.04 }, 0)
    g.floor:quad(at(b0, r0 - 1.2, 0.12), at(b0, r0, 0.12), at(b1, r0, 0.12), at(b1, r0 - 1.2, 0.12), { 0.01, 0.01, 0.015 }, 0)   -- the seam it tore from
  end
  for _, b in ipairs({ a0, a1 }) do g.floor:tri(at(b, r0, 0.3), at(b, r1, 0), at(b, r1, rise), { 0.04, 0.04, 0.05 }, 0) end
end

local function crack(g, c, k)
  local x, z, len, a = c[1], c[2], c[3], rad(c[4] or 0)
  local n = max(3, floor(len / 9))
  local px, pz = x, z
  for i = 1, n do
    local aa = a + (h01(i, k + 40) - 0.5) * 1.1
    local qx, qz = px + cos(aa) * len / n, pz + sin(aa) * len / n
    local w = 0.9 * (1 - i / (n + 1)) + 0.25
    local nx, nz = -sin(aa) * w, cos(aa) * w
    g.floor:quad({ px - nx, 0.95, pz - nz }, { px + nx, 0.95, pz + nz }, { qx + nx, 0.95, qz + nz }, { qx - nx, 0.95, qz - nz }, { 0.012, 0.012, 0.016 }, 0)   -- (y 0.95: over the cyan inlays, so a crack breaks them)
    if i == 2 and h01(k, 44) > 0.3 then crack(g, { px, pz, len * 0.4, math.deg(aa) + 50 }, k + 7) end
    px, pz = qx, qz
  end
end

local function scorch(g, s, k)
  local x, z, r = s[1], s[2], s[3]
  local n = 18
  local mid, rim = { 0.02, 0.017, 0.014 }, { 0.09, 0.07, 0.06 }
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
    local r0, r1 = r * (0.7 + 0.5 * h01(i, k + 50)), r * (0.7 + 0.5 * h01((i + 1) % n, k + 50))
    g.floor:vert({ x, 0.95, z }, { 0, 1, 0 }, mid, 0)   -- (over the inlays: the scorch hides them)
    g.floor:vert({ x + cos(a1) * r1, 0.95, z + sin(a1) * r1 }, { 0, 1, 0 }, rim, 0)
    g.floor:vert({ x + cos(a0) * r0, 0.95, z + sin(a0) * r0 }, { 0, 1, 0 }, rim, 0)
  end
end

local function debris(g, d, C, low, k)
  local kind, x, z, f, s = d[1], d[2], d[3], rad(d[4] or 0), d[5] or 1
  local c, sn = cos(f), sin(f)
  local function T(p) return { x + (p[1] * c - p[3] * sn) * s, p[2] * s, z + (p[1] * sn + p[3] * c) * s } end
  if kind == "slab" then          -- a fallen wall panel, one end propped on its own frame
    local tl = rad(9)
    local function L(p) local y = p[2] + (p[1] + 20) * math.tan(tl); return T({ p[1], y, p[3] }) end
    g.shell:box(-20, 0, -9, 20, 3, 9, C.wall, 0, L)
    g.shell:box(-19, 3, -1, 18, 3.4, 1, { 0.05, 0.05, 0.06 }, 0, L)
    g.shell:box(-22, 0, -10, -18, 2, 10, C.gunmetal, 0, T)
    g.glow:box(-18, 3.05, 6.5, 18, 3.3, 7.2, { 0.12, 0.3, 0.34 }, 0.2, L)                      -- its dead neon edge
  elseif kind == "girder" then    -- a bent I-beam
    for _, part in ipairs({ { -30, 0, 0 }, { 0, 0, 16 } }) do
      local a = rad(part[3])
      local function B(p) local q = { p[1] * cos(a) - p[3] * sin(a) + part[1] + (part[1] == 0 and 0 or 0), p[2], p[1] * sin(a) + p[3] * cos(a) }; return T(q) end
      g.shell:box(0, 0, -3, 30, 1.2, 3, C.gunmetal, 0, B)
      g.shell:box(0, 1.2, -0.7, 30, 6.4, 0.7, C.gunmetal, 0, B)
      g.shell:box(0, 6.4, -3, 30, 7.6, 3, C.gunmetal, 0, B)
    end
  elseif kind == "arc" then       -- a fallen arc of the overhead light ring, its tube dead
    local S11 = require("src.colosseum.plus.intro.CpiSet11")
    local n = low and 5 or 9
    local prev
    for i = 0, n do
      local a = -0.6 + 1.2 * i / n
      local p = T({ cos(a) * 40 - 40, 1.4 + 0.6 * sin(i * 1.7), sin(a) * 40 })
      if prev then S11.pipe(g.shell, prev, p, 1.4, low and 4 or 6, C.gunmetal, 0); S11.pipe(g.glow, { prev[1], prev[2] + 1.5, prev[3] }, { p[1], p[2] + 1.5, p[3] }, 0.45, 4, { 0.3, 0.32, 0.36 }, 0) end
      prev = p
    end
  end
end

-- the rail (core): a low gunmetal rail on posts, a dim cyan top line
local function rail(g, r, C)
  local x0, z0, x1, z1, h = r[1], r[2], r[3], r[4], r[5] or 14
  local dx, dz = x1 - x0, z1 - z0
  local L = sqrt(dx * dx + dz * dz)
  if L < 1 then return end
  local ux, uz = dx / L, dz / L
  local nx, nz = -uz * 3, ux * 3
  local function P(t, y, o) return { x0 + ux * t + nx * o, y, z0 + uz * t + nz * o } end
  g.shell:quad(P(0, 0, -1), P(0, h, -1), P(L, h, -1), P(L, 0, -1), C.wall, 0)
  g.shell:quad(P(L, 0, 1), P(L, h, 1), P(0, h, 1), P(0, 0, 1), C.wall, 0)
  g.shell:quad(P(0, h, -1.2), P(0, h, 1.2), P(L, h, 1.2), P(L, h, -1.2), C.gunmetal, 0)
  g.glow:quad(P(0, h + 0.2, -0.3), P(0, h + 0.2, 0.3), P(L, h + 0.2, 0.3), P(L, h + 0.2, -0.3), C.cyan, 0.7)
  for t = 0, L, 24 do g.shell:box(-1.6, 0, -1.6, 1.6, h + 1, 1.6, C.gunmetal, 0, function(p) local q = P(t, 0, 0); return { q[1] + p[1], p[2], q[3] + p[3] } end) end
end

-- ---- cpwround2: THE WRECKED BLAST GATES and THE COUPLER PLATES (the hm gate / switch obstacles keep their collision and
-- flags; the room sets `model = false` on them and lists them here, so the round set draws them in its own look):
--   round.gates  = { { id, x, z, w, h, d, f, post, header } }   a heavy two-panel blast slab in a floor slot between two
--                  posts (header beam if `header`): satin panels, ribs, a hazard band, a dim centre seam light, one panel
--                  peeled off, a torn top corner (sparks), scorch; it sinks into its slot when the hm gate opens; the post
--                  lamps pulse red while shut, green once open.
--   round.plates = { { id, x, z, r } }   a coupler socket in the floor: gunmetal rim, pearl ring, clamps, hazard ring;
--                  its light ring idles dim red and burns cyan once its crate is on it (the hm switch pressed).
local HAZ_Y, HAZ_K = { 0.95, 0.75, 0.15 }, { 0.08, 0.08, 0.09 }
local function hazardRow(geo, P, x0, x1, y0, y1, z, e)
  local k = 0
  for x = x0, x1 - 0.1, 3 do
    local xa, xb = x, min(x1, x + 1.6)
    local sk = (y1 - y0) * 0.6
    geo:quad(P({ xa, y0, z }), P({ xb, y0, z }), P({ min(x1, xb + sk), y1, z }), P({ min(x1, xa + sk), y1, z }), k % 2 == 0 and HAZ_Y or HAZ_K, e or 0)
    k = k + 1
  end
end
local function gateSet(g, gd, C, low, k, fx)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local S11 = require("src.colosseum.plus.intro.CpiSet11")
  local w, h, d = gd.w or 60, gd.h or 30, gd.d or 8
  local hw, ph = w / 2, gd.post or (h + 4)
  local P = place(rad(gd.f or 0), gd.x, gd.z)
  local body, glw, lamp = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local fz = d / 2 + 3
  -- the floor slot (the leaf sinks into it), its lips and the hazard stripes either side
  g.floor:box(-hw - 1, 0.02, -d / 2 - 1, hw + 1, 0.14, d / 2 + 1, { 0.02, 0.02, 0.025 }, 0, P)
  for _, s in ipairs({ -1, 1 }) do
    local z0, z1 = s * (d / 2 + 1), s * (d / 2 + 2.2)
    g.shell:box(-hw - 1, 0, min(z0, z1), hw + 1, 0.5, max(z0, z1), C.gunmetal, 0, P)
    local zs = s * (d / 2 + 3.2)
    local function F(p) return P({ p[1], 0.18, zs + (p[2] - 0.18) * s }) end
    hazardRow(g.floor, F, -hw, hw, 0.18, 2.2, 0, 0)
  end
  -- the posts (gunmetal, a satin inset, a pearl cap, a cyan guide strip on the inner face, the status lamp)
  for _, s in ipairs({ -1, 1 }) do
    local px = s * (hw + 3.5)
    g.shell:box(px - 3.5, 0, -fz, px + 3.5, ph, fz, C.gunmetal, 0, P)
    g.shell:box(px - 4.1, ph, -fz - 0.6, px + 4.1, ph + 1.6, fz + 0.6, C.pearl, 0, P)
    g.shell:box(px - 2.4, 3, fz, px + 2.4, ph - 8, fz + 0.4, C.wall, 0, P)
    g.shell:box(px - 2.4, 3, -fz - 0.4, px + 2.4, ph - 8, -fz, C.wall, 0, P)
    local ix = px - s * 3.5
    g.glow:box(min(ix, ix - s * 0.4), 2, -0.6, max(ix, ix - s * 0.4), ph - 4, 0.6, C.cyan, 0.8, P)
    lamp:box(px - 1.6, ph - 6.5, fz + 0.4, px + 1.6, ph - 3.5, fz + 1.2, { 1, 1, 1 }, 1, P)
    lamp:box(px - 1.6, ph - 6.5, -fz - 1.2, px + 1.6, ph - 3.5, -fz - 0.4, { 1, 1, 1 }, 1, P)
  end
  if gd.header then -- the lintel beam, its gold line, a torn cable hanging from it (sparking)
    g.shell:box(-hw - 7.6, ph - 6, -fz, hw + 7.6, ph + 1.6, fz, C.gunmetal, 0, P)
    g.glow:box(-hw + 2, ph - 4.2, fz, hw - 2, ph - 3.4, fz + 0.3, C.gold, 0.85, P)
    local a, b = P({ hw * 0.45, ph - 6, fz - 1 }), P({ hw * 0.45 + 3, ph - 20, fz + 2 })
    S11.pipe(g.shell, a, b, 0.7, low and 4 or 6, { 0.1, 0.1, 0.12 }, 0)
    fx[#fx + 1] = { kind = "spark", pos = b, slow = true }
  end
  -- the leaf: the slab (its top-right corner torn away), panels front and back, ribs, the hazard band, the seam light
  local t = (d - 2) / 2
  local NOTCH_W, NOTCH_H = min(9, w * 0.14), min(8, h * 0.3)
  body:box(-hw, 0, -t, hw - NOTCH_W, h, t, C.gunmetal, 0, P)
  body:box(hw - NOTCH_W, 0, -t, hw, h - NOTCH_H, t, C.gunmetal, 0, P)
  body:box(-hw, h, -t - 0.2, hw - NOTCH_W, h + 0.8, t + 0.2, C.pearl, 0, P)
  for j = 0, 2 do -- the torn plating round the notch, bent out
    local ang = rad(18 + j * 17)
    local ox, oy = hw - NOTCH_W + j * NOTCH_W * 0.34, h - NOTCH_H + (2 - j) * NOTCH_H * 0.3
    local ca, sa = cos(ang), sin(ang)
    body:box(0, 0, -t * 0.8, NOTCH_W * 0.36, 0.7, t * 0.8, { 0.16, 0.17, 0.2 }, 0, function(p) return P({ ox + p[1] * ca - p[2] * sa, oy + p[1] * sa + p[2] * ca, p[3] }) end)
  end
  fx[#fx + 1] = { kind = "spark", pos = P({ hw - NOTCH_W * 0.5, h - NOTCH_H, t + 0.5 }), gate = k, slow = true }
  local n = w >= 70 and 4 or 3
  local pw = w / n
  local peel = 2   -- (the peeled panel, front)
  for _, s in ipairs({ 1, -1 }) do
    local z0 = s * t
    for i = 1, n do
      local x0, x1 = -hw + (i - 1) * pw + 0.7, -hw + i * pw - 0.7
      local y1 = (i == n) and (h - NOTCH_H - 2) or (h - 5)
      if s == 1 and i == peel then
        body:quad(P({ x0, 3, z0 + 0.04 }), P({ x1, 3, z0 + 0.04 }), P({ x1, y1, z0 + 0.04 }), P({ x0, y1, z0 + 0.04 }), { 0.03, 0.03, 0.035 }, 0) -- the cavity behind it
        for q = 0, 2 do body:box(x0 + 2, 5 + q * (y1 - 8) / 2.2, z0, x1 - 2, 5.8 + q * (y1 - 8) / 2.2, z0 + 0.3, { 0.3, 0.22, 0.12 }, 0, P) end -- its frame struts
        local ang = rad(16)
        local ca, sa = cos(ang), sin(ang)
        body:box(x0, 0, 0, x1, y1 - 3, 0.5, C.wall, 0, function(p) return P({ p[1], 3 + p[2] * ca, z0 + 0.2 + p[2] * sa + p[3] * ca }) end)
      else
        body:box(x0, 3, min(z0, z0 + s * 0.5), x1, y1, max(z0, z0 + s * 0.5), C.wall, 0, P)
      end
    end
    for _, yr in ipairs({ h * 0.36, h * 0.68 }) do -- the ribs (not over the peeled panel / the torn corner) -- cpwround2
      for i = 1, n do
        local x1 = -hw + i * pw - 1
        if not (s == 1 and i == peel) and not (i == n and yr > h - NOTCH_H - 3) then body:box(-hw + (i - 1) * pw + 1, yr - 0.6, min(z0, z0 + s * 1.1), x1, yr + 0.6, max(z0, z0 + s * 1.1), { 0.18, 0.2, 0.24 }, 0, P) end
      end
    end
    local function F(p) return P({ p[1], p[2], z0 + s * 0.55 }) end
    hazardRow(body, F, -hw + 0.5, hw - 0.5, 0.5, 2.6, 0, 0)
  end
  body:box(-0.5, 1, t, 0.5, h - 1, t + 0.7, C.dark, 0, P)                               -- the centre seam
  glw:box(0.7, 3, t + 0.5, 1.2, h - 7, t + 0.8, C.cyan, 1, P)                          -- its light line (flickering)
  glw:box(-hw + 3, h - 3.2, t + 0.5, -hw + 7, h - 2.4, t + 0.8, C.cyan, 1, P)          -- a corner indicator
  for q = 0, (low and 4 or 7) do -- a scorch over the panel left of the peel (a dark ragged fan)
    local a0, a1 = q / 8 * 2 * pi, (q + 1) / 8 * 2 * pi
    local cx0, cy0 = -hw + pw * 0.6, h * 0.42
    local r0, r1 = 5 + 4 * h01(q, k + 40), 5 + 4 * h01(q + 1, k + 40)
    body:tri(P({ cx0, cy0, t + 0.58 }), P({ cx0 + cos(a0) * r0, cy0 + sin(a0) * r0 * 0.8, t + 0.58 }), P({ cx0 + cos(a1) * r1, cy0 + sin(a1) * r1 * 0.8, t + 0.58 }), { 0.07, 0.06, 0.06 }, 0)
  end
  return { id = gd.id, h = h + 1, body = body:mesh(), glow = glw:mesh(), lamp = lamp:mesh(), n = body:count() + glw:count() + lamp:count() }
end
local function plateSet(g, pd, C, low)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local x, z, r = pd.x, pd.z, pd.r or 14
  local seg = low and 20 or 32
  local lit = Gfx.geo()
  g.floor:cyl(x, z, r + 3, r + 3, 0, 0.3, seg, C.gunmetal, 0, true)                     -- the rim
  g.floor:cyl(x, z, r, r, 0.3, 0.45, seg, { 0.03, 0.03, 0.04 }, 0, true)                 -- the socket's dark well
  g.floor:cyl(x, z, r * 0.45, r * 0.45, 0.45, 0.9, seg, C.steel, 0, true)                -- the contact pad
  g.shell:torus(x, 0.35, z, r + 1.5, 0.5, seg, 4, C.pearl, 0)                            -- the pearl ring
  for i = 0, 3 do                                                                        -- four clamps
    local a = i / 4 * 2 * pi + pi / 4
    g.shell:box(r - 1, 0.3, -1.6, r + 4.2, 1.6, 1.6, C.gunmetal, 0, place(a, x, z))
  end
  local nS = low and 16 or 24
  for i = 0, nS - 1 do                                                                   -- the hazard ring outside
    local a0, a1 = i / nS * 2 * pi, (i + 0.6) / nS * 2 * pi
    local r0, r1 = r + 4.2, r + 6.4
    g.floor:quad({ x + cos(a0) * r0, 0.16, z + sin(a0) * r0 }, { x + cos(a1) * r0, 0.16, z + sin(a1) * r0 }, { x + cos(a1) * r1, 0.16, z + sin(a1) * r1 }, { x + cos(a0) * r1, 0.16, z + sin(a0) * r1 }, i % 2 == 0 and HAZ_Y or HAZ_K, 0)
  end
  lit:torus(x, 0.5, z, r * 0.78, 0.45, seg, 4, { 1, 1, 1 }, 1)                           -- the light ring + radial feeds (tinted)
  for i = 0, 5 do lit:box(r * 0.5, 0.46, -0.3, r * 0.74, 0.6, 0.3, { 1, 1, 1 }, 1, place(i / 6 * 2 * pi, x, z)) end
  return { id = pd.id, lit = lit:mesh(), n = lit:count() }
end
-- the gates' sink / the plates' state from the hm obstacles of this room (every frame, from W.tick)
function W.tickGates(st, dt)
  local L = st.parts
  if not L or not (L.wk_gates or L.wk_plates) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if hs and hs.rec ~= st.rec then hs = nil end
  for _, gg in ipairs(L.wk_gates or {}) do
    local o = hs and hs.byId and hs.byId[gg.id]
    local open = o and o.open or false
    gg.open = open
    local want = open and gg.h or 0
    if not hs then gg.off = gg.off or 0
    elseif not gg.synced then gg.off, gg.synced = want, true   -- (entering the room: as the obstacles were built, no animation)
    else
      local step = (dt or 0) * max(40, gg.h / 0.9)
      gg.off = gg.off + max(-step, min(step, want - gg.off))
    end
  end
  for _, pl in ipairs(L.wk_plates or {}) do
    local o = hs and hs.byId and hs.byId[pl.id]
    pl.on = o and (o.pressed or o.latched) or false
  end
end
function W.drawGates(sh, L, t)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  for _, gg in ipairs(L.wk_gates or {}) do
    local off = gg.off or 0
    if off < gg.h - 0.05 then
      local m = { 1, 0, 0, 0, 0, 1, 0, -off, 0, 0, 1, 0, 0, 0, 0, 1 }
      Gfx.drawLit(sh, gg.body, m, 1, 1, W.TINT)
      Gfx.drawLit(sh, gg.glow, m, 1, W.flick(t, 5) * 0.75, W.GLOW)
    end
    if gg.open then Gfx.drawLit(sh, gg.lamp, nil, 1, 0.85, { 0.3, 1.0, 0.5 }) else Gfx.drawLit(sh, gg.lamp, nil, 1, W.pulse(t), { 1.0, 0.22, 0.16 }) end
  end
  for _, pl in ipairs(L.wk_plates or {}) do
    if pl.on then Gfx.drawLit(sh, pl.lit, nil, 1, 0.85 + 0.12 * sin(t * 2.3), { 0.35, 0.85, 1.0 }) else Gfx.drawLit(sh, pl.lit, nil, 1, 0.3 + 0.1 * W.pulse(t), { 1.0, 0.3, 0.22 }) end
  end
end

-- the wreck's geometry, into the clean set's geos (g.shell / floor / glow / dais) + its own parts. Returns parts, fx points.
function W.build(rd, low, g0, C)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local D = rd.damage or {}
  local g = { shell = g0.shell, floor = g0.floor, glow = g0.glow, dais = g0.dais, sky = Gfx.geo(), sand = Gfx.geo(), emer = Gfx.geo(), flick = Gfx.geo(), shaft = Gfx.geo() }
  local fx = {}
  local cx, cz, R = rd.cx or 0, rd.cz or 0, rd.R or 200
  for _, br in ipairs(D.breaches or {}) do breach(g, rd, br, C, low, fx) end
  for _, i in ipairs(D.panels or {}) do leaning(g, rd, i, C) end
  -- dead strips: a grey tube where the light was; flickering ones in their own part
  local AR = require("src.colosseum.plus.aerie.AerieRound")
  for _, list in ipairs({ { D.dead, false }, { D.flick, true } }) do
    for _, i in ipairs(list[1] or {}) do
      local as = i / 36 * 2 * pi
      local hs = AR.heightAt(rd, as)
      if hs > 30 and not AR.inGap(rd, as) then
        if list[2] then g.flick:box(R - 6, 6, -0.7, R - 5, hs - 10, 0.7, C.cyan, 0.85, place(as, cx, cz))
        else
          local cut = 6 + (hs - 16) * (0.35 + 0.5 * h01(i, 60))        -- (a dead tube, its upper half fallen out)
          g.shell:box(R - 6, 6, -0.7, R - 5, cut, 0.7, { 0.22, 0.24, 0.27 }, 0, place(as, cx, cz))
          fx[#fx + 1] = h01(i, 61) > 0.5 and { kind = "spark", pos = { cx + cos(as) * (R - 6), cut, cz + sin(as) * (R - 6) }, slow = true } or nil
        end
      end
    end
  end
  for _, deg in ipairs(D.emer or {}) do beacon(g, rd, deg, C) end
  for _, cb in ipairs(D.cables or {}) do cable(g, rd, cb, C, low, fx) end
  for _, t in ipairs(D.tilt or {}) do tiltPlate(g, rd, t, C) end
  for k, c in ipairs(D.cracks or {}) do crack(g, c, k) end
  for k, s in ipairs(D.scorch or {}) do scorch(g, s, k) end
  for k, d in ipairs(D.debris or {}) do debris(g, d, C, low, k) end
  for k, s in ipairs(D.sand or {}) do g.sand:sphere(s[1], 0, s[2], s[3], low and 12 or 22, low and 3 or 5, k % 2 == 0 and SAND2 or SAND, 0.05, 0, pi / 2, (s[4] or 6) / s[3]) end
  for _, r in ipairs(rd.rails or {}) do rail(g, r, C) end
  for _, p in ipairs(D.sparks or {}) do fx[#fx + 1] = { kind = "spark", pos = { p[1], p[2], p[3] } } end
  local gates, plates, gn = {}, {}, 0 -- cpwround2: the wrecked blast gates / the coupler plates (round.gates / round.plates)
  for k, gd in ipairs(rd.gates or {}) do local gg = gateSet(g, gd, C, low, k, fx); gates[#gates + 1] = gg; gn = gn + gg.n end
  for _, pd in ipairs(rd.plates or {}) do local pl = plateSet(g, pd, C, low); plates[#plates + 1] = pl; gn = gn + pl.n end
  for _, q in ipairs(rd.plaques or {}) do -- cpwround2: a stencilled wall plaque { deg, r, y0, y1, half } facing the room's middle (a sign's look)
    local f = place(rad(q[1]), cx, cz)
    local r, y0, y1, hw = q[2], q[3], q[4], q[5] or 4
    g.shell:box(r - 0.8, y0 - 0.6, -hw - 0.6, r, y1 + 0.6, hw + 0.6, C.pearl, 0, f)
    g.shell:box(r - 1.0, y0, -hw, r - 0.8, y1, hw, { 0.05, 0.055, 0.07 }, 0, f)
    for j = 0, 2 do
      local yy = y1 - 1.6 - j * (y1 - y0 - 2) / 2.6
      g.glow:box(r - 1.15, yy - 0.45, -hw * (0.8 - j * 0.15), r - 1.0, yy + 0.45, hw * (0.8 - j * 0.2), j == 0 and HAZ_Y or { 0.8, 0.82, 0.86 }, 0.35, f)
    end
  end
  W.stats.verts = g.sky:count() + g.sand:count() + g.emer:count() + g.flick:count() + g.shaft:count() + gn
  W.stats.fx = #fx
  return { wk_sky = g.sky:mesh(), wk_sand = g.sand:mesh(), wk_emer = g.emer:mesh(), wk_flick = g.flick:mesh(), wk_shaft = g.shaft:mesh(), wk_fx = fx,
    wk_gates = #gates > 0 and gates or nil, wk_plates = #plates > 0 and plates or nil } -- cpwround2
end

-- ---- time: flicker curves, the emergency pulse, the room's points, particles
-- a neon flicker: mostly steady, with short drop-outs (deterministic in t)
function W.flick(t, k)
  k = k or 0
  local b = floor(t * 14)
  local n = h01(b, 70 + k)
  if n < 0.07 then return 0.12 end
  if n < 0.12 then return 0.45 end
  return 0.82 + 0.1 * sin(t * 1.7 + k)
end
function W.pulse(t) local s = 0.5 + 0.5 * sin(t * 3.4); return 0.35 + 0.65 * s * s end
-- the room's points: { x, y, z, r, g, b, mode } (mode "emer" = the red pulse, "flick" = the neon drop-outs, "sun" = steady)
function W.envPts(rd, t)
  local pts = {}
  for i, p in ipairs(rd.pts or {}) do
    if i <= 4 then
      local k = 1
      if p[7] == "emer" then k = W.pulse(t) elseif p[7] == "flick" then k = W.flick(t, i) end
      pts[i] = { { p[1], p[2], p[3] }, { p[4] * k, p[5] * k, p[6] * k } }
    end
  end
  return pts
end

function W.tick(st, dt, low)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  pcall(W.tickGates, st, dt) -- cpwround2: the gates' sink / the plates' light
  local fx = st.parts and st.parts.wk_fx
  if not fx then return end
  st.wkPool = st.wkPool or Gfx.pool(low and 220 or 520)
  st.wkT = st.wkT or {}
  local pool, t = st.wkPool, st.t
  dt = min(dt or 0, 0.1)
  for i, e in ipairs(fx) do
    local p = e.pos
    local gg = e.gate and st.parts.wk_gates and st.parts.wk_gates[e.gate] -- cpwround2: a gate's spark stops once it has sunk
    if e.kind == "spark" and not (gg and (gg.off or 0) > 0.5) then
      local due = st.wkT[i] or (h01(i, 80) * 2)
      if t >= due then
        local nb = (low and 5 or 10) + floor(h01(floor(t * 3), i) * 6)
        for k = 1, nb do
          local a, u = h01(k, i + floor(t * 7)) * 2 * pi, h01(k + 9, i + floor(t * 5))
          Gfx.emit(pool, { pos = { p[1], p[2], p[3] }, vel = { cos(a) * (20 + 50 * u), 10 + 40 * h01(k, i + 3), sin(a) * (20 + 50 * u) }, life = 0.35 + 0.4 * u, size = 0.45,
            stretch = 3.2, col = { 1.0, 0.82, 0.45, 1 }, add = true, grav = 240, drag = 1.2 })
        end
        Gfx.emit(pool, { pos = { p[1], p[2], p[3] }, vel = { 0, 0, 0 }, life = 0.09, size = 5, col = { 1.0, 0.85, 0.6, 0.9 }, add = true })
        st.wkT[i] = t + (e.slow and 2.6 or 0.7) + 2.2 * h01(i, floor(t))
      end
    elseif e.kind == "sand" then
      st.wkAcc = (st.wkAcc or 0) + dt * (low and 2.5 or 6)
      while st.wkAcc >= 1 do
        st.wkAcc = st.wkAcc - 1
        local j = floor(h01(floor(t * 31), 90) * 997)
        Gfx.emit(pool, { pos = { p[1] + (h01(j, 1) - 0.5) * 8, p[2] + h01(j, 2) * 4, p[3] + (h01(j, 3) - 0.5) * 8 }, vel = { (h01(j, 4) - 0.5) * 8, -6, (h01(j, 5) - 0.5) * 8 },
          life = 1.2 + h01(j, 6), size = 0.55, col = { 0.85, 0.7, 0.5, 0.7 }, grav = 50, drag = 0.4 })
      end
    elseif e.kind == "motes" then
      st.wkMote = (st.wkMote or 0) + dt * (low and 1.5 or 4)
      while st.wkMote >= 1 do
        st.wkMote = st.wkMote - 1
        local j = floor(h01(floor(t * 17), 91) * 991)
        local r = e.r or 40
        Gfx.emit(pool, { pos = { p[1] + (h01(j, 7) - 0.5) * r * 2, p[2] + (h01(j, 8) - 0.5) * 50, p[3] + (h01(j, 9) - 0.5) * r * 2 }, vel = { (h01(j, 10) - 0.5) * 4, 1 + h01(j, 11) * 2, (h01(j, 12) - 0.5) * 4 },
          life = 5 + 3 * h01(j, 13), size = 0.7, fadeIn = 1.2, col = { 1.0, 0.8, 0.55, 0.45 }, add = true })
      end
    end
  end
  Gfx.step(pool, dt)
  W.stats.particles = #pool.list
end

-- the camera's right / up from the field camera (for the particles' billboards)
function W.camBasis(f)
  local yaw, pitch = f.camYaw or 0, f.camPitch or 0.6
  local fwd = { -sin(yaw) * cos(pitch), -sin(pitch), -cos(yaw) * cos(pitch) }
  local r = { cos(yaw), 0, -sin(yaw) }
  local u = { r[2] * fwd[3] - r[3] * fwd[2], r[3] * fwd[1] - r[1] * fwd[3], r[1] * fwd[2] - r[2] * fwd[1] }
  return r, u   -- (u = right x forward = the camera's up) -- cpwround1
end

-- inside AerieRound.draw3d's lit pass (opaque): sky, sand, the beacons, the flickering strips, the burst capsules
function W.drawOpaque(sh, L, t)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  Gfx.drawLit(sh, L.wk_sky)
  Gfx.drawLit(sh, L.wk_sand)
  Gfx.drawLit(sh, L.wk_emer, nil, 1, W.pulse(t), { 1.0, 0.35, 0.3 })
  Gfx.drawLit(sh, L.wk_flick, nil, 1, W.flick(t, 3))
  if L.wk_gates or L.wk_plates then W.drawGates(sh, L, t) end -- cpwround2
  Gfx.drawLit(sh, L.tstubs)
  if L.tpuddle then Gfx.drawLit(sh, L.tpuddle, nil, 1, 0.05, { 0.45, 0.4, 0.42 }) end
  if L.tlights then
    local S11 = require("src.colosseum.plus.intro.CpiSet11")
    local col, e = S11.lightState(0, 1, t)
    Gfx.drawLit(sh, L.tlights, nil, 1, e, col)
  end
end
-- translucent (no depth write): the burst glass, the shaft (additive)
function W.drawGlass(sh, L, t)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local g = love.graphics
  if L.tstump then Gfx.drawLit(sh, L.tstump, nil, 0.45, 0.2, { 0.9, 1.0, 1.0 }) end
  if L.tfrost then Gfx.drawLit(sh, L.tfrost, nil, 0.3, 0.25, { 0.9, 1.0, 1.0 }) end
  if L.wk_shaft then
    g.setBlendMode("add")
    Gfx.drawLit(sh, L.wk_shaft, nil, 0.07 + 0.015 * sin(t * 0.7), 1, { 1.0, 0.85, 0.7 })
    g.setBlendMode("alpha")
  end
end
-- after the lit pass: the particles
function W.drawFx(st, f, vp)
  if not st.wkPool or #st.wkPool.list == 0 then return end
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local r, u = W.camBasis(f)
  Gfx.drawPool(st.wkPool, vp, r, u)
end

return W
