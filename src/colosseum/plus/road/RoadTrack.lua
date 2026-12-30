-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 14: a RAILWAY laid along a road segment as ONE CONTINUOUS MESH (user: "the rail sections don't seem
-- to be attached" - R7's line was 128 u pieces stood on the land one by one: gaps on curves, steps on slopes).
--   segment.track = { pts = { { x, z }, ... } (road units, the line's centre, every few dozen u), level = <u over the road's
--     height at that z>, gaps = { { z0, z1 } } (no track: a tunnel), bare = { { z0, z1 } } (rails and sleepers only, no ballast
--     bed: a trestle's deck carries them), lower = { { z0, z1, dy } } (the level eased by dy there: a trestle deck's height),
--     bridges = { { z0, z1, bent = <u> } } (postgame15: a generated TIMBER TRESTLE - see below), profile = { { z0, z1, y0, y1 } }
--     (postgame16: the line's own grade there, not the road's), cuts = { { z0, z1 } } (postgame16: approach cuttings to a tunnel) }
-- The line runs LEVEL with the road (its height = the road centre's at that z + level): an EMBANKMENT where the land is lower
-- (the ballast bed's sloped sides run down to the land) and a CUTTING where it is higher (the sides run up to it). Ballast
-- bed, sleepers every SLEEPER u and two steel rails, built once per road visit on the main thread and drawn with the road's
-- water meshes (umbral/R13Road's tick puts it there). Pure geometry: M.verts is testable.
--
-- postgame15 (user, again: "the rail sections don't seem to be attached" - the DRY GULCH TRESTLE still read as five short spans
-- with gaps between them, and the embankment as a tall flat grey wall):
--   * BRIDGES: the trestle is part of the same mesh - the deck (two stringers, long sleepers, guard timbers, the rails) runs on
--     unbroken over the span at the line's own level, TIMBER BENTS every `bent` u stand down to the land under it (a cap, two
--     plumb and two battered posts, a sill, X-bracing, girts on the tall ones, longitudinal struts between bents), a cut-stone
--     ABUTMENT closes the embankment at each end exactly where the deck starts (rows inserted at the bridge's ends: flush).
--   * The EMBANKMENT's sides slope at 1 : M.BATTER down (or up) to the land - their foot found by sampling the land, so a tall
--     bank is wide, not a wall - in two bands: a gravel SHOULDER (the road's packed-gravel detail map) and an EARTH face wearing
--     the terrain's own sand map in the land's own colour at its foot (the slope fades into the sand). Lit by real normals.
--   Three parts (M.parts): `ballast` (textured: gravel), `earth` (textured: sand), `timber` (vertex colour: sleepers, rails,
--   the trestle). M.verts returns them concatenated (tests).

local M = {}
M.STEP = 16
M.SLEEPER = 8
M.TOP, M.FOOT = 11, 20         -- the bed's top half-width / its foot's (a flat-land minimum)
M.GAUGE = 5                    -- the rails at +-GAUGE
M.BED_H, M.SLEEPER_H, M.RAIL_H = 3.0, 3.6, 5.2
M.SHOULDER = 5                 -- postgame15: the gravel shoulder's width past the bed's top edge (it drops SHOULDER_DROP)
M.SHOULDER_DROP = 2.2
M.BATTER = 1.7                 -- postgame15: the earth face's run per unit of rise (a 1 : 1.7 slope)
M.MAXRUN = 90
M.BENT = 24                    -- postgame15: a trestle bent every BENT u (a bridge's own `bent` wins)
M.C = { bed = { 128, 119, 106 }, side = { 176, 148, 112 }, sleeper = { 92, 70, 50 }, rail = { 150, 152, 158 }, railSide = { 70, 72, 76 },
  shoulder = { 150, 136, 116 }, earth = { 190, 150, 108 }, timber = { 104, 80, 56 }, timberDark = { 78, 60, 42 }, stone = { 150, 128, 104 } }
M.stats = { builds = 0, tris = 0 }

local sqrt, floor, abs, max, min = math.sqrt, math.floor, math.abs, math.max, math.min
local function inSpans(list, z) for _, s in ipairs(list or {}) do if z >= s[1] and z <= s[2] then return s end end return nil end
local function hash(i, s) local h = math.sin(i * 12.9898 + s * 78.233) * 43758.5453; return h - floor(h) end

-- the line's point / unit tangent at arc position (sampled polyline)
local function sampler(pts)
  local acc = { 0 }
  for i = 2, #pts do acc[i] = acc[i - 1] + math.sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2) end
  local total = acc[#acc]
  return total, function(s)
    s = math.max(0, math.min(total, s))
    local i = 1
    while i < #pts - 1 and acc[i + 1] < s do i = i + 1 end
    local a, b = pts[i], pts[i + 1]
    local L = math.max(1e-6, acc[i + 1] - acc[i])
    local t = (s - acc[i]) / L
    -- cprail1 (user: "the rail lines rails arent connected properly"): a smooth curve THROUGH the points (Hermite, central
    -- tangents), not the straight pieces between them - the rails turned by up to 7.6 degrees at a point
    local function tan(j)
      local p, q = pts[math.max(1, j - 1)], pts[math.min(#pts, j + 1)]
      local d = math.max(1e-6, acc[math.min(#pts, j + 1)] - acc[math.max(1, j - 1)])
      return (q[1] - p[1]) / d * L, (q[2] - p[2]) / d * L
    end
    local ax, az = tan(i)
    local bx, bz = tan(i + 1)
    local t2, t3 = t * t, t * t * t
    local h0, h1, h2, h3 = 2 * t3 - 3 * t2 + 1, t3 - 2 * t2 + t, 3 * t2 - 2 * t3, t3 - t2
    local d0, d1, d2 = 6 * t2 - 6 * t, 3 * t2 - 4 * t + 1, 3 * t2 - 2 * t
    local tx, tz = d0 * (a[1] - b[1]) + d1 * ax + d2 * bx, d0 * (a[2] - b[2]) + d1 * az + d2 * bz
    local l = math.max(1e-6, math.sqrt(tx * tx + tz * tz))
    return h0 * a[1] + h1 * ax + h2 * b[1] + h3 * bx, h0 * a[2] + h1 * az + h2 * b[2] + h3 * bz, tx / l, tz / l
  end
end
M.sampler = sampler

-- cprail1: THE LINE'S OWN GRADE. The track used to copy the road's height (its every hump, up to 19 degrees of climb with a
-- corner of 8-15 degrees where each began) and climb onto whatever land stood higher: from Wes's eye the rails broke at each
-- crest. Now one smooth grade is fitted to the road and the land under the line (a smoothing spline over nodes every NODE u:
-- humps shorter than ~SMOOTH u are cut through and filled), it keeps the bridges' own `profile`, and the LAND is graded to it
-- (M.install wraps the segment's height: a level strip under the bed, banks easing out to the old land), so the drawn terrain,
-- the ground Wes walks on, the pieces seated on it and the rails are one surface at every level of detail.
M.NODE, M.SMOOTH = 16, 1900
M.LAND = 1.2                  -- the graded land under the line's level y stands this far over it (the bed's top: BED_H)
M.STRIP, M.BANK = 50, 2.4     -- half the level strip (the terrain's 32 u triangles stay flat under the bed); the banks' run per u of rise
local grades = setmetatable({}, { __mode = "k" })
local function nodes(tr)
  local P = tr.pts
  local total, at = sampler(P)
  local z0, z1 = P[1][2], P[#P][2]
  local n = math.max(4, math.ceil((z1 - z0) / M.NODE) + 1)
  local h = (z1 - z0) / (n - 1)
  -- the line's x at each node's z (the points run along z)
  local X, s = {}, 0
  local px, pz = at(0)
  for i = 1, n do
    local z = z0 + (i - 1) * h
    local x, zz, tx, tz = at(s)
    for _ = 1, 8 do if abs(zz - z) < 0.01 then break end; s = max(0, min(total, s + (z - zz) / max(0.2, tz))); x, zz, tx, tz = at(s) end
    X[i] = x
  end
  return n, h, z0, z1, X
end
-- the grade at every node: raw(x, z) = the height to follow, k(z) = how firmly (a big k holds it there). Pentadiagonal LDL'.
local function fit(n, h, z0, X, raw, k)
  local lam = (M.SMOOTH / (2 * math.pi * h)) ^ 4
  local a, b, c, r = {}, {}, {}, {}
  for i = 1, n do
    local z = z0 + (i - 1) * h
    local y, w = raw(X[i], z), k(z)
    a[i], b[i], c[i], r[i] = w, 0, 0, w * y
  end
  for i = 2, n - 1 do
    a[i - 1], a[i], a[i + 1] = a[i - 1] + lam, a[i] + 4 * lam, a[i + 1] + lam
    b[i - 1], b[i] = b[i - 1] - 2 * lam, b[i] - 2 * lam   -- b[i] couples i, i + 1; c[i] couples i, i + 2
    c[i - 1] = c[i - 1] + lam
  end
  local D, L1, L2, y = {}, {}, {}, {}
  for i = 1, n do
    local d = a[i]
    if i > 1 then d = d - L1[i - 1] ^ 2 * D[i - 1] end
    if i > 2 then d = d - L2[i - 2] ^ 2 * D[i - 2] end
    D[i] = d
    local e = b[i]
    if i > 1 then e = e - L1[i - 1] * L2[i - 1] * D[i - 1] end
    L1[i], L2[i] = e / d, c[i] / d
    y[i] = r[i] - (i > 1 and L1[i - 1] * y[i - 1] or 0) - (i > 2 and L2[i - 2] * y[i - 2] or 0)
  end
  local Y = {}
  for i = n, 1, -1 do Y[i] = y[i] / D[i] - (i < n and L1[i] * Y[i + 1] or 0) - (i < n - 1 and L2[i] * Y[i + 2] or 0) end
  return Y
end

-- a segment with a `track`: its grade (s.trackY(z), s.trackX(z)) and the land graded to it. Called once by Terrain.segment,
-- after everything else that shapes the land (also on the terrain worker: plain data in, no drawing).
function M.install(s, def, T)
  local tr = def.track
  if M.LEGACY or type(tr) ~= "table" or type(tr.pts) ~= "table" or #tr.pts < 4 or s.trackY then return false end
  local land0 = s.heightL
  local n, h, z0, z1, X = nodes(tr)
  local function held(z)
    for _, b in ipairs(tr.bridges or {}) do if z >= b[1] - 60 and z <= b[2] + 60 then
      for _, pf in ipairs(tr.profile or {}) do if z >= pf[1] and z <= pf[2] then return pf[3] + (pf[4] - pf[3]) * (z - pf[1]) / max(1, pf[2] - pf[1]) end end
    end end
  end
  local lastY
  local Y = fit(n, h, z0, X, function(x, z)
    local y = held(z)
    if not y then
      if inSpans(tr.gaps, z) and lastY then return lastY end -- (inside a tunnel: the mountain's height says nothing)
      y = (land0(s.roadX(z), z) + land0(x, z)) / 2 + (tr.level or 0)
    end
    lastY = y
    return y
  end, function(z) return held(z) and 400 or inSpans(tr.gaps, z) and 0.02 or 1 end)
  local function lerp(A, z)
    local q = (z - z0) / h
    if q <= 0 then return A[1] end
    if q >= n - 1 then return A[n] end
    local i = floor(q)
    return A[i + 1] + (A[i + 2] - A[i + 1]) * (q - i)
  end
  s.trackY = function(z) return lerp(Y, z) end
  s.trackX = function(z) return lerp(X, z) end
  local keep = (s.roadHalf or 56) + (T.FLAT_PAD or 0)
  local reach = 220
  -- how much of the grade holds at a road z: none over a bridge's span or in a tunnel's rock
  local function along(z)
    if z < z0 or z > z1 then return max(0, 1 - max(z0 - z, z - z1) / 160) end
    for _, b in ipairs(tr.bridges or {}) do if z > b[1] and z < b[2] then return 0 elseif z > b[1] - 40 and z < b[2] + 40 then return max(b[1] - z, z - b[2]) / 40 end end
    for _, g in ipairs(tr.gaps or {}) do if z > g[1] + 10 and z < g[2] - 10 then return 0 end end
    return 1
  end
  s.trackCuts = { 0, 0 } -- { deepest cut, highest fill } on the line, for the tests
  for i = 1, n do
    local z = z0 + (i - 1) * h
    if along(z) >= 1 then local d = land0(X[i], z) - Y[i]; s.trackCuts[1], s.trackCuts[2] = max(s.trackCuts[1], d), max(s.trackCuts[2], -d) end
  end
  function s.heightL(x, z)
    local y0 = land0(x, z)
    local dx = abs(x - lerp(X, z))
    if dx > reach then return y0 end
    local w = along(z)
    if w <= 0 then return y0 end
    local g = lerp(Y, z) + M.LAND
    local d = dx * h / sqrt(h * h + (lerp(X, z + h) - lerp(X, z)) ^ 2)
    local run = max(36, min(reach - M.STRIP - 10, abs(y0 - g) * M.BANK))
    local t = (d - M.STRIP) / run
    if t >= 1 then return y0 end
    if t > 0 then w = w * (1 - t * t * (3 - 2 * t)) end
    local rd = abs(x - s.roadX(z)) - keep -- the road and its shoulder stay as they were
    if rd < 36 then if rd <= 0 then return y0 end; w = w * rd / 36 end
    return y0 + (g - y0) * w
  end
  return true
end

-- the line's height at a road z of a segment it was installed on (the rails' heads stand RAIL_H over it)
function M.lineY(seg, tr, z) return seg.trackY and seg.trackY(z) or nil end

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function norm(a) local l = sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3]); if l < 1e-9 then return { 0, 1, 0 } end return { a[1] / l, a[2] / l, a[3] / l } end

-- the parts' vertices (12 numbers each, as road/RoadRibbon) for a Terrain.segment `seg` and its def's `track`
function M.parts(seg, tr)
  local fr = seg.frame
  local okTT, TT = pcall(require, "src.colosseum.plus.road.TerrainTex")
  local inv = 1 / ((okTT and TT.MEAN) or 0.86)
  local UB = (okTT and TT.UV_UNITS_K and TT.UV_UNITS_K[3]) or 128
  local UE = (okTT and TT.UV_UNITS_K and TT.UV_UNITS_K[1]) or 128
  if okTT then local F2 = require("src.colosseum.plus.polish.FloorTex2"); UB, UE = F2.units(TT, 3), F2.units(TT, 1) end -- cpfloor2: the pictures' own spans
  local P = { ballast = {}, earth = {}, timber = {} }
  -- one vertex: p = { wx, y, wz, u, v } (uv in the part's tile units), c colour, n normal
  local function put(list, p, c, n)
    local i = #list
    list[i + 1], list[i + 2], list[i + 3] = p[1], p[2], p[3]
    list[i + 4], list[i + 5] = p[4] or 0, p[5] or 0
    list[i + 6], list[i + 7], list[i + 8], list[i + 9] = min(255, c[1]), min(255, c[2]), min(255, c[3]), 255
    list[i + 10], list[i + 11], list[i + 12] = n[1], n[2], n[3]
  end
  -- a quad a b c d (any winding: cull is off); its normal faces `want` (a world vector) when given, else up; colours per corner
  local function quad(list, a, b, c2, d, col, want, cols)
    local n = norm(cross(sub(b, a), sub(d, a)))
    local w = want or { 0, 1, 0 }
    if n[1] * w[1] + n[2] * w[2] + n[3] * w[3] < 0 then n = { -n[1], -n[2], -n[3] } end
    local ca, cb, cc, cd = col, col, col, col
    if cols then ca, cb, cc, cd = cols[1], cols[2], cols[3], cols[4] end
    put(list, a, ca, n); put(list, b, cb, n); put(list, c2, cc, n); put(list, a, ca, n); put(list, c2, cc, n); put(list, d, cd, n)
  end
  local function shade(c, k) return { c[1] * k, c[2] * k, c[3] * k } end
  -- a timber / stone BOX between two centre points a -> b (world), half sizes hu (across, along `u`) and hw (along w = u x dir)
  local function box(a, b, hu, hw, col, uHint)
    local d = norm(sub(b, a))
    local u = uHint and norm(uHint) or nil
    if not u then
      local ref = abs(d[2]) > 0.9 and { 1, 0, 0 } or { 0, 1, 0 }
      u = norm(cross(d, ref))
    end
    -- make u perpendicular to d
    local du = d[1] * u[1] + d[2] * u[2] + d[3] * u[3]
    u = norm({ u[1] - d[1] * du, u[2] - d[2] * du, u[3] - d[3] * du })
    local w = norm(cross(u, d))
    local function C(p, su, sw) return { p[1] + u[1] * su * hu + w[1] * sw * hw, p[2] + u[2] * su * hu + w[2] * sw * hw, p[3] + u[3] * su * hu + w[3] * sw * hw } end
    local L = P.timber
    local faces = { { 1, 1, 1, -1, u }, { -1, 1, -1, -1, { -u[1], -u[2], -u[3] } }, { 1, 1, -1, 1, w }, { 1, -1, -1, -1, { -w[1], -w[2], -w[3] } } }
    for k, fc in ipairs(faces) do
      local c = shade(col, (k % 2 == 0) and 0.86 or 1.0)
      quad(L, C(a, fc[1], fc[2]), C(b, fc[1], fc[2]), C(b, fc[3], fc[4]), C(a, fc[3], fc[4]), c, fc[5])
    end
    quad(L, C(b, 1, 1), C(b, -1, 1), C(b, -1, -1), C(b, 1, -1), shade(col, 1.05), d)
    quad(L, C(a, 1, 1), C(a, -1, 1), C(a, -1, -1), C(a, 1, -1), shade(col, 0.8), { -d[1], -d[2], -d[3] })
  end
  local total, at = sampler(tr.pts)
  local bridges = tr.bridges or {}
  local function levelAt(z)
    for _, pf in ipairs(tr.profile or {}) do -- postgame16: a fixed grade over a stretch (the road fords a gulch the line bridges)
      if z >= pf[1] and z <= pf[2] then return pf[3] + (pf[4] - pf[3]) * (z - pf[1]) / math.max(1, pf[2] - pf[1]) end
    end
    local rx, rz = fr:toWorld(seg.roadX(z), z)
    local y = seg.height(rx, rz) + (tr.level or 0)
    for _, l in ipairs(tr.lower or {}) do
      local w = math.max(0, math.min(1, (z - (l[1] - 60)) / 60, ((l[2] + 60) - z) / 60))
      y = y + (l[3] or 0) * w
    end
    return y
  end
  local function landY(x, z) local wx, wz = fr:toWorld(x, z); return seg.height(wx, wz), wx, wz end
  -- the line's height at a road point (never buried: over a rise it rides the land; a bridge keeps the level)
  local function lineY(x, z)
    if seg.trackY then return seg.trackY(z) end -- cprail1: the line's own smooth grade (the land is graded to it)
    local y = levelAt(z)
    if not inSpans(bridges, z) and not inSpans(tr.cuts, z) then local gy = landY(x, z) + 0.6; if gy > y then y = gy end end -- (postgame16: `cuts` = approach cuttings: the line stays at its level, the sides climb to the land)
    return y
  end
  -- the land's colour at a world point (the terrain mesh's own palette, so the earth face's foot fades into it)
  local function landColour(wx, wz)
    local ok, c = pcall(function()
      local T = require("src.colosseum.plus.road.Terrain")
      local k = seg.kindAt and seg.kindAt(wx, wz, true) or T.KIND.sand
      if k == T.KIND.road or k == T.KIND.water or k == T.KIND.shallow then k = T.KIND.sand end
      local p = (seg.tint and seg.tint[k]) or T.COLOURS[k] or T.COLOURS[1]
      if seg.biomeTint then p = seg.biomeTint(k, wx, wz, p) or p end
      local cc = { p[1] * inv, p[2] * inv, p[3] * inv }
      if seg.colourVar then cc = seg.colourVar(cc, wx, wz, k) or cc end
      return cc
    end)
    if ok and type(c) == "table" then return c end
    return { M.C.earth[1] * inv, M.C.earth[2] * inv, M.C.earth[3] * inv }
  end
  local function W(x, z, y, U, s, off) local wx, wz = fr:toWorld(x, z); return { wx, y, wz, (off or 0) / (U or 128), (s or 0) / (U or 128) } end
  -- the arc positions of the rows: every STEP plus each bridge's two ends exactly (the deck meets the abutment flush)
  local S = {}
  local n = math.ceil(total / M.STEP)
  for i = 0, n do S[#S + 1] = math.min(total, i * M.STEP) end
  for _, b in ipairs(bridges) do
    for _, zb in ipairs({ b[1], b[2] }) do
      local lo, hi = nil, nil
      for i = 2, #S do local _, za = at(S[i - 1]); local _, zc = at(S[i]); if (za - zb) * (zc - zb) <= 0 then lo, hi = S[i - 1], S[i]; break end end
      if lo then
        for _ = 1, 30 do local mid = (lo + hi) / 2; local _, zm = at(mid); local _, zl = at(lo); if (zl - zb) * (zm - zb) <= 0 then hi = mid else lo = mid end end
        S[#S + 1] = (lo + hi) / 2
      end
    end
  end
  table.sort(S)
  -- the cross-section rows along the line
  local rows = {}
  for _, s in ipairs(S) do
    local x, z, tx, tz = at(s)
    local nx, nz = -tz, tx
    local y = lineY(x, z)
    local br = inSpans(bridges, z)
    if not br then for _, b in ipairs(bridges) do if z >= b[1] - 0.5 and z <= b[2] + 0.5 then br = b end end end -- (the inserted end rows: within a hair)
    local row = { s = s, z = z, gap = inSpans(tr.gaps, z) ~= nil, bare = inSpans(tr.bare, z) ~= nil, x = x, nx = nx, nz = nz, y = y, tx = tx, tz = tz }
    row.inBr = br ~= nil and z > br[1] + 0.25 and z < br[2] - 0.25
    row.onBr = br ~= nil
    local function edge(off, yy, U) return W(x + nx * off, z + nz * off, yy, U, s, off) end
    row.tl = edge(M.TOP, y + M.BED_H, UB); row.tr = edge(-M.TOP, y + M.BED_H, UB)
    -- the shoulder, then the earth face down (or up) to the land at a 1 : BATTER slope
    for _, sd in ipairs({ 1, -1 }) do
      local shY = y + M.BED_H - M.SHOULDER_DROP
      local o0 = M.TOP + M.SHOULDER
      local g = landY(x + nx * sd * o0, z + nz * sd * o0)
      local run = max(M.FOOT - o0, min(M.MAXRUN, abs(shY - g) * M.BATTER))
      for _ = 1, 2 do local g2 = landY(x + nx * sd * (o0 + run), z + nz * sd * (o0 + run)); run = max(M.FOOT - o0, min(M.MAXRUN, abs(shY - g2) * M.BATTER)) end
      local fo = o0 + run
      local fy, fwx, fwz = landY(x + nx * sd * fo, z + nz * sd * fo)
      fy = fy - 0.6
      local mo = o0 + run * 0.45
      local my = shY + (fy - shY) * 0.45
      local key = sd > 0 and "l" or "r"
      row["s" .. key] = edge(sd * o0, shY, UB)
      row["sE" .. key] = edge(sd * o0, shY, UE)
      row["m" .. key] = edge(sd * mo, my, UE)
      row["f" .. key] = edge(sd * fo, fy, UE)
      local lc = landColour(fwx, fwz)
      local mix = 0.55
      local ec = { M.C.earth[1] * inv * mix + lc[1] * (1 - mix), M.C.earth[2] * inv * mix + lc[2] * (1 - mix), M.C.earth[3] * inv * mix + lc[3] * (1 - mix) }
      local jit = 0.94 + 0.1 * hash(floor(s / M.STEP), sd)
      row["c" .. key] = { mid = shade(ec, jit), foot = lc, sh = shade({ M.C.shoulder[1] * inv, M.C.shoulder[2] * inv, M.C.shoulder[3] * inv }, jit) }
      row["out" .. key] = { fr:toWorld(nx * sd, nz * sd) }
      row["low" .. key] = not seg.trackY or g < shY - 0.2 -- cprail1: the graded land meets the shoulder: no earth face to draw there
    end
    for _, g in ipairs({ M.GAUGE, -M.GAUGE }) do
      row[g > 0 and "ra" or "rb"] = { edge(g + 0.55, y + M.RAIL_H), edge(g - 0.55, y + M.RAIL_H), edge(g - 0.55, y + M.SLEEPER_H) }
    end
    rows[#rows + 1] = row
  end
  -- the world direction of a road-unit vector (the frame is a rotation + offset)
  local ox, oz = fr:toWorld(0, 0)
  local function dirW(dx, dz) local a, b = fr:toWorld(dx, dz); return { a - ox, 0, b - oz } end
  local bedC = { M.C.bed[1] * inv, M.C.bed[2] * inv, M.C.bed[3] * inv }
  for i = 2, #rows do
    local a, b = rows[i - 1], rows[i]
    if not (a.gap or b.gap) then
      if not (a.bare or b.bare) and not (a.inBr or b.inBr) then
        local jit = 0.95 + 0.08 * hash(i, 7)
        quad(P.ballast, a.tr, a.tl, b.tl, b.tr, shade(bedC, jit))                          -- the bed's top
        for _, k in ipairs({ "l", "r" }) do
          local top = k == "l" and "tl" or "tr"
          local outW = dirW(a.nx * (k == "l" and 1 or -1), a.nz * (k == "l" and 1 or -1))
          local up = norm({ outW[1], 1.4, outW[3] })
          quad(P.ballast, a[top], a["s" .. k], b["s" .. k], b[top], a["c" .. k].sh, up)    -- the gravel shoulder
          local ca, cb = a["c" .. k], b["c" .. k]
          local slopeN = norm({ outW[1], 1.0, outW[3] })
          if a["low" .. k] or b["low" .. k] then -- cprail1
          quad(P.earth, a["sE" .. k], a["m" .. k], b["m" .. k], b["sE" .. k], nil, slopeN, { ca.sh, ca.mid, cb.mid, cb.sh })   -- the earth face: upper band
          quad(P.earth, a["m" .. k], a["f" .. k], b["f" .. k], b["m" .. k], nil, slopeN, { ca.mid, ca.foot, cb.foot, cb.mid }) -- lower band, into the land's colour
          end -- cprail1
        end
      end
      for _, k in ipairs({ "ra", "rb" }) do
        quad(P.timber, a[k][2], a[k][1], b[k][1], b[k][2], M.C.rail)                           -- the rail's head
        quad(P.timber, a[k][3], a[k][2], b[k][2], b[k][3], M.C.railSide, dirW(a.nx, a.nz))       -- its web (inner face)
      end
    end
  end
  -- the embankment's END faces where it meets a bridge's abutment (the earth wedge closed down to the land)
  for i, r in ipairs(rows) do
    local nb = rows[i + 1]
    local pb = rows[i - 1]
    if r.onBr and not r.inBr and not r.gap and ((nb and nb.inBr) or (pb and pb.inBr)) then
      -- an earth CONE in front of the abutment: from the shoulder line down to the land a slope's run ahead (into the span)
      local sg = (nb and nb.inBr) and 1 or -1
      M.stats.cones = (M.stats.cones or 0) + 1
      local o0 = M.TOP + M.SHOULDER
      local shY = r.y + M.BED_H - M.SHOULDER_DROP
      local G = {}
      for _, sd in ipairs({ 1, -1 }) do
        local px, pz = r.x + r.nx * sd * o0, r.z + r.nz * sd * o0
        local d = 6
        for _ = 1, 3 do local g = landY(px + r.tx * sg * d, pz + r.tz * sg * d); d = max(6, min(M.MAXRUN, abs(shY - g) * M.BATTER)) end
        local gy = landY(px + r.tx * sg * d, pz + r.tz * sg * d) - 0.6
        G[sd] = W(px + r.tx * sg * d, pz + r.tz * sg * d, gy, UE, r.s + sg * d, sd * o0)
      end
      local fw = dirW(r.tx * sg, r.tz * sg)
      local cl, cr = r.cl, r.cr
      quad(P.earth, r.sEl, r.sEr, G[-1], G[1], nil, norm({ fw[1], 1.0, fw[3] }), { cl.sh, cr.sh, cr.foot, cl.foot })
      quad(P.earth, r.sEl, r.fl, G[1], G[1], nil, norm({ fw[1], 1.0, fw[3] }), { cl.sh, cl.foot, cl.foot, cl.foot })
      quad(P.earth, r.sEr, r.fr, G[-1], G[-1], nil, norm({ fw[1], 1.0, fw[3] }), { cr.sh, cr.foot, cr.foot, cr.foot })
    end
  end
  -- sleepers: every SLEEPER u along the line (on a bridge: long timber boxes the deck's side shows)
  local s = M.SLEEPER / 2
  local k = 0
  while s < total do
    local x, z, tx, tz = at(s)
    if not inSpans(tr.gaps, z) then
      local nx, nz = -tz, tx
      local y = lineY(x, z) + M.SLEEPER_H
      k = k + 1
      local col = shade(M.C.sleeper, 0.9 + 0.2 * hash(k, 3))
      if inSpans(bridges, z) then
        local a = W(x + nx * 9.5, z + nz * 9.5, y - 0.9); local b = W(x - nx * 9.5, z - nz * 9.5, y - 0.9)
        box(a, b, 1.2, 0.9, col, dirW(tx, tz))
      else
        local hw, hl = 8.0, 1.1
        local function Pp(o, l) return W(x + nx * o + tx * l, z + nz * o + tz * l, y) end
        quad(P.timber, Pp(-hw, -hl), Pp(hw, -hl), Pp(hw, hl), Pp(-hw, hl), col)
      end
    end
    s = s + M.SLEEPER
  end
  -- the TRESTLES (postgame15): deck stringers and guard timbers along the span, bents down to the land, the abutments
  for bi, br in ipairs(bridges) do
    local list = {}
    for _, r in ipairs(rows) do if r.onBr then list[#list + 1] = r end end
    local deckT = M.C.timber
    for i = 2, #list do
      local a, b = list[i - 1], list[i]
      if b.s - a.s < M.STEP * 1.5 then
        for _, o in ipairs({ 4.2, -4.2 }) do   -- two stringers under the sleepers
          box(W(a.x + a.nx * o, a.z + a.nz * o, a.y + M.SLEEPER_H - 3.3), W(b.x + b.nx * o, b.z + b.nz * o, b.y + M.SLEEPER_H - 3.3), 1.3, 1.6, shade(deckT, 0.92), { 0, 1, 0 })
        end
        for _, o in ipairs({ 8.6, -8.6 }) do   -- guard timbers on the sleepers' ends
          box(W(a.x + a.nx * o, a.z + a.nz * o, a.y + M.SLEEPER_H + 0.5), W(b.x + b.nx * o, b.z + b.nz * o, b.y + M.SLEEPER_H + 0.5), 0.8, 0.7, shade(deckT, 1.05), { 0, 1, 0 })
        end
      end
    end
    -- bents along the span (both ends included)
    local s0, s1 = list[1] and list[1].s, list[#list] and list[#list].s
    if s0 and s1 and s1 > s0 then
      local every = tonumber(br.bent) or M.BENT
      local nB = math.max(1, floor((s1 - s0) / every + 0.5))
      local prev
      for j = 0, nB do
        local sb = s0 + (s1 - s0) * j / nB
        local x, z, tx, tz = at(sb)
        local nx, nz = -tz, tx
        local y = lineY(x, z) + M.SLEEPER_H - 5.0     -- the cap's centre, under the stringers
        local along = dirW(tx, tz)
        local col = shade(M.C.timber, 0.88 + 0.16 * hash(j, bi))
        local function G(o) return (landY(x + nx * o, z + nz * o)) end
        local deep = y - min(G(-11), G(11), G(0))
        local bent = { y = y }
        box(W(x + nx * 12, z + nz * 12, y), W(x - nx * 12, z - nz * 12, y), 1.4, 1.5, col, along)   -- the cap
        if deep > 2 then
          for _, o in ipairs({ 3.6, -3.6 }) do  -- plumb posts
            box(W(x + nx * o, z + nz * o, y - 1.2), W(x + nx * o, z + nz * o, G(o) - 1.5), 1.2, 1.2, col, along)
          end
          local outer = {}
          for _, sd in ipairs({ 1, -1 }) do     -- battered outer posts
            local ob = 10 + 0.2 * deep
            local top = W(x + nx * sd * 10, z + nz * sd * 10, y - 1.2)
            local gy = G(sd * ob) - 1.5
            local bot = W(x + nx * sd * ob, z + nz * sd * ob, gy)
            box(top, bot, 1.2, 1.2, col, along)
            outer[sd] = { top = top, bot = bot, ob = ob, gy = gy }
          end
          bent.outer = outer
          local gl, gr = outer[1].gy, outer[-1].gy
          box(W(x + nx * (outer[1].ob + 2), z + nz * (outer[1].ob + 2), gl + 1.6), W(x - nx * (outer[-1].ob + 2), z - nz * (outer[-1].ob + 2), gr + 1.6), 1.0, 1.4, shade(col, 0.85), along) -- the sill
          if deep > 8 then -- X-bracing on both faces (a hair apart along the line)
            for _, f in ipairs({ 1.4, -1.4 }) do
              local function off(p) return { p[1] + along[1] * f, p[2], p[3] + along[3] * f } end
              box(off(outer[1].top), off(outer[-1].bot), 0.5, 0.35, shade(col, 0.8), along)
              box(off(outer[-1].top), off(outer[1].bot), 0.5, 0.35, shade(col, 0.8), along)
            end
          end
          if deep > 22 then -- a mid girt across
            local t = 0.5
            local function lerp(p, q) return { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t } end
            box(lerp(outer[1].top, outer[1].bot), lerp(outer[-1].top, outer[-1].bot), 0.6, 0.8, shade(col, 0.9), along)
            bent.mid = { lerp(outer[1].top, outer[1].bot), lerp(outer[-1].top, outer[-1].bot) }
          end
        end
        -- longitudinal struts between this bent and the last (both sides, at the cap's foot and mid height)
        if prev and prev.outer and bent.outer then
          for _, sd in ipairs({ 1, -1 }) do
            box(prev.outer[sd].top, bent.outer[sd].top, 0.6, 0.7, shade(col, 0.82), { 0, 1, 0 })
            if prev.mid and bent.mid then box(prev.mid[sd == 1 and 1 or 2], bent.mid[sd == 1 and 1 or 2], 0.5, 0.6, shade(col, 0.8), { 0, 1, 0 }) end
          end
        end
        prev = bent
      end
    end
    -- the ABUTMENTS: cut stone across the bed's end, from below the land up to the bed's top, at the bridge's two ends
    for _, r in ipairs({ list[1], list[#list] }) do
      if r then
        local sgn = (r == list[1]) and -1 or 1
        local cx, cz = r.x + r.tx * sgn * 3, r.z + r.tz * sgn * 3
        local gmin = min(landY(cx + r.nx * 14, cz + r.nz * 14), landY(cx - r.nx * 14, cz - r.nz * 14), landY(cx, cz))
        box(W(cx, cz, gmin - 3), W(cx, cz, r.y + M.BED_H), 16.5, 3.2, M.C.stone, dirW(r.nx, r.nz))
        box(W(cx, cz, r.y + M.BED_H - 0.4), W(cx, cz, r.y + M.BED_H + 0.9), 17.5, 3.8, shade(M.C.stone, 0.85), dirW(r.nx, r.nz)) -- its coping
      end
    end
  end
  return P
end

function M.verts(seg, tr)
  local P = M.parts(seg, tr)
  local v = {}
  for _, k in ipairs({ "ballast", "earth", "timber" }) do for i = 1, #P[k] do v[#v + 1] = P[k][i] end end
  return v
end

function M.build(seg, tr)
  if type(tr) ~= "table" or type(tr.pts) ~= "table" or #tr.pts < 2 then return nil, "no track" end
  local P = M.parts(seg, tr)
  local okTT, TT = pcall(require, "src.colosseum.plus.road.TerrainTex")
  local meshes = {}
  if #P.ballast > 0 then meshes[#meshes + 1] = { verts = P.ballast, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = okTT and { name = TT.NAMES[3], wrapS = 1, wrapT = 1 } or nil } end
  if #P.earth > 0 then meshes[#meshes + 1] = { verts = P.earth, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = okTT and { name = TT.NAMES[1], wrapS = 1, wrapT = 1 } or nil } end
  if #P.timber > 0 then meshes[#meshes + 1] = { verts = P.timber, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } end
  if #meshes == 0 then return nil, "empty" end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = meshes }, function(t) return t and t.name end)
  local cm, err = require("src.colosseum.render.CmdlMesh").fromBytes(bytes, okTT and TT.cache() or nil)
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = M.stats.tris + (#P.ballast + #P.earth + #P.timber) / 36
  return cm, err
end

return M
