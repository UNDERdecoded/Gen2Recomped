-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Original code. -- cptrees1
-- CPLUS-TREES-2 (-- cptrees2): + the disc's whole trees a C+ room places (DISC_SPECIES), the outpost's felling nodes (own world:
-- shrink / shake) and ribbons (fitted to the trunk), per-species leaf look (needles brighter, scrub less saturated), the night
-- (NightLights' night factor + nearby lamps), a desktop mid cap; road trees cast shadows (render/gfx/Gfx casters).
--
-- THE FIELD'S LEAF-CARD TREES (CPLUS-TREES-1, 2026-12-27). USER: "Search for any other original trees in the game and give them
-- the same treatment as we did celebis room" (the montage grove: intro/CpcFoliage). Every tree / bush the Colosseum+ data places
-- from its OWN library models (original3.orre_oak / orre_pine, offroad1.snow_pine / dead_tree, original.palm_short (+ v2),
-- original.desert_shrub) is drawn here instead of its low-poly lobed .glb: a real branch structure with bark, leaf cards from the
-- run-time procedural atlas, translucency, leaf flutter and a gentle whole-tree sway, with hero / mid / far (impostor) tiers.
--   * REUSE: CpcFoliage (WORLD-6/7 own it, never edited here) - its meshes ("fol5_oak|pine|snowpine_<tier>_<var>"), its atlas +
--     bark textures and its shader source. The species the montage has no grower for are grown here with the same vertex
--     layout / atlas cells / bark rule (u >= 2 = bark): PALM (ringed curved trunk, arching feathered fronds, dry hanging fronds),
--     DEAD (gnarled bare limbs, desert / volcanic), SCRUB (desert shrub: woody stems, sparse sage-olive leaf cards).
--   * HOOKS: assets/PiecesField.place (a C+ room prop) and road/RoadDecor.place (roadside / biome decor) call M.attach: the actor
--     gets a draw of its own (Batch1 leaves it out) and noMerge (RoadMerge leaves it out). Placement and collision unchanged.
--   * NEXT-GEN: inside a next-gen frame the draw binds the frame's targets like the model draws (render/gfx/Gfx: scene + normal
--     (+ velocity, + aux)) with a multi-target variant of the foliage shader: view-space normal and no reflectivity for SSAO / SSR,
--     the TAA jitter, the frame's key light and linear fog. The shadow pass draws the leaf cards into the map (alpha-cut).
--   * LOW / PHONES (USER: "Ship the game with next gen on even for phones ..."): the effects stay ON (translucency, flutter, leafy
--     shadows); low only means cheaper tiers: no hero trees, fewer / nearer mid trees, the rest impostor (far) cards.
--   * FALLBACK: no love.graphics / no atlas / a build error / over the frame's build budget -> the original model draws (FieldActor).
-- Nothing from the disc: geometry and textures are procedural and original.
local M = {}
M.ON = true
M.stats = { attached = 0, draws = 0, hero = 0, mid = 0, far = 0, fallback = 0, culled = 0, built = 0, buildMs = 0, err = nil, plans = 0 }

-- piece id -> species ("oak" / "pine" / "snowpine" = CpcFoliage's growers; "palm" / "dead" / "scrub" = here)
M.SPECIES = {
  ["original3.orre_oak"] = { sp = "oak", h = 62 },
  ["original3.orre_pine"] = { sp = "pine", h = 78 },
  ["offroad1.snow_pine"] = { sp = "snowpine", h = 72 },
  ["original.palm_short"] = { sp = "palm", h = 46 },
  ["original2.palm_short_v2"] = { sp = "palm", h = 44, light = true },
  ["offroad1.dead_tree"] = { sp = "dead", h = 46 },
  ["original.desert_shrub"] = { sp = "scrub", h = 13 },
  ["offroad1.bare_trunk"] = { sp = "snag", h = 40 }, -- cpres1: a bare trunk, no branches (a wood node: outpost/DecorNodes1)
}
-- cptrees2: the DISC's trees where a C+ ROOM places them by reference (PiecesField; not the roads' forests - road6's user
-- decision keeps the Relic Forest's own trees there): the whole trees only (no canopy / bough / bush / fern parts), the
-- species that fits the model. M.DISC_REF = false turns it off (the disc model draws as before).
M.DISC_REF = true
M.DISC_SPECIES = {
  ["relic_forest.tree_pine_a"] = { sp = "pine", h = 132 }, ["relic_forest.tree_pine_b"] = { sp = "pine", h = 132 },
  ["relic_forest.tree_pine_c"] = { sp = "pine", h = 132 }, ["relic_forest.tree_pine_d"] = { sp = "pine", h = 132 },
  ["relic_forest.tree_tall_a"] = { sp = "pine", h = 192 }, ["relic_forest.tree_tall_b"] = { sp = "pine", h = 180 },
  ["relic_forest.tree_tall_c"] = { sp = "pine", h = 178 }, ["relic_forest.tree_tall_d"] = { sp = "pine", h = 165 },
  ["agate.spire_tree_a"] = { sp = "pine", h = 81 }, ["agate.spire_tree_b"] = { sp = "pine", h = 123 },
  ["phenac.palm"] = { sp = "palm", h = 54 },
}
-- cptrees2: the outpost's FELLING RIBBONS (outbuild3.mark_*: a band around the old glb trunk, drawn as its own model with the
-- tree) are fitted to the leaf-card tree's trunk (x / z scaled to its radius at the band's height): { r = band radius, y = band middle }
M.MARKS = { ["outbuild3.mark_oak"] = { r = 3.0, y = 8.4 }, ["outbuild3.mark_pine"] = { r = 2.0, y = 7.4 } }
-- cptrees2 look (top-down field camera): needle species brighter, the desert scrub less saturated (sage, not lawn green)
M.LOOK = { pine = { tint = { 1.34, 1.28, 1.12 }, sat = 1 }, snowpine = { tint = { 1.3, 1.28, 1.24 }, sat = 0.95 }, scrub = { tint = { 1.02, 1.0, 0.96 }, sat = 0.74 },
  palm = { tint = { 1.04, 1.03, 1.0 }, sat = 0.92 } }
M.LOOK_DEF = { tint = { 1, 1, 1 }, sat = 1 }
M.CROWN = { pine = 40, snowpine = 40, palm = 46, oak = 40 } -- cptrees2: crown half-width per 100 u of height (the disc footprint fit)
M.SMALL = { scrub = true }
-- tier radii (horizontal distance from the camera target, field units) and caps; hysteresis on leaving a tier
M.R = { hero = 170, mid = 560, heroSmall = 120, midSmall = 340, heroMax = 6, midMax = 12 } -- cptrees2: midMax (the disc forests C+ rooms place: 40+ pines)
M.R_LOW = { hero = 0, mid = 230, heroSmall = 0, midSmall = 150, heroMax = 0, midMax = 10 }
M.HYST = 1.12
M.BUILD_MS = 10   -- mesh builds per frame (ms) before the rest wait (they draw a cheaper built tier or the original)
M.BUILD_MS_LOW = 6
M.PLAN_EVERY = 0.1 -- s between tier plans
M.VARIANTS = { "a", "b", "c" }
M.FORCE_LOW = nil  -- tests / harness: true / false overrides the preset check

local sin, cos, sqrt, pi, floor, abs, max, min = math.sin, math.cos, math.sqrt, math.pi, math.floor, math.abs, math.max, math.min
local function CF() return require("src.colosseum.plus.intro.CpcFoliage") end

local function hash(s)
  local h = 5381
  s = tostring(s)
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483647 end
  return h
end
local function rng(seed)
  local s = floor(seed) % 2147483647; if s <= 0 then s = s + 2147483646 end
  return function(a, b) s = (s * 16807) % 2147483647; local r = (s - 1) / 2147483646; if a then return a + (b - a) * r end; return r end
