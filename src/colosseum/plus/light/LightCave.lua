-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 3: THE RELIC HOLLOW'S SCULPTED ROCK (COLOSSEUM_PLUS.md 9 #7; coordinator critique of round 2's
-- Relic Circle: "a flat grass box with straight wall slabs, the dais a square decal, blocky pillar stones").
-- ORIGINAL geometry built into the room's dressed mesh (so the room's own light set lights it), every picture a disc
-- atlas rectangle BY REFERENCE (hm/HmDress records: the Agate cave's moss / laid stone, the sanctuary's grass, cliff,
-- paving and its carved sun-dais):
--
--   look.cave = {
--     pts   = { { x, z }, ... },   -- the rock's foot line, an OPEN polyline round the room (west -> north -> east; the
--                                  -- camera's south side left open); the rock stands outside it (its collision is the
--                                  -- room's own perimeter / ground.blocks)
--     h = u, over = u?,            -- face height; OVER = the ROOF: the top leans in over the room (a cave's ceiling lip)
--     amp = u?, scale = u?,        -- the relief of the face (bulges / hollows), its feature size
--     open = true?,                -- an open-air hollow: the top rolls back into the forest floor (no ceiling)
--     tex = <dress rec>, crownTex = <dress rec>?, tile = u?,  -- the face's picture; the top's (forest floor / dark)
--     crown = u?, tint = { r, g, b }?, topDark = 0..1?,
--     drips = n?,                  -- hanging roots / rock drips under the roof lip
--     lip = { pts = { { x0, x1 } }, z, h?, r? }?,   -- the LOW south lip (a row of rocks between the doorways)
--     apron = { depth, drop?, tex? }?,                -- (open rooms) the ground falling away south of the lip
--   }
--   look.dais = { x, z, r, steps = { { r, h } }, top = <dress rec>, side = <dress rec>, ring = <dress rec>?,
--                 rays = n?, pedestal = { r, h }? }   -- a ROUND STEPPED DAIS fitted into the ground (walked on: its
--                                                     -- height is added to the floor, polish/PolishRelief.floorH)
--   look.stones = { { x, z, w, d, h, f, lean?, g?, gy?, gs?, lit?, col? } } , look.stoneTex = <dress rec>
--                 -- TAPERED, WEATHERED STANDING STONES; the glyph (plus/light/LightHollow) cut into the face that looks
--                 -- toward f (deg; 0 = +z); collision = ground.blocks
--   look.rims = { { water = <obstacle id>, r?, n?, s? } }, look.rimTex = <dress rec>  -- stones round a pool's waterline
--
-- Pure helpers (noise, polyline sampling, profile, dais height) are exported for the tests.

local M = {}
M.stats = { builds = 0, shellVerts = 0, daisVerts = 0, stoneVerts = 0, rims = 0, ms = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi

-- ---- noise (pure) --------------------------------------------------------------------------------------------
local function hash(i, j, s)
  local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
M.hash = hash
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
M.smooth = smooth
function M.vnoise(x, y, s)
  local i, j = floor(x), floor(y)
  local fx, fy = smooth(x - i), smooth(y - j)
  local a, b, c, d = hash(i, j, s), hash(i + 1, j, s), hash(i, j + 1, s), hash(i + 1, j + 1, s)
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy
end
function M.fbm(x, y, s)
  return M.vnoise(x, y, s) * 0.62 + M.vnoise(x * 2.13 + 7.1, y * 2.07 + 3.3, (s or 0) + 5) * 0.28 + M.vnoise(x * 4.3 + 1.7, y * 4.1, (s or 0) + 9) * 0.1
end
-- the mirrored fold of a texture coordinate: 0..1..0..1 (seamless repeats of an atlas rectangle)
function M.fold(u)
  local f = u % 2
  if f > 1 then f = 2 - f end
  return f
end

-- ---- the polyline (pure) ---------------------------------------------------------------------------------------
-- samples every `step` u along an open polyline: { { x, z, nx, nz, s } } (n = outward: to the LEFT of travel seen
-- from above with +z south... i.e. (dz, -dx) of the travel direction); corners blend their normals over `step`
function M.sample(pts, step)
  local segs, L = {}, 0
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = sqrt(dx * dx + dz * dz)
    if l > 1e-6 then segs[#segs + 1] = { a = a, dx = dx / l, dz = dz / l, l = l, s0 = L }; L = L + l end
  end
  local out = {}
  if #segs == 0 then return out, 0 end
  local n = max(1, floor(L / step + 0.5))
  local function segAt(s)
    for k = #segs, 1, -1 do if s >= segs[k].s0 - 1e-9 then return k end end
    return 1
  end
  for i = 0, n do
    local s = L * i / n
    local k = segAt(s)
    local g = segs[k]
    local t = s - g.s0
    local x, z = g.a[1] + g.dx * t, g.a[2] + g.dz * t
    local nx, nz = g.dz, -g.dx
    -- blend with the neighbour segment's normal near a corner
    local half = step * 1.5
    if t < half and segs[k - 1] then
      local p = segs[k - 1]; local w = 0.5 * (1 - t / half)
      nx, nz = nx * (1 - w) + p.dz * w, nz * (1 - w) - p.dx * w
    elseif g.l - t < half and segs[k + 1] then
      local q = segs[k + 1]; local w = 0.5 * (1 - (g.l - t) / half)
      nx, nz = nx * (1 - w) + q.dz * w, nz * (1 - w) - q.dx * w
    end
    local nl = sqrt(nx * nx + nz * nz)
    if nl < 1e-6 then nx, nz, nl = g.dz, -g.dx, 1 end
    out[#out + 1] = { x, z, nx / nl, nz / nl, s }
  end
  return out, L
end

-- the face's outward offset at height fraction t (0 = foot, 1 = top), noise value nz (0..1) and flatness k (1 = free)
function M.profile(sh, t, nz, k)
  local amp = sh.amp or 9
  local d = amp * (nz - 0.42) * k
  d = d - (sh.foot or 3) * (1 - smooth(t / 0.08))                         -- the foot curls in over the floor's edge
  d = d + amp * 0.35 * sin(t * pi) * k                                    -- a gentle belly
  if sh.open then d = d + (sh.back or 26) * smooth((t - 0.62) / 0.38) ^ 1.4 -- an open hollow: the top rolls back
  else d = d - (sh.over or 0) * smooth((t - 0.55) / 0.45) ^ 1.6 end       -- a cave: the ROOF leans in over the room
  if sh.flush then d = min(0.3, d) * (1 - smooth((t - 0.5) / 0.4)) end    -- grasslip1: a low step under a smooth top: its upper edge on the top's own line, no bulge in under it
  return d
end

-- ---- vertex helpers ------------------------------------------------------------------------------------------
local function put(v, p, u, vv, c, n)
  v[#v + 1] = p[1]; v[#v + 1] = p[2]; v[#v + 1] = p[3]; v[#v + 1] = u; v[#v + 1] = vv
  v[#v + 1] = c[1]; v[#v + 1] = c[2]; v[#v + 1] = c[3]; v[#v + 1] = c[4] or 255
  v[#v + 1] = n[1]; v[#v + 1] = n[2]; v[#v + 1] = n[3]
end
local function cross(ax, ay, az, bx, by, bz) return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx end
local function norm(x, y, z) local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 1, 0 end; return x / l, y / l, z / l end
local function uvOf(rect, U, V) return rect[1] + (rect[2] - rect[1]) * M.fold(U), rect[4] - (rect[4] - rect[3]) * M.fold(V) end
M.uvOf = uvOf

-- a grid of points P[i][k] (i along, k up) -> triangles, normals from the grid, oriented toward `want(i, k)`
local function gridTris(v, P, UV, C, want)
  local ni, nk = #P, #P[1]
  local N = {}
  for i = 1, ni do
    N[i] = {}
    for k = 1, nk do
      local a, b = P[max(1, i - 1)][k], P[min(ni, i + 1)][k]
      local c, d = P[i][max(1, k - 1)], P[i][min(nk, k + 1)]
      local x, y, z = norm(cross(b[1] - a[1], b[2] - a[2], b[3] - a[3], d[1] - c[1], d[2] - c[2], d[3] - c[3]))
      local w = want(i, k)
      if x * w[1] + y * w[2] + z * w[3] < 0 then x, y, z = -x, -y, -z end
      N[i][k] = { x, y, z }
    end
  end
  for i = 1, ni - 1 do
    for k = 1, nk - 1 do
      local a, b, c, d = { i, k }, { i + 1, k }, { i + 1, k + 1 }, { i, k + 1 }
      for _, q in ipairs({ a, b, c, a, c, d }) do
        local ii, kk = q[1], q[2]
        put(v, P[ii][kk], UV[ii][kk][1], UV[ii][kk][2], C[ii][kk], N[ii][kk])
      end
    end
  end
end

-- ---- the sculpted shell ------------------------------------------------------------------------------------------
-- returns face verts, crown verts (flat lists, 12 numbers per vertex)
function M.shellVerts(sh, rect, crownRect, gyf, flats)
  gyf = gyf or function() return 0 end
  local tile = sh.tile or 48
  local step = tile / max(1, floor(tile / 8 + 0.5))
  local S = M.sample(sh.pts or {}, step)
  local face, crown = {}, {}
  if #S < 2 then return face, crown end
  local H = sh.h or 110
  local rows = max(4, floor(H / step + 0.5))
  local sc = sh.scale or 34
  local seed = sh.seed or 3
  local tint = sh.tint or { 236, 236, 236 }
  local topDark = sh.topDark or (sh.open and 0.25 or 0.8)
  local P, UV, C = {}, {}, {}
  for i, s in ipairs(S) do
    local x0, z0, nx, nz, sl = s[1], s[2], s[3], s[4], s[5]
    local base = gyf(x0, z0) - 2
    P[i], UV[i], C[i] = {}, {}, {}
    local arc = 0
    local prev
    for k = 0, rows do
      local t = k / rows
      local y = base + (H + 2) * t
      local kfl = 1
      for _, c in ipairs(flats or {}) do
        local dx, dy, dz = x0 - c.x, y - c.y, z0 - c.z
        local d = sqrt(dx * dx + dy * dy + dz * dz)
        kfl = min(kfl, smooth((d - c.r) / (c.r * 0.8)))
      end
      local nzv = M.fbm(sl / sc, y / sc, seed)
      local d = M.profile(sh, t, nzv, kfl)
      local p = { x0 + nx * d, y, z0 + nz * d }
      if prev then local dx, dy, dz = p[1] - prev[1], p[2] - prev[2], p[3] - prev[3]; arc = arc + sqrt(dx * dx + dy * dy + dz * dz) end
      prev = p
      P[i][k + 1] = p
      local u, vv = uvOf(rect, sl / tile, arc / tile)
      UV[i][k + 1] = { u, vv }
      local ao = 0.62 + 0.38 * smooth(t / 0.12)
      local dk = 1 - topDark * smooth((t - 0.6) / 0.4)
      local nn = 0.9 + 0.2 * nzv
      local m = ao * dk * nn
      C[i][k + 1] = { min(255, floor(tint[1] * m)), min(255, floor(tint[2] * m)), min(255, floor(tint[3] * m)), 255 }
    end
  end
  gridTris(face, P, UV, C, function(i) return { -S[i][3], 0.15, -S[i][4] } end)
  -- the crown: from the top edge outward (a cave: the dark rock over the roof; open: the forest floor above)
  local cw = sh.crown or 160
  pcall(function() require("src.colosseum.plus.polish.FoldB").limit(S, cw) end) -- polishB r2: the crown stops before its strips fold (polish/FoldB)
  local CR = crownRect or rect
  local P2, UV2, C2 = {}, {}, {}
  local ring = sh.open and { { 0, 0 }, { 0.15, 3 }, { 0.45, 6 }, { 1, 10 } } or { { 0, 0 }, { 0.12, 4 }, { 0.4, 8 }, { 1, 10 } }
  for i, s in ipairs(S) do
    local top = P[i][rows + 1]
    P2[i], UV2[i], C2[i] = {}, {}, {}
    for k, r in ipairs(ring) do
      local d = r[1] * (s.reach or cw) -- (polishB r2: s.reach)
      local j = (M.vnoise(s[5] / 20, k, seed + 3) - 0.5) * (sh.open and 3 or 8)
      local p = { top[1] + s[3] * d, top[2] + r[2] + j, top[3] + s[4] * d }
      P2[i][k] = p
      local u, vv = uvOf(CR, p[1] / (sh.crownTile or 60), p[3] / (sh.crownTile or 60))
      UV2[i][k] = { u, vv }
      local fade = sh.open and (0.75 - 0.35 * r[1]) or (0.3 - 0.25 * r[1])
      C2[i][k] = { floor(tint[1] * fade), floor(tint[2] * fade), floor(tint[3] * fade), 255 }
    end
  end
  gridTris(crown, P2, UV2, C2, function() return { 0, 1, 0 } end)
  -- drips: hanging roots / rock teeth under a cave's roof lip
  if (sh.drips or 0) > 0 and not sh.open then
    local every = max(1, floor(#S / sh.drips))
    for i = 2, #S - 1, every do
      local k = floor(rows * (0.82 + 0.1 * hash(i, 1, seed)))
      local p = P[i][k]
      local len = 10 + 22 * hash(i, 2, seed)
      local r = 2 + 2.5 * hash(i, 3, seed)
      local tip = { p[1] - S[i][3] * 3, p[2] - len, p[3] - S[i][4] * 3 }
      for q = 0, 4 do
        local a0, a1 = q / 5 * 2 * pi, (q + 1) / 5 * 2 * pi
        local A = { p[1] + cos(a0) * r, p[2] + 2, p[3] + sin(a0) * r }
        local B = { p[1] + cos(a1) * r, p[2] + 2, p[3] + sin(a1) * r }
        local nx, ny, nz = norm(cos((a0 + a1) / 2), -0.2, sin((a0 + a1) / 2))
        local c = { floor(tint[1] * 0.55), floor(tint[2] * 0.55), floor(tint[3] * 0.55), 255 }
        local u0, v0 = uvOf(rect, q / 5, 0); local u1, v1 = uvOf(rect, (q + 1) / 5, 0.9)
        put(face, A, u0, v0, c, { nx, ny, nz }); put(face, B, u1, v0, c, { nx, ny, nz }); put(face, tip, (u0 + u1) / 2, v1, c, { nx, ny, nz })
      end
    end
  end
  return face, crown, S
end

-- ---- the round stepped dais ---------------------------------------------------------------------------------------
-- its height at (x, z) above the ground under it (0 outside): the highest step that holds the point
function M.daisH(d, x, z)
  if type(d) ~= "table" then return 0 end
  local dx, dz = x - (d.x or d[1] or 0), z - (d.z or d[2] or 0)
  local r = sqrt(dx * dx + dz * dz)
  local h = 0
  for _, s in ipairs(d.steps or {}) do if r <= s[1] and s[2] > h then h = s[2] end end
  local pd = d.pedestal
  if pd and r <= pd[1] then h = max(h, pd[2]) end
  return h
end
-- top = rect of the carved sun (the whole square), side = step stone, ring = the step tops' paving
function M.daisVerts(d, topRect, sideRect, ringRect, base)
  local v = {}
  local cx, cz = d.x or 0, d.z or 0
  base = base or 0
  local N = d.seg or 64
  local steps = d.steps or { { 80, 2 }, { 70, 4 } }
  local R = steps[#steps][1]
  local rt = d.texR or R * 1.04 -- the sun image's half-size in world units
  local up = { 0, 1, 0 }
  local function topUV(x, z) return topRect[1] + (topRect[2] - topRect[1]) * (0.5 + (x - cx) / (2 * rt)), topRect[3] + (topRect[4] - topRect[3]) * (0.5 + (z - cz) / (2 * rt)) end
  local function ringPt(r, a, y) return { cx + cos(a) * r, base + y, cz + sin(a) * r } end
  local function jit(i, k) return 1 + (hash(i, k, 21) - 0.5) * 0.012 end
  for si, s in ipairs(steps) do
    local r, h = s[1], s[2]
    local h0 = si > 1 and steps[si - 1][2] or -1.5
    local rIn = steps[si + 1] and steps[si + 1][1] or nil
    for i = 0, N - 1 do
      local a0, a1 = i / N * 2 * pi, (i + 1) / N * 2 * pi
      local r0, r1 = r * jit(i, si), r * jit(i + 1, si)
      if i == N - 1 then r1 = r * jit(0, si) end
      -- the riser (stone, a little darker toward the foot)
      local A, B = ringPt(r0, a0, h0), ringPt(r1, a1, h0)
      local Cp, D = ringPt(r1, a1, h), ringPt(r0, a0, h)
      local L = r * (a1 - a0)
      local U0 = (r * a0) / 30
      local ua, va = uvOf(sideRect, U0, 0); local ub, vb = uvOf(sideRect, U0 + L / 30, (h - h0) / 30)
      local n = { cos((a0 + a1) / 2), 0.1, sin((a0 + a1) / 2) }
      local cl, ch = { 150, 150, 146, 255 }, { 226, 224, 214, 255 }
      put(v, A, ua, va, cl, n); put(v, B, ub, va, cl, n); put(v, Cp, ub, vb, ch, n)
      put(v, A, ua, va, cl, n); put(v, Cp, ub, vb, ch, n); put(v, D, ua, vb, ch, n)
      -- the tread: the ring between this step's edge and the next step (paving), or the carved sun on the top step
      if rIn then
        local E, F = ringPt(rIn, a1, h), ringPt(rIn, a0, h)
        local R2 = ringRect or sideRect
        local function pu(p) return uvOf(R2, p[1] / 30, p[3] / 30) end
        local c = { 214, 212, 204, 255 }
        local u1, v1 = pu(D); local u2, v2 = pu(Cp); local u3, v3 = pu(E); local u4, v4 = pu(F)
        put(v, D, u1, v1, c, up); put(v, Cp, u2, v2, c, up); put(v, E, u3, v3, c, up)
        put(v, D, u1, v1, c, up); put(v, E, u3, v3, c, up); put(v, F, u4, v4, c, up)
      else
        local O = { cx, base + h, cz }
        local c = { 236, 236, 230, 255 }
        local uo, vo = topUV(O[1], O[3]); local ud, vd = topUV(D[1], D[3]); local uc, vc = topUV(Cp[1], Cp[3])
        put(v, O, uo, vo, c, up); put(v, D, ud, vd, c, up); put(v, Cp, uc, vc, c, up)
      end
    end
  end
  -- the pedestal (the middle stone the NATU sits on): a short drum, carved rim
  local pd = d.pedestal
  if pd then
    local pr, ph = pd[1], pd[2]
    local y0 = steps[#steps][2]
    for i = 0, 23 do
      local a0, a1 = i / 24 * 2 * pi, (i + 1) / 24 * 2 * pi
      local A, B = ringPt(pr * 1.06, a0, y0), ringPt(pr * 1.06, a1, y0)
      local Cp, D = ringPt(pr, a1, ph), ringPt(pr, a0, ph)
      local n = { cos((a0 + a1) / 2), 0.15, sin((a0 + a1) / 2) }
      local ua, va = uvOf(sideRect, i / 4, 0); local ub, vb = uvOf(sideRect, (i + 1) / 4, (ph - y0) / 20)
      put(v, A, ua, va, { 160, 160, 154, 255 }, n); put(v, B, ub, va, { 160, 160, 154, 255 }, n); put(v, Cp, ub, vb, { 226, 224, 214, 255 }, n)
      put(v, A, ua, va, { 160, 160, 154, 255 }, n); put(v, Cp, ub, vb, { 226, 224, 214, 255 }, n); put(v, D, ua, vb, { 226, 224, 214, 255 }, n)
      local O = { cx, base + ph, cz }
      local R2 = ringRect or sideRect
      local uo, vo = uvOf(R2, 0.5, 0.5); local ud, vd = uvOf(R2, 0.5 + cos(a0) * 0.45, 0.5 + sin(a0) * 0.45); local uc, vc = uvOf(R2, 0.5 + cos(a1) * 0.45, 0.5 + sin(a1) * 0.45)
      put(v, O, uo, vo, { 230, 228, 220, 255 }, up); put(v, D, ud, vd, { 230, 228, 220, 255 }, up); put(v, Cp, uc, vc, { 230, 228, 220, 255 }, up)
    end
  end
  return v
end

-- ---- standing stones ------------------------------------------------------------------------------------------------
-- the stone's local frame: forward (the carved face) = (sin f, cos f); right = (cos f, -sin f)
local function frame(st)
  local f = math.rad(st.f or 0)
  return sin(f), cos(f), cos(f), -sin(f)
end
-- the half-depth of the front face at height y (tapering), for the glyph's place
function M.stoneFace(st, y)
  local t = max(0, min(1, y / (st.h or 40)))
  return (st.d or 6) * (1 - (st.taper or 0.3) * t)
end
-- the carving record for a stone's glyph (LightHollow draws it)
function M.stoneCarving(st)
  if not st.g then return nil end
  local fx, fz = frame(st)
  local gy0 = st.gy or (st.h or 40) * 0.55
  local lean = (st.lean or 0) * gy0 / (st.h or 40)
  local dz = M.stoneFace(st, gy0) + 0.25
  return { x = st.x + fx * dz + (st.lx or 0) * lean, y = (st.y or 0) + gy0, z = st.z + fz * dz + (st.lz or 0) * lean, f = st.f or 0, s = st.gs or (st.w or 7) * 0.62,
    g = st.g, lit = st.lit, col = st.col, glow = st.glow }
end
function M.stoneVerts(st, rect, base, seed)
  local v = {}
  base = base or 0
  seed = seed or 1
  local fx, fz, rx, rz = frame(st)
  local W, D, H = st.w or 7, st.d or 6, st.h or 40
  local taper = st.taper or 0.3
  local rings = 7
  local N = 16
  -- a rounded rectangle cross-section (N points), the front face kept flat where the glyph sits
  local P = {}
  for k = 0, rings do
    local t = k / rings
    local y = base - 2 + (H + 2) * t
    local sc = 1 - taper * t
    P[k + 1] = {}
    for i = 0, N do
      local a = (i % N) / N * 2 * pi
      local ca, sa = cos(a), sin(a)
      -- superellipse: boxy with soft corners
      local ex = (abs(ca) ^ 0.45) * (ca < 0 and -1 or 1)
      local ez = (abs(sa) ^ 0.45) * (sa < 0 and -1 or 1)
      local lx, lz = ex * W * sc, ez * D * sc
      local front = (ez > 0.85) and (abs(ex) < 0.7) and t > 0.2 and t < 0.85
      local wob = front and 0.15 or (M.fbm(i * 0.7 + seed, k * 0.9, seed) - 0.5) * 2.6
      local nl = sqrt(lx * lx + lz * lz)
      if nl > 0 then lx, lz = lx + lx / nl * wob, lz + lz / nl * wob end
      local lean = (st.lean or 0) * t
      local wx = st.x + rx * lx + fx * lz + (st.lx or 0) * lean * H
      local wz = st.z + rz * lx + fz * lz + (st.lz or 0) * lean * H
      P[k + 1][i + 1] = { wx, y, wz, ca, sa }
    end
  end
  -- the weathered top: an off-centre ridge
  local topY = base + H * (1.04 + 0.08 * hash(seed, 2, 5))
  local apex = { st.x + rx * W * 0.25 * (hash(seed, 3, 5) - 0.5), topY, st.z + rz * W * 0.25 * (hash(seed, 3, 5) - 0.5) }
  local moss = st.moss or { 176, 196, 150 }
  for k = 1, rings do
    for i = 1, N do
      local a, b = P[k][i], P[k][i + 1]
      local c, d = P[k + 1][i + 1], P[k + 1][i]
      local nx, ny, nz = norm(cross(b[1] - a[1], b[2] - a[2], b[3] - a[3], d[1] - a[1], d[2] - a[2], d[3] - a[3]))
      local mx, mz = (a[1] + b[1]) / 2 - st.x, (a[3] + b[3]) / 2 - st.z
      if nx * mx + nz * mz < 0 then nx, ny, nz = -nx, -ny, -nz end
      local n = { nx, ny, nz }
      local function col(kk)
        local t = (kk - 1) / rings
        local m = smooth(1 - t / 0.35)
        local ao = 0.7 + 0.3 * smooth(t / 0.15)
        return { floor((236 * (1 - m) + moss[1] * m) * ao), floor((236 * (1 - m) + moss[2] * m) * ao), floor((232 * (1 - m) + moss[3] * m) * ao), 255 }
      end
      local per = 2 * (W + D)
      local U0, U1 = (i - 1) / N * per / 24, i / N * per / 24
      local V0, V1 = (k - 1) / rings * H / 24, k / rings * H / 24
      local ua, va = uvOf(rect, U0, V0); local ub, vb = uvOf(rect, U1, V1)
      put(v, a, ua, va, col(k), n); put(v, b, ub, va, col(k), n); put(v, c, ub, vb, col(k + 1), n)
      put(v, a, ua, va, col(k), n); put(v, c, ub, vb, col(k + 1), n); put(v, d, ua, vb, col(k + 1), n)
    end
  end
  for i = 1, N do
    local a, b = P[rings + 1][i], P[rings + 1][i + 1]
    local nx, ny, nz = norm(cross(b[1] - a[1], b[2] - a[2], b[3] - a[3], apex[1] - a[1], apex[2] - a[2], apex[3] - a[3]))
    if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
    local ua, va = uvOf(rect, (i - 1) / N, 0); local ub, vb = uvOf(rect, i / N, 0.5)
    local c = { 214, 222, 196, 255 }
    put(v, a, ua, va, c, { nx, ny, nz }); put(v, b, ub, va, c, { nx, ny, nz }); put(v, apex, (ua + ub) / 2, vb, c, { nx, ny, nz })
  end
  return v
end

-- ---- the room hook --------------------------------------------------------------------------------------------------
function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local lk = pr and pr.look
  if type(lk) ~= "table" or not (lk.cave or lk.dais or lk.stones or lk.rims or require("src.colosseum.plus.light.LightDress4").wants(lk)) then return nil end -- (light4: + LightDress4's keys)
  return lk
end

local function waterOf(room, id)
  for _, o in ipairs(room.obstacles or {}) do if o.id == id and o.r then return o end end
  return nil
end

-- the flat spots of the shell (where carvings sit on the face)
function M.flats(look)
  local out = {}
  for _, c in ipairs(look.carvings or {}) do out[#out + 1] = { x = c.x or c[1], y = c.y or c[2], z = c.z or c[3], r = (c.s or c[5] or 10) * 1.5 } end
  for _, c in ipairs(require("src.colosseum.plus.light.LightDress4").flats(look)) do out[#out + 1] = c end -- light4: the carved alcoves
  return out
end

-- appended to the dressed parts (LegendLook.extend wrapped from LightHollow.install): every part lit by the room
function M.extend(f, def, parts)
  local look = M.def(f)
  if not look or type(parts) ~= "table" then return parts end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local D = require("src.colosseum.plus.hm.HmDress")
  local LL = require("src.colosseum.plus.legends.LegendLook")
  local gyf = LL.bindGround(f)
  local function g(x, z) return gyf and gyf(x, z) or 0 end
  local function res(r, fallback) local s = r and D.resolve(f, r); return s or fallback end
  local wallS = res(def.dress and def.dress.wall)
  local cv = look.cave
  if cv then
    local S = res(cv.tex, wallS)
    local CS = res(cv.crownTex, S)
    if S then
      local face, crown = M.shellVerts(cv, S.rect, CS and CS.rect, g, M.flats(look))
      if #face > 0 then parts[#parts + 1] = { verts = face, tex = S.tex, surface = "light_cave" } end
      if #crown > 0 then parts[#parts + 1] = { verts = crown, tex = (CS or S).tex, surface = "light_cave_top" } end
      M.stats.shellVerts = #face / 12
      -- the LOW south lip: a row of rocks between the doorways
      local lip = cv.lip
      if lip then
        local v = {}
        local n = 0
        for _, seg in ipairs(lip.pts or {}) do
          local x = seg[1]
          while x <= seg[2] do
            n = n + 1
            local r = (lip.r or 9) * (0.8 + 0.4 * hash(n, 1, 31))
            for _, q in ipairs(LL.rockMesh({ x, (lip.z or 0) + (hash(n, 2, 31) - 0.5) * 6, r, (lip.h or 7) * (0.7 + 0.6 * hash(n, 3, 31)) }, S.rect, n * 7 + 3)) do v[#v + 1] = q end
            x = x + r * 1.3
          end
        end
        if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "light_cave_lip" } end
      end
      -- (open rooms) the ground beyond the lip, falling away into the forest's shade
      local ap = cv.apron
      if ap then
        local AS = res(ap.tex, CS or S)
        local v = {}
        local x0, x1 = cv.pts[1][1] - 40, cv.pts[#cv.pts][1] + 40
        local z0 = ap.z or 0
        local at = ap.tile or 48
        local rows = max(2, floor((ap.depth or 300) / (at / 6) + 0.5))
        local P, UV, C = {}, {}, {}
        local cols = max(2, floor((x1 - x0) / (at / 6) + 0.5))
        for i = 0, cols do
          local x = x0 + (x1 - x0) * i / cols
          P[i + 1], UV[i + 1], C[i + 1] = {}, {}, {}
          for k = 0, rows do
            local t = k / rows
            local z = z0 + (ap.depth or 300) * t
            local y = g(x, z0) - (ap.drop or 40) * t ^ 1.5 + (M.vnoise(x / 30, z / 30, 4) - 0.5) * (ap.bump or 4) - (ap.under or 0)
            P[i + 1][k + 1] = { x, y, z }
            local u, vv = uvOf(AS.rect, (x - x0) / at, (z - z0) / at)
            UV[i + 1][k + 1] = { u, vv }
            local m = ap.dark and 0.62 * (1 - t) ^ 2 or 0.8 * (1 - 0.75 * t)
            C[i + 1][k + 1] = { floor(220 * m), floor(226 * m), floor(200 * m), 255 }
          end
        end
        gridTris(v, P, UV, C, function() return { 0, 1, 0 } end)
        parts[#parts + 1] = { verts = v, tex = AS.tex, surface = "light_cave_apron" }
      end
    end
  end
  local dz = look.dais
  if dz then
    local TS, SS, RS = res(dz.top), res(dz.side, wallS), res(dz.ring)
    if TS and SS then
      local R = def._relief
      local b0 = (R and M.rawFloorH) and M.rawFloorH(R, dz.x or 0, dz.z or 0) or 0 -- (the ground under it, not the dais's own step)
      -- light4: the drum (pedestal) is not drawn once its flag says it has slid aside (E9: plus/light/LightDress4's well)
      local dd = dz
      if dz.pedestalOff and require("src.colosseum.plus.light.LightDress4").flagOn(dz.pedestalOff) then
        dd = {}
        for k, v2 in pairs(dz) do dd[k] = v2 end
        dd.pedestal = nil
      end
      local v = M.daisVerts(dd, TS.rect, SS.rect, RS and RS.rect, b0 - (dz.sink or 0))
      parts[#parts + 1] = { verts = v, tex = TS.tex, surface = "light_dais" }
      M.stats.daisVerts = #v / 12
      -- (the dais's pictures are three rectangles of the same sanctuary sheet: one part, one texture)
      if SS.tex ~= TS.tex or (RS and RS.tex ~= TS.tex) then M.stats.daisMixed = true end
    end
  end
  if look.stones then
    local S = res(look.stoneTex, wallS)
    if S then
      local v = {}
      for i, st in ipairs(look.stones) do
        for _, q in ipairs(M.stoneVerts(st, S.rect, g(st.x, st.z) + (st.y or 0), i * 11 + 5)) do v[#v + 1] = q end
      end
      parts[#parts + 1] = { verts = v, tex = S.tex, surface = "light_stone" }
      M.stats.stoneVerts = #v / 12
    end
  end
  if look.rims then
    local S = res(look.rimTex, wallS)
    local room = f.rec.plusRoom
    if S then
      local v = {}
      for ri, rm in ipairs(look.rims) do
        local w = waterOf(room, rm.water)
        if w then
          local r0 = (rm.r or w.r) + (rm.out or 1)
          local n = rm.n or max(8, floor(2 * pi * r0 / 8))
          for k = 1, n do
            local a = k / n * 2 * pi + hash(k, ri, 9) * 0.2
            local rr = r0 + (hash(k, ri, 3) - 0.3) * 3
            local s = (rm.s or 4.5) * (0.7 + 0.6 * hash(k, ri, 5))
            local x, z = w.x + cos(a) * rr, w.z + sin(a) * rr
            for _, q in ipairs(LL.rockMesh({ x, z, s, s * (0.5 + 0.5 * hash(k, ri, 7)), y = g(x, z) - 1.2 }, S.rect, ri * 100 + k)) do v[#v + 1] = q end
          end
          M.stats.rims = M.stats.rims + 1
        end
      end
      if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "light_rim" } end
    end
  end
  -- LIGHT r4: flagstones, the carved ring, plinths, alcoves, rubble, basins (plus/light/LightDress4)
  do
    local okD, errD = pcall(function() require("src.colosseum.plus.light.LightDress4").extend(f, def, parts, look, g, res, wallS) end)
    if not okD then M.lastError = tostring(errD) end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return parts
end

-- the floor on the dais (the relief's walked height + the step under the point)
function M.installFloor()
  local ok, PR = pcall(require, "src.colosseum.plus.polish.PolishRelief")
  if not ok or PR._light3 then return false end
  PR._light3 = true
  local o = PR.floorH
  M.rawFloorH = o
  PR.floorH = function(R, x, z)
    local h = o(R, x, z)
    local d = R and R.relief and R.relief.lightDais
    if d then h = h + M.daisH(d, x, z) end
    return h
  end
  return true
end

function M.install()
  M.installFloor()
  local ok, LL = pcall(require, "src.colosseum.plus.legends.LegendLook")
  if not ok or LL._light3 then return false end
  LL._light3 = true
  local o = LL.extend
  LL.extend = function(f, def, parts)
    local out = o(f, def, parts)
    local okC, p2 = pcall(M.extend, f, def, out or parts)
    if okC and p2 then return p2 end
    if not okC then M.lastError = tostring(p2) end
    return out
  end
  return true
end

return M
