-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CPLUS-SALVAGE-3B (cpsalv3b). USER 2026-12-27 (verbatim): "The ship in skyfall should use our same model it looks
-- too different" + "for the room with the saucer ship make it have an opening in the roof so it looks like it can get out with
-- god rays coming down" + "Keep skyfall camp make it more like a mountain your climbing I guess".
-- SKYFALL's DRY DOCK draws THE AERIE with THE CUTSCENES' OWN BUILDER: intro/CpiSet.aerie(low) - the very meshes the opening
-- cinematic draws (hull, belly, trim, lights, glass, glow, rotor ring, inner ring; CpiSet6 / CpiSet8 detail included), the
-- same lit shader (intro/CpiGfx), the same palette - at field scale (k 0.75: R 260 -> 195 u; Wes 17.5 u vs Mewtwo 22 u in the
-- intro keeps the ship-to-person ratio). Read-only use of the intro files: nothing there is changed (thin adapter).
-- The salvage story sits ON that exact mesh as overlays (built here, in the ship's own unscaled frame, same model matrix):
--   * crash damage until HULL PLATING (salv.fit_plating): scorch fans, a torn breach with the frame showing, punched holes,
--     buckled plates, a sooted rim band, belly streaks;
--   * STABILIZER FINS (fit_fins): the Iron Roost's three swept belly fins near the rim (gunmetal, gold edge, red tip light);
--   * POWER CELLS (fit_cells): the cutscene's running lights / window slots come on (dark before);
--   * NAV ARRAY (fit_nav): the cutscene's glass dome is back (before: its bare frame ribs over the collar);
--   * CAPSULE UNIT (fit_capsule): the cutscene's inner ring under the belly, turning;
--   * FLIGHT CORE (fit_core): the cutscene's outer rotor ring, turning as in the intro, and the engine glow at full.
-- THE CRATER (room `salvAerie.crater`): the ship rests in a chamber INSIDE the mountain - layered rock walls with relief that
-- lean in to an overhang, a rock arch over the mouth toward the camp shelf, and the CRASH HOLE above the ship (radius > the
-- rotor ring: she can clearly fly out), sky in the hole, GOD RAYS (additive crossed sheets along the sun, slow breathing) with
-- dust motes and sand trickling off the rim. Phone (low preset): the intro's low ship, 3 rays, no motes / sand.
-- Room data: salvAerie = { x, y, z, k, yaw, crater = { R, Rh, H, a0, a1 }, pit = r }. Hooked from hm/HmGround (tick / draw3d).
-- Original geometry from code; nothing from any disc. -- cpsalv3b

local M = {}
local sin, cos, pi, rad, sqrt, max, min, floor, abs = math.sin, math.cos, math.pi, math.rad, math.sqrt, math.max, math.min, math.floor, math.abs
M.stats = { builds = 0, draws = 0, verts = 0, err = nil, particles = 0, rays = 0 }
M.state = nil
M.SUN = { 0.22, -0.92, 0.32 }
M.STAGES = { "plating", "fins", "cells", "nav", "capsule", "core" }

local function norm(v) local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-9 then return { 0, 1, 0 } end; return { v[1] / l, v[2] / l, v[3] / l } end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function lowGfx()
  if M.FORCE_LOW ~= nil then return M.FORCE_LOW end
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end
-- a seeded generator (the same damage every build)
local function rng(seed)
  local s = seed
  return function(a, b) s = (s * 1103515245 + 12345) % 2147483648; local u = s / 2147483648; return a and (a + (b - a) * u) or u end
end
-- a hash noise in [-1, 1] (smooth enough for rock relief when sampled on a grid)
local function h01(i, j) local x = sin(i * 127.1 + j * 311.7) * 43758.5453; return x - floor(x) end
local function vnoise(x, y)
  local xi, yi = floor(x), floor(y)
  local xf, yf = x - xi, y - yi
  local u, v = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
  local a, b, c, d = h01(xi, yi), h01(xi + 1, yi), h01(xi, yi + 1), h01(xi + 1, yi + 1)
  return (a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v) * 2 - 1
end

-- ---- matrices (row-major, as intro/CpiShots) -------------------------------------------------------------------------
function M.rotYm(a, pos, k)
  k = k or 1
  local c, s = cos(a) * k, sin(a) * k
  return { c, 0, -s, pos and pos[1] or 0, 0, k, 0, pos and pos[2] or 0, s, 0, c, pos and pos[3] or 0, 0, 0, 0, 1 }
end
function M.mul4(a, b)
  local r = {}
  for i = 0, 3 do
    for j = 1, 4 do
      r[i * 4 + j] = a[i * 4 + 1] * b[j] + a[i * 4 + 2] * b[4 + j] + a[i * 4 + 3] * b[8 + j] + a[i * 4 + 4] * b[12 + j]
    end
  end
  return r
end
function M.apply(m, p) return { m[1] * p[1] + m[2] * p[2] + m[3] * p[3] + m[4], m[5] * p[1] + m[6] * p[2] + m[7] * p[3] + m[8], m[9] * p[1] + m[10] * p[2] + m[11] * p[3] + m[12] } end
-- the ship's model matrix for a room's salvAerie block
function M.model(sa) return M.rotYm(rad(sa.yaw or 0), { sa.x or 0, sa.y or 70, sa.z or 0 }, sa.k or 0.75) end

-- ---- the lens (CpiSet.aerie's shapes, unscaled frame) --------------------------------------------------------------------
local R = 260
local function upY(r) return 0.2 * sqrt(max(0, R * R - r * r)) end
local function belY(r) return -0.34 * sqrt(max(0, R * R - r * r)) end
local function P(r, a, up, off) off = off or 0; return { cos(a) * r, up and (upY(r) + off) or (belY(r) - off), sin(a) * r } end
M.upY, M.belY, M.R = upY, belY, R
-- a curved patch over the shell (r0..r1, a0..a1)
local function patch(g, r0, r1, a0, a1, col, e, up, off, nr, na)
  nr, na = nr or 2, na or 2
  for i = 0, nr - 1 do
    for j = 0, na - 1 do
      local ra, rb = r0 + (r1 - r0) * i / nr, r0 + (r1 - r0) * (i + 1) / nr
      local aa, ab = a0 + (a1 - a0) * j / na, a0 + (a1 - a0) * (j + 1) / na
      g:quad(P(ra, aa, up, off), P(rb, aa, up, off), P(rb, ab, up, off), P(ra, ab, up, off), col, e)
    end
  end
end
-- a square beam from p to q (width w)
local function beam(g, p, q, w, col, e)
  local d = { q[1] - p[1], q[2] - p[2], q[3] - p[3] }
  local ax = norm(d)
  local up = abs(ax[2]) < 0.9 and { 0, 1, 0 } or { 1, 0, 0 }
  local u = norm(cross(ax, up)); local v = norm(cross(ax, u))
  local h = w / 2
  local function c(o, su, sv) return { o[1] + (u[1] * su + v[1] * sv) * h, o[2] + (u[2] * su + v[2] * sv) * h, o[3] + (u[3] * su + v[3] * sv) * h } end
  local A, B, C2, D = c(p, -1, -1), c(p, 1, -1), c(p, 1, 1), c(p, -1, 1)
  local A2, B2, C3, D2 = c(q, -1, -1), c(q, 1, -1), c(q, 1, 1), c(q, -1, 1)
  g:quad(A, B, B2, A2, col, e); g:quad(B, C2, C3, B2, col, e); g:quad(C2, D, D2, C3, col, e); g:quad(D, A, A2, D2, col, e)
  g:quad(A, D, C2, B, col, e); g:quad(A2, B2, C3, D2, col, e)
end
M.beam = beam
-- a tilted plate: centre p, size (w along the tangent, d along the radius, t thick), yaw a (tangent), tilt about the tangent
local function plate(g, p, w, d, t, a, tilt, col, e)
  local tx, tz = -sin(a), cos(a)         -- the tangent
  local rx, rz = cos(a), sin(a)          -- the radius
  local ct, st = cos(tilt), sin(tilt)
  local function c(su, sv, sw)
    local rr, yy = sv * d / 2 * ct - sw * t / 2 * st, sv * d / 2 * st + sw * t / 2 * ct
    return { p[1] + tx * su * w / 2 + rx * rr, p[2] + yy, p[3] + tz * su * w / 2 + rz * rr }
  end
  local A, B, C2, D = c(-1, -1, -1), c(1, -1, -1), c(1, 1, -1), c(-1, 1, -1)
  local A2, B2, C3, D2 = c(-1, -1, 1), c(1, -1, 1), c(1, 1, 1), c(-1, 1, 1)
  g:quad(A2, B2, C3, D2, col, e); g:quad(A, D, C2, B, col, e)
  g:quad(A, B, B2, A2, col, e); g:quad(B, C2, C3, B2, col, e); g:quad(C2, D, D2, C3, col, e); g:quad(D, A, A2, D2, col, e)
end

local SOOT, BURN, ASH = { 0.07, 0.065, 0.07 }, { 0.17, 0.12, 0.1 }, { 0.42, 0.4, 0.4 }
local INSIDE, WHITE2, GUN2 = { 0.045, 0.05, 0.06 }, { 0.8, 0.82, 0.87 }, { 0.17, 0.19, 0.23 }
M.BREACH = { a = rad(104), r0 = 0.5 * R, r1 = 0.9 * R, ha = 0.25 }   -- cpsalv4: bigger + turned to the field camera (was a 112, r 0.6-0.86 R, ha 0.17)
M.STEAM = { { 0.78, rad(60) }, { 0.93, rad(78) }, { 0.7, rad(25) } }   -- cpsalv4: punched holes that vent steam in bursts

-- the crash damage (until HULL PLATING), in the ship's frame
function M.buildDamage(Gfx, C, low)
  local g = Gfx.geo()
  local rnd = rng(26127)
  -- scorch fans: narrow streaks swept back from the fire, mostly on the camera half (+z = south)
  for k = 1, low and 16 or 30 do
    local a = (k % 4 == 0) and rnd(0, 2 * pi) or rnd(rad(15), rad(170))
    local r0 = rnd(0.3, 0.8) * R
    local r1 = min(0.97 * R, r0 + rnd(26, 70))
    local w = rnd(0.035, 0.1)   -- (d1: the 0.02..0.06 streaks barely read from the field camera)
    patch(g, r0, r1, a - w, a + w, ({ ASH, BURN, SOOT })[k % 3 + 1], 0, true, 0.6 + 0.05 * (k % 3), 3, 1)
  end
  -- cpsalv4 (SALVAGE-3B handoff: "a bigger, deeper breach facing the camera, smoke wisps until plating"): the breach is a torn
  -- oval whose plating is peeled UP and OUT into jagged petals. The hull is the cutscenes' mesh and stays whole, so the hole's
  -- depth is built upward: petal outsides (white root -> sooted tip), scorched inner walls falling to a near-black floor, the
  -- ring frames + deck beams across it (some snapped and bent up), embers glowing inside, cables sagging in. Smoke / steam /
  -- sparks rise from it in M.tick. (cpsalv3b: a flat dark patch, frames under the shell, small teeth round a sector)
  local B = M.BREACH
  local rc, hr = (B.r0 + B.r1) / 2, (B.r1 - B.r0) / 2
  local N = low and 18 or 34
  local outline = {}
  for i = 0, N - 1 do
    local t = i / N * 2 * pi
    local j = 1 + rnd(-0.16, 0.16) + 0.1 * sin(t * 3 + 1.3)
    local tall = (i % 2 == 0) and rnd(7, 15) or rnd(2, 6)
    outline[i + 1] = { r = rc + cos(t) * hr * j, a = B.a + sin(t) * B.ha * j, t = t, h = tall, L = tall * rnd(0.5, 0.9) }
  end
  local function quadc(a, b, c, d, ca, cb, cc, cd, e)   -- a quad with a colour per corner (Geo:quad = tri A B C + tri A C D)
    g:quad(a, b, c, d, ca, e)
    local v, n = g.v, #g.v
    local cols = { ca, cb, cc, ca, cc, cd }
    for q = 1, 6 do local vv, cq = v[n - 6 + q], cols[q]; vv[7], vv[8], vv[9] = cq[1], cq[2], cq[3] end
  end
  local FLOOR, EMBER = { 0.02, 0.022, 0.026 }, { 1.0, 0.42, 0.1 }
  for _, o in ipairs(outline) do
    local dR, dA = cos(o.t), sin(o.t)                          -- outward in (r, a)
    o.B = P(o.r, o.a, true, 0.5)                               -- the root on the shell
    o.T = P(o.r + dR * o.L, o.a + dA * o.L / o.r, true, 0.5 + o.h)   -- the torn tip, up and out
    o.F = P(rc + (o.r - rc) * 0.86, B.a + (o.a - B.a) * 0.86, true, 1.0)   -- the inner wall's foot (over the scorch fans' 0.6-0.7)
  end
  local Cc = P(rc, B.a, true, 1.0)
  for i = 1, N do
    local o, q = outline[i], outline[i % N + 1]
    local tip = (i % 3 == 0) and WHITE2 or ASH
    quadc(o.B, q.B, q.T, o.T, WHITE2, WHITE2, i % 2 == 0 and BURN or tip, i % 2 == 0 and tip or BURN, 0)   -- the peeled petal
    quadc(o.T, q.T, q.F, o.F, BURN, BURN, INSIDE, INSIDE, 0)                                              -- scorched inner wall
    g:tri(o.F, q.F, Cc, FLOOR, 0, { 0, 1, 0 })                                                            -- the dark floor
  end
  for fi, rr in ipairs({ rc - hr * 0.55, rc, rc + hr * 0.55 }) do -- ring frames across the hole (some snapped, bent up)
    local n = low and 5 or 9
    local span = B.ha * 0.85 * sqrt(max(0, 1 - ((rr - rc) / hr) ^ 2))
    for i = 0, n - 1 do
      local a0 = B.a - span + 2 * span * i / n
      local a1 = B.a - span + 2 * span * (i + 1) / n
      if rnd() > 0.22 then beam(g, P(rr, a0, true, 2.5 + fi), P(rr, a1, true, 2.5 + fi), 3.0, i % 2 == 0 and C.gunmetal or GUN2, 0)
      else beam(g, P(rr, a0, true, 2.5 + fi), P(rr + rnd(-6, 6), a0 + (a1 - a0) * 0.6, true, 2.5 + fi + rnd(6, 12)), 2.6, GUN2, 0) end
    end
  end
  for i = 0, low and 3 or 6 do -- deck beams (radial) over the floor
    local u = i / (low and 3 or 6)
    local a = B.a - B.ha * 0.75 + 2 * B.ha * 0.75 * u
    local wr = hr * 0.85 * sqrt(max(0.05, 1 - (2 * u - 1) ^ 2))
    beam(g, P(rc - wr, a, true, 1.6), P(rc + wr, a, true, 1.6), 2.4, C.gunmetal, 0)
  end
  for i = 1, low and 6 or 14 do -- embers glowing in the dark (emissive)
    local c = P(rc + rnd(-0.6, 0.6) * hr, B.a + rnd(-0.6, 0.6) * B.ha, true, 1.3)
    local s, q0 = rnd(1.5, 4), rnd(0, pi)
    g:quad({ c[1] + cos(q0) * s, c[2], c[3] + sin(q0) * s }, { c[1] + cos(q0 + 2) * s, c[2], c[3] + sin(q0 + 2) * s },
      { c[1] + cos(q0 + 3.4) * s * 0.7, c[2] + 0.3, c[3] + sin(q0 + 3.4) * s * 0.7 }, { c[1] + cos(q0 + 4.6) * s, c[2], c[3] + sin(q0 + 4.6) * s },
      i % 3 == 0 and { 1.0, 0.7, 0.25 } or EMBER, 1)
  end
  for i = 0, low and 2 or 5 do -- cable bundles from the torn rim, sagging into the hole
    local o = outline[1 + (i * 5) % N]
    local mid = { (o.T[1] + Cc[1]) / 2, Cc[2] + 1.5, (o.T[3] + Cc[3]) / 2 }
    local col = i % 2 == 0 and { 0.12, 0.12, 0.13 } or { 0.75, 0.2, 0.15 }
    beam(g, o.T, mid, 1.1, col, 0); beam(g, mid, { mid[1] + rnd(-6, 6), mid[2] + 0.5, mid[3] + rnd(-6, 6) }, 1.1, col, 0)
  end
  -- punched holes: a dark disc with bent-in petals (cpsalv4: the two inside the wider breach moved: 0.88/95 -> 0.93/78)
  for _, h in ipairs({ { 0.78, rad(60), 9 }, { 0.9, rad(140), 7 }, { 0.5, rad(80), 10 }, { 0.7, rad(25), 6 }, { 0.93, rad(78), 8 }, { 0.45, rad(150), 7 } }) do
    local r, a, s = h[1] * R, h[2], h[3]
    local c = P(r, a, true, 0.7)
    local n = low and 6 or 9
    for q = 0, n - 1 do
      local b0, b1 = q / n * 2 * pi, (q + 1) / n * 2 * pi
      local e0 = { c[1] + cos(b0) * s, c[2], c[3] + sin(b0) * s }
      local e1 = { c[1] + cos(b1) * s, c[2], c[3] + sin(b1) * s }
      g:tri(c, e0, e1, INSIDE, 0, { 0, 1, 0 })
      local mid = (b0 + b1) / 2
      local tip = { c[1] + cos(mid) * s * 0.35, c[2] - 4, c[3] + sin(mid) * s * 0.35 }
      g:tri(e0, e1, tip, q % 2 == 0 and WHITE2 or BURN, 0)
    end
  end
  -- buckled plates lifted off the shell, hanging by a corner
  -- cpsalv4: the first was 0.74/98 (inside the wider breach)
  for _, b in ipairs({ { 0.66, rad(132), 0.5 }, { 0.82, rad(128), -0.45 }, { 0.68, rad(70), 0.6 }, { 0.93, rad(45), -0.35 } }) do
    local r, a = b[1] * R, b[2]
    local p = P(r, a, true, 4)
    plate(g, p, 20, 13, 1.0, a, b[3], WHITE2, 0)
  end
  -- the rim band sooted over the impact side, a few dents
  local n = low and 8 or 16
  for i = 0, n - 1 do
    local a0, a1 = rad(92) + rad(48) * i / n, rad(92) + rad(48) * (i + 1) / n
    local y0, y1 = -6 + (i % 3) * 0.6, 4 - (i % 2) * 1.2
    g:quad({ cos(a0) * (R + 2.7), y0, sin(a0) * (R + 2.7) }, { cos(a1) * (R + 2.7), y0, sin(a1) * (R + 2.7) }, { cos(a1) * (R + 2.7), y1, sin(a1) * (R + 2.7) }, { cos(a0) * (R + 2.7), y1, sin(a0) * (R + 2.7) }, (i % 3 == 0) and BURN or SOOT, 0)
  end
  -- the belly: soot streaks aft of the impact
  for k = 1, low and 6 or 12 do
    local a = rnd(rad(40), rad(150))
    local r0 = rnd(0.45, 0.8) * R
    patch(g, r0, min(0.98 * R, r0 + rnd(20, 50)), a - 0.03, a + 0.03, k % 2 == 0 and SOOT or BURN, 0, false, 0.6, 3, 1)
  end
  return g
end

-- the two STABILIZER FINS (fit_fins), in the ship's frame
function M.buildFins(Gfx, C)
  local g = Gfx.geo()
  for _, a in ipairs({ rad(90 - 20), rad(90), rad(90 + 20) }) do   -- (the Iron Roost's THREE fins, back on the belly)
    local r0 = R - 30
    local base = P(r0, a, false, 0)
    local rx, rz, tx, tz = cos(a), sin(a), -sin(a), cos(a)
    local function at(s, d, t) return { base[1] + rx * s + tx * t, base[2] - d, base[3] + rz * s + tz * t } end
    local prof = { { -18, 0 }, { 20, 0 }, { 34, 24 }, { 8, 27 } } -- (s along the radius, d down)
    local TH = 1.6
    for side = -1, 1, 2 do
      local q = {}
      for i, pp in ipairs(prof) do q[i] = at(pp[1], pp[2], side * TH) end
      g:quad(q[1], q[2], q[3], q[4], C.gunmetal, 0)
    end
    for i = 1, 4 do
      local a1, b1 = prof[i], prof[i % 4 + 1]
      g:quad(at(a1[1], a1[2], -TH), at(b1[1], b1[2], -TH), at(b1[1], b1[2], TH), at(a1[1], a1[2], TH), i == 2 and C.gold or C.gunmetal, 0)
    end
    beam(g, at(20, 0, 0), at(34, 24, 0), 1.4, C.gold, 0.3)               -- the gold leading edge
    beam(g, at(-20, -1, 0), at(22, -1, 0), 6, C.pearl, 0)                -- the fairing on the belly
    g:sphere(at(33, 25, 0)[1], at(33, 25, 0)[2], at(33, 25, 0)[3], 1.8, 8, 4, C.red, 1)
  end
  return g
end

-- the bare dome frame (until the NAV ARRAY: the glass dome is back with it), in the ship's frame
function M.buildDomeFrame(Gfx, C, low)
  local g = Gfx.geo()
  local n = low and 8 or 12
  for i = 0, n - 1 do
    local lo = i / n * 2 * pi
    local prev
    for j = 0, 6 do
      local la = (j / 6) * (pi / 2) * 0.92
      local p = { cos(la) * cos(lo) * 90, 54 + sin(la) * 90 * 0.62, cos(la) * sin(lo) * 90 }
      if prev then beam(g, prev, p, 2.2, i % 3 == 0 and C.gold or C.gunmetal, 0) end
      prev = p
    end
  end
  for _, la in ipairs({ 0.35, 0.8 }) do -- two latitude hoops
    local y, r = 54 + sin(la) * 90 * 0.62, cos(la) * 90
    g:torus(0, y, 0, r, 1.0, low and 24 or 40, 4, C.gunmetal, 0)
  end
  return g
end

-- ---- the crater (world frame) ---------------------------------------------------------------------------------------------
local STRATA = { { 0.62, 0.47, 0.34 }, { 0.53, 0.34, 0.25 }, { 0.46, 0.42, 0.39 }, { 0.71, 0.6, 0.46 }, { 0.38, 0.29, 0.23 }, { 0.58, 0.44, 0.3 } }
local function strata(y, a)
  local b = floor((y + vnoise(a * 3.0, y * 0.02) * 9) / 26)
  return STRATA[(b % #STRATA) + 1]
end
M.strata = strata
-- the crater's wall radius at height t (0 floor .. 1 top): leans in to the hole
function M.wallR(cr, t) return cr.R - (cr.R - cr.Rh) * (t ^ 2.2) end
-- (pure) does angle a (radians, x = cos a, z = sin a) lie in the wall's arc (not the mouth)?
function M.inWall(cr, a)
  local d = math.deg(a) % 360
  local a0, a1 = (cr.a0 or 145) % 360, (cr.a1 or 395) % 360
  if a0 <= a1 then return d >= a0 and d <= a1 end
  return d >= a0 or d <= a1
end
function M.buildCrater(Gfx, sa, low)
  local cr = sa.crater
  local cx, cz = sa.x or 0, sa.z or 0
  local H = cr.H or 300
  local rock, sky, mouth = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local a0, a1 = rad(cr.a0 or 145), rad(cr.a1 or 395)
  local na, nh = low and 60 or 110, low and 12 or 22
  local Rout = cr.R + 70
  -- the inner face: a grid over (angle, height); relief = ledges per stratum + noise; a taper at the mouth's two ends
  local grid = {}
  for i = 0, na do
    local a = a0 + (a1 - a0) * i / na
    local endT = min(1, min(i, na - i) / (na * 0.12))          -- 0 at the mouth's ends
    local hMul = 0.45 + 0.55 * endT * endT * (3 - 2 * endT)
    grid[i] = {}
    for j = 0, nh do
      local t = j / nh
      local y = H * hMul * t
      local r = M.wallR(cr, t * hMul + (1 - hMul) * t * 0.4)
      local band = (y % 26) / 26
      r = r + vnoise(a * 9, y * 0.05) * 11 + vnoise(a * 31, y * 0.17) * 4 - (band < 0.18 and 5 or 0)
      if j == nh then r = r + vnoise(a * 14, 7.7) * 12 end           -- a ragged hole rim
      grid[i][j] = { cx + cos(a) * r, y, cz + sin(a) * r, a = a, t = t }
    end
  end
  -- smooth normals over the grid (d1: face normals read as flat facets), turned toward the crater's axis
  for i = 0, na do
    for j = 0, nh do
      local pa, pb = grid[max(0, i - 1)][j], grid[min(na, i + 1)][j]
      local pc, pd = grid[i][max(0, j - 1)], grid[i][min(nh, j + 1)]
      local n = norm(cross({ pb[1] - pa[1], pb[2] - pa[2], pb[3] - pa[3] }, { pd[1] - pc[1], pd[2] - pc[2], pd[3] - pc[3] }))
      local q = grid[i][j]
      if n[1] * (cx - q[1]) + n[3] * (cz - q[3]) < 0 then n = { -n[1], -n[2], -n[3] } end
      q.n = n
      local col = strata(q[2], q.a)
      local ao = (0.62 + 0.38 * min(1, q[2] / 60)) * (0.9 + 0.1 * vnoise(q.a * 40, q[2] * 0.3))   -- dark at the foot, mottled
      q.c = { col[1] * ao, col[2] * ao, col[3] * ao }
    end
  end
  local function V(q) rock:vert(q, q.n, q.c, 0) end
  for i = 0, na - 1 do
    for j = 0, nh - 1 do
      local p00, p10, p11, p01 = grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]
      V(p00); V(p10); V(p11); V(p00); V(p11); V(p01)
    end
  end
  -- the top (the mountain's shoulder round the hole) and the outer skin, so the rim reads solid from the low shots
  for i = 0, na - 1 do
    local q0, q1 = grid[i][nh], grid[i + 1][nh]
    local o0 = { cx + cos(q0.a) * Rout, q0[2] + 6, cz + sin(q0.a) * Rout }
    local o1 = { cx + cos(q1.a) * Rout, q1[2] + 6, cz + sin(q1.a) * Rout }
    rock:quad(q0, q1, o1, o0, { 0.5, 0.4, 0.3 }, 0)
    rock:quad(o0, o1, { o1[1], 0, o1[3] }, { o0[1], 0, o0[3] }, { 0.34, 0.27, 0.21 }, 0)
  end
  -- the mouth's end faces (inner face edge -> outer skin)
  for _, i in ipairs({ 0, na }) do
    for j = 0, nh - 1 do
      local p, q = grid[i][j], grid[i][j + 1]
      local po = { cx + cos(p.a) * Rout, p[2], cz + sin(p.a) * Rout }
      local qo = { cx + cos(q.a) * Rout, q[2] + (j + 1 == nh and 6 or 0), cz + sin(q.a) * Rout }
      rock:quad(p, q, qo, po, strata(p[2], p.a + 1), 0)
    end
  end
  -- the ARCH over the mouth: the roof closes over the camp side, so the hole is a hole (only seen from below the rim - the
  -- field camera stays under H, so it never covers the camp)
  local nm = low and 14 or 28
  local ya = H * 0.92
  for i = 0, nm - 1 do
    local b0 = a1 + (a0 + 2 * pi - a1) * i / nm
    local b1 = a1 + (a0 + 2 * pi - a1) * (i + 1) / nm
    local function at(b, r, y) return { cx + cos(b) * r, y, cz + sin(b) * r } end
    local rIn0, rIn1 = cr.Rh + vnoise(b0 * 14, 7.7) * 12, cr.Rh + vnoise(b1 * 14, 7.7) * 12
    local th0, th1 = 34 + vnoise(b0 * 6, 2) * 10, 34 + vnoise(b1 * 6, 2) * 10
    local col = strata(ya, b0)
    mouth:quad(at(b0, rIn0, ya), at(b1, rIn1, ya), at(b1, Rout, ya), at(b0, Rout, ya), { col[1] * 0.55, col[2] * 0.55, col[3] * 0.55 }, 0) -- underside
    mouth:quad(at(b0, rIn0, ya + th0), at(b0, Rout, ya + th0), at(b1, Rout, ya + th1), at(b1, rIn1, ya + th1), { 0.5, 0.4, 0.3 }, 0)     -- top
    mouth:quad(at(b0, rIn0, ya), at(b0, rIn0, ya + th0), at(b1, rIn1, ya + th1), at(b1, rIn1, ya), col, 0)                                 -- the hole's lip
    mouth:quad(at(b0, Rout, ya), at(b1, Rout, ya), at(b1, Rout, ya + th1), at(b0, Rout, ya + th0), { 0.3, 0.24, 0.19 }, 0)                 -- the front face
    if not low and i % 3 == 1 then -- rock teeth hanging off the arch
      local bm = (b0 + b1) / 2
      local rr = cr.Rh + 30 + h01(i, 5) * 60
      local tip = at(bm, rr, ya - 16 - h01(i, 6) * 26)
      local s = 9
      local pa, pb, pc = at(bm - s / rr, rr - s, ya), at(bm + s / rr, rr - s, ya), at(bm, rr + s, ya)
      mouth:tri(pa, pb, tip, col, 0); mouth:tri(pb, pc, tip, col, 0); mouth:tri(pc, pa, tip, col, 0)
    end
  end
  -- the sky in the hole (seen from below): a graded disc, warm at the rim
  local ns = low and 24 or 48
  local zen, hor = { 0.17, 0.25, 0.4 }, { 0.42, 0.33, 0.25 }   -- (emissive x 2.4 in the lit shader: d1's 0.9 blew out to white)
  for i = 0, ns - 1 do
    local b0, b1 = i / ns * 2 * pi, (i + 1) / ns * 2 * pi
    local rr = cr.Rh + 20
    sky:vert({ cx, H + 40, cz }, { 0, -1, 0 }, zen, 1)
    sky:vert({ cx + cos(b0) * rr, H + 30, cz + sin(b0) * rr }, { 0, -1, 0 }, hor, 1)
    sky:vert({ cx + cos(b1) * rr, H + 30, cz + sin(b1) * rr }, { 0, -1, 0 }, hor, 1)
  end
  return rock, sky, mouth
end

-- the GOD RAYS: crossed additive sheets from points in the hole along the sun down to the floor; bright on the axis, black at
-- the edges and fading toward the floor (additive: soft edges for free). Returns the geo and the rays (for the motes).
function M.buildRays(Gfx, sa, low)
  local cr = sa.crater
  local cx, cz = sa.x or 0, sa.z or 0
  local H = cr.H or 300
  local n = low and 3 or (cr.rays or 7)
  local sun = norm(M.SUN)
  local L = (H + 20) / abs(sun[2])
  local g = Gfx.geo()
  local list = {}
  local rnd = rng(9081)
  local hz = norm({ sun[1], 0, sun[3] })
  local u1 = { -hz[3], 0, hz[1] }                  -- across the sun, horizontal
  local u2 = norm(cross(sun, u1))
  for k = 1, n do
    local ang = (k - 1) / n * 2 * pi + rnd(-0.4, 0.4)
    local rr = cr.Rh * (k == 1 and 0.1 or rnd(0.25, 0.62))
    local top = { cx + cos(ang) * rr - sun[1] * 20 / abs(sun[2]), H + 20, cz + sin(ang) * rr - sun[3] * 20 / abs(sun[2]) }
    local bot = { top[1] + sun[1] * L, top[2] + sun[2] * L, top[3] + sun[3] * L }
    local wT, wB = rnd(22, 40), rnd(40, 70)
    local cTop, cBot = { 1.0, 0.86, 0.62 }, { 0.26, 0.2, 0.13 }
    for _, u in ipairs({ u1, u2 }) do
      local function at(p, w, s) return { p[1] + u[1] * w * s, p[2] + u[2] * w * s, p[3] + u[3] * w * s } end
      local K = { 0, 0, 0 }
      g:quad(at(top, wT, -1), at(top, wT, 0), at(bot, wB, 0), at(bot, wB, -1), K, 1)
      g:quad(at(top, wT, 0), at(top, wT, 1), at(bot, wB, 1), at(bot, wB, 0), K, 1)
      local v = g.v
      -- colours per vertex: the axis bright (top warm -> floor dim), the edges black
      local base = #v - 12
      local function setc(ix, c) v[ix][7], v[ix][8], v[ix][9] = c[1], c[2], c[3] end
      -- quad 1: tri (A B C) + tri (A C D) with A top edge, B top axis, C bottom axis, D bottom edge
      setc(base + 1, K); setc(base + 2, cTop); setc(base + 3, cBot); setc(base + 4, K); setc(base + 5, cBot); setc(base + 6, K)
      -- quad 2: A top axis, B top edge, C bottom edge, D bottom axis
      setc(base + 7, cTop); setc(base + 8, K); setc(base + 9, K); setc(base + 10, cTop); setc(base + 11, K); setc(base + 12, cBot)
    end
    list[#list + 1] = { top = top, bot = bot, w = (wT + wB) / 2, ph = rnd(0, 6.28) }
  end
  return g, list
end

-- ---- build / tick / draw ---------------------------------------------------------------------------------------------------
function M.build(sa, low)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local Set = require("src.colosseum.plus.intro.CpiSet")
  local C = Set.C
  local out = {}
  out.ship = Set.aerie(low)                                   -- THE CUTSCENES' OWN AERIE (intro/CpiSet.aerie)
  out.shipErr = Set.err8
  local dmg = M.buildDamage(Gfx, C, low)
  local fins = M.buildFins(Gfx, C)
  local frame = M.buildDomeFrame(Gfx, C, low)
  out.dmg, out.fins, out.frame = dmg:mesh(), fins:mesh(), frame:mesh()
  local nv = dmg:count() + fins:count() + frame:count()
  -- the dock pit round the spire (world frame): a dark well ring, its hazard rim
  local pit = Gfx.geo()
  local pr = (sa.pit or 44) * (sa.k or 0.75) + 8
  pit:cyl(sa.x or 0, sa.z or 0, pr, pr, 0.2, 0.5, 40, { 0.03, 0.03, 0.035 }, 0, true)
  for i = 0, 31 do
    local a0, a1 = i / 32 * 2 * pi, (i + 1) / 32 * 2 * pi
    local function at(a, r) return { (sa.x or 0) + cos(a) * r, 0.7, (sa.z or 0) + sin(a) * r } end
    pit:quad(at(a0, pr), at(a1, pr), at(a1, pr + 4), at(a0, pr + 4), i % 2 == 0 and { 0.95, 0.75, 0.15 } or { 0.08, 0.08, 0.09 }, 0)
  end
  out.pit = pit:mesh(); nv = nv + pit:count()
  if sa.crater then
    local rock, sky, mouth = M.buildCrater(Gfx, sa, low)
    local rays, list = M.buildRays(Gfx, sa, low)
    out.rock, out.sky, out.mouth, out.rays, out.rayList = rock:mesh(), sky:mesh(), mouth:mesh(), rays:mesh(), list
    nv = nv + rock:count() + sky:count() + mouth:count() + rays:count()
    M.stats.rays = #list
  end
  M.stats.verts = nv
  return out
end

local function release(st)
  local function rel(v) if type(v) == "userdata" and v.release then pcall(v.release, v) end end
  for _, v in pairs(st.parts or {}) do
    if type(v) == "table" then for _, w in pairs(v) do rel(w) end else rel(v) end
  end
  st.parts = nil
end

function M.fitted(store, k)
  if not store then return false end
  local ok, v = pcall(store.flag, store, "salv.fit_" .. k)
  return ok and v == true
end

local function storeOf(session) -- (hm/HmGround passes the + session: its store, as legends/LegendField reads it)
  if not session then return nil end
  return session.store or (session.plus and session.plus.store) or nil
end

function M.tick(session, f, dt)
  local st = M.state
  local rec = f and f.rec
  local sa = rec and rec.plusRoom and rec.plusRoom.salvAerie
  if st and (st.rec ~= rec or type(sa) ~= "table") then release(st); M.state = nil; st = nil end
  if not st and type(sa) == "table" then
    local low = lowGfx()
    local ok, parts = pcall(M.build, sa, low)
    if not ok then M.stats.err = tostring(parts); M.state = { rec = rec, sa = sa, parts = {}, t = 0, low = low }; return end
    local Gfx = require("src.colosseum.plus.intro.CpiGfx")
    M.state = { rec = rec, sa = sa, parts = parts, t = 0, low = low, pool = Gfx.pool(low and 40 or 320), store = storeOf(session) }
    M.stats.builds = M.stats.builds + 1
    pcall(function() require("src.core.Logger").info("colosseum+ salvage aerie %s: %d overlay/crater verts, low %s", tostring(rec.name), M.stats.verts, tostring(low)) end)
    st = M.state
  end
  if not st then return end
  st.t = st.t + (dt or 0)
  st.store = storeOf(session) or st.store
  -- the motes in the rays, sand off the rim (high preset only)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local pool, L = st.pool, st.parts
  if pool and L and L.rayList and not st.low and not M.NO_FX then
    st.mote = (st.mote or 0) + (dt or 0) * 14
    while st.mote >= 1 do
      st.mote = st.mote - 1
      local r = L.rayList[1 + floor(love.math.random() * #L.rayList)]
      local u = 0.15 + love.math.random() * 0.8
      local p = { r.top[1] + (r.bot[1] - r.top[1]) * u, r.top[2] + (r.bot[2] - r.top[2]) * u, r.top[3] + (r.bot[3] - r.top[3]) * u }
      local j = r.w * 0.5
      Gfx.emit(pool, { pos = { p[1] + (love.math.random() - 0.5) * j, p[2], p[3] + (love.math.random() - 0.5) * j }, vel = { (love.math.random() - 0.5) * 3, 0.4 + love.math.random(), (love.math.random() - 0.5) * 3 },
        life = 5 + love.math.random() * 3, size = 0.9, fadeIn = 1.5, col = { 1.0, 0.88, 0.66, 0.55 }, add = true })
    end
    local cr = st.sa.crater
    st.sand = (st.sand or 0) + (dt or 0) * 5
    while st.sand >= 1 do
      st.sand = st.sand - 1
      local a = rad((cr.a0 or 145) + love.math.random() * ((cr.a1 or 395) - (cr.a0 or 145)))
      local rr = cr.Rh + 6
      Gfx.emit(pool, { pos = { (st.sa.x or 0) + cos(a) * rr, (cr.H or 300) - 2, (st.sa.z or 0) + sin(a) * rr }, vel = { 0, -6, 0 }, grav = 40, life = 4,
        size = 1.0, col = { 0.78, 0.62, 0.44, 0.7 } })
    end
  end
  -- cpsalv4: until HULL PLATING the breach smokes (both presets; fewer on low), two punched holes vent steam in bursts and the
  -- torn wiring throws a short spray of sparks now and then (high only for steam)
  local plated = M.FIT_ALL ~= nil and M.FIT_ALL or M.fitted(st.store, "plating")
  M.stats.smoke = (pool and L and L.dmg and not plated and not M.NO_FX) and true or false
  if M.stats.smoke then
    local rnd01 = love.math.random
    local model = st.model or M.model(st.sa); st.model = model
    local B, d = M.BREACH, dt or 0
    st.smoke = (st.smoke or 0) + d * (st.low and 2.2 or 5)
    while st.smoke >= 1 do
      st.smoke = st.smoke - 1
      local p = M.apply(model, P((B.r0 + B.r1) / 2 + (rnd01() - 0.5) * (B.r1 - B.r0) * 0.6, B.a + (rnd01() - 0.5) * B.ha * 1.2, true, 3))
      local g0 = 0.16 + rnd01() * 0.14
      Gfx.emit(pool, { pos = p, vel = { 3 + rnd01() * 3, 9 + rnd01() * 7, (rnd01() - 0.5) * 3 }, drag = 0.25, life = 7 + rnd01() * 4,
        size = 5 + rnd01() * 4, grow = 3.2, fadeIn = 0.8, spin = (rnd01() - 0.5) * 0.6, col = { g0, g0 * 0.95, g0 * 0.92, st.low and 0.42 or 0.34 } })
    end
    st.steamT = (st.steamT or 0) + d
    if not st.low and (st.steamT % 3.4) < 0.9 then
      st.steam = (st.steam or 0) + d * 10
      while st.steam >= 1 do
        st.steam = st.steam - 1
        local h = M.STEAM[1 + floor(rnd01() * #M.STEAM)]
        local p = M.apply(model, P(h[1] * R, h[2], true, 1))
        Gfx.emit(pool, { pos = p, vel = { (rnd01() - 0.5) * 4, 16 + rnd01() * 8, 4 + rnd01() * 4 }, drag = 1.2, life = 1.6 + rnd01() * 0.8, size = 2.0, grow = 3.5,
          col = { 0.92, 0.93, 0.95, 0.4 } })
      end
    end
    st.sparkT = (st.sparkT or 1) - d
    if st.sparkT <= 0 then
      st.sparkT = 1.5 + rnd01() * 3
      local c = M.apply(model, P(B.r0 + (B.r1 - B.r0) * 0.35, B.a + B.ha * 0.4, true, 8))
      for _ = 1, st.low and 4 or 10 do
        Gfx.emit(pool, { pos = { c[1], c[2], c[3] }, vel = { (rnd01() - 0.5) * 30, 14 + rnd01() * 20, (rnd01() - 0.5) * 30 }, grav = 60, life = 0.5 + rnd01() * 0.5,
          size = 0.6, stretch = 2.2, add = true, col = { 1.0, 0.8, 0.4, 1 } })
      end
    end
  end
  if pool then Gfx.step(pool, dt or 0); M.stats.particles = #pool.list end
end

-- the env for the lit shader: warm light down through the hole, a sand bounce, the camp's work lights
function M.env(st, f, vp)
  local c = f.camTarget or { 0, 0, 0 }
  local cp, dist = cos(f.camPitch or 0.6), f.camDistEff or f.camDist or 200
  local eye = { c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.6) * dist, c[3] + cos(f.camYaw or 0) * cp * dist }
  if M.EYE then eye = M.EYE end
  local sa = st.sa
  local pts = {}
  for i, p in ipairs(sa.pts or {}) do if i <= 4 then pts[i] = { { p[1], p[2], p[3] }, { p[4], p[5], p[6] } } end end
  return { vp = vp, eye = eye, flipY = -1, sunDir = norm(M.SUN), sunCol = sa.sunCol or { 1.05, 0.86, 0.62 }, ambTop = sa.ambTop or { 0.42, 0.42, 0.52 },
    ambBot = sa.ambBot or { 0.3, 0.22, 0.17 }, fogCol = sa.fogCol or { 0.62, 0.5, 0.42 }, fogDen = sa.fogDen or 0.00025, points = pts, clipY = 0.3 }
end

function M.draw3d(gst, f, vp, view, vw, vh)
  local st = M.state
  if M.OFF or not st or not st.parts or st.rec ~= (f and f.rec) then return end
  local L = st.parts
  local A = L.ship
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local g = love.graphics
  local t = st.t
  local store = st.store
  local function fit(k) if M.FIT_ALL ~= nil then return M.FIT_ALL end; return M.fitted(store, k) end
  local model = M.model(st.sa)
  g.push("all")
  g.setDepthMode("lequal", true)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local env = M.env(st, f, vp)
  env.cut = require("src.colosseum.render.CmdlMesh").cut -- cptc1: polish/CutAway1
  local sh = Gfx.beginLit(env)
  if sh then
    if L.rock and not M.HIDE_CRATER then Gfx.drawLit(sh, L.rock); Gfx.drawLit(sh, L.mouth) end
    if L.sky and not M.HIDE_CRATER then sh:send("fogDen", 0); Gfx.drawLit(sh, L.sky, nil, 1, 1); sh:send("fogDen", env.fogDen) end
    Gfx.drawLit(sh, L.pit)
    if A then
      -- THE AERIE exactly as intro/CpiShots drawAerie draws it, with the salvage state on top
      Gfx.drawLit(sh, A.hull, model); Gfx.drawLit(sh, A.belly, model); Gfx.drawLit(sh, A.trim, model)
      if fit("cells") then Gfx.drawLit(sh, A.lights, model, 1, 0.8 + 0.2 * sin(t * 6))
      else Gfx.drawLit(sh, A.lights, model, 1, 0.0, { 0.3, 0.3, 0.32 }) end
      local core = fit("core")
      Gfx.drawLit(sh, A.glow, model, 1, core and (0.9 + 0.1 * sin(t * 2.3)) or 0.12, core and nil or { 0.45, 0.5, 0.55 })
      if core then Gfx.drawLit(sh, A.ring, M.mul4(model, M.rotYm(t * 0.35))) end
      if fit("capsule") then Gfx.drawLit(sh, A.ring2, M.mul4(model, M.rotYm(-t * 0.6))) end
      if not fit("plating") then Gfx.drawLit(sh, L.dmg, model) end
      if fit("fins") then Gfx.drawLit(sh, L.fins, model, 1, 0.8 + 0.2 * sin(t * 4)) end
      if not fit("nav") then Gfx.drawLit(sh, L.frame, model) end
    end
    g.setDepthMode("lequal", false)
    if A and fit("nav") then Gfx.drawLit(sh, A.glass, model, 0.32, 0.4) end         -- (the intro's glass pass: alpha 0.32, emit 0.4)
    if L.rays and not M.HIDE_CRATER and not M.NO_RAYS then
      sh:send("fogDen", 0)
      g.setBlendMode("add")
      Gfx.drawLit(sh, L.rays, nil, (st.low and 0.14 or 0.12) * (0.85 + 0.15 * sin(t * 0.45)), 1, { 1.0, 0.92, 0.8 })
      g.setBlendMode("alpha")
    end
    M.stats.draws = M.stats.draws + 1
  end
  g.setShader()
  if st.pool and #st.pool.list > 0 then
    local W = require("src.colosseum.plus.aerie.AerieWreck")
    local r, u = W.camBasis(f)
    pcall(Gfx.drawPool, st.pool, vp, r, u)
  end
  g.pop()
end

-- (pure) the collision blocks for a room: the hull's footprint (a disc) and, with a crater, the wall arc (Wes stays inside)
function M.blocks(sa, out)
  out = out or {}
  local cx, cz = sa.x or 0, sa.z or 0
  local rf = sa.foot or 180
  for z = cz - rf, cz + rf - 8, 8 do
    local zc = z + 4
    local w = sqrt(max(0, rf * rf - (zc - cz) ^ 2))
    if w > 2 then out[#out + 1] = { cx - w, z, cx + w, z + 8, salvAerie = true } end
  end
  local cr = sa.crater
  if cr then
    local rw = cr.walk or (cr.R - 25)
    local zMouth = cr.zMouth or (cz + sin(rad(cr.a0 or 145)) * cr.R)
    local xL, xR = cr.x0 or (cx - cr.R - 80), cr.x1 or (cx + cr.R + 80)
    for z = cz - cr.R - 60, zMouth - 8, 8 do
      local zc = z + 4
      local w = sqrt(max(0, rw * rw - (zc - cz) ^ 2))
      out[#out + 1] = { xL, z, cx - w, z + 8, salvAerie = true }
      out[#out + 1] = { cx + w, z, xR, z + 8, salvAerie = true }
    end
  end
  return out
end

return M