end
local function add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function mul(a, k) return { a[1] * k, a[2] * k, a[3] * k } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function norm(a) local l = sqrt(dot(a, a)); if l < 1e-9 then return { 0, 1, 0 } end; return { a[1] / l, a[2] / l, a[3] / l } end
local function lerp(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local function perp(d) local a = abs(d[2]) < 0.9 and { 0, 1, 0 } or { 1, 0, 0 }; return norm(cross(d, a)) end

-- ==== the growers for the species the montage has none for (CpcFoliage's vertex layout / atlas cells / bark rule) ========
-- vertex: x y z  nx ny nz  u v  r g b a(sway); atlas 4 x 2 cells (CpcFoliage.CELLS); bark when u >= 2 (tiling bark texture)
local CELL = { oak = 1, broad = 2, willow = 3, fern = 4, ivy = 5, needle = 6, dense = 7 }
local function cellUV(cell)
  local col, row = cell % 4, floor(cell / 4)
  local e = 0.004
  return col / 4 + e, row / 2 + e, (col + 1) / 4 - e, (row + 1) / 2 - e
end
local function newB() return { v = {}, i = {}, ymax = 0 } end
local function vert(B, p, n, u, v, c, sw)
  local t = B.v
  t[#t + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], u, v, min(1, c[1]), min(1, c[2]), min(1, c[3]), sw }
  if p[2] > B.ymax then B.ymax = p[2] end
  return #t
end
local function tube(B, pts, rad, sides, col, sw0, sw1, ringFn)
  local n = #pts
  if n < 2 then return end
  local first = #B.v + 1
  local N = perp(norm(sub(pts[2], pts[1])))
  local s = 0
  for i = 1, n do
    local d = i < n and norm(sub(pts[i + 1], pts[i])) or norm(sub(pts[i], pts[i - 1]))
    if i > 1 then d = norm(add(d, norm(sub(pts[i], pts[i - 1])))); s = s + sqrt(dot(sub(pts[i], pts[i - 1]), sub(pts[i], pts[i - 1]))) end
    N = norm(sub(N, mul(d, dot(N, d))))
    local Bn = cross(d, N)
    local t = (i - 1) / (n - 1)
    local r = rad[i]
    local swv = sw0 + (sw1 - sw0) * t
    for j = 0, sides do
      local a = j / sides * 2 * pi
      local rr = r * (ringFn and ringFn(a, t, s) or 1)
      local dir = add(mul(N, cos(a)), mul(Bn, sin(a)))
      local shade = 0.84 + 0.16 * (dir[2] * 0.5 + 0.5)
      vert(B, add(pts[i], mul(dir, rr)), dir, 2 + j / sides * max(1, floor(r * 0.9 + 0.5)), s / max(2, r * 2.6), { col[1] * shade, col[2] * shade, col[3] * shade }, swv)
    end
  end
  local I = B.i
  local rowN = sides + 1
  for i = 0, n - 2 do
    for j = 0, sides - 1 do
      local a = first + i * rowN + j
      I[#I + 1] = a; I[#I + 1] = a + rowN; I[#I + 1] = a + rowN + 1; I[#I + 1] = a; I[#I + 1] = a + rowN + 1; I[#I + 1] = a + 1
    end
  end
end
local function card(B, c, nrm, up, wdt, len, cell, crown, col, swBase)
  local right = cross(up, nrm)
  if dot(right, right) < 1e-6 then right = perp(nrm) end
  right = norm(right)
  local upv = norm(cross(nrm, right))
  local u0, v0, u1, v1 = cellUV(cell)
  local hw = wdt * 0.5
  local pA, pB = add(c, mul(right, -hw)), add(c, mul(right, hw))
  local pC, pD = add(pB, mul(upv, len)), add(pA, mul(upv, len))
  local function nv(p)
    local o = crown and norm(sub(p, crown[1])) or nrm
    return norm(add(add(mul(nrm, 0.45), mul(o, 0.75)), { 0, 0.15, 0 }))
  end
  local function cc(p)
    if not crown then return col end
    local d = sqrt(dot(sub(p, crown[1]), sub(p, crown[1]))) / crown[2]
    local ao = max(0.35, min(1.1, 0.5 + 0.5 * min(1, d) + 0.08 * (p[2] - crown[1][2]) / crown[2]))
    return { col[1] * ao, col[2] * ao, col[3] * ao }
  end
  local sb = swBase or 0.3
  local first = #B.v + 1
  vert(B, pA, nv(pA), u0, v1, cc(pA), sb); vert(B, pB, nv(pB), u1, v1, cc(pB), sb)
  vert(B, pC, nv(pC), u1, v0, cc(pC), 1); vert(B, pD, nv(pD), u0, v0, cc(pD), 1)
  local I = B.i
  I[#I + 1] = first; I[#I + 1] = first + 1; I[#I + 1] = first + 2; I[#I + 1] = first; I[#I + 1] = first + 2; I[#I + 1] = first + 3
end
-- an arching frond strip (palm leaf / fern) from p along d, cell along its length; fold = the V of a palm frond (the strip's
-- halves lift / drop by fold x width: two strips, one per side)
local function frond(B, p, d, L, w, segs, droop, col, cell, swBase, fold)
  local up = norm({ d[1] * 0.6, 1, d[3] * 0.6 })
  local side = norm(cross(up, d))
  if fold then
    local u0, v0, u1, v1 = cellUV(cell)
    local um = (u0 + u1) * 0.5
    for _, sgn in ipairs({ -1, 1 }) do
      local prevA, prevB
      local q = p
      for s = 0, segs do
        local t = s / segs
        local dir = norm(lerp(up, { d[1], -droop, d[3] }, t * 0.95))
        if s > 0 then q = add(q, mul(dir, L / segs)) end
        local ww = w * (0.55 + 0.6 * sin(min(1, t * 1.15) * pi * 0.85)) * (1 - 0.55 * t)
        local nrm = norm(cross(side, dir)); if nrm[2] < 0 then nrm = mul(nrm, -1) end
        local edge = add(add(q, mul(side, sgn * ww)), mul(nrm, fold * ww * (0.6 + 0.4 * t))) -- the leaflets rise to a V
        local en = norm(add(nrm, mul(side, -sgn * fold * 0.8)))
        local cv = v1 + (v0 - v1) * t
        local k = 0.72 + 0.28 * t
        local c = { col[1] * k, col[2] * k, col[3] * k }
        local sw = (swBase or 0.2) + (1 - (swBase or 0.2)) * t
        local iA = vert(B, q, nrm, um, cv, { c[1] * 0.85, c[2] * 0.85, c[3] * 0.85 }, sw)
        local iB = vert(B, edge, en, sgn < 0 and u0 or u1, cv, c, sw)
        if prevA then local I = B.i; I[#I + 1] = prevA; I[#I + 1] = prevB; I[#I + 1] = iB; I[#I + 1] = prevA; I[#I + 1] = iB; I[#I + 1] = iA end
        prevA, prevB = iA, iB
      end
    end
    return
  end
  local u0, v0, u1, v1 = cellUV(cell)
  local prevL, prevR
  local q = p
  for s = 0, segs do
    local t = s / segs
    local dir = norm(lerp(up, { d[1], -droop, d[3] }, t * 0.95))
    if s > 0 then q = add(q, mul(dir, L / segs)) end
    local ww = w * (0.55 + 0.6 * sin(min(1, t * 1.15) * pi * 0.85)) * (1 - 0.55 * t)
    local nrm = norm(cross(side, dir)); if nrm[2] < 0 then nrm = mul(nrm, -1) end
    local cv = v1 + (v0 - v1) * t
    local k = 0.72 + 0.28 * t
    local c = { col[1] * k, col[2] * k, col[3] * k }
    local sw = (swBase or 0.2) + (1 - (swBase or 0.2)) * t
    local iL = vert(B, add(q, mul(side, -ww)), norm(add(nrm, mul(side, -0.35))), u0, cv, c, sw)
    local iR = vert(B, add(q, mul(side, ww)), norm(add(nrm, mul(side, 0.35))), u1, cv, c, sw)
    if prevL then local I = B.i; I[#I + 1] = prevL; I[#I + 1] = prevR; I[#I + 1] = iR; I[#I + 1] = prevL; I[#I + 1] = iR; I[#I + 1] = iL end
    prevL, prevR = iL, iR
  end
end

local function growPalm(B, tier, R, light)
  local H = 100
  local far = tier == "far"
  local bark = light and { 0.5, 0.42, 0.32 } or { 0.44, 0.36, 0.27 }
  local leaf, leaf2 = light and { 0.42, 0.56, 0.22 } or { 0.3, 0.48, 0.17 }, light and { 0.5, 0.6, 0.24 } or { 0.38, 0.52, 0.18 }
  local lean = { R(-1, 1) * 0.22, 1, R(-1, 1) * 0.22 }
  local nseg = far and 4 or (tier == "hero" and 24 or 10)
  local pts, rr = {}, {}
  for i = 0, nseg do
    local t = i / nseg
    local bend = t * t * 0.9 -- a palm's curve: straight at the foot, leaning more toward the crown
    pts[#pts + 1] = { lean[1] * bend * H * 0.35, -2 + t * (H * 0.86), lean[3] * bend * H * 0.35 }
    rr[#rr + 1] = 3.4 * (1 - 0.32 * t) + (i == 0 and 1.2 or 0)
  end
  local sides = far and 5 or (tier == "hero" and 14 or 8)
  tube(B, pts, rr, sides, bark, 0, 0.12, (not far) and function(a, t, s) return 1 + 0.07 * max(0, sin(s * 1.9)) ^ 3 + 0.015 * sin(a * 5) end or nil)
  local top = pts[#pts]
  -- the crown: a knot of leaf bases, then the fronds (live arching ones + a few dry hanging ones)
  if not far then
    tube(B, { add(top, { 0, -3, 0 }), add(top, { 0, 3.5, 0 }) }, { 3.2, 1.6 }, sides, { bark[1] * 0.85, bark[2] * 0.9, bark[3] * 0.7 }, 0.12, 0.2)
  end
  local nf = far and 7 or (tier == "hero" and 18 or 12)
  local segs = far and 2 or (tier == "hero" and 10 or 6)
  for k = 1, nf do
    local a = k / nf * 2 * pi + R(-0.2, 0.2)
    local tilt = (k % 3 == 0) and R(0.35, 0.7) or R(-0.1, 0.35) -- (young fronds stand up in the middle)
    local d = norm({ cos(a), tilt, sin(a) })
    local L, droop = R(36, 48), R(0.7, 1.1)
    local base = add(top, { 0, 2.5, 0 })
    frond(B, base, d, L, R(6.5, 8.5), segs, droop, lerp(leaf, leaf2, R()), CELL.fern, 0.25, (not far) and 0.35 or nil)
    if tier == "hero" then -- the frond's midrib (bark-textured stalk along the first half)
      local up = norm({ d[1] * 0.6, 1, d[3] * 0.6 })
      local mp, q = { base }, base
      for s = 1, 4 do local dir = norm(lerp(up, { d[1], -droop, d[3] }, s / 10 * 0.95)); q = add(q, mul(dir, L / 10)); mp[#mp + 1] = q end
      tube(B, mp, { 0.9, 0.7, 0.5, 0.35, 0.2 }, 4, { 0.5, 0.48, 0.3 }, 0.2, 0.5)
    end
  end
  if not far then
    for k = 1, (tier == "hero" and 4 or 2) do -- dry fronds hanging against the trunk
      local a = R(0, 2 * pi)
      local d = norm({ cos(a), -1.6, sin(a) })
      frond(B, add(top, { 0, -1, 0 }), d, R(18, 26), R(4, 5.5), 3, 1.4, { 0.55, 0.45, 0.28 }, CELL.fern, 0.1)
    end
    if tier == "hero" then -- a few coconuts under the crown (small bark-textured knobs)
      for k = 1, 5 do
        local a = k / 5 * 2 * pi + R(-0.3, 0.3)
        local c = add(top, { cos(a) * 3.4, -2.5 + R(-1, 1), sin(a) * 3.4 })
        tube(B, { add(c, { 0, -1.8, 0 }), c, add(c, { 0, 1.6, 0 }) }, { 0.4, 1.9, 0.4 }, 6, { 0.36, 0.28, 0.16 }, 0.1, 0.1)
      end
    end
  end
end

local function limbPath(p, d, len, n, bend, R, wob)
  local pts = { p }
  local cur, dir = p, d
  for i = 1, n do
    dir = norm(add(add(dir, mul(bend, 1 / n)), { R(-1, 1) * wob, R(-1, 1) * wob * 0.5, R(-1, 1) * wob }))
    cur = add(cur, mul(dir, len / n))
    pts[#pts + 1] = cur
  end
  return pts, dir
end

local function growDead(B, tier, R)
  local H = 100
  local far = tier == "far"
  local bark = { 0.42, 0.38, 0.34 }
  local sides = far and 5 or (tier == "hero" and 10 or 7)
  local pts, rr = {}, {}
  local nseg = far and 3 or 8
  local tw = R(0, 2 * pi)
  for i = 0, nseg do
    local t = i / nseg
    pts[#pts + 1] = { sin(t * 2.6 + tw) * 3.5 * t, -2 + t * H * 0.42, cos(t * 2.1 + tw) * 3.0 * t }
    rr[#rr + 1] = 5.2 * (1 - 0.45 * t) + (i == 0 and 2 or 0)
  end
  tube(B, pts, rr, sides, bark, 0, 0.03, (not far) and function(a, t) return 1 + 0.09 * sin(a * 3 + t * 9) + (t < 0.12 and 0.25 * max(0, sin(a * 4)) or 0) end or nil)
  local top = pts[#pts]
  local nl = far and 3 or (tier == "hero" and 6 or 4)
  for li = 1, nl do
    local a = li / nl * 2 * pi + R(-0.4, 0.4)
    local d = norm({ cos(a), R(0.35, 0.9), sin(a) })
    local base = lerp(pts[max(1, #pts - 2)], top, R(0, 1))
    local L = R(26, 40)
    local lp, dEnd = limbPath(base, d, L, far and 2 or 5, { R(-0.3, 0.3), 0.2, R(-0.3, 0.3) }, R, 0.22)
    local lr = {}; for i = 1, #lp do lr[i] = 2.4 * (1 - 0.8 * (i - 1) / (#lp - 1)) + 0.2 end
    tube(B, lp, lr, far and 4 or 6, bark, 0.02, 0.12)
    if not far then
      for si = 1, (tier == "hero" and 4 or 2) do
        local ip = min(#lp, 2 + floor(R() * (#lp - 1)))
        local sd = norm(add(dEnd, { R(-0.9, 0.9), R(-0.1, 0.6), R(-0.9, 0.9) }))
        local sp2, sdEnd = limbPath(lp[ip], sd, L * R(0.35, 0.55), 3, { 0, 0.1, 0 }, R, 0.3)
        tube(B, sp2, { lr[ip] * 0.55 + 0.15, 0.5, 0.3, 0.12 }, 4, bark, 0.12, 0.3)
        if tier == "hero" then -- twigs
          for ti = 1, 3 do
            local td = norm(add(sdEnd, { R(-0.8, 0.8), R(-0.1, 0.7), R(-0.8, 0.8) }))
            tube(B, { sp2[#sp2], add(sp2[#sp2], mul(td, R(5, 9))) }, { 0.22, 0.06 }, 3, bark, 0.3, 0.5)
          end
        end
      end
    end
  end
  if not far then -- surface roots
    for k = 1, 4 do
      local a = k / 4 * 2 * pi + R(-0.3, 0.3)
      local rp = limbPath({ cos(a) * 3.5, 1.5, sin(a) * 3.5 }, { cos(a), -0.2, sin(a) }, R(9, 14), 3, { 0, -0.4, 0 }, R, 0.15)
      tube(B, rp, { 2.2, 1.4, 0.8, 0.2 }, 5, bark, 0, 0)
    end
  end
end

local function growScrub(B, tier, R)
  -- normalised: ~100 wide / ~70 tall, scaled down to the piece's height at draw (a low, spreading desert shrub)
  local far = tier == "far"
  local stem = { 0.4, 0.33, 0.26 }
  local leaf, leaf2, dry = { 0.4, 0.43, 0.28 }, { 0.47, 0.47, 0.31 }, { 0.58, 0.48, 0.31 } -- (sage / olive: a desert shrub, not a lawn bush)
  local crownC = { 0, 34, 0 }
  local crown = { crownC, 52 }
  if far then -- impostor: three crossed dense cards forming the mound + a top one
    for k = 1, 3 do
      local a = k / 3 * pi + R(-0.2, 0.2)
      card(B, { 0, -2, 0 }, { cos(a), 0, sin(a) }, { 0, 1, 0 }, 96, 72, CELL.dense, crown, lerp(leaf, leaf2, R()), 0.4)
    end
    return
  end
  local ns = tier == "hero" and 9 or 6
  local tips = {}
  for k = 1, ns do
    local a = k / ns * 2 * pi + R(-0.3, 0.3)
    local d = norm({ cos(a) * R(0.6, 1.0), R(0.55, 1.0), sin(a) * R(0.6, 1.0) })
    local pts, dEnd = limbPath({ cos(a) * 2, -2, sin(a) * 2 }, d, R(34, 50), tier == "hero" and 4 or 3, { 0, -0.25, 0 }, R, 0.18)
    local rr = {}; for i = 1, #pts do rr[i] = 2.6 * (1 - 0.8 * (i - 1) / (#pts - 1)) + 0.25 end
    tube(B, pts, rr, tier == "hero" and 5 or 4, stem, 0.05, 0.4)
    tips[#tips + 1] = { pts[#pts], dEnd }
    tips[#tips + 1] = { pts[max(2, #pts - 1)], d }
    if tier == "hero" then
      local sp2, sdEnd = limbPath(pts[max(2, #pts - 1)], norm(add(dEnd, { R(-0.8, 0.8), 0.3, R(-0.8, 0.8) })), R(12, 20), 2, { 0, 0, 0 }, R, 0.3)
      tube(B, sp2, { rr[max(2, #pts - 1)] * 0.6, 0.6, 0.2 }, 3, stem, 0.4, 0.6)
      tips[#tips + 1] = { sp2[#sp2], sdEnd }
    end
  end
  local cpt = tier == "hero" and 6 or 4
  for _, tp in ipairs(tips) do
    for k = 1, cpt do
      local o = add(tp[1], { R(-9, 9), R(-6, 6), R(-9, 9) })
      local out = norm(add(norm(sub(o, crownC)), { R(-0.5, 0.5), R(0, 0.8), R(-0.5, 0.5) }))
      local s = R(17, 25)
      local col = R() < 0.18 and dry or lerp(leaf, leaf2, R())
      card(B, o, out, norm(add(tp[2], { 0, 0.6, 0 })), s, s, (k % 3 == 0) and CELL.broad or CELL.oak, crown, col, 0.3)
    end
  end
  for k = 1, (tier == "hero" and 26 or 14) do -- the inner fill (occlusion darkens it): no see-through hollow mound
    local a, y = R(0, 2 * pi), R(-0.4, 0.7)
    local rr = R(0.2, 0.7)
    local p = add(crownC, { cos(a) * 46 * rr, y * 24, sin(a) * 46 * rr })
    local s = R(22, 30)
    card(B, p, norm(add(sub(p, crownC), { 0, 18, 0 })), { 0, 1, 0 }, s, s, CELL.broad, crown, lerp(leaf, leaf2, R()), 0.3)
  end
end

-- ==== meshes (cached by id) ===============================================================================================
local FMT = { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
M.cache = {}
-- cpres1 (CPLUS-RES-1): the BARE TRUNK - a dead trunk with no limbs: a weathered, slightly leaning column with a split / snapped
-- top and surface roots (normalised ~100 u tall like the others; drawn at the piece's height). Bark only (no leaf cards).
local function growSnag(B, tier, R)
  local H = 100
  local far = tier == "far"
  local bark = { 0.46, 0.41, 0.36 }
  local sides = far and 5 or (tier == "hero" and 10 or 7)
  local pts, rr = {}, {}
  local nseg = far and 3 or 7
  local tw, lean = R(0, 2 * pi), R(4, 9)
  local top = R(0.82, 0.98)
  for i = 0, nseg do
    local t = i / nseg
    pts[#pts + 1] = { sin(tw) * lean * t * t + sin(t * 3.1 + tw) * 1.2 * t, -2 + t * H * top, cos(tw) * lean * t * t + cos(t * 2.7 + tw) * 1.0 * t }
    rr[#rr + 1] = 6.4 * (1 - 0.38 * t) + (i == 0 and 2.4 or 0)
  end
  tube(B, pts, rr, sides, bark, 0, 0.03, (not far) and function(a, t) return 1 + 0.08 * sin(a * 5 + t * 11) + (t < 0.1 and 0.3 * max(0, sin(a * 4)) or 0) end or nil)
  if not far then
    -- the snapped top: two short splinters
    local tp = pts[#pts]
    for k = 1, 2 do
      local a = tw + k * pi + R(-0.5, 0.5)
      local d = norm({ cos(a) * 0.25, 1, sin(a) * 0.25 })
      tube(B, { tp, add(tp, mul(d, R(6, 11))) }, { 2.2, 0.3 }, 4, bark, 0.03, 0.08)
    end
    for k = 1, 4 do -- surface roots
      local a = k / 4 * 2 * pi + R(-0.3, 0.3)
      local rp = limbPath({ cos(a) * 4, 1.5, sin(a) * 4 }, { cos(a), -0.2, sin(a) }, R(10, 15), 3, { 0, -0.4, 0 }, R, 0.15)
      tube(B, rp, { 2.6, 1.6, 0.9, 0.2 }, 5, bark, 0, 0)
    end
  end
end
M.OWN = { palm = growPalm, dead = growDead, scrub = growScrub, snag = growSnag } -- cpres1: + snag

function M.available()
  return M.ON and love and love.graphics and love.graphics.newMesh and CF().available() and true or false
end

-- the builder data of an own species (no GPU): { v, i, ymax } or nil
function M.build(sp, tier, var, light)
  local g = M.OWN[sp]
  if not g then return nil end
  local B = newB()
  local R = rng(hash(sp .. "_" .. tier .. "_" .. var .. (light and "L" or "")) + 17)
  g(B, tier, R, light)
  if #B.v == 0 then return nil end
  return B
end

-- vertex count of a species / tier (headless; tests and budgets): CpcFoliage.count for its species, the own growers here
function M.count(sp, tier, var)
  var = var or "a"
  if M.OWN[sp] then local B = M.build(sp, tier, var); return B and { n = #B.v, tris = #B.i / 3, ymax = B.ymax } or nil end
  local ok, c = pcall(function() return CF().count(("fol5_%s_%s_%s"):format(sp, tier, var)) end)
  return ok and c or nil
end

-- a drawable for (species, tier, variant): { mesh, n, ymax } | false (failed) | nil (not built: over budget)
function M.meshFor(sp, tier, var, light, budgetOk)
  local key = sp .. "_" .. tier .. "_" .. var .. (light and "L" or "")
  local hit = M.cache[key]
  if hit ~= nil then return hit end
  if not budgetOk then return nil end
  M.cache[key] = false
  if not M.available() then return false end
  local t0 = love.timer.getTime()
  local ok, res = pcall(function()
    local atlas = CF().textures()
    if not atlas then return nil end
    if M.OWN[sp] then
      local B = M.build(sp, tier, var, light)
      if not B then return nil end
      local mesh = love.graphics.newMesh(FMT, B.v, "triangles", "static")
      mesh:setVertexMap(B.i)
      mesh:setTexture(atlas)
      return { mesh = mesh, n = #B.v, ymax = B.ymax }
    end
    local m = CF().mesh(("fol5_%s_%s_%s"):format(sp, tier, var))
    if not (m and m.mesh) then return nil end
    local ymax = 0
    for i = 1, m.n, 3 do local _, y = m.mesh:getVertex(i); if y and y > ymax then ymax = y end end
    return { mesh = m.mesh, n = m.n, ymax = ymax }
  end)
  local ms = (love.timer.getTime() - t0) * 1000
  M.stats.buildMs = M.stats.buildMs + ms
  M.frameBuild = (M.frameBuild or 0) + ms
  if not ok then M.stats.err = "build " .. key .. ": " .. tostring(res); return false end
  if not res or res.ymax <= 0 then return false end
  M.cache[key] = res
  M.stats.built = M.stats.built + 1
  return res
end

-- ==== cptrees3: CAMERA-OCCLUSION FADE (like legends/CanopyFade for the disc trees, done in the foliage shader) ===============
-- Two screen-door cuts (4x4 ordered dither, no blending), both zero in the shadow pass (the dappled shade stays whole):
--   * NEAR CUT: leaf pixels nearer the eye than CF_NEAR[1] x the eye-to-Wes distance go, thinning in up to CF_NEAR[2] x
--     (a crown between the high camera and the walk never fills the view - TREES-2 run a1, lq15_grove);
--   * WES CUT: inside an ellipse round Wes's screen silhouette and IN FRONT of him (window depth): leaves lose up to
--     CF_LEVEL of their pixels, bark CF_BARK (thinned, never gone) - a tree hiding Wes shows him.
M.CF_ON = true
M.CF_NEAR = { 0.6, 0.92 } -- (run t2 sweep: 0.5..1.05 near-identical in the forest rooms; the bubble below does the forest work)
M.CF_LEVEL = 0.72
M.CF_BARK = 0.45
M.FAST = true -- cptrees3: per-frame caches in drawActor (preset check, jittered viewProj, light / look uniforms only on a change)
M._look = setmetatable({}, { __mode = "k" })
M.CANOPY_ROOMS = true -- cptrees3: the LEGENDS forest rooms (ground.canopyFade) convert too (the fade above replaces CanopyFade's)
M.CF_DECL = [[
uniform vec4 cfA; uniform vec3 cfW; uniform vec2 cfR; uniform vec3 cfB; // cptrees3: (leaf, bark level, near r0, r1), Wes px + depth, radii, bubble (rx, ry, level)
float cfB2(vec2 a) { a = floor(a); return fract(dot(a, vec2(0.5, a.y * 0.75))); }
bool cfCut(vec2 sc, bool bark) {
  float lvl = 0.0;
  if (cfA.w > 0.0) { lvl = (bark ? 0.85 : 1.0) * (1.0 - clamp((length(eye - vW) - cfA.z) / max(cfA.w - cfA.z, 1.0), 0.0, 1.0)); }
  float el = bark ? cfA.y : cfA.x;
  if (el > 0.0 && gl_FragCoord.z < cfW.z) {
    vec2 d = (sc - cfW.xy) / max(cfR, vec2(1.0)); float e = dot(d, d);
    lvl = max(lvl, el * clamp((2.25 - e) / 1.25, 0.0, 1.0));
    if (cfB.z > 0.0) { vec2 q = (sc - cfW.xy) / max(cfB.xy, vec2(1.0)); lvl = max(lvl, (bark ? 0.8 : 1.0) * cfB.z * clamp((1.0 - dot(q, q)) / 0.6, 0.0, 1.0)); } // (limbs crossing over Wes thin too, a little less)
  }
  if (lvl <= 0.0) { return false; }
  float b = cfB2(0.5 * sc) * 0.25 + cfB2(sc);
  return b < lvl;
}
]]
local CF_ZERO = { 0, 0, 0, 0 }
local function eyeOfView(v) -- (the eye of a row-major view: rotation + translation; same as eyeOf below)
  return { -(v[1] * v[4] + v[5] * v[8] + v[9] * v[12]), -(v[2] * v[4] + v[6] * v[8] + v[10] * v[12]), -(v[3] * v[4] + v[7] * v[8] + v[11] * v[12]) }
end
-- the cut's uniforms for this frame: cfA, cfW, cfR (zeros = off). f = the field, vp / view = the frame's matrices, W / H = target px
-- 4th result: the forest BUBBLE (ground.canopyFade rooms: tall disc pines all round the walk) - leaf pixels in front of Wes within
-- CF_BUBBLE x the target height of him thin by up to CF_BUBBLE_LEVEL (full inside 40 % of the radius); { 0, 0, 0 } elsewhere
M.CF_BUBBLE = 0.4        -- (run t3 sweep 0.26/0.8 .. 0.44/0.92: the wider one reads the walk best)
M.CF_BUBBLE_LEVEL = 0.9
local CF_NOB = { 0, 0, 0 }
function M.cfFor(f, vp, view, W, H, shadow)
  if shadow or not M.CF_ON then return CF_ZERO, { 0, 0, 0 }, { 1, 1 }, CF_NOB end
  local p = f and f.player
  if not (p and p.x and type(vp) == "table" and type(view) == "table") then return CF_ZERO, { 0, 0, 0 }, { 1, 1 }, CF_NOB end
  local gr = f.rec and f.rec.plusRoom and f.rec.plusRoom.ground
  local bub = CF_NOB
  if gr and gr.canopyFade and H then local r = H * M.CF_BUBBLE; bub = { r, r, M.CF_BUBBLE_LEVEL } end
  local CFd = require("src.colosseum.plus.legends.CanopyFade")
  local wes, rad = CFd.silhouette(vp, { x = p.x, y = p.y or 0, z = p.z }, W, H)
  local e = eyeOfView(view)
  local dw = sqrt((e[1] - p.x) ^ 2 + (e[2] - (p.y or 0) - 17) ^ 2 + (e[3] - p.z) ^ 2)
  local a = { wes and M.CF_LEVEL or 0, wes and M.CF_BARK or 0, dw * M.CF_NEAR[1], dw * M.CF_NEAR[2] }
  return a, wes or { 0, 0, 0 }, rad or { 1, 1 }, wes and bub or CF_NOB
end

-- ==== the shader: CpcFoliage's source + linear fog + the next-gen targets ==================================================
M.shaders = {}
function M.source(mrt)
  local src = CF().SRC
  local n
  src, n = src:gsub("float f = 1%.0 %- exp%(%-fogDen %* length%(eye %- vW%)%);",
    "float f = fogLin.z > 0.5 ? clamp((length(eye - vW) - fogLin.x) / max(fogLin.y - fogLin.x, 0.001), 0.0, 1.0) : 1.0 - exp(-fogDen * length(eye - vW));", 1)
  if n ~= 1 then return nil, "no fog line" end
  src, n = src:gsub("uniform float trans; uniform float clipY;", "uniform float trans; uniform float clipY; uniform vec3 fogLin; uniform mat4 viewM; uniform float bright; uniform vec3 leafTint; uniform float leafSat;", 1)
  if n ~= 1 then return nil, "no pixel uniforms" end
  -- cptrees2: per-species leaf tint / saturation (bark untouched)
  src, n = src:gsub("vec3 base = t%.rgb %* vC%.rgb;", "vec3 base = t.rgb * vC.rgb; if (vBark < 0.5) { base *= leafTint; base = mix(vec3(dot(base, vec3(0.299, 0.587, 0.114))), base, leafSat); }", 1)
  if n ~= 1 then return nil, "no base colour" end
  src, n = src:gsub("vec3 col = base %* %(amb %+ sunCol %* wrap %+ pl%);", "vec3 col = base * (amb + sunCol * wrap + pl) * bright;", 1)
  if n ~= 1 then return nil, "no light sum" end
  -- cptrees3: the camera-occlusion screen door (M.CF_DECL) right after the alpha cut
  src, n = src:gsub("vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 sc%) {", function(s) return M.CF_DECL .. s end, 1)
  if n ~= 1 then return nil, "no effect() (cf)" end
  src, n = src:gsub("if %(t%.a < 0%.42%) discard;", function(s) return s .. "\n  if (cfCut(sc, vBark > 0.5)) discard;" end, 1)
  if n ~= 1 then return nil, "no alpha cut (cf)" end
  if not mrt then return src end
  src, n = src:gsub("vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 sc%) {", "vec4 baseFx(vec4 colour, Image tex, vec2 uv, vec2 sc) {", 1)
  if n ~= 1 then return nil, "no effect()" end
  local outs = { "    love_Canvases[1] = vec4(nv.xy * 0.5 + 0.5, 0.0, 1.0);" }
  for k, w in ipairs(mrt) do outs[#outs + 1] = ("    love_Canvases[%d] = %s;"):format(k + 1, w == "v" and "vec4(0.0)" or "vec4(1.0)") end
  local entry = "uniform Image MainTex;\nvoid effect() {\n    vec4 c = baseFx(VaryingColor, MainTex, VaryingTexCoord.xy, love_PixelCoord);\n" ..
    "    vec3 nw = normalize(vN); if (dot(nw, eye - vW) < 0.0) nw = -nw;\n    vec3 nv = normalize((viewM * vec4(nw, 0.0)).xyz);\n" ..
    "    love_Canvases[0] = c;\n" .. table.concat(outs, "\n") .. "\n}\n"
  -- the entry goes inside the PIXEL block (before its #endif: the last one in the source)
  local last
  local from = 1
  while true do local s = src:find("#endif", from, true); if not s then break end; last = s; from = s + 1 end
  if not last then return nil, "no #endif" end
  return src:sub(1, last - 1) .. entry .. src:sub(last)
end
function M.shader(kind) -- "plain" | "g" | "gv" | "ga" | "gva"
  local s = M.shaders[kind]
  if s ~= nil then return s or nil end
  M.shaders[kind] = false
  local mrt = nil
  if kind ~= "plain" then mrt = {}; for ch in kind:sub(2):gmatch(".") do mrt[#mrt + 1] = ch end end
  local src, why = M.source(mrt)
  if not src then M.stats.err = "shader " .. kind .. ": " .. tostring(why); return nil end
  local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(src))
  if not ok then M.stats.err = "shader " .. kind .. ": " .. tostring(sh); print("cptrees1 foliage shader " .. kind .. ": " .. tostring(sh)); return nil end
  M.shaders[kind] = sh
  return sh
end

-- ==== LOD plan ==============================================================================================================
M.live = setmetatable({}, { __mode = "k" })
function M.isLow()
  if M.FORCE_LOW ~= nil then return M.FORCE_LOW end
  local low = false
  pcall(function()
    local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
    local e = Gfx and Gfx.eff and Gfx.eff()
    local caps = Gfx and Gfx.caps and Gfx.caps()
    low = (e and e.preset == "low") or (caps and caps.phone) or false
  end)
  return low and true or false
end
-- the tier per live tree, from the distance to its field's camera target (nearest heroes first, capped)
function M.plan(now)
  M.lastPlan = now
  M.stats.plans = M.stats.plans + 1
  local low = M.isLow()
  local RR = low and M.R_LOW or M.R
  local heroC, midC = {}, {}
  local gone = {}
  for a, st in pairs(M.live) do if st.room and st.f and st.f.rec ~= st.room then gone[#gone + 1] = a end end
  for _, a in ipairs(gone) do M.live[a] = nil end -- (an earlier room's trees)
  for a, st in pairs(M.live) do
    local f = st.f
    local c = f and (f.camTarget or (f.player and { f.player.x, f.player.y, f.player.z }))
    local d2 = c and a.x and ((a.x - c[1]) ^ 2 + (a.z - c[3]) ^ 2) or 1e12
    st.d2 = d2
    local small = M.SMALL[st.sp]
    local k = (st.tier == "hero" or st.tier == "mid") and M.HYST or 1
    local rh, rm = small and RR.heroSmall or RR.hero, small and RR.midSmall or RR.mid
    if d2 < (rh * k) ^ 2 then heroC[#heroC + 1] = a
    elseif d2 < (rm * (st.tier ~= "far" and M.HYST or 1)) ^ 2 then midC[#midC + 1] = a
    else st.tier = "far" end
  end
  table.sort(heroC, function(p, q) return M.live[p].d2 < M.live[q].d2 end)
  local hmax = RR.heroMax or 6
  for i, a in ipairs(heroC) do
    if i <= hmax then M.live[a].tier = "hero" else midC[#midC + 1] = a end
  end
  if RR.midMax then table.sort(midC, function(p, q) return M.live[p].d2 < M.live[q].d2 end) end
  for i, a in ipairs(midC) do M.live[a].tier = (RR.midMax and i > RR.midMax) and "far" or "mid" end
end

-- ==== attach (PiecesField.place / RoadDecor.place) =========================================================================
local function boxHeight(m)
  local info = m and m.piece and m.piece.info
  local b0 = info and info.bmin or (m and m.rec and m.rec.bmin)
  local b1 = info and info.bmax or (m and m.rec and m.rec.bmax)
  if type(b0) == "table" and type(b1) == "table" and b1[2] and b0[2] then return b1[2] - b0[2] end
  local box = info and info.box
  if type(box) == "table" and #box == 6 then return box[5] - box[2] end
  return nil
end
M.boxHeight = boxHeight
-- f = the field, a = the actor, ref = the piece id, id = a stable instance key (variety)
function M.attach(f, a, ref, id)
  if type(a) == "table" and require("src.colosseum.plus.under.UnderFx1").attach(f, a, ref, id) then return true end -- under1: sea plants sway (plus/under/UnderFx1)
  if not M.ON or type(a) ~= "table" then return false end
  local spec = M.SPECIES[tostring(ref)]
  local disc = false
  if not spec and M.DISC_REF and not a.roadDecor then -- cptrees2: a disc tree a C+ room places
    local g = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.ground
    -- (a LEGENDS forest room - ground.canopyFade - keeps the disc trees: legends/CanopyFade thins them where they hide Wes;
    -- a leaf-card crown there would cover the high camera's view - run a1, lq15_grove)
    if M.CANOPY_ROOMS or not (g and g.canopyFade) then spec = M.DISC_SPECIES[tostring(ref)]; disc = spec ~= nil end -- cptrees3: M.CANOPY_ROOMS (the shader's occlusion fade)
  end
  if not spec and M.MARKS[tostring(ref)] then -- cptrees2: a felling ribbon fits its leaf-card tree's trunk
    a.cpMark = M.MARKS[tostring(ref)]
    rawset(a, "draw", M.drawMark)
    return true
  end
  if not spec then return false end
  local h = boxHeight(a.m)
  if not h or h < spec.h * 0.4 or h > spec.h * 2.6 then h = spec.h end -- (a stray box: the species' own height)
  local hs = hash(tostring(id or "") .. ref .. tostring(a.x) .. tostring(a.z))
  a.cpTree = { ref = ref, sp = spec.sp, light = spec.light, f = f, h = h * (0.9 + (hs % 1000) / 1000 * 0.24), var = M.VARIANTS[1 + hs % #M.VARIANTS],
    phase = (hs % 6283) / 1000, tier = "far", room = f and f.rec }
  if disc then -- cptrees2: a disc tree keeps its footprint: the crown's x / z fitted to the piece's box (no wider than it was)
    local info = a.m and a.m.piece and a.m.piece.info
    local b0, b1 = info and info.bmin, info and info.bmax
    local half = (type(b0) == "table" and type(b1) == "table" and b1[1] and b0[1]) and max(b1[1] - b0[1], b1[3] - b0[3]) * 0.5 or nil
    local crown = (M.CROWN[spec.sp] or 40) * a.cpTree.h / 100
    a.cpTree.wk = half and max(0.5, min(1, half / max(1, crown))) or 1
  end
  a.noMerge = true
  rawset(a, "draw", M.drawActor)
  M.live[a] = a.cpTree
  M.stats.attached = M.stats.attached + 1
  return true
end
function M.detach(a)
  if type(a) ~= "table" or not a.cpTree then return end
  M.live[a] = nil
  a.cpTree = nil
  rawset(a, "draw", nil)
end

-- ==== draw ==================================================================================================================
local function mul4(a, b)
  local r = {}
  for i = 0, 3 do for j = 1, 4 do
    r[i * 4 + j] = a[i * 4 + 1] * b[j] + a[i * 4 + 2] * b[4 + j] + a[i * 4 + 3] * b[8 + j] + a[i * 4 + 4] * b[12 + j]
  end end
  return r
end
M.mul4 = mul4
local function eyeOf(v)
  return { -(v[1] * v[4] + v[5] * v[8] + v[9] * v[12]), -(v[2] * v[4] + v[6] * v[8] + v[10] * v[12]), -(v[3] * v[4] + v[7] * v[8] + v[11] * v[12]) }
end
M.eyeOf = eyeOf
local function sendMat(s, k, m) pcall(s.send, s, k, "row", { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } }) end
local function send(s, k, ...) pcall(s.send, s, k, ...) end
M.DEF = { sunDir = norm({ 0.35, -0.82, 0.3 }), sunCol = { 0.95, 0.92, 0.84 }, ambTop = { 0.46, 0.5, 0.56 }, ambBot = { 0.26, 0.24, 0.21 } }
M.BRIGHT = 1.0
local sentKey = setmetatable({}, { __mode = "k" })

-- the frame's light: next-gen key light when there is one, else the model's light set, else a plain day
local function lightOf(a, st)
  local fr = st
  local dir, col
  if fr and fr.keyWorld then local k = fr.keyWorld; dir = norm({ -k[1], -k[2], -k[3] }); col = fr.keyCol end
  local L = a.m and a.m.rec and a.m.rec.lights
  local amb = L and L.amb
  if not dir and L and L.inf and L.inf[1] then local d = L.inf[1]; dir = norm({ d[1], d[2], d[3] }); col = { d[4], d[5], d[6] } end
  dir = dir or M.DEF.sunDir
  col = col or M.DEF.sunCol
  local at, ab
  if amb then at = { amb[1] * 1.05 + 0.04, amb[2] * 1.05 + 0.05, amb[3] * 1.05 + 0.06 }; ab = { amb[1] * 0.6, amb[2] * 0.58, amb[3] * 0.55 }
  else
    local k = (col[1] + col[2] + col[3]) / 3 / 0.9
    at = { M.DEF.ambTop[1] * k, M.DEF.ambTop[2] * k, M.DEF.ambTop[3] * k }; ab = { M.DEF.ambBot[1] * k, M.DEF.ambBot[2] * k, M.DEF.ambBot[3] * k }
  end
  -- cptrees2 NIGHT: the room's night (lights/NightLights: the road / outdoor-area clock) - the road's night prop set as the other
  -- pieces get it, else the day light dimmed like the characters (NightLights.CHAR_DIM by the night factor)
  local NL = package.loaded["src.colosseum.plus.lights.NightLights"]
  local cur = NL and NL.cur
  if cur and a.cpTree and cur.f == a.cpTree.f and (cur.k or 0) > 0.001 then
    local set = cur.propSetO or cur.propSet
    if set and set.inf and set.inf[1] then
      local l = set.inf[1]
      dir = norm({ l[1], l[2], l[3] }); col = { l[4], l[5], l[6] }
      local am = set.amb
      if am then at = { am[1] * 1.05 + 0.02, am[2] * 1.05 + 0.025, am[3] * 1.05 + 0.04 }; ab = { am[1] * 0.6, am[2] * 0.58, am[3] * 0.6 } end
    else
      local d, k = NL.CHAR_DIM or { 0.4, 0.45, 0.62 }, cur.k
      local m1, m2, m3 = 1 + (d[1] - 1) * k, 1 + (d[2] - 1) * k, 1 + (d[3] - 1) * k
      col = { col[1] * m1, col[2] * m2, col[3] * m3 }; at = { at[1] * m1, at[2] * m2, at[3] * m3 }; ab = { ab[1] * m1, ab[2] * m2, ab[3] * m3 }
    end
  end
  return dir, col, at, ab
end
M.lightOf = lightOf -- cptrees2 (tests)
-- cptrees2: the night's lamp lights near a tree (NightLights' selected point lights, up to 4 within reach) -> pp, pc | nil
local ZP, ZC = { { 0, -9999, 0 }, { 0, -9999, 0 }, { 0, -9999, 0 }, { 0, -9999, 0 } }, { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
M.LAMP_REACH = 260
function M.lampsNear(a)
  local NL = package.loaded["src.colosseum.plus.lights.NightLights"]
  local cur = NL and NL.cur
  if not (cur and a.cpTree and cur.f == a.cpTree.f and cur.pts and #cur.pts > 0 and (cur.k or 0) > 0.001) then return nil end
  local pp, pc, n = nil, nil, 0
  local R2 = M.LAMP_REACH * M.LAMP_REACH
  for _, p in ipairs(cur.pts) do
    if n < 4 and p[1] and (p[1] - a.x) ^ 2 + (p[3] - a.z) ^ 2 < R2 then
      if not pp then pp, pc = { ZP[1], ZP[2], ZP[3], ZP[4] }, { ZC[1], ZC[2], ZC[3], ZC[4] } end
      n = n + 1
      pp[n] = { p[1], p[2], p[3] }; pc[n] = { p[4] * 1.6, p[5] * 1.6, p[6] * 1.6 }
    end
  end
  return pp, pc
end

-- cptrees2: a felling ribbon (outbuild3.mark_*) drawn with its x / z fitted to its tree's leaf-card trunk at the band's height
local function hostOf(a)
  local h = a.cpMarkHost
  if h and M.live[h] then return h end
  a.cpMarkHost = nil
  local best, bd
  for t in pairs(M.live) do
    local d = (t.x - a.x) ^ 2 + (t.z - a.z) ^ 2
    if d < 4 and (not bd or d < bd) then best, bd = t, d end
  end
  a.cpMarkHost = best
  return best
end
M.TRUNK = { oak = { r = 4.6, top = 33, taper = 0.35 }, pine = { r = 3.4, top = 102, taper = 0.92, add = 0.12 }, snowpine = { r = 3.4, top = 102, taper = 0.92, add = 0.12 } }
-- the band's x / z scale for its host tree (1 = unchanged)
function M.markScale(a, host)
  local st = host and host.cpTree
  local T = st and M.TRUNK[st.sp]
  local mk = a.cpMark
  if not (T and mk) then return 1 end
  local fm
  for _, tier in ipairs({ "mid", "hero", "far" }) do local c = M.cache[st.sp .. "_" .. tier .. "_" .. st.var .. (st.light and "L" or "")]; if c then fm = c; break end end
  local ymax = fm and fm.ymax or (st.sp == "oak" and 96 or 104)
  local s = st.h / ymax
  local yl = mk.y / max(1e-3, s)
  local t = min(1, max(0, yl / T.top))
  local rw = (T.r * (1 - T.taper * t) + (T.add or 0)) * s
  return max(0.35, min(2.5, (rw * 1.1 + 0.12) / mk.r))
end
function M.drawMark(a, vp, view, opts)
  local A = require("src.colosseum.field.FieldActor")
  local host = M.ON and hostOf(a)
  if not host then return A.draw(a, vp, view, opts) end
  local k = M.markScale(a, host)
  if abs(k - 1) < 0.02 then return A.draw(a, vp, view, opts) end
  local own = rawget(a, "world")
  local base = own or getmetatable(a) and getmetatable(a).__index and getmetatable(a).__index.world
  if type(base) ~= "function" then return A.draw(a, vp, view, opts) end
  rawset(a, "world", function(self)
    local W = base(self)
    return { W[1] * k, W[2], W[3] * k, W[4], W[5] * k, W[6], W[7] * k, W[8], W[9] * k, W[10], W[11] * k, W[12], W[13], W[14], W[15], W[16] }
  end)
  local ok, r = pcall(A.draw, a, vp, view, opts)
  rawset(a, "world", own)
  if not ok then error(r, 0) end
  return r
end

function M.drawActor(a, vp, view, opts)
  local st = a.cpTree
  local A = require("src.colosseum.field.FieldActor")
  if not (st and M.ON) then return A.draw(a, vp, view, opts) end
  local now = love.timer.getTime()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local fr = Gfx and Gfx.frame
  local fno = Gfx and Gfx.frameNo or floor(now * 240)
  if M.frameNo ~= fno then M.frameNo = fno; M.frameBuild = 0 end
  if not M.lastPlan or now - M.lastPlan > M.PLAN_EVERY or now < M.lastPlan then M.plan(now) end
  local shadow = fr and fr.inShadow
  local tier = st.tier or "far"
  if shadow and tier == "far" then return 0 end -- (an impostor casts nothing: its cluster cards would cast squares; far trees sit past the cascades)
  if shadow and tier == "hero" then tier = "mid" end -- the shadow map: a hero casts its mid tier (a mid stays mid: the far cluster cards' quads would cast square shadows)
  local low
  if M.FAST then -- cptrees3: the preset check once per frame (pcall + Gfx.eff per tree before)
    if M._lowF ~= fno then M._lowF = fno; M._low = M.isLow() end
    low = M._low
  else low = M.isLow() end
  local budget = (M.frameBuild or 0) < (low and M.BUILD_MS_LOW or M.BUILD_MS)
  local fm = M.meshFor(st.sp, tier, st.var, st.light, budget)
  if not fm and tier ~= "far" then fm = M.meshFor(st.sp, tier == "hero" and "mid" or "far", st.var, st.light, budget) end
  if not fm and tier == "hero" then fm = M.meshFor(st.sp, "far", st.var, st.light, budget) end
  if not fm then M.stats.fallback = M.stats.fallback + 1; return A.draw(a, vp, view, opts) end
  local s = st.h / fm.ymax
  -- model = T * Ry(facing) * sway shear * S
  local r = math.rad(a.facing or 0)
  local c, sn = cos(r), sin(r)
  local wamp = (st.sp == "palm" and 0.022 or (st.sp == "scrub" and 0.0 or 0.012))
  local sx = sin(now * 0.55 + st.phase) * wamp + sin(now * 1.3 + st.phase * 2) * wamp * 0.35
  local sz = cos(now * 0.47 + st.phase * 1.7) * wamp * 0.6
  local model = { c * s, sx * s, sn * s, a.x, 0, s, 0, a.y or 0, -sn * s, sz * s, c * s, a.z, 0, 0, 0, 1 }
  local wfn = rawget(a, "world") -- cptrees2: an actor's own world (the outpost's felling nodes shrink / shake as they are worked)
  if type(wfn) == "function" then
    local okW, W = pcall(wfn, a)
    if okW and type(W) == "table" and W[16] then model = mul4(W, { s, sx * s, 0, 0, 0, s, 0, 0, 0, sz * s, s, 0, 0, 0, 0, 1 }) end
  end
  local wk = st.wk -- cptrees2: a disc tree's footprint fit (x / z)
  if wk and wk ~= 1 then model[1], model[5], model[9], model[3], model[7], model[11] = model[1] * wk, model[5] * wk, model[9] * wk, model[3] * wk, model[7] * wk, model[11] * wk end
  -- cull (main pass): the trunk's middle against the frustum with a generous radius
  if not (opts and opts.noCull) then
    local cy = (a.y or 0) + st.h * 0.5
    local px, py, pw = vp[1] * a.x + vp[2] * cy + vp[3] * a.z + vp[4], vp[5] * a.x + vp[6] * cy + vp[7] * a.z + vp[8], vp[13] * a.x + vp[14] * cy + vp[15] * a.z + vp[16]
    local rad = st.h * 0.9 + 8
    local k = rad * 2.6
    if pw < -rad or px - k > pw or px + k < -pw or py - k > pw or py + k < -pw then M.stats.culled = M.stats.culled + 1; return 0 end
  end
  local g = love.graphics
  local kind = "plain"
  local mrtSet = nil
  if fr and not shadow and fr.ng and fr.normal and fr.scene then
    if fr.vel and fr.aux then kind = "gva"; mrtSet = { fr.scene, fr.normal, fr.vel, fr.aux, depthstencil = fr.depth }
    elseif fr.vel then kind = "gv"; mrtSet = { fr.scene, fr.normal, fr.vel, depthstencil = fr.depth }
    elseif fr.aux then kind = "ga"; mrtSet = { fr.scene, fr.normal, fr.aux, depthstencil = fr.depth }
    else kind = "g"; mrtSet = { fr.scene, fr.normal, depthstencil = fr.depth } end
  end
  local sh = M.shader(kind)
  if not sh and kind ~= "plain" then kind, mrtSet = "plain", nil; sh = M.shader("plain") end
  if not sh then M.stats.fallback = M.stats.fallback + 1; return A.draw(a, vp, view, opts) end
  local vpj
  if M.FAST and fr and fr.jitter and not shadow then -- cptrees3: one jittered viewProj per frame (a new table per tree re-sent every uniform per tree)
    if M._vpjV ~= vp or M._vpjJ ~= fr.jitter then M._vpjV, M._vpjJ, M._vpj = vp, fr.jitter, mul4(fr.jitter, vp) end
    vpj = M._vpj
  else vpj = (fr and fr.jitter and not shadow) and mul4(fr.jitter, vp) or vp end
  local lref = a.m and a.m.rec and a.m.rec.lights
  -- cptrees3 LAZY MRT: the frame's own model set (render/gfx/Gfx gfxperf3) - taken as a model draw takes it and left bound for the
  -- next model draw; no push("all") / pop (both resolve the lazy set). Before: 3-4 framebuffer switches per tree (push resolve,
  -- own set, pop, the next model's re-bind) - the phone cost of a dense tree room.
  local lazy = M.FAST and mrtSet and Gfx.LAZY_MRT and Gfx.mrtKeep and Gfx._mrtPending and fr._mrtSet and #fr._mrtSet == #mrtSet and fr._mrtSet[1] == fr.scene
  local saved
  local keep = false
  if lazy then -- (the set still bound since the last model draw, or the frame's scene canvas bound: else another pass's canvas - old path)
    if Gfx._mrtPending() == fr then keep = true
    else local c1 = g.getCanvas(); if c1 ~= fr.scene then lazy = false end end
  end
  local ok, e = pcall(function()
    if lazy then
      if keep then Gfx.mrtKeep(nil); M.stats.lazyKeep = (M.stats.lazyKeep or 0) + 1
      else g.setCanvas(fr._mrtSet); M.stats.lazyBind = (M.stats.lazyBind or 0) + 1 end
      local cr, cg, cb, ca = g.getColor()
      local bm, bam = g.getBlendMode()
      local dm, dwr = g.getDepthMode()
      saved = { g.getShader(), cr, cg, cb, ca, bm, bam, dm, dwr, g.getMeshCullMode() }
    else
      g.push("all")
    end
    if mrtSet and not lazy then g.setCanvas(mrtSet) end
    g.setShader(sh)
    g.setColor(1, 1, 1, 1)
    g.setBlendMode("alpha")
    g.setDepthMode("lequal", true)
    g.setMeshCullMode("none")
    local sk = sentKey[sh]
    if M.FAST and sk and sk.vp == vpj and sk.fno == fno and sk.a ~= lref then -- cptrees3: only the light changed (another piece's light set)
      sk.a = lref
      local dir, col, at, ab = lightOf(a, fr)
      send(sh, "sunDir", dir); send(sh, "sunCol", col); send(sh, "ambTop", at); send(sh, "ambBot", ab)
      M.stats.lightSends = (M.stats.lightSends or 0) + 1
    end
    if not sk or sk.vp ~= vpj or sk.fno ~= fno or sk.a ~= lref then
      M.stats.frameSends = (M.stats.frameSends or 0) + 1 -- cptrees3 (profiling)
      sentKey[sh] = { vp = vpj, fno = fno, a = lref }
      sendMat(sh, "viewProj", vpj)
      send(sh, "flipY", (opts and opts.flipY) or -1)
      local dir, col, at, ab = lightOf(a, fr)
      send(sh, "sunDir", dir); send(sh, "sunCol", col); send(sh, "ambTop", at); send(sh, "ambBot", ab)
      local eye = view and eyeOf(view) or { a.x, (a.y or 0) + 100, a.z + 200 }
      send(sh, "eye", eye)
      local fog = fr and fr.fogU
      if fog and not shadow then send(sh, "fogLin", { fog[1], fog[2], 1 }); send(sh, "fogCol", { fog[3], fog[4], fog[5] }) else send(sh, "fogLin", { 0, 1, 0 }); send(sh, "fogCol", { 0, 0, 0 }) end
      send(sh, "fogDen", 0)
      local pp, pc = {}, {}
      for i = 1, 4 do pp[i] = { 0, -9999, 0 }; pc[i] = { 0, 0, 0 } end
      send(sh, "pPos", unpack(pp)); send(sh, "pCol", unpack(pc))
      send(sh, "trans", CF().TRANS or 0.42); send(sh, "clipY", -1e9)
      local _, bark = CF().textures(); if bark then send(sh, "barkTex", bark) end
      send(sh, "flutter", low and 0.25 or 0.4)
      send(sh, "bright", M.BRIGHT)
      if view and kind ~= "plain" then sendMat(sh, "viewM", view) end
      send(sh, "time", now)
      do -- cptrees3: the camera-occlusion cut (zero in the shadow pass)
        local cvW, cvH
        if mrtSet and fr.scene.getDimensions then cvW, cvH = fr.scene:getDimensions()
        else local cv = g.getCanvas(); if type(cv) == "userdata" and cv.getDimensions then cvW, cvH = cv:getDimensions() else cvW, cvH = g.getDimensions() end end
        local ca, cw, cr, cb = M.cfFor(st.f, vp, view, cvW, cvH, shadow)
        send(sh, "cfA", ca); send(sh, "cfW", cw); send(sh, "cfR", cr); send(sh, "cfB", cb)
        if ca[1] > 0 or ca[4] > 0 then M.stats.cfSends = (M.stats.cfSends or 0) + 1 end
      end
    end
    sendMat(sh, "model", model)
    local lk = M.LOOK[st.sp] or M.LOOK_DEF -- cptrees2: per-species leaf look + the night's lamps near this tree
    if not M.FAST or M._look[sh] ~= lk then M._look[sh] = lk; send(sh, "leafTint", lk.tint); send(sh, "leafSat", lk.sat) end -- cptrees3: only on a change
    local lp, lc = nil, nil
    if not shadow then lp, lc = M.lampsNear(a) end
    if lp then send(sh, "pPos", unpack(lp)); send(sh, "pCol", unpack(lc)); M.lampDirty = sh; M.stats.lamps = (M.stats.lamps or 0) + 1
    elseif M.lampDirty == sh then send(sh, "pPos", unpack(ZP)); send(sh, "pCol", unpack(ZC)); M.lampDirty = nil end
    g.draw(fm.mesh)
    if not lazy then g.pop() end
  end)
  if lazy then -- cptrees3: the state back, the model set left bound (lazy) for the next model draw / the frame's resolve
    if saved then
      g.setShader(saved[1]); g.setColor(saved[2], saved[3], saved[4], saved[5]); g.setBlendMode(saved[6], saved[7])
      g.setDepthMode(saved[8], saved[9]); g.setMeshCullMode(saved[10])
    end
    if not Gfx.mrtKeep(fr) and fr._oneSet then g.setCanvas(fr._oneSet) end -- (no lazy hooks installed: the scene-only set back now)
  end
  if not ok then
    if not lazy then pcall(g.pop) end
    M.stats.err = "draw: " .. tostring(e)
    M.stats.fallback = M.stats.fallback + 1
    st.failed = true
    return A.draw(a, vp, view, opts)
  end
  M.stats.draws = M.stats.draws + 1
  M.stats[tier] = (M.stats[tier] or 0) + 1
  return 1
end

-- the trees of a field right now (harness / tests): { { a, sp, tier, d } }
function M.list()
  local out = {}
  for a, st in pairs(M.live) do out[#out + 1] = { a = a, sp = st.sp, tier = st.tier, d = st.d2 and sqrt(st.d2) or nil, h = st.h } end
  return out
end

return M
