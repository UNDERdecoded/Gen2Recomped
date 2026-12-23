-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 1: HIGHMESA SPIRE, drawn (LQ09, COLOSSEUM_PLUS.md 31). The rooms' rock, floors and pieces are the
-- disc's by reference (Pyrite's red rock, the desert kit's arches / hoodoos / peaks, the Under's girders, the Cipher lab's
-- plates); this module adds, as ORIGINAL geometry (plus/lava/LavaLook's shaders and stream - LavaLook.kit(), nothing
-- duplicated), from a room's `spire` record:
--   * column  = { x, z, y0, h, r0, r1, seed }     THE SPIRE seen from outside: a tall rough lathe of banded sandstone;
--   * clouds  = { y, x0, z0, x1, z1, n, seed, sheet, tint, drift }   a SEA OF CLOUD: drifting flat puffs (+ an opaque
--               sheet under the bridges / the veil so the floor never shows);
--   * airship = { x, y, z, f, s, leave = <cond> } SKELL's AIRSHIP: envelope, gondola, fins, turning propellers; it casts off
--               and sinks into the cloud once `leave` holds;
--   * tethers = { { from = { x, y, z }, to = { x, y, z }, lit = <cond>, fall = <cond> } } the SKY RIG's chains (violet,
--               gold when lit, lying slack once fallen); posts = { { x, z, h, lit } } the tether posts;
--   * pennants= { { x, z, span } }                the crew's wind pennants (slack in the calm, snapping before a gust);
--   * the WELL's vents (grates; a column of rising air when one lifts, a cough when its duct splits) and the damper
--     lamps at each wheel (`well.gauges`); the GALE's wind streaks over a span in a gust; the VEIL's cloud and its slabs
--     (shown by the lead's glow and the lit lamps, fading in and out);
--   * the screen: the dampers / the span's wind and the brace / the glow and the lamps.
-- Hooked from LavaLook.install's LegendLook.draw3d / drawScreen wrappers (one "-- rayquaza1" line each).

local Rules = require("src.colosseum.plus.spire.SpireRules")

local M = {}
M.stats = { draws = 0, puffs = 0, slabs = 0, links = 0, streaks = 0, airship = 0, hud = 0, drawMs = 0 }
local sin, cos, sqrt, abs, min, max, floor, pi = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.floor, math.pi

local function SF() return package.loaded["src.colosseum.plus.spire.SpireField"] end
local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash
local white
local function whiteImage()
  if white then return white end
  local d = love.image.newImageData(2, 2)
  d:mapPixel(function() return 1, 1, 1, 1 end)
  white = love.graphics.newImage(d)
  return white
end
local VIOLET, GOLD = { 0.62, 0.24, 0.95 }, { 1.0, 0.8, 0.36 }
local function MP4() local m = package.loaded["src.colosseum.plus.modelsplus.MpSpire4"]; if m == nil then local ok, r = pcall(require, "src.colosseum.plus.modelsplus.MpSpire4"); m = ok and r or false end; return m or nil end -- modelsplus4: the rebuilt hatch / posts / links / poles / vents / board / rocks / gondola (plus/modelsplus/MpSpire4)

-- ---- pure geometry (tests) ---------------------------------------------------------------------------------------------
-- the spire's lathe: rings of { x, y, z } (radius fluted and jittered, tapering r0 -> r1, with ledge bulges)
function M.columnRings(c, rings, sides)
  rings, sides = rings or 34, sides or 28
  local out = {}
  for i = 0, rings do
    local t = i / rings
    local y = (c.y0 or 0) + t * (c.h or 600)
    local r = (c.r0 or 160) + ((c.r1 or 50) - (c.r0 or 160)) * t ^ 0.8
    local ledge = (i % 7 == 3) and 1.08 or 1
    local ring = {}
    for k = 0, sides - 1 do
      local a = k / sides * 2 * pi
      local flute = 1 + 0.06 * sin(a * 7 + (c.seed or 7)) + 0.04 * sin(a * 13 + i * 0.7)
      local j = (0.9 + 0.2 * hash(i, k, c.seed or 7)) * flute * ledge
      ring[#ring + 1] = { (c.x or 0) + cos(a) * r * j, y, (c.z or 0) + sin(a) * r * j }
    end
    out[#out + 1] = ring
  end
  return out
end
-- the airship's envelope profile: radius at t in 0..1 along its length
function M.envelopeR(t, R) return R * (max(0, sin(pi * t)) ^ 0.55) * (t > 0.7 and (1 - (t - 0.7) * 0.8) or 1) end
-- a sagging chain: n + 1 points from a to b, dipping `sag` in the middle
function M.chainPts(a, b, n, sag)
  local out = {}
  for i = 0, n do
    local t = i / n
    out[#out + 1] = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - (sag or 0) * 4 * t * (1 - t), a[3] + (b[3] - a[3]) * t }
  end
  return out
end

local function store()
  local LFl = package.loaded["src.colosseum.plus.light.LightField"]
  local s = LFl and LFl.session
  return s and s.store
end
local function test(c) if c == nil then return true end; local st = store(); return st and Rules.test(c, st) or false end

-- ---- the 3D pass ---------------------------------------------------------------------------------------------------------
local function rotY(x, z, f)
  local a = math.rad(f or 0)
  return x * cos(a) + z * sin(a), -x * sin(a) + z * cos(a)
end

-- banded sandstone: red / ochre / pale strata, lit from the south-east, darker in the flutes
local STRATA = { { 0.66, 0.36, 0.26 }, { 0.74, 0.5, 0.34 }, { 0.6, 0.3, 0.22 }, { 0.8, 0.62, 0.46 }, { 0.56, 0.28, 0.2 } }
local function columnVerts(v, quad, c)
  local rings = M.columnRings(c)
  local sides = #rings[1]
  for i = 1, #rings - 1 do
    local A, B = rings[i], rings[i + 1]
    local band = STRATA[(floor(i / 2) + (c.seed or 0)) % #STRATA + 1]
    for k = 1, sides do
      local k2 = k % sides + 1
      local ang = (k - 0.5) / sides * 2 * pi
      local sun = 0.5 + 0.5 * max(0, cos(ang - 0.9))                       -- the south-east faces lit
      local flute = 0.82 + 0.18 * hash(i, k, (c.seed or 0) + 11)
      local function V(p, kk) local g = sun * flute * kk; return { p[1], p[2], p[3], 0, 0, band[1] * g, band[2] * g, band[3] * g, 1 } end
      quad(v, V(A[k], 1), V(A[k2], 0.96), V(B[k2], 1.02), V(B[k], 0.98))
    end
  end
end
-- a crew hatch in rock: a steel frame, a dark recess, a lamp over it
local function hatchVerts(v, box, h)
  local mp = MP4(); if mp and mp.hatch(v, h) then return end -- modelsplus4
  local x, y, z, w, ht = h.x, h.y or 0, h.z, h.w or 26, h.h or 36
  box(v, { x - w / 2 - 4, y, z - 3, x - w / 2, y + ht + 4, z + 3 }, { 0.42, 0.42, 0.46, 1 })
  box(v, { x + w / 2, y, z - 3, x + w / 2 + 4, y + ht + 4, z + 3 }, { 0.42, 0.42, 0.46, 1 })
  box(v, { x - w / 2 - 4, y + ht, z - 3, x + w / 2 + 4, y + ht + 5, z + 3 }, { 0.38, 0.38, 0.42, 1 })
  box(v, { x - w / 2, y, z - 2, x + w / 2, y + ht, z - 1 }, { 0.04, 0.035, 0.04, 0.5 })
  box(v, { x - 5, y + ht + 6, z - 1, x + 5, y + ht + 9, z + 2 }, { 1, 0.25, 0.18, 0.5 })
  for k = 1, 3 do box(v, { x - w / 2, y + ht * k / 4 - 0.6, z - 1.2, x + w / 2, y + ht * k / 4 + 0.6, z - 0.6 }, { 0.16, 0.16, 0.18, 1 }) end
end

local function airshipVerts(v, quad, box, a, t, k)
  local s = a.s or 1
  local L, R = 220 * s, 34 * s
  local ox, oy, oz = a.x, a.y + 4 * sin(t * 0.6), a.z
  ox, oy, oz = ox + (k or 0) * 260, oy - (k or 0) * (k or 0) * 140, oz + (k or 0) * 60
  local f = a.f or 0
  local function W(lx, ly, lz) local rx, rz = rotY(lx, lz, f); return ox + rx, oy + ly, oz + rz end
  local N, S = 20, 14
  for i = 0, N - 1 do
    local t0, t1 = i / N, (i + 1) / N
    local r0, r1 = M.envelopeR(t0, R), M.envelopeR(t1, R)
    local x0, x1 = -L / 2 + L * t0, -L / 2 + L * t1
    local trim = (i == 9 or i == 10)
    for j = 0, S - 1 do
      local a0, a1 = j / S * 2 * pi, (j + 1) / S * 2 * pi
      local up = 0.55 + 0.45 * max(0, sin((a0 + a1) / 2))
      local c = trim and { 0.55 * up, 0.12 * up, 0.12 * up } or { 0.84 * up, 0.82 * up, 0.76 * up }
      local function P(x, r, ang) local px, py, pz = W(x, r * sin(ang) + R, r * cos(ang)); return { px, py, pz, 0, 0, c[1], c[2], c[3], 1 } end
      quad(v, P(x0, r0, a0), P(x1, r1, a0), P(x1, r1, a1), P(x0, r0, a1))
    end
  end
  -- the gondola under the middle, its lit windows, the propeller pods
  local function B(x0, y0, z0, x1, y1, z1, c)
    local n0 = #v
    box(v, { x0, y0, z0, x1, y1, z1 }, c)
    local done = {} -- rayquaza5: quad pushes two corners twice (the same table) - move each once
    for q = n0 + 1, #v do
      local p = v[q]
      if not done[p] then
        done[p] = true
        local px, py, pz = W(p[1], p[2], p[3])
        p[1], p[2], p[3] = px, py, pz
      end
    end
  end
  local mp = MP4(); if not (mp and mp.gondola(v, W, s)) then B(-40 * s, -6 * s, -10 * s, 40 * s, 10 * s, 10 * s, { 0.32, 0.24, 0.2, 1 }) end -- modelsplus4
  for w = -3, 3 do B(w * 10 * s - 3 * s, 2 * s, 9.8 * s, w * 10 * s + 3 * s, 6 * s, 10.6 * s, { 1, 0.82, 0.5, 0.5 }) end
  for _, sd in ipairs({ -1, 1 }) do if mp and mp.pods(v, W, s, t) then break end -- modelsplus4
    B(-14 * s, -2 * s, sd * 16 * s - 4 * s, 6 * s, 6 * s, sd * 16 * s + 4 * s, { 0.3, 0.3, 0.33, 1 })
    local ang = t * 14 + sd
    for b = 0, 1 do
      local aa = ang + b * pi / 2
      local cy, sy = cos(aa) * 12 * s, sin(aa) * 12 * s
      local px, pz = -16 * s, sd * 16 * s
      local q1x, q1y, q1z = W(px, 2 * s + sy, pz + cy)
      local q2x, q2y, q2z = W(px, 2 * s - sy, pz - cy)
      local q3x, q3y, q3z = W(px - 1, 2 * s - sy, pz - cy)
      local q4x, q4y, q4z = W(px - 1, 2 * s + sy, pz + cy)
      local c = { 0.2, 0.2, 0.22, 1 }
      quad(v, { q1x, q1y, q1z, 0, 0, c[1], c[2], c[3], 1 }, { q2x, q2y, q2z, 0, 0, c[1], c[2], c[3], 1 }, { q3x, q3y, q3z, 0, 0, c[1], c[2], c[3], 1 }, { q4x, q4y, q4z, 0, 0, c[1], c[2], c[3], 1 })
    end
  end
  -- the tail fins (both faces)
  for _, fin in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
    local fy, fz = fin[1], fin[2]
    local x0, x1 = L * 0.28, L * 0.5
    local function P(x, o) local px, py, pz = W(x, R + fy * o, fz * o); return { px, py, pz, 0, 0, 0.5, 0.14, 0.13, 1 } end
    quad(v, P(x0, R * 0.55), P(x1, R * 0.3), P(x1, R * 1.25), P(x0 + L * 0.06, R * 1.05))
  end
  M.stats.airship = M.stats.airship + 1
end

local function tetherVerts(v, box, tube, tt, t)
  local lit = test(tt.lit)
  local fallen = tt.fall ~= nil and test(tt.fall)
  local a, b = tt.from, tt.to
  local pts
  if fallen then
    -- slack on the stone from the post toward where the serpent hung
    pts = M.chainPts(a, { b[1], 1, b[3] }, 10, -2)
    for _, p in ipairs(pts) do p[2] = max(1, p[2] * 0.15) end
  else
    pts = M.chainPts(a, b, 12, tt.sag or 10)
  end
  local c
  if fallen then c = { 0.36, 0.34, 0.32, 1 }
  elseif lit then local k = 0.75 + 0.25 * sin(t * 4); c = { GOLD[1] * k, GOLD[2] * k, GOLD[3] * k, 0.5 }
  else local k = 0.55 + 0.45 * sin(t * 6 + a[1] * 0.01); c = { VIOLET[1] * k, VIOLET[2] * k, VIOLET[3] * k, 0.5 } end
  tube(v, pts, tt.r or 1.6, c, 6)
  -- links: small blocks along the chain
  local n = 0
  local mp = MP4(); if mp and mp.links(v, pts) then M.stats.links = M.stats.links + (#pts - 1) * 3; return end -- modelsplus4
  for i = 1, #pts - 1 do
    local p, q = pts[i], pts[i + 1]
    for k = 0, 2 do
      local u = k / 3
      local x, y, z = p[1] + (q[1] - p[1]) * u, p[2] + (q[2] - p[2]) * u, p[3] + (q[3] - p[3]) * u
      box(v, { x - 2, y - 2, z - 2, x + 2, y + 2, z + 2 }, { 0.3, 0.3, 0.33, 1 })
      n = n + 1
    end
  end
  M.stats.links = M.stats.links + n
end

local function postVerts(v, box, p, t)
  local lit = test(p.lit)
  local mp = MP4(); if mp and mp.post(v, p, lit, t) then return end -- modelsplus4
  local h = p.h or 60
  box(v, { p.x - 5, 0, p.z - 5, p.x + 5, h, p.z + 5 }, { 0.34, 0.35, 0.38, 1 })
  box(v, { p.x - 8, h, p.z - 8, p.x + 8, h + 4, p.z + 8 }, { 0.28, 0.28, 0.3, 1 })
  for i = 1, 3 do
    local y = h * (0.35 + i * 0.18)
    local k = 0.6 + 0.4 * sin(t * 5 + i)
    local c = lit and { GOLD[1] * k, GOLD[2] * k, GOLD[3] * k, 0.5 } or { VIOLET[1] * k, VIOLET[2] * k, VIOLET[3] * k, 0.5 }
    box(v, { p.x - 7, y - 1.5, p.z - 7, p.x + 7, y + 1.5, p.z + 7 }, c)
  end
end

local function pennantVerts(v, box, quad, pn, st, wind, t)
  local mp = MP4(); if not (mp and mp.pole(v, pn)) then box(v, { pn.x - 1.2, 0, pn.z - 1.2, pn.x + 1.2, 40, pn.z + 1.2 }, { 0.5, 0.42, 0.32, 1 }) end -- modelsplus4
  local wv = Rules.WIND[wind or "east"] or { 1, 0 }
  local y = 38
  local c = { 0.78, 0.16, 0.14, 1 }
  if st == "calm" then
    -- hanging: a strip down the pole
    quad(v, { pn.x + 1.3, y, pn.z, 0, 0, c[1], c[2], c[3], 1 }, { pn.x + 1.3 + wv[1] * 3, y - 16, pn.z + wv[2] * 3, 0, 0, c[1] * 0.8, c[2], c[3], 1 },
      { pn.x + 1.3 + wv[1] * 3, y - 16, pn.z + wv[2] * 3 + 0.5, 0, 0, c[1] * 0.8, c[2], c[3], 1 }, { pn.x + 1.3, y, pn.z + 0.5, 0, 0, c[1], c[2], c[3], 1 })
  else
    local L = st == "gust" and 22 or 18
    local fl = sin(t * (st == "gust" and 30 or 18)) * 2.5
    local ex, ez = pn.x + wv[1] * L, pn.z + wv[2] * L
    local nx, nz = -wv[2], wv[1]
    quad(v, { pn.x, y, pn.z, 0, 0, c[1], c[2], c[3], 1 }, { ex + nx * fl, y - 3, ez + nz * fl, 0, 0, c[1], c[2], c[3], 1 },
      { ex + nx * fl, y - 7, ez + nz * fl, 0, 0, c[1] * 0.8, c[2], c[3], 1 }, { pn.x, y - 9, pn.z, 0, 0, c[1] * 0.8, c[2], c[3], 1 })
  end
end

function M.draw3d(st, f, vp, view)
  if M.OFF then return end
  local D = SF()
  local s = D and D.state
  local d = D and D.def(f)
  if not (d and s and s.f == f) then return end
  local okK, LL = pcall(require, "src.colosseum.plus.lava.LavaLook")
  if not (okK and LL.kit) then return end
  local K = LL.kit()
  local t0 = love.timer.getTime()
  local g = love.graphics
  local t = s.t
  local ss = K.shader("solid", K.SH_SOLID)
  local as = K.shader("add", K.SH_ADD)
  if not (ss and as) then return end
  local amb = K.ambOf(st)
  local quad, box, tube = K.quad, K.boxVerts, K.tubeVerts
  local v, w, a, cl = {}, {}, {}, {}   -- solid, additive, alpha (white tex), clouds (puff tex)
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  -- the spire column, the airship, the rig
  if d.column then columnVerts(v, quad, d.column) end
  for _, h in ipairs(d.hatches or {}) do hatchVerts(v, box, h) end
  if d.airship and test(d.airship.when) then
    local leave = d.airship.leave ~= nil and test(d.airship.leave)
    if leave and not s.leaveAt then s.leaveAt = t end
    if not leave then s.leaveAt = nil end
    local k = s.leaveAt and min(1.2, (t - s.leaveAt) / 8) or 0
    if k < 1.15 then airshipVerts(v, quad, box, d.airship, t, k) end
    -- the mooring line / the anchor chain to the airship's bow
    if d.airship.moor and k <= 0 then
      local A = d.airship
      local rx, rz = rotY(-110 * (A.s or 1), 0, A.f or 0)
      tube(v, M.chainPts(d.airship.moor, { A.x + rx, A.y + 20 * (A.s or 1), A.z + rz }, 10, 18), 1.3, { 0.3, 0.28, 0.26, 1 }, 5)
    end
  end
  for _, p in ipairs(d.posts or {}) do postVerts(v, box, p, t) end
  for _, tt in ipairs(d.tethers or {}) do tetherVerts(v, box, tube, tt, t) end
  -- rayquaza5: E13's SAND-CRAWLER on the flats (plus/spire/CrawlerLook) and the desert going by under its decks
  if d.crawler or d.deck then
    local CF = require("src.colosseum.plus.spire.CrawlerField")
    local CL = require("src.colosseum.plus.spire.CrawlerLook")
    if d.crawler then
      local cx, cz, _, parked, cs, cdx, cdz = CF.pose()
      if cx then
        local cst = CF.state
        local rk = parked and ((cst and cst.parkedT) and min(1, (cst.t - cst.parkedT) / 2) or 1) or 0
        if cst and cst.parts and #cst.parts > 0 then CL.overlay(v, w, cl, quad, box, tube, d.crawler, cx, cz, cdx, cdz, t, cs, rk, not parked) -- rayquaza6: the model + its moving parts
        else CL.hull(v, w, cl, quad, box, tube, d.crawler, cx, cz, cdx, cdz, t, cs, rk, not parked) end
      end
      local stx = store()
      if stx then CL.posts(w, quad, box, d.crawler, stx, CF, t) end
    end
    if d.deck and d.deck.desert then CL.desert(a, quad, d.deck.desert, t) end
    if d.deck and d.deck.vents then CL.steam(cl, w, quad, d.deck, CF, store()) end
    if d.deck and d.deck.shards then CL.shards(a, quad, d.deck) end
    if d.deck and d.deck.well then CL.well(a, quad, box, d.deck.well, t) end
    if d.deck and d.deck.wear then CL.wear(a, quad, d.deck) end
    if d.deck and d.deck.well2 then CL.well(a, quad, box, d.deck.well2, t) end
  end
  if d.glass then require("src.colosseum.plus.spire.GlassLook").draw(d.glass, t, v, w, a, quad, box, test, f) end -- rayquaza7: E14's glass storm, glints, psi trail, mirror clue, aura (plus/spire/GlassLook)
  -- the gale: pennants, streaks over a span in a gust
  if d.gale then
    for _, pn in ipairs(d.pennants or {}) do
      local sp
      for _, x in ipairs(d.gale.spans or {}) do if x.id == pn.span then sp = x end end
      local gs = sp and s.gstate and s.gstate[sp.id]
      pennantVerts(v, box, quad, pn, gs and gs[1] or "calm", sp and sp.wind, t)
    end
    local nS = 0
    for _, sp in ipairs(d.gale.spans or {}) do
      local gs = s.gstate and s.gstate[sp.id]
      local stt = gs and gs[1] or "calm"
      if stt ~= "calm" then
        local wv = Rules.WIND[sp.wind or "east"] or { 1, 0 }
        local r = Rules.rectOf(sp)
        local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
        local n = stt == "gust" and 26 or 8
        local al = stt == "gust" and 0.42 or 0.18
        for i = 1, n do
          local u = (hash(i, 1, 3) + t * (stt == "gust" and 1.6 or 0.6)) % 1
          local px = x0 + (x1 - x0) * (abs(wv[1]) > 0 and u or hash(i, 2, 5))
          local pz = z0 + (z1 - z0) * (abs(wv[2]) > 0 and u or hash(i, 2, 5))
          px, pz = px - wv[1] * 60 + wv[1] * 120 * u, pz - wv[2] * 60 + wv[2] * 120 * u
          local y = 10 + hash(i, 3, 7) * 26
          local Ls = 18 + hash(i, 4, 1) * 16
          local nx, nz = -wv[2] * 0.6, wv[1] * 0.6
          quad(w, { px, y, pz, 0, 0, 1, 1, 1, al }, { px + wv[1] * Ls, y, pz + wv[2] * Ls, 1, 0, 1, 1, 1, al },
            { px + wv[1] * Ls + nx, y + 0.8, pz + wv[2] * Ls + nz, 1, 1, 1, 1, 1, al }, { px + nx, y + 0.8, pz + nz, 0, 1, 1, 1, 1, al })
          nS = nS + 1
        end
      end
    end
    M.stats.streaks = nS
  end
  -- the well: vents (grates, the rising column), the damper lamps
  if d.well then
    local Fd = SF()
    for _, vt in ipairs(d.well.vents or {}) do
      local y = vt.y or 0
      local mp = MP4(); local mpv = mp and mp.vent(v, vt); for k = 0, mpv and -1 or 7 do -- modelsplus4
        local ang = k / 8 * 2 * pi
        local cx, cz = vt.x + cos(ang) * 11, vt.z + sin(ang) * 11
        box(v, { cx - 2.5, y, cz - 2.5, cx + 2.5, y + 1.2, cz + 2.5 }, { 0.28, 0.28, 0.3, 1 })
      end
      if not mpv then box(v, { vt.x - 9, y + 0.1, vt.z - 9, vt.x + 9, y + 0.4, vt.z + 9 }, { 0.05, 0.05, 0.06, 0.5 }) end -- modelsplus4
      local why = s.ventState and s.ventState[vt.id]
      if why == "lifts" then
        for i = 1, 14 do
          local u = (hash(i, 7, 2) + t * 0.9) % 1
          local ang = hash(i, 8, 1) * 2 * pi
          local rr = 3 + hash(i, 9, 4) * 7
          local px, pz = vt.x + cos(ang) * rr, vt.z + sin(ang) * rr
          local y0, y1 = y + u * 120, y + u * 120 + 16
          local al = 0.35 * (1 - u)
          quad(w, { px - 0.6, y0, pz, 0, 0, 0.85, 0.92, 1, al }, { px + 0.6, y0, pz, 1, 0, 0.85, 0.92, 1, al },
            { px + 0.6, y1, pz, 1, 1, 0.85, 0.92, 1, al }, { px - 0.6, y1, pz, 0, 1, 0.85, 0.92, 1, al })
        end
      elseif why == "split" then
        for i = 1, 4 do
          local u = (hash(i, 3, 3) + t * 1.7) % 1
          local px, pz = vt.x + (hash(i, 4, 4) - 0.5) * 14, vt.z + (hash(i, 5, 5) - 0.5) * 14
          local yy, r2 = y + u * 18, 4 + u * 8
          local al = 0.3 * (1 - u)
          quad(cl, { px - r2, yy, pz, 0, 0, 1, 1, 1, al }, { px + r2, yy, pz, 1, 0, 1, 1, 1, al }, { px + r2, yy + r2 * 2, pz, 1, 1, 1, 1, 1, al }, { px - r2, yy + r2 * 2, pz, 0, 1, 1, 1, 1, al })
        end
      end
    end
    local stD = store() and Fd.dampers(store()) or 0
    for _, ga in ipairs(d.well.gauges or {}) do
      local mp = MP4(); if not (mp and mp.gauge(v, ga)) then box(v, { ga.x - 14, ga.y or 0, ga.z - 3, ga.x + 14, (ga.y or 0) + 22, ga.z + 3 }, { 0.3, 0.3, 0.33, 1 }) end -- modelsplus4
      for i, dd in ipairs(Rules.DAMPERS) do
        local open = Rules.isOpen(stD, dd)
        local c = open and { 0.35, 1, 0.45, 0.5 } or { 1, 0.22, 0.15, 0.5 }
        local x = ga.x - 10.5 + (i - 1) * 7
        box(v, { x - 2.4, (ga.y or 0) + 14, ga.z + 3, x + 2.4, (ga.y or 0) + 19, ga.z + 4 }, c)
      end
    end
  end
  -- the veil: the cloud sheet, the slabs (by their fade), the lit lamps
  if d.veil and s.veilG then
    local gm, vg = d.veil, s.veilG
    local C = gm.cell
    local X0, Z0, X1, Z1 = gm.x0, gm.z0, gm.x0 + vg.w * C, gm.z0 + vg.h * C
    local nS = 0
    for r = 1, vg.h do
      for c = 1, vg.w do
        local cell = Rules.vcell(vg, r, c)
        local cx, cz = Rules.veilCenter(gm, r, c)
        local x0, z0, x1, z1 = cx - C / 2, cz - C / 2, cx + C / 2, cz + C / 2
        if cell and cell.kind == "rock" then
          -- (the rock cells stand as the desert kit's boulders - plus/spire/SpireLink places them)
        elseif cell and Rules.solid(cell.kind) then
          local k = s.vis[r] and s.vis[r][c] or 0
          if k > 0.02 then
            local tone = 0.62 + 0.12 * hash(r, c, 9)
            local col = cell.kind == "lamp" and { tone * 1.05, tone * 0.95, tone * 0.8 } or { tone, tone * 0.86, tone * 0.76 }
            local n0 = #a
            box(a, { x0 + 1.5, 2.0, z0 + 1.5, x1 - 1.5, 3.4, z1 - 1.5 }, { col[1], col[2], col[3], k })
            nS = nS + 1
          end
        end
      end
    end
    M.stats.slabs = nS
    -- the sheet over the whole grid (the floor never shows through the cloud)
    local sc = { 0.72, 0.75, 0.83 }
    quad(a, { X0, 1.4, Z0, 0, 0, sc[1], sc[2], sc[3], 0.97 }, { X1, 1.4, Z0, 1, 0, sc[1], sc[2], sc[3], 0.97 }, { X1, 1.4, Z1, 1, 1, sc[1], sc[2], sc[3], 0.97 }, { X0, 1.4, Z1, 0, 1, sc[1], sc[2], sc[3], 0.97 })
    for i, l in ipairs(s.lamps or {}) do
      if (l.left or 0) > 0 then
        local k = min(1, l.left / 2)
        local rad = l.r or Rules.LAMP_R
        quad(w, { l.x - rad, 3.6, l.z - rad, 0, 0, 1, 0.85, 0.5, 0.18 * k }, { l.x + rad, 3.6, l.z - rad, 1, 0, 1, 0.85, 0.5, 0.18 * k },
          { l.x + rad, 3.6, l.z + rad, 1, 1, 1, 0.85, 0.5, 0.18 * k }, { l.x - rad, 3.6, l.z + rad, 0, 1, 1, 0.85, 0.5, 0.18 * k })
      end
    end
    -- the lead's glow on the cloud round Wes
    local R = s.glowR or 0
    if R > 0 and f.player then
      local px, pz = f.player.x, f.player.z
      quad(w, { px - R, 3.7, pz - R, 0, 0, 1, 0.95, 0.7, 0.2 }, { px + R, 3.7, pz - R, 1, 0, 1, 0.95, 0.7, 0.2 },
        { px + R, 3.7, pz + R, 1, 1, 1, 0.95, 0.7, 0.2 }, { px - R, 3.7, pz + R, 0, 1, 1, 0.95, 0.7, 0.2 })
    end
  end
  -- the sea of cloud (drifting flat puffs, an opaque sheet under them where asked)
  for ci, c in ipairs(d.clouds or {}) do
    local n = c.n or 60
    local W0, W1 = c.x0 or -1200, c.x1 or 1200
    local tint = c.tint or { 0.96, 0.96, 0.98 }
    if c.sheet then
      -- the cloud's floor: an opaque sheet (its own rect when `sheet` is a table) - nothing under it shows
      local sh = type(c.sheet) == "table" and c.sheet or {}
      local y = sh.y or c.sheetY or (c.y or -80)
      local sx0, sz0, sx1, sz1 = sh.x0 or W0, sh.z0 or c.z0, sh.x1 or W1, sh.z1 or c.z1
      local st2 = sh.tint or { tint[1] * 0.9, tint[2] * 0.91, tint[3] * 0.94 }
      -- a grid, each vertex fading toward the sky's colour with distance (the haze to the horizon)
      local sky = sh.sky or c.sky
      local N = sky and 14 or 1
      local f0, f1 = sh.fade0 or 500, sh.fade1 or 2400
      local function SV(x, z)
        local k = 0
        if sky then k = min(1, max(0, (sqrt(x * x + z * z) - f0) / (f1 - f0))) end
        local cr = sky and (st2[1] + (sky[1] - st2[1]) * k) or st2[1]
        local cg = sky and (st2[2] + (sky[2] - st2[2]) * k) or st2[2]
        local cb = sky and (st2[3] + (sky[3] - st2[3]) * k) or st2[3]
        return { x, y, z, 0, 0, cr, cg, cb, 1 }
      end
      for gi = 0, N - 1 do
        for gj = 0, N - 1 do
          local ax, bx = sx0 + (sx1 - sx0) * gi / N, sx0 + (sx1 - sx0) * (gi + 1) / N
          local az, bz = sz0 + (sz1 - sz0) * gj / N, sz0 + (sz1 - sz0) * (gj + 1) / N
          quad(a, SV(ax, az), SV(bx, az), SV(bx, bz), SV(ax, bz))
        end
      end
    end
    for i = 1, n do
      local hx, hz = hash(i, ci, c.seed or 1), hash(i, ci + 3, c.seed or 1)
      local x = W0 + ((hx + t * (c.drift or 0.004)) % 1) * (W1 - W0)
      local z = c.z0 + hz * (c.z1 - c.z0)
      local y = (c.y or -80) + hash(i, ci + 5, 2) * (c.dy or 14)
      local r = (c.r or 120) * (0.6 + 0.8 * hash(i, ci + 7, 4))
      local shade = 0.86 + 0.14 * hash(i, ci + 9, 6)
      local al = (c.a or 0.85)
      quad(cl, { x - r, y, z - r, 0, 0, tint[1] * shade, tint[2] * shade, tint[3] * shade, al }, { x + r, y, z - r, 1, 0, tint[1] * shade, tint[2] * shade, tint[3] * shade, al },
        { x + r, y, z + r, 1, 1, tint[1] * shade, tint[2] * shade, tint[3] * shade, al }, { x - r, y, z + r, 0, 1, tint[1] * shade, tint[2] * shade, tint[3] * shade, al })
    end
    M.stats.puffs = n
  end
  if d.glass and d.glass.mirrors then require("src.colosseum.plus.spire.GlassLook").ghosts(f, vp, view, d.glass.mirrors) end -- rayquaza7: the labyrinth's mirrors (true mirror images, drawn before the panes' silver sheen; plus/spire/GlassLook)
  if #v > 0 then
    g.setShader(ss); K.sendVP(ss, vp); ss:send("amb", amb)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    K.drawVerts(v, K.noiseImage())
  end
  if #a > 0 or #cl > 0 then
    g.setShader(as); K.sendVP(as, vp)
    g.setBlendMode("alpha")
    if #a > 0 then g.setDepthMode("lequal", true); K.drawVerts(a, whiteImage()) end
    if #cl > 0 then g.setDepthMode("lequal", false); K.drawVerts(cl, K.puff()) end
  end
  if #w > 0 then
    g.setShader(as); K.sendVP(as, vp)
    g.setDepthMode("lequal", false); g.setBlendMode("add")
    K.drawVerts(w, K.puff())
  end
  g.setShader()
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- ---- the screen ----------------------------------------------------------------------------------------------------------
function M.hudRect(w, h)
  local s = max(1, min(w, h) / 480)
  return floor(16 * s), floor(16 * s), floor(170 * s), floor(40 * s), s
end
function M.drawScreen(st, f, vw, vh)
  if M.OFF then return end
  local D = SF()
  local s = D and D.state
  local d = D and D.def(f)
  if not (d and s and s.f == f) or f.battle then return end
  local g = love.graphics
  g.push("all")
  g.origin(); g.setShader(); g.setBlendMode("alpha")
  if (s.flash or 0) > 0 then g.setColor(0.85, 0.92, 1, 0.45 * s.flash); g.rectangle("fill", 0, 0, vw, vh) end
  local x, y, bw, bh, sc = M.hudRect(vw, vh)
  local lines = {}
  if d.well then
    local stD = store() and D.dampers(store()) or 0
    local parts = {}
    for _, dd in ipairs(Rules.DAMPERS) do parts[#parts + 1] = dd .. (Rules.isOpen(stD, dd) and " OPEN" or " shut") end
    lines[#lines + 1] = { "DAMPERS  " .. table.concat(parts, "  "), { 0.9, 0.92, 1 } }
    local names = { [0] = "FLOOR", "WEST LEDGE", "EAST LEDGE", "CROWN LANDING" }
    lines[#lines + 1] = { "ON THE " .. (names[s.galleryNow or 0] or "FLOOR"), { 0.85, 0.82, 0.78 } }
  end
  if d.gale and d.gale.hud == "icon" then
    -- rayquaza6 (E13's top deck): no status text - a small wind glyph only while a gust warns (amber) or blows (red) over the
    -- span Wes is on; nothing at all in the calm or off the span
    local sp = s.spanNow
    local gs = sp and s.gstate and s.gstate[sp.id]
    local stt = gs and gs[1] or "calm"
    if stt ~= "calm" then
      local c = stt == "warn" and { 1, 0.82, 0.35 } or { 1, 0.38, 0.28 }
      local pulse = stt == "gust" and (0.75 + 0.25 * math.sin(love.timer.getTime() * 12)) or 1
      local cx0, cy0, sz = x + 2 * sc, y + 2 * sc, 30 * sc
      g.setColor(0.04, 0.05, 0.08, 0.7)
      g.rectangle("fill", cx0, cy0, sz, sz, 6 * sc, 6 * sc)
      g.setColor(c[1], c[2], c[3], pulse)
      g.setLineWidth(max(1.5, 2.2 * sc))
      for k = 0, 2 do
        local yy = cy0 + sz * (0.3 + k * 0.2)
        local x1 = cx0 + sz * (0.18 + (k == 1 and 0 or 0.08))
        local x2 = cx0 + sz * (0.7 - (k == 2 and 0.12 or 0))
        local pts = {}
        for i = 0, 8 do local u = i / 8; pts[#pts + 1] = x1 + (x2 - x1) * u; pts[#pts + 1] = yy + math.sin(u * math.pi * 1.6 + k) * 1.6 * sc end
        g.line(pts)
        g.circle("line", x2 + 2.2 * sc, yy - 2.2 * sc, 2.4 * sc)
      end
      M.stats.hud = M.stats.hud + 1
    end
  elseif d.gale then
    local sp = s.spanNow
    if sp then
      local gs = s.gstate and s.gstate[sp.id]
      local stt, left = gs and gs[1] or "calm", gs and gs[2] or 0
      local tag = stt == "calm" and ("CALM  %.1f s"):format(left) or (stt == "warn" and "PENNANTS SNAP!" or "GUST!")
      lines[#lines + 1] = { "WIND " .. tag, stt == "calm" and { 0.8, 0.95, 0.8 } or (stt == "warn" and { 1, 0.85, 0.4 } or { 1, 0.4, 0.3 }) }
    else
      lines[#lines + 1] = { d.gale.offLabel or "ON THE PIER - out of the wind", { 0.8, 0.9, 1 } } -- rayquaza5: E13's deck says its own
    end
    local b = s.brace or 1
    local tag = ("BRACE x%.2f"):format(b)
    if (s.leadTier or 0) >= 2 then tag = tag .. "  RADIANT lead" elseif (s.leadTier or 0) >= 1 then tag = tag .. "  LIGHT lead" end
    lines[#lines + 1] = { tag, b < 1 and { 1, 0.95, 0.55 } or { 0.9, 0.8, 0.75 } }
  end
  if d.veil then
    local R = s.glowR or 0
    local tag = R > 0 and ("GLOW %d u  (%s lead)"):format(R, (s.leadTier or 0) >= 3 and "IRIDESCENT" or ((s.leadTier or 0) >= 2 and "RADIANT" or "LIGHT")) or "NO GLOW - light the lamps"
    lines[#lines + 1] = { tag, R > 0 and { 1, 0.95, 0.55 } or { 0.9, 0.8, 0.75 } }
    local best = 0
    for _, l in ipairs(s.lamps or {}) do best = max(best, l.left or 0) end
    if best > 0 then lines[#lines + 1] = { ("LAMP  %d s"):format(math.ceil(best)), { 1, 0.85, 0.5 } } end
  end
  if #lines > 0 then
    local hh = (#lines * 15 + 8) * sc
    g.setColor(0.04, 0.05, 0.08, 0.78)
    g.rectangle("fill", x - 4 * sc, y - 4 * sc, bw + 120 * sc, hh, 4 * sc, 4 * sc)
    g.setColor(0.7, 0.8, 0.95, 0.9); g.setLineWidth(max(1, sc))
    g.rectangle("line", x - 4 * sc, y - 4 * sc, bw + 120 * sc, hh, 4 * sc, 4 * sc)
    for i, l in ipairs(lines) do
      local c = l[2]
      g.setColor(c[1], c[2], c[3], 1)
      g.print(l[1], x, y + (i - 1) * 15 * sc, 0, sc * 0.9, sc * 0.9)
    end
    M.stats.hud = M.stats.hud + 1
  end
  g.pop()
end

-- ---- rayquaza4: TRIPLANAR picture on the sculpted rock of the HIGHMESA / vault rooms ------------------------------------------
-- plus/lava/LavaRock maps its heightfield with ONE planar projection (x and up the face) - fine for the lava caverns' south-
-- facing faces, but the plateau rooms' steep east / west / north faces came out stretched and smeared (coordinator, round 3's
-- camp shots). LavaRock.parts is wrapped here (installed once at content load by SpireLink; LavaRock's file untouched): for this
-- line's rooms (plus:e6_* / lq09_* / lq10_* / lq11_*, unless shape.triUV == false) every triangle of the rock part is re-mapped by
-- its own face normal - the dominant axis picks the plane (top: x / z, east-west faces: z / y, north-south faces: x / y) - with
-- the same mirrored repeat into the picture's rect, so no face stretches.
M.TRI_ROOMS = { "^plus:e6_", "^plus:lq09_", "^plus:lq10_", "^plus:lq11_", "^plus:e13_" }
function M.triRoom(name, sh)
  if sh and sh.triUV == false then return false end
  for _, pat in ipairs(M.TRI_ROOMS) do if tostring(name or ""):find(pat) then return true end end
  return false
end
-- re-map the uvs of a 12-float vertex list (x y z u v r g b a nx ny nz) in place, a triangle at a time
function M.triplanar(v, rect, tile)
  tile = tile or 64
  local function mir(t) t = t % 2; if t > 1 then t = 2 - t end; return t end
  local n = 0
  for t = 0, #v / 36 - 1 do
    local b = t * 36
    local ax, ay, az = v[b + 1], v[b + 2], v[b + 3]
    local bx, by, bz = v[b + 13], v[b + 14], v[b + 15]
    local cx, cy, cz = v[b + 25], v[b + 26], v[b + 27]
    local ux, uy, uz = bx - ax, by - ay, bz - az
    local wx, wy, wz = cx - ax, cy - ay, cz - az
    local nx, ny, nz = math.abs(uy * wz - uz * wy), math.abs(uz * wx - ux * wz), math.abs(ux * wy - uy * wx)
    for k = 0, 2 do
      local o = b + k * 12
      local x, y, z = v[o + 1], v[o + 2], v[o + 3]
      local U, V
      -- tops (seen from the field camera): a turned, larger, offset projection, so the mirrored repeat's seams don't line up
      -- into a grid of mirror-image "faces" (round 4's camp look shot)
      if ny >= nx and ny >= nz then U, V = (x * 0.85 - z * 0.52) / (tile * 1.7) + 0.37, (x * 0.52 + z * 0.85) / (tile * 1.7) + 0.61
      elseif nx >= nz then U, V = z / tile, y / tile
      else U, V = x / tile, y / tile end
      v[o + 4] = rect[1] + (rect[2] - rect[1]) * mir(U)
      v[o + 5] = rect[4] - (rect[4] - rect[3]) * mir(V)
    end
    n = n + 1
  end
  return n
end
function M.installTriUV()
  local LR = require("src.colosseum.plus.lava.LavaRock")
  if LR._spireTri then return false end
  LR._spireTri = true
  local o = LR.parts
  LR.parts = function(f, def, parts)
    local out = o(f, def, parts)
    pcall(function()
      local pr = f and f.rec and f.rec.plusRoom
      if not (pr and M.triRoom(f.rec.name or pr.id, pr.shape)) then return end
      local part
      for _, pp in ipairs(out or {}) do if pp.surface == "lava_rock" then part = pp end end
      if not part then return end
      local D = require("src.colosseum.plus.hm.HmDress")
      local sh = pr.shape or {}
      local rec = sh.rockTex or (pr.look and pr.look.cave and pr.look.cave.tex) or (def and def.dress and def.dress.wall)
      local S = rec and D.resolve(f, rec)
      if S and S.rect then M.stats.triFaces = (M.stats.triFaces or 0) + M.triplanar(part.verts, S.rect, sh.rockTile or 64) end
    end)
    return out
  end
  return true
end

return M
