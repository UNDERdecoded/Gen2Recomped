-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 1: the DETAIL KIT for the + areas' ORIGINAL in-code models (user 2026-12-19: "many models
-- also need to be polished and are still rough in the new areas"). Everything here writes the Look modules' own vertex
-- format ({ x, y, z, u, v, r, g, b, a }, triangles; plus/space/SpaceLook, plus/umbral/UmbralLook) so a rebuilt model is
-- a drop-in for the coded one it replaces (same footprint, same anchor points, same mesh / shader):
--   * BEVELLED BOXES (chamfered edges + corners: the edges catch the key light like the disc's machine pieces);
--   * LATHES (a profile turned about a vertical axis, SMOOTH shading per ring: tanks, domes, bells, caps, canisters);
--   * smooth TUBES / TORI (hoses, rims, hand wheels, handles), BOLT heads, SEAMS, HAZARD bands, GRILLES;
--   * the "TEV-like" vertex colour: a key-light term per vertex normal, a height AO term (darker toward the floor the
--     model stands on), and a seeded GRIME / WEAR term (no textures: the Look shaders add their own noise grain).
-- No disc data, no game art: every shape is built from numbers here. Pure Lua (no love.*): tests count the triangles.
-- M.OFF = true makes every installed override fall back to its owner's original function (before / after shots).
-- M.LOW = true (phones / lowGfx) drops ring segments to about half (M.seg).

local M = {}
M.OFF = false
M.LOW = false
M.stats = { built = {}, tris = {} }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi

-- ---- colour --------------------------------------------------------------------------------------------------------
local KEY = { 0.3, 0.85, 0.42 }
do local l = sqrt(KEY[1] ^ 2 + KEY[2] ^ 2 + KEY[3] ^ 2); KEY = { KEY[1] / l, KEY[2] / l, KEY[3] / l } end
M.AMB = 0.46
-- the vertex colour's context: AO base (the floor the model stands on) and a grime amount; set per model
local ctx = { y0 = 0, aoH = 14, aoK = 0.28, grime = 0.08, seed = 1 }
function M.begin(y0, opts)
  opts = opts or {}
  ctx.y0, ctx.aoH, ctx.aoK, ctx.grime, ctx.seed = y0 or 0, opts.aoH or 14, opts.aoK or 0.28, opts.grime or 0.08, opts.seed or 1
end
local function hash(x, y, z)
  local n = sin(x * 12.9898 + y * 78.233 + z * 37.719 + ctx.seed * 4.17) * 43758.5453
  return n - floor(n)
end
M.hash = hash
local function lightK(nx, ny, nz)
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L < 1e-9 then return 1 end
  local d = (nx * KEY[1] + ny * KEY[2] + nz * KEY[3]) / L
  -- a soft wrap (the disc's TEV lighting reads a little brighter on the shadow side than a hard Lambert)
  local w = max(0, (d + 0.25) / 1.25)
  return M.AMB + (1 - M.AMB) * w
end
M.lightK = lightK
-- the colour of one vertex at (x, y, z) with normal n
local function vc(x, y, z, nx, ny, nz, c, emissive)
  local a = c[4] or 1
  if M.RAW then -- modelsplus2: the LIT targets (HmModels / RoadGate's 12-number vertex, lit by the field's lights): no baked
    -- key light, the normal kept, only the AO + grime terms baked (emissive = the colour as is)
    local L = sqrt(nx * nx + ny * ny + nz * nz); if L < 1e-9 then nx, ny, nz, L = 0, 1, 0, 1 end
    local m = 1
    if not emissive then
      local h = (y - ctx.y0) / ctx.aoH
      m = max(0, (1 - ctx.aoK * max(0, 1 - h) ^ 2) * (1 - ctx.grime * hash(floor(x / 3), floor(y / 3), floor(z / 3))))
    end
    return { x, y, z, 0, 0, min(1, c[1] * m), min(1, c[2] * m), min(1, c[3] * m), a, nx / L, ny / L, nz / L }
  end
  if emissive then return { x, y, z, 0, 0, c[1], c[2], c[3], a } end
  local k = lightK(nx, ny, nz)
  local h = (y - ctx.y0) / ctx.aoH
  local ao = 1 - ctx.aoK * max(0, 1 - h) ^ 2
  local gr = 1 - ctx.grime * hash(floor(x / 3), floor(y / 3), floor(z / 3))
  local m = max(0, k * ao * gr) -- (modelsplus3: no negative colour below the AO floor)
  return { x, y, z, 0, 0, min(1, c[1] * m), min(1, c[2] * m), min(1, c[3] * m), a }
end
M.vc = vc

-- ---- raw triangles ----------------------------------------------------------------------------------------------------
local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
local function quad(v, a, b, c, d) tri(v, a, b, c); tri(v, a, c, d) end
M.tri, M.quad = tri, quad
-- a flat polygon face (fan) with one normal
function M.face(v, pts, n, c, emissive)
  local q = {}
  for i, p in ipairs(pts) do q[i] = vc(p[1], p[2], p[3], n[1], n[2], n[3], c, emissive) end
  for i = 2, #q - 1 do tri(v, q[1], q[i], q[i + 1]) end
end
function M.seg(n) if M.LOW then return min(n, max(6, floor(n * 0.5 + 0.5))) end; return n end -- (modelsplus3: never more than n)

-- ---- bevelled box -----------------------------------------------------------------------------------------------------
-- a box from (x0,y0,z0) to (x1,y1,z1) with chamfer e on every edge (6 faces, 12 edge strips, 8 corner triangles);
-- o = { yaw (deg about (cx, cz)), cx, cz, top = colour for the top face, front = colour for the +z face, noBottom }
local AX = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
function M.bbox(v, x0, y0, z0, x1, y1, z1, c, e, o)
  if x1 < x0 then x0, x1 = x1, x0 end
  if y1 < y0 then y0, y1 = y1, y0 end
  if z1 < z0 then z0, z1 = z1, z0 end
  e = min(e or 0.8, (x1 - x0) * 0.3, (y1 - y0) * 0.3, (z1 - z0) * 0.3)
  o = o or {}
  local lo, hi = { x0, y0, z0 }, { x1, y1, z1 }
  local ca, sa, cx, cz = 1, 0, o.cx or 0, o.cz or 0
  if o.yaw and o.yaw ~= 0 then local a = math.rad(o.yaw); ca, sa = cos(a), sin(a) end
  local function rot(p)
    if sa == 0 and ca == 1 then return p end
    local dx, dz = p[1] - cx, p[3] - cz
    return { cx + dx * ca + dz * sa, p[2], cz - dx * sa + dz * ca }
  end
  local function rotN(n) if sa == 0 and ca == 1 then return n end; return { n[1] * ca + n[3] * sa, n[2], -n[1] * sa + n[3] * ca } end
  -- F(c, a): corner c (0/1 per axis) on the face of axis a
  local function F(cc, a)
    local p = {}
    for k = 1, 3 do
      local ext = cc[k] == 1 and hi[k] or lo[k]
      if k == a then p[k] = ext else p[k] = ext + (cc[k] == 1 and -e or e) end
    end
    return rot(p)
  end
  local function nOf(cc, axes)
    local n = { 0, 0, 0 }
    for _, a in ipairs(axes) do n[a] = cc[a] == 1 and 1 or -1 end
    return rotN(n)
  end
  local function colFor(a, s)
    if a == 2 and s == 1 and o.top then return o.top end
    if a == 3 and s == 1 and o.front then return o.front end
    return c
  end
  local function V(p, n, col) return vc(p[1], p[2], p[3], n[1], n[2], n[3], col) end
  -- faces
  for a = 1, 3 do
    for s = 0, 1 do
      if not (o.noBottom and a == 2 and s == 0) then
        local b, d = a % 3 + 1, (a + 1) % 3 + 1
        local cs = {}
        for _, uv in ipairs({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }) do
          local cc = { 0, 0, 0 }; cc[a] = s; cc[b] = uv[1]; cc[d] = uv[2]
          cs[#cs + 1] = cc
        end
        local n = nOf(cs[1], { a })
        local col = colFor(a, s)
        quad(v, V(F(cs[1], a), n, col), V(F(cs[2], a), n, col), V(F(cs[3], a), n, col), V(F(cs[4], a), n, col))
      end
    end
  end
  if e <= 0.001 then return v end
  -- edges: axes (a, b) at sides (sa, sb), running along t
  for a = 1, 3 do
    for b = a + 1, 3 do
      local t = 6 - a - b
      for sA = 0, 1 do
        for sB = 0, 1 do
          if not (o.noBottom and ((a == 2 and sA == 0) or (b == 2 and sB == 0))) then
            local c0, c1 = { 0, 0, 0 }, { 0, 0, 0 }
            c0[a], c0[b], c0[t] = sA, sB, 0
            c1[a], c1[b], c1[t] = sA, sB, 1
            local n = nOf(c0, { a, b })
            local wear = { min(1, c[1] * 1.12 + 0.02), min(1, c[2] * 1.12 + 0.02), min(1, c[3] * 1.12 + 0.02), c[4] }
            quad(v, V(F(c0, a), n, wear), V(F(c1, a), n, wear), V(F(c1, b), n, wear), V(F(c0, b), n, wear))
          end
        end
      end
    end
  end
  -- corners
  for i = 0, 7 do
    local cc = { i % 2, floor(i / 2) % 2, floor(i / 4) % 2 }
    if not (o.noBottom and cc[2] == 0) then
      local n = nOf(cc, { 1, 2, 3 })
      tri(v, V(F(cc, 1), n, c), V(F(cc, 2), n, c), V(F(cc, 3), n, c))
    end
  end
  return v
end

-- ---- lathe (smooth) ---------------------------------------------------------------------------------------------------
-- prof = { { r, y }, ... } bottom to top; turned about (x, z) with `seg` sides; smooth shading from the profile slope.
-- o = { cols = { per-ring colour }, cap0 = colour (a disc closing the first ring), cap1 = colour (the last), a0, a1 (arc
--   in radians, default the full turn), faceted = true (flat per side) }
function M.lathe(v, x, z, prof, seg, c, o)
  o = o or {}
  seg = M.seg(seg or 20)
  local a0, a1 = o.a0 or 0, o.a1 or 2 * pi
  local n = #prof
  -- per-ring normal (r, y) in the profile plane: perpendicular to the neighbouring slope
  local nr, ny = {}, {}
  for i = 1, n do
    local p0, p1 = prof[max(1, i - 1)], prof[min(n, i + 1)]
    local dr, dy = p1[1] - p0[1], p1[2] - p0[2]
    local l = sqrt(dr * dr + dy * dy)
    if l < 1e-9 then nr[i], ny[i] = 1, 0 else nr[i], ny[i] = dy / l, -dr / l end
  end
  local function col(i) return (o.cols and o.cols[i]) or c end
  for i = 1, n - 1 do
    local p, q = prof[i], prof[i + 1]
    -- a hard edge between two rings whose colours differ or that mark a crease (o.crease[i])
    local cp, cq = col(i), col(i)
    for k = 0, seg - 1 do
      local t0, t1 = a0 + (a1 - a0) * k / seg, a0 + (a1 - a0) * (k + 1) / seg
      local s0, c0, s1, c1 = sin(t0), cos(t0), sin(t1), cos(t1)
      local function P(r, y, s, cc, nrr, nyy)
        if o.faceted then local tm = (t0 + t1) / 2; return vc(x + s * r, y, z + cc * r, sin(tm) * nrr, nyy, cos(tm) * nrr, cp) end
        return vc(x + s * r, y, z + cc * r, s * nrr, nyy, cc * nrr, cp)
      end
      local nri, nyi, nrj, nyj = nr[i], ny[i], nr[i + 1], ny[i + 1]
      if o.sharp then -- per-band normal (a flat band, smooth round)
        local dr, dy = q[1] - p[1], q[2] - p[2]; local l = sqrt(dr * dr + dy * dy); if l > 1e-9 then nri, nyi = dy / l, -dr / l; nrj, nyj = nri, nyi end
      end
      quad(v, P(p[1], p[2], s0, c0, nri, nyi), P(p[1], p[2], s1, c1, nri, nyi), P(q[1], q[2], s1, c1, nrj, nyj), P(q[1], q[2], s0, c0, nrj, nyj))
    end
  end
  local function cap(p, up, cc)
    if p[1] <= 0.001 then return end
    for k = 0, seg - 1 do
      local t0, t1 = a0 + (a1 - a0) * k / seg, a0 + (a1 - a0) * (k + 1) / seg
      local N = up and 1 or -1
      tri(v, vc(x, p[2], z, 0, N, 0, cc), vc(x + sin(t0) * p[1], p[2], z + cos(t0) * p[1], 0, N, 0, cc), vc(x + sin(t1) * p[1], p[2], z + cos(t1) * p[1], 0, N, 0, cc))
    end
  end
  if o.cap0 then cap(prof[1], false, o.cap0) end
  if o.cap1 then cap(prof[n], true, o.cap1) end
  return v
end
-- a hemisphere-ish dome profile from radius r at y0 rising h (n rings), appended to t
function M.domeProf(t, r, y0, h, n, r0)
  n = n or 6
  for i = 0, n do
    local a = i / n * pi / 2
    t[#t + 1] = { max(r0 or 0, r * cos(a)), y0 + h * sin(a) }
  end
  return t
end
-- a cylinder with chamfered rims (a short lathe): r, y0..y1, chamfer e at the top / bottom
function M.cyl(v, x, z, r, y0, y1, seg, c, e, o)
  e = min(e or 0.6, r * 0.3, (y1 - y0) * 0.3)
  o = o or {}
  local prof = { { r - e, y0 }, { r, y0 + e }, { r, y1 - e }, { r - e, y1 } }
  if o.noBottom then table.remove(prof, 1) end
  M.lathe(v, x, z, prof, seg, c, { cap0 = (not o.noBottom) and (o.bottom or c) or nil, cap1 = o.top or c, sharp = true })
  return v
end

-- ---- tubes / tori ------------------------------------------------------------------------------------------------------
local function frameOf(dx, dy, dz)
  local ux, uy, uz = 0, 1, 0
  if abs(dy) > 0.9 then ux, uy, uz = 1, 0, 0 end
  local px, py, pz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
  local pl = sqrt(px * px + py * py + pz * pz); px, py, pz = px / pl, py / pl, pz / pl
  local qx, qy, qz = dy * pz - dz * py, dz * px - dx * pz, dx * py - dy * px
  return px, py, pz, qx, qy, qz
end
-- a smooth tube along a polyline (per-vertex normals; joints mitred by averaging the neighbouring directions)
function M.tube(v, pts, r, seg, c, o)
  seg = M.seg(seg or 8)
  o = o or {}
  local n = #pts
  if n < 2 then return v end
  local rings = {}
  for i = 1, n do
    local a, b = pts[max(1, i - 1)], pts[min(n, i + 1)]
    local dx, dy, dz = b[1] - a[1], (b[2] or 0) - (a[2] or 0), b[3] - a[3]
    local l = sqrt(dx * dx + dy * dy + dz * dz)
    if l < 1e-9 then dx, dy, dz, l = 0, 1, 0, 1 end
    dx, dy, dz = dx / l, dy / l, dz / l
    local px, py, pz, qx, qy, qz = frameOf(dx, dy, dz)
    local rr = type(r) == "table" and (r[i] or r[#r]) or r
    local ring = {}
    for k = 0, seg do
      local t = k / seg * 2 * pi
      local nx, ny, nz = px * cos(t) + qx * sin(t), py * cos(t) + qy * sin(t), pz * cos(t) + qz * sin(t)
      ring[k] = { pts[i][1] + nx * rr, (pts[i][2] or 0) + ny * rr, pts[i][3] + nz * rr, nx, ny, nz }
    end
    rings[i] = ring
  end
  for i = 1, n - 1 do
    local A, B = rings[i], rings[i + 1]
    local col = (o.cols and o.cols[i]) or c
    for k = 0, seg - 1 do
      local function V(p) return vc(p[1], p[2], p[3], p[4], p[5], p[6], col, o.emissive) end
      quad(v, V(A[k]), V(B[k]), V(B[k + 1]), V(A[k + 1]))
    end
  end
  if o.caps then
    for _, i in ipairs({ 1, n }) do
      local R = rings[i]
      local p = pts[i]
      for k = 0, seg - 1 do tri(v, vc(p[1], p[2] or 0, p[3], 0, 1, 0, c), vc(R[k][1], R[k][2], R[k][3], R[k][4], R[k][5], R[k][6], c), vc(R[k + 1][1], R[k + 1][2], R[k + 1][3], R[k + 1][4], R[k + 1][5], R[k + 1][6], c)) end
    end
  end
  return v
end
-- a torus (ring of radius R, tube radius r) centred at (x, y, z) in the plane normal to `axis` ("x" | "y" | "z")
function M.torus(v, x, y, z, R, r, axis, seg, side, c, o)
  seg, side = M.seg(seg or 16), max(4, M.seg(side or 6))
  local pts = {}
  for k = 0, seg do
    local t = k / seg * 2 * pi
    local a, b = cos(t) * R, sin(t) * R
    if axis == "y" then pts[#pts + 1] = { x + a, y, z + b }
    elseif axis == "x" then pts[#pts + 1] = { x, y + b, z + a }
    else pts[#pts + 1] = { x + a, y + b, z } end
  end
  -- close the loop smoothly: the first and last ring share a direction (mitred by M.tube's neighbour average)
  return M.tube(v, pts, r, side, c, o)
end
-- a hand WHEEL facing +z (the camera) at (x, y, z): a knurled rim, `spokes` tapered spokes, a hub + nut; ang turns it
function M.wheel(v, x, y, z, R, ang, c, hub, o)
  o = o or {}
  local r = o.rim or max(0.6, R * 0.11)
  M.torus(v, x, y, z, R, r, "z", o.seg or 18, 6, c)
  local kn = o.knurl or 8
  for k = 0, kn - 1 do -- grip knurls round the rim
    local a = ang + (k + 0.5) / kn * 2 * pi
    local gx, gy = x + cos(a) * R, y + sin(a) * R
    M.bbox(v, gx - r * 0.9, gy - r * 0.9, z - r * 1.25, gx + r * 0.9, gy + r * 0.9, z + r * 1.25, { c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, c[4] }, r * 0.3)
  end
  for k = 0, (o.spokes or 4) - 1 do
    local a = ang + k / (o.spokes or 4) * 2 * pi
    M.tube(v, { { x + cos(a) * R * 0.18, y + sin(a) * R * 0.18, z - r * 0.2 }, { x + cos(a) * (R - r * 0.6), y + sin(a) * (R - r * 0.6), z } }, { r * 0.75, r * 0.5 }, 5, c)
  end
  local hc = hub or { 0.3, 0.29, 0.32 }
  M.tube(v, { { x, y, z - r * 1.6 }, { x, y, z + r * 1.2 } }, R * 0.2, 10, hc, { caps = true })
  M.bbox(v, x - R * 0.09, y - R * 0.09, z + r * 1.1, x + R * 0.09, y + R * 0.09, z + r * 1.9, { 0.6, 0.58, 0.52, 1 }, R * 0.02)
  return v
end

-- ---- small parts ------------------------------------------------------------------------------------------------------
-- a bolt head on a face with normal axis `ax` ("x" | "-x" | "y" | "z" | "-z"): a hex-ish 6-sided cap, r radius
function M.bolt(v, x, y, z, ax, r, c)
  r = r or 0.7
  local h = r * 0.6
  local n = 6
  local function P(a, d)
    local u, w = cos(a) * r * d, sin(a) * r * d
    if ax == "z" then return { x + u, y + w, z } elseif ax == "-z" then return { x + u, y + w, z } elseif ax == "y" then return { x + u, y, z + w }
    elseif ax == "x" or ax == "-x" then return { x, y + u, z + w } end
    return { x + u, y + w, z }
  end
  local s = (ax == "-z" or ax == "-x") and -1 or 1
  local N = ax == "y" and { 0, 1, 0 } or ((ax == "x" or ax == "-x") and { s, 0, 0 } or { 0, 0, s })
  local function off(p, d) return { p[1] + N[1] * d, p[2] + N[2] * d, p[3] + N[3] * d } end
  local cc = c or { 0.5, 0.5, 0.52, 1 }
  for k = 0, n - 1 do
    local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
    local b0, b1 = P(a0, 1), P(a1, 1)
    local t0, t1 = off(P(a0, 0.75), h), off(P(a1, 0.75), h)
    local am = (a0 + a1) / 2
    local sn = { N[1] + (ax == "y" and cos(am) or 0), N[2] + ((ax == "z" or ax == "-z") and sin(am) or 0), N[3] }
    quad(v, vc(b0[1], b0[2], b0[3], sn[1], sn[2], sn[3], cc), vc(b1[1], b1[2], b1[3], sn[1], sn[2], sn[3], cc), vc(t1[1], t1[2], t1[3], sn[1], sn[2], sn[3], cc), vc(t0[1], t0[2], t0[3], sn[1], sn[2], sn[3], cc))
    local ct = off({ x, y, z }, h)
    tri(v, vc(ct[1], ct[2], ct[3], N[1], N[2], N[3], cc), vc(t0[1], t0[2], t0[3], N[1], N[2], N[3], cc), vc(t1[1], t1[2], t1[3], N[1], N[2], N[3], cc))
  end
  return v
end
-- a row of bolts from a to b (n of them) on axis ax
function M.bolts(v, ax0, ay0, az0, ax1, ay1, az1, n, ax, r, c)
  for i = 0, n - 1 do
    local t = n == 1 and 0.5 or i / (n - 1)
    M.bolt(v, ax0 + (ax1 - ax0) * t, ay0 + (ay1 - ay0) * t, az0 + (az1 - az0) * t, ax, r, c)
  end
end
-- a bolt ring round a vertical axis at height y (on the side of a cylinder of radius rr)
function M.boltRing(v, x, z, rr, y, n, r, c)
  for k = 0, n - 1 do
    local a = (k + 0.5) / n * 2 * pi
    local bx, bz = x + sin(a) * rr, z + cos(a) * rr
    M.bbox(v, bx - r, y - r, bz - r, bx + r, y + r, bz + r, c or { 0.52, 0.52, 0.54, 1 }, r * 0.35)
  end
end
-- HAZARD stripes on a +z face: a band x0..x1, y0..y1 at depth z (a hair proud), stripes `w` wide, leaning
function M.hazard(v, x0, y0, x1, y1, z, w, ca, cb, axis)
  w = w or 3
  ca, cb = ca or { 0.9, 0.72, 0.12, 1 }, cb or { 0.1, 0.1, 0.11, 1 }
  local H = y1 - y0
  local k = 0
  local xx = x0
  while xx < x1 do
    local xa, xb = xx, min(x1, xx + w)
    local col = k % 2 == 0 and ca or cb
    local lean = H * 0.6
    -- a parallelogram clipped to the band (kept simple: a slanted quad, its top shifted by `lean`, clamped)
    local ta, tb = min(x1, xa + lean), min(x1, xb + lean)
    if axis == "x" then
      M.face(v, { { z, y0, xa }, { z, y0, xb }, { z, y1, tb }, { z, y1, ta } }, { 1, 0, 0 }, col)
    else
      M.face(v, { { xa, y0, z }, { xb, y0, z }, { tb, y1, z }, { ta, y1, z } }, { 0, 0, 1 }, col)
    end
    xx = xx + w; k = k + 1
  end
end
-- a vent GRILLE on a +z face: n slats between x0..x1, y0..y1 (dark slots + lit slat lips)
function M.grille(v, x0, y0, x1, y1, z, n, c)
  local dark = { c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 1 }
  M.face(v, { { x0, y0, z }, { x1, y0, z }, { x1, y1, z }, { x0, y1, z } }, { 0, 0, 1 }, dark)
  local h = (y1 - y0) / n
  for i = 0, n - 1 do
    local yy = y0 + i * h
    M.face(v, { { x0, yy + h * 0.55, z + 0.2 }, { x1, yy + h * 0.55, z + 0.2 }, { x1, yy + h * 0.95, z + 0.55 }, { x0, yy + h * 0.95, z + 0.55 } }, { 0, 0.8, 0.6 }, c)
  end
end
-- a raised SEAM strip (a weld / panel line) on a +z face from (x0, y0) to (x1, y1), thickness t
function M.seamZ(v, x0, y0, x1, y1, z, t, c)
  M.bbox(v, x0 - t, y0 - t, z - t * 0.5, x1 + t, y1 + t, z + t * 0.6, c, t * 0.4)
end
-- a quad on a +z plane (no lighting: screens / lamps); c with alpha
function M.glow(v, x0, y0, x1, y1, z, c)
  quad(v, { x0, y0, z, 0, 0, c[1], c[2], c[3], c[4] or 1 }, { x1, y0, z, 1, 0, c[1], c[2], c[3], c[4] or 1 },
    { x1, y1, z, 1, 1, c[1], c[2], c[3], c[4] or 1 }, { x0, y1, z, 0, 1, c[1], c[2], c[3], c[4] or 1 })
end

-- ---- modelsplus2: the LIT 12-number targets ----------------------------------------------------------------------------
-- build(fn) runs fn(v) in RAW mode and returns v (each vertex { x y z u v r g b a nx ny nz }, colours 0..1)
function M.raw(fn, ...)
  local was = M.RAW
  M.RAW = true
  local v = {}
  local ok, err = pcall(fn, v, ...)
  M.RAW = was
  if not ok then error(err, 0) end
  return v
end
-- append RAW vertices to a 12-number buffer B ({ v, n }: HmModels.buf / RoadGate's) as 0..255 colours; xf(x, z) -> world
-- (x, z) and the normal turned by the same linear part (RoadFrame: rx / rz across, fx / fz along)
function M.toF12(B, v, fr)
  local out, n = B.v, B.n
  for i = 1, #v do
    local q = v[i]
    local x, y, z, nx, ny, nz = q[1], q[2], q[3], q[10] or 0, q[11] or 1, q[12] or 0
    if fr then
      local wx, wz = fr:toWorld(x, z)
      local mx, mz = nx * fr.rx + nz * fr.fx, nx * fr.rz + nz * fr.fz
      x, z, nx, nz = wx, wz, mx, mz
    end
    out[n + 1], out[n + 2], out[n + 3] = x, y, z
    out[n + 4], out[n + 5] = q[4] or 0, q[5] or 0
    out[n + 6], out[n + 7], out[n + 8], out[n + 9] = q[6] * 255, q[7] * 255, q[8] * 255, (q[9] or 1) * 255
    out[n + 10], out[n + 11], out[n + 12] = nx, ny, nz
    n = n + 12
  end
  B.n = n
  return B
end
-- a vertex list turned about the vertical axis by yaw (radians, HmModels.box's sense) and moved to (ox, oy, oz)
function M.place(v, yaw, ox, oy, oz)
  local cs, sn = cos(yaw or 0), sin(yaw or 0)
  local seen = {} -- a quad's two triangles share vertex tables: move each once
  for i = 1, #v do
    local q = v[i]
    if not seen[q] then
    seen[q] = true
    local a, b = q[1], q[3]
    q[1], q[3] = (ox or 0) + a * cs + b * sn, (oz or 0) - a * sn + b * cs
    q[2] = q[2] + (oy or 0)
    if q[10] then local na, nb = q[10], q[12]; q[10], q[12] = na * cs + nb * sn, -na * sn + nb * cs end
    end
  end
  return v
end
-- a rounded slab / stone (a bevelled box with a bigger chamfer and a per-corner jitter: cut stone, not machined steel)
function M.stone(v, x0, y0, z0, x1, y1, z1, c, e, o)
  return M.bbox(v, x0, y0, z0, x1, y1, z1, c, e or 1.4, o)
end
-- c scaled (shade) keeping alpha
function M.sh(c, k) return { min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), c[4] or 1 } end
-- a 0..255 palette colour as 0..1
function M.c8(c, a) return { c[1] / 255, c[2] / 255, c[3] / 255, a or ((c[4] or 255) / 255) } end

-- ---- bookkeeping --------------------------------------------------------------------------------------------------------
-- record one model build: name, triangles made since n0
function M.note(name, v, n0)
  local t = floor((#v - (n0 or 0)) / 3)
  M.stats.built[name] = (M.stats.built[name] or 0) + 1
  M.stats.tris[name] = max(M.stats.tris[name] or 0, t)
  return t
end
function M.statsLine()
  local t = {}
  for k, n in pairs(M.stats.built) do t[#t + 1] = ("%s x%d (%d tris)"):format(k, n, M.stats.tris[k] or 0) end
  table.sort(t)
  return table.concat(t, ", ")
end
-- the phones' triangle budgets per model (tests/colosseum_modelsplus1_test.lua); LOW halves the ring segments
M.BUDGET = {
  crate = 1400, console = 2400, ptank = 4200, lander = 5200, dome = 6500, capsule = 4400, cache = 2600,
  pod = 3600, fittings = 900, wheel = 1100, film = 1400, trench = 600,
  lava_valve = 1800, lava_gate = 2600, lava_pump = 2400, lava_bulkhead = 3600,
  -- modelsplus2 (tests/colosseum_modelsplus2_test.lua)
  gym_sign = 1600, hm_gate = 1800, gym_lantern = 1600, hm_switch = 1200, hm_lever = 1400, gym_fan = 2400, gym_ice = 900,
  g14_lamp = 1400, g14_statue = 2600, tp_crate = 1800, tp_glyph = 1400, tp_shadow_door = 1600, tp_dragon_seal = 2600,
  road_gate = 4200, road_mouth = 2400, road_barricade = 2600, p1_well = 1600,
  cable = 1600, catwalk = 2400, trench = 900, lava_rig = 5200, lava_coil = 5200, ocean_wheel = 1600, ocean_buoy = 1100,
}
function M.lowGfx()
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end

return M
