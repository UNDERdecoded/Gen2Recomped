-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 9: A SHIP'S HULL drawn over an ocean room's walk (coordinator: "the deck reads as a flat paved slab,
-- not a ship" - LQ07's wreck). ORIGINAL geometry, vertex colours only (no disc data):
--
--   ocean.hull = {
--     pts   = { { x, z }, ... },          -- the hull's outline (smooth, closed; the walk's tiers lie a little inside it)
--     list  = { x0, y0, x1, y1 },          -- the deck's height, linear across x (the ship's list: y0 at x0 .. y1 at x1)
--     off   = u?,                          -- drawn this far over the walk's tiers (they step under the smooth deck)
--     keel  = y?,                          -- the sides run down to here (under the water)
--     plank = u?, seam = u?,               -- plank width (planks run along z, bow to stern) / butt-joint spacing
--     rails = { gaps = { { z0, z1, side = -1 | 1 } } }?,   -- broken stretches of the rail (side: -x / +x)
--     mast  = { x, z, h, fall = { x, y, z }? },             -- a snapped mast (its stump; the top lying where `fall` says)
--     crates = { { x, z, w, d, h, f } }, hatches = { { x, z, w, d } },
--     stern = { z = z, teeth = n }?,                         -- the broken stern (torn plank ends past z)
--     wash  = { side = 1 | -1, w = u, below = y }?,          -- the sea washing over the low side (animated)
--   }
-- Pure verts (tests count them); OceanLook's 3D pass draws them (hook "-- kyogre9").

local M = {}
local sin, cos, sqrt, min, max, abs, floor, pi = math.sin, math.cos, math.sqrt, math.min, math.max, math.abs, math.floor, math.pi
M.stats = { builds = 0, verts = 0 }

local function hash(a, b, s) local n = sin(a * 127.1 + b * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
local function quad(v, a, b, c, d) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c; v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d end
local function V(x, y, z, c, k) k = k or 1; return { x, y, z, 0, 0, c[1] * k, c[2] * k, c[3] * k, c[4] or 1 } end

function M.deckY(h, x)
  local L = h.list or { -100, 0, 100, 0 }
  local t = (x - L[1]) / ((L[3] - L[1]) ~= 0 and (L[3] - L[1]) or 1)
  return L[2] + (L[4] - L[2]) * t + (h.off or 1.6)
end

-- the hull's z span at x (min / max crossing of the outline), nil outside
function M.spanAt(pts, x)
  local lo, hi
  local n = #pts
  for i = 1, n do
    local a, b = pts[i], pts[i % n + 1]
    if (a[1] <= x and b[1] > x) or (b[1] <= x and a[1] > x) then
      local z = a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
      lo = lo and min(lo, z) or z; hi = hi and max(hi, z) or z
    end
  end
  return lo, hi
end

-- a box between two points (square section w), shaded by its faces' tilt
function M.beam(v, a, b, w, c)
  local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  if L < 1e-6 then return v end
  dx, dy, dz = dx / L, dy / L, dz / L
  -- u = d x up (or x when d is vertical), w2 = d x u
  local ux, uy, uz = -dz, 0, dx
  local ul = sqrt(ux * ux + uz * uz)
  if ul < 1e-3 then ux, uy, uz = 1, 0, 0 else ux, uz = ux / ul, uz / ul end
  local wx, wy, wz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
  local h = w / 2
  local function P(p, su, sw) return { p[1] + (ux * su + wx * sw) * h, p[2] + (uy * su + wy * sw) * h, p[3] + (uz * su + wz * sw) * h } end
  local A = { P(a, -1, -1), P(a, 1, -1), P(a, 1, 1), P(a, -1, 1) }
  local B = { P(b, -1, -1), P(b, 1, -1), P(b, 1, 1), P(b, -1, 1) }
  local function F(p1, p2, p3, p4)
    -- the face's normal's up component -> brightness
    local e1 = { p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3] }
    local e2 = { p4[1] - p1[1], p4[2] - p1[2], p4[3] - p1[3] }
    local ny = e1[3] * e2[1] - e1[1] * e2[3]
    local nl = sqrt((e1[2] * e2[3] - e1[3] * e2[2]) ^ 2 + ny ^ 2 + (e1[1] * e2[2] - e1[2] * e2[1]) ^ 2)
    local k = 0.62 + 0.38 * abs(nl > 0 and ny / nl or 0)
    quad(v, V(p1[1], p1[2], p1[3], c, k), V(p2[1], p2[2], p2[3], c, k), V(p3[1], p3[2], p3[3], c, k), V(p4[1], p4[2], p4[3], c, k))
  end
  for i = 1, 4 do local j = i % 4 + 1; F(A[i], A[j], B[j], B[i]) end
  F(A[4], A[3], A[2], A[1]); F(B[1], B[2], B[3], B[4])
  return v
end

-- a box standing on the listing deck (its base follows the deck: tilted with the ship)
local function deckBox(v, h, x, z, w, d, ht, f, c, lift)
  local r = math.rad(f or 0)
  local ca, sa = cos(r), sin(r)
  local function P(px, pz, up)
    local X, Z = x + px * ca + pz * sa, z - px * sa + pz * ca
    return { X, M.deckY(h, X) - 0.2 + (lift or 0) + up, Z }
  end
  local hw, hd = w / 2, d / 2
  local b = { P(-hw, -hd, 0), P(hw, -hd, 0), P(hw, hd, 0), P(-hw, hd, 0) }
  local t = { P(-hw, -hd, ht), P(hw, -hd, ht), P(hw, hd, ht), P(-hw, hd, ht) }
  local function F(p1, p2, p3, p4, k) quad(v, V(p1[1], p1[2], p1[3], c, k), V(p2[1], p2[2], p2[3], c, k), V(p3[1], p3[2], p3[3], c, k), V(p4[1], p4[2], p4[3], c, k)) end
  F(t[1], t[2], t[3], t[4], 1.0)
  for i = 1, 4 do local j = i % 4 + 1; F(t[i], t[j], b[j], b[i], (i % 2 == 0) and 0.72 or 0.86) end
  -- planks' bands on the sides (a crate's slats)
  for k = 1, 2 do
    local y = ht * k / 3
    for i = 1, 4 do
      local j = i % 4 + 1
      local p1, p2 = b[i], b[j]
      local q1 = { p1[1], p1[2] + y - 0.5, p1[3] }
      local q2 = { p2[1], p2[2] + y - 0.5, p2[3] }
      local cc = { c[1] * 0.55, c[2] * 0.5, c[3] * 0.45 }
      -- pushed out a hair so the band shows over the side
      local ox, oz = (p1[1] + p2[1]) / 2 - x, (p1[3] + p2[3]) / 2 - z
      local ol = sqrt(ox * ox + oz * oz); ox, oz = ox / ol * 0.15, oz / ol * 0.15
      F({ q1[1] + ox, q1[2] + 1, q1[3] + oz }, { q2[1] + ox, q2[2] + 1, q2[3] + oz }, { q2[1] + ox, q2[2], q2[3] + oz }, { q1[1] + ox, q1[2], q1[3] + oz }, 1)
      local _ = cc
    end
  end
end

local WOOD = { 0.52, 0.36, 0.22 }
local DARK = { 0.2, 0.13, 0.08 }
local SIDE = { 0.3, 0.2, 0.13 }
local ROPE = { 0.36, 0.3, 0.2 }

function M.verts(h)
  local v = {}
  local pts = h.pts
  if not (pts and #pts >= 3) then return v end
  local x0, x1 = math.huge, -math.huge
  for _, q in ipairs(pts) do x0, x1 = min(x0, q[1]), max(x1, q[1]) end
  -- THE DECK: planks along z (bow to stern), dark seams between them, butt joints staggered plank by plank
  local pw = h.plank or 9
  local seam = h.seam or 52
  local k = 0
  local xa = x0 + 0.01
  while xa < x1 - 0.01 do
    k = k + 1
    local xb = min(x1 - 0.01, xa + pw)
    local la, ha = M.spanAt(pts, xa)
    local lb, hb = M.spanAt(pts, xb)
    if la and lb then
      local ya, yb = M.deckY(h, xa), M.deckY(h, xb)
      -- the seam (the gap's dark floor), then the plank a hair above it, inset
      quad(v, V(xa, ya - 0.15, la, DARK), V(xb, yb - 0.15, lb, DARK), V(xb, yb - 0.15, hb, DARK), V(xa, ya - 0.15, ha, DARK))
      local ia, ib = xa + 0.5, xb - 0.5
      local lia, hia = M.spanAt(pts, ia); local lib, hib = M.spanAt(pts, ib)
      if lia and lib then
        local zs = min(lia, lib)
        local ze = max(hia, hib)
        local off = hash(k, 3, 7) * seam
        local z = zs - off
        local seg = 0
        while z < ze do
          seg = seg + 1
          local z2 = z + seam
          local a0, a1 = max(z, lia), min(z2, hia)
          local b0, b1 = max(z, lib), min(z2, hib)
          if a1 > a0 + 0.3 and b1 > b0 + 0.3 then
            local tone = 0.78 + 0.3 * hash(k, seg, 11) - ((k % 2 == 0) and 0.05 or 0)
            local wet = 1 - 0.25 * max(0, min(1, (M.deckY(h, ia) - (h.wetBelow or -99)) < 0 and 1 or 0))
            local c = { WOOD[1] * tone * wet, WOOD[2] * tone * wet, WOOD[3] * tone * wet }
            local yia, yib = M.deckY(h, ia), M.deckY(h, ib)
            quad(v, V(ia, yia, a0 + 0.35, c), V(ib, yib, b0 + 0.35, c), V(ib, yib, b1 - 0.35, c), V(ia, yia, a1 - 0.35, c))
          end
          z = z2
        end
      end
    end
    xa = xb
  end
  -- THE SIDES: strakes from the deck's edge down under the water
  local keel = h.keel or -8
  local n = #pts
  for i = 1, n do
    local a, b = pts[i], pts[i % n + 1]
    local ya, yb = M.deckY(h, a[1]), M.deckY(h, b[1])
    if h.inner then
      -- kyogre9 (`inner = { h, rib? }`: a HOLD seen from inside): the planked side rising from the floor, strake by strake
      local IH = h.inner.h or 64
      local strakes = math.max(3, floor(IH / 8))
      for s = 0, strakes - 1 do
        local t0, t1 = s / strakes, (s + 1) / strakes
        local tone = 0.62 + 0.18 * hash(i, s, 4) + ((s % 2 == 0) and 0.06 or 0)
        local c = { WOOD[1] * tone, WOOD[2] * tone, WOOD[3] * tone }
        quad(v, V(a[1], ya + IH * t0, a[2], c), V(b[1], yb + IH * t0, b[2], c), V(b[1], yb + IH * t1 - 0.4, b[2], c), V(a[1], ya + IH * t1 - 0.4, a[2], c))
      end
    else
    local bands = 3
    for s = 0, bands - 1 do
      local t0, t1 = s / bands, (s + 1) / bands
      local c = (s % 2 == 0) and SIDE or { SIDE[1] * 0.8, SIDE[2] * 0.8, SIDE[3] * 0.8 }
      local function Y(y, t) return y + (keel - y) * t end
      quad(v, V(a[1], Y(ya, t0), a[2], c), V(b[1], Y(yb, t0), b[2], c), V(b[1], Y(yb, t1), b[2], c), V(a[1], Y(ya, t1), a[2], c))
    end
    -- the gunwale: a cap along the deck's edge
    M.beam(v, { a[1], ya + 0.6, a[2] }, { b[1], yb + 0.6, b[2] }, 2.4, { 0.4, 0.27, 0.16 })
    end
  end
  -- the hold's frames: ribs up the sides and beams across overhead (the deck above, open to the camera)
  if h.inner then
    local IH = h.inner.h or 64
    local step = h.inner.rib or 30
    local zl, zh = math.huge, -math.huge
    for _, q in ipairs(pts) do zl, zh = min(zl, q[2]), max(zh, q[2]) end
    local z = zl + step * 0.5
    while z < zh - 4 do
      -- the outline's x span at z (crossing of the outline's edges with the line z)
      local lo, hi
      for i = 1, n do
        local a, b = pts[i], pts[i % n + 1]
        if (a[2] <= z and b[2] > z) or (b[2] <= z and a[2] > z) then
          local x = a[1] + (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2])
          lo = lo and min(lo, x) or x; hi = hi and max(hi, x) or x
        end
      end
      if lo and hi then
        local RC = { 0.34, 0.23, 0.14 }
        M.beam(v, { lo + 2, M.deckY(h, lo), z }, { lo + 5, M.deckY(h, lo) + IH, z }, 4, RC)
        M.beam(v, { hi - 2, M.deckY(h, hi), z }, { hi - 5, M.deckY(h, hi) + IH, z }, 4, RC)
        -- (no beam across overhead: from the field camera's height it barred the whole view - played, the hold's first shots)
        -- a knee bracing each frame
        M.beam(v, { lo + 3, M.deckY(h, lo) + IH - 14, z }, { lo + 16, M.deckY(h, lo) + IH - 2, z }, 2.5, RC)
        M.beam(v, { hi - 3, M.deckY(h, hi) + IH - 14, z }, { hi - 16, M.deckY(h, hi) + IH - 2, z }, 2.5, RC)
      end
      z = z + step
    end
  end
  -- `bottom = true`: the hull's underside (seen from below the water: LQ08's grotto under the ship)
  if h.bottom then
    local Shape = require("src.colosseum.plus.ocean.OceanShape")
    local P = {}
    for _, q in ipairs(pts) do P[#P + 1] = q end
    local BOT = { 0.16, 0.12, 0.09 }
    for _, tri in ipairs(Shape.triangulate(P)) do
      local a, b, c = P[tri[1]], P[tri[2]], P[tri[3]]
      v[#v + 1] = V(a[1], keel, a[2], BOT); v[#v + 1] = V(b[1], keel, b[2], BOT); v[#v + 1] = V(c[1], keel, c[2], BOT)
    end
    -- the keel beam and weed on the planks
    local zl, zh = math.huge, -math.huge
    for _, q in ipairs(pts) do zl, zh = min(zl, q[2]), max(zh, q[2]) end
    M.beam(v, { 0, keel - 3, zl + 6 }, { 0, keel - 3, zh - 6 }, 7, { 0.22, 0.16, 0.1 })
  end
  -- THE RAIL: posts and a top rail along the outline, broken where `gaps` says (and never over the broken stern)
  local gaps = (h.rails and h.rails.gaps) or {}
  local function inGap(x, z)
    if h.stern and z > h.stern.z - 12 then return true end
    for _, gp in ipairs(gaps) do if z >= gp[1] and z <= gp[2] and (gp.side or 0) * x >= 0 then return true end end
    return false
  end
  local step = h.postStep or 16
  local posts = {}
  local acc = 0
  for i = 1, n do
    local a, b = pts[i], pts[i % n + 1]
    local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    local tt = acc
    while tt < L do
      local x, z = a[1] + (b[1] - a[1]) * tt / L, a[2] + (b[2] - a[2]) * tt / L
      -- set in from the edge a little
      posts[#posts + 1] = { x, z, gap = inGap(x, z) }
      tt = tt + step
    end
    acc = tt - L
  end
  local RH = h.railH or 9
  if h.inner then posts = {} end
  for i, p in ipairs(posts) do
    local y = M.deckY(h, p[1])
    if not p.gap then
      local lean = (hash(i, 5, 2) < 0.15) and 3 or 0 -- a few posts knocked askew
      M.beam(v, { p[1], y, p[2] }, { p[1] + lean, y + RH, p[2] + lean * 0.5 }, 1.6, { 0.42, 0.29, 0.17 })
      local q = posts[i % #posts + 1]
      if q and not q.gap and hash(i, 9, 4) > 0.1 then
        local yq = M.deckY(h, q[1])
        M.beam(v, { p[1], y + RH, p[2] }, { q[1], yq + RH, q[2] }, 1.4, { 0.46, 0.32, 0.19 })
        M.beam(v, { p[1], y + RH * 0.5, p[2] }, { q[1], yq + RH * 0.5, q[2] }, 0.9, { 0.4, 0.27, 0.16 })
      elseif q and not q.gap then
        -- a snapped rail: hanging down from this post
        M.beam(v, { p[1], y + RH, p[2] }, { (p[1] + q[1]) / 2, y + 1, (p[2] + q[2]) / 2 }, 1.2, { 0.4, 0.28, 0.17 })
      end
    end
  end
  -- THE MAST: the stump (leaning with the list), the snapped top lying across the deck into the sea, rigging
  local mast = h.mast
  if mast then
    local y = M.deckY(h, mast[1])
    local L = h.list
    local tilt = L and math.atan2(L[4] - L[2], L[3] - L[1]) or 0
    local top = { mast[1] - sin(tilt) * mast[3], y + cos(tilt) * mast[3], mast[2] }
    M.beam(v, { mast[1], y - 1, mast[2] }, top, 7, { 0.36, 0.24, 0.14 })
    -- kyogre9 (LQ08's ship, `whole = true`): a standing mast - two yards with furled sails, a crow's nest, a lamp
    if mast.whole then
      for k, fr in ipairs({ 0.55, 0.86 }) do
        local yy = y + mast[3] * fr
        local half = (k == 1) and 46 or 34
        M.beam(v, { top[1] * fr + mast[1] * (1 - fr) - half, yy, mast[2] }, { top[1] * fr + mast[1] * (1 - fr) + half, yy - 1, mast[2] }, 3, { 0.34, 0.23, 0.14 })
        M.beam(v, { top[1] * fr + mast[1] * (1 - fr) - half + 4, yy - 3, mast[2] + 1.5 }, { top[1] * fr + mast[1] * (1 - fr) + half - 4, yy - 3.5, mast[2] + 1.5 }, 4.5, { 0.74, 0.7, 0.6 })
      end
      local nx = top[1] * 0.93 + mast[1] * 0.07
      M.beam(v, { nx, y + mast[3] * 0.93 - 2, mast[2] }, { nx, y + mast[3] * 0.93 + 3, mast[2] }, 12, { 0.3, 0.2, 0.12 })
      M.beam(v, { top[1], top[2], top[3] }, { top[1], top[2] + 3, top[3] }, 2.5, { 1.0, 0.85, 0.4, 0.5 })
    end
    -- the splintered break: teeth round the top
    for t = 0, (mast.whole and -1 or 5) do
      local a = t / 6 * 2 * pi
      local bx, bz = top[1] + cos(a) * 2.6, top[3] + sin(a) * 2.6
      M.beam(v, { bx, top[2] - 1, bz }, { bx + cos(a) * 0.6, top[2] + 3 + hash(t, 1, 3) * 5, bz + sin(a) * 0.6 }, 1.4, { 0.48, 0.34, 0.2 })
    end
    -- the collar where it meets the deck
    M.beam(v, { mast[1] - 6, y, mast[2] }, { mast[1] + 6, y, mast[2] }, 3, DARK)
    M.beam(v, { mast[1], y, mast[2] - 6 }, { mast[1], y, mast[2] + 6 }, 3, DARK)
    if mast.fall then
      local fa = { top[1] + 2, top[2] - 6, top[3] + 3 }
      local fb = mast.fall
      local mid = { (fa[1] + fb[1]) / 2, max(M.deckY(h, (fa[1] + fb[1]) / 2) + 3, (fa[2] + fb[2]) / 2), (fa[3] + fb[3]) / 2 }
      M.beam(v, { mid[1], mid[2], mid[3] }, fb, 6, { 0.34, 0.23, 0.14 })
      M.beam(v, { mid[1], mid[2], mid[3] }, { mid[1] + (mid[1] - fb[1]) * 0.35, mid[2] + 4, mid[3] + (mid[3] - fb[3]) * 0.35 }, 6, { 0.34, 0.23, 0.14 })
      -- the yard (crossbeam) still lashed to the fallen top
      local dx, dz = fb[1] - mid[1], fb[3] - mid[3]
      local dl = sqrt(dx * dx + dz * dz)
      local px, pz = -dz / dl, dx / dl
      local yc = { mid[1] + dx * 0.55, (mid[2] + fb[2]) / 2 + 2, mid[3] + dz * 0.55 }
      M.beam(v, { yc[1] - px * 34, yc[2], yc[3] - pz * 34 }, { yc[1] + px * 34, yc[2] - 3, yc[3] + pz * 34 }, 3, { 0.36, 0.25, 0.15 })
      -- the torn sail draped over it
      local sc = { 0.78, 0.74, 0.62 }
      quad(v, V(yc[1] - px * 30, yc[2] + 0.5, yc[3] - pz * 30, sc), V(yc[1] + px * 30, yc[2] - 2.5, yc[3] + pz * 30, sc),
        V(yc[1] + px * 22 + dx * 0.18, yc[2] - 7, yc[3] + pz * 22 + dz * 0.18, sc, 0.85), V(yc[1] - px * 26 + dx * 0.2, yc[2] - 6, yc[3] - pz * 26 + dz * 0.2, sc, 0.85))
      -- rigging from the stump's top to the fallen yard and the rails
      M.beam(v, top, { yc[1] - px * 30, yc[2], yc[3] - pz * 30 }, 0.5, ROPE)
      M.beam(v, top, { yc[1] + px * 30, yc[2] - 2, yc[3] + pz * 30 }, 0.5, ROPE)
    end
    for _, r in ipairs(mast.stays or {}) do
      M.beam(v, top, { r[1], M.deckY(h, r[1]) + RH, r[2] }, 0.5, ROPE)
    end
  end
  -- CARGO: crates lashed on the listing deck (they tilt with it); HATCHES: raised coamings round a dark opening
  for _, c in ipairs(h.crates or {}) do
    local col = { 0.56 + hash(c[1], c[2], 1) * 0.1, 0.42, 0.25 }
    deckBox(v, h, c[1], c[2], c[3], c[4], c[5], c[6], col)
    if c.stack then deckBox(v, h, c[1] + 1, c[2] - 1, c[3] * 0.8, c[4] * 0.8, c[5] * 0.8, (c[6] or 0) + 14, { col[1] * 0.92, col[2] * 0.92, col[3] * 0.9 }, c[5]) end
  end
  for _, hc in ipairs(h.hatches or {}) do
    local x, z, w, d = hc[1], hc[2], hc[3], hc[4]
    local function Y(px) return M.deckY(h, px) end
    quad(v, V(x - w / 2, Y(x - w / 2) + 0.4, z - d / 2, { 0.05, 0.04, 0.03 }), V(x + w / 2, Y(x + w / 2) + 0.4, z - d / 2, { 0.05, 0.04, 0.03 }),
      V(x + w / 2, Y(x + w / 2) + 0.4, z + d / 2, { 0.05, 0.04, 0.03 }), V(x - w / 2, Y(x - w / 2) + 0.4, z + d / 2, { 0.05, 0.04, 0.03 }))
    local cc = { 0.38, 0.26, 0.15 }
    M.beam(v, { x - w / 2, Y(x - w / 2) + 1.5, z - d / 2 }, { x + w / 2, Y(x + w / 2) + 1.5, z - d / 2 }, 3, cc)
    M.beam(v, { x - w / 2, Y(x - w / 2) + 1.5, z + d / 2 }, { x + w / 2, Y(x + w / 2) + 1.5, z + d / 2 }, 3, cc)
    M.beam(v, { x - w / 2, Y(x - w / 2) + 1.5, z - d / 2 }, { x - w / 2, Y(x - w / 2) + 1.5, z + d / 2 }, 3, cc)
    M.beam(v, { x + w / 2, Y(x + w / 2) + 1.5, z - d / 2 }, { x + w / 2, Y(x + w / 2) + 1.5, z + d / 2 }, 3, cc)
    if hc.lid then -- the hatch's lid thrown back against the coaming
      M.beam(v, { x - w / 2, Y(x - w / 2) + 3, z + d / 2 + 2 }, { x + w / 2, Y(x + w / 2) + 3, z + d / 2 + 6 }, 4, { 0.44, 0.3, 0.18 })
    end
  end
  -- THE BROKEN STERN: torn plank ends past the break, sloping down into the water
  if h.stern then
    local zb = h.stern.z
    for t = 1, (h.stern.teeth or 14) do
      local x = x0 + (x1 - x0) * (t - 0.5) / (h.stern.teeth or 14)
      local lo, hi = M.spanAt(pts, x)
      if hi then
        local y = M.deckY(h, x)
        local len = 8 + hash(t, 2, 9) * 22
        M.beam(v, { x, y - 0.4, hi - 4 }, { x + (hash(t, 4, 1) - 0.5) * 6, y - 3 - hash(t, 6, 2) * 8, hi + len }, 3 + hash(t, 7, 3) * 3, { 0.42, 0.28, 0.17 })
      end
    end
    local _ = zb
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.verts = #v
  return M.place(h, v)
end
-- `at = { dx, dz }`: the whole ship moved (a far view of a ship whose own room is elsewhere: the Isles' outer reef)
function M.place(h, v)
  -- (a quad's corners are shared by its two triangles: each vertex table moved once - played: moved twice, the shoals'
  -- ship drew as a fan of spikes)
  if h.at then
    local dy, seen = h.at[3] or 0, {}
    for _, q in ipairs(v) do if not seen[q] then seen[q] = true; q[1] = q[1] + h.at[1]; q[2] = q[2] + dy; q[3] = q[3] + h.at[2] end end
  end
  return v
end
function M.ensure(h)
  if h.ship and not h.pts then local sp = h.ship; h.pts = M.outline(sp[1], sp[2], sp[3], sp[4], sp[5]) end
  return h
end

-- the sea washing over the low side: foam bands sliding in and out (additive; built per frame)
function M.wash(h, t)
  local v = {}
  local w = h.wash
  if not (w and h.pts) then return v end
  local side = w.side or 1
  local below = w.below or 6
  local width = w.w or 16
  local pts = h.pts
  local n = #pts
  for i = 1, n do
    local a, b = pts[i], pts[i % n + 1]
    if a[1] * side > 0 and b[1] * side > 0 and M.deckY(h, a[1]) < below and M.deckY(h, b[1]) < below then
      local reach = width * (0.55 + 0.45 * sin(t * 1.3 + a[2] * 0.035))
      local function inward(p) return p[1] - side * reach, p[2] end
      local ax2, az2 = inward(a)
      local bx2, bz2 = inward(b)
      local k = 0.22 + 0.12 * sin(t * 2.1 + a[2] * 0.08)
      local edge = { k, k * 1.05, k * 1.08, 1 }
      local fade = { 0, 0, 0, 1 }
      quad(v, V(a[1], M.deckY(h, a[1]) + 0.25, a[2], edge), V(b[1], M.deckY(h, b[1]) + 0.25, b[2], edge),
        V(bx2, M.deckY(h, bx2) + 0.25, bz2, fade), V(ax2, M.deckY(h, ax2) + 0.25, az2, fade))
    end
  end
  return M.place(h, v)
end

-- the walk's bands under a listing deck: the outline clipped to strips across x, each strip one tier (a step <= `rise`
-- between neighbours: walked without ramps). Pure (the room's data calls it).
local function clipX(P, xa, keepAbove)
  local out = {}
  local n = #P
  for i = 1, n do
    local a, b = P[i], P[i % n + 1]
    local ina = keepAbove and a[1] >= xa or (not keepAbove and a[1] <= xa)
    local inb = keepAbove and b[1] >= xa or (not keepAbove and b[1] <= xa)
    if ina then out[#out + 1] = { a[1], a[2] } end
    if ina ~= inb then
      local t = (xa - a[1]) / (b[1] - a[1])
      out[#out + 1] = { xa, a[2] + (b[2] - a[2]) * t }
    end
  end
  return out
end
function M.bands(pts, list, rise, inset)
  local x0, x1 = math.huge, -math.huge
  for _, q in ipairs(pts) do x0, x1 = min(x0, q[1]), max(x1, q[1]) end
  local L = list
  local total = abs(L[4] - L[2])
  local nb = max(1, math.ceil(total / (rise or 2)))
  local areas = {}
  for k = 1, nb do
    local xa = x0 + (x1 - x0) * (k - 1) / nb
    local xb = x0 + (x1 - x0) * k / nb
    local P = clipX(clipX(pts, xa - (k == 1 and 1 or 0), true), xb + (k == nb and 1 or 0), false)
    if #P >= 3 then
      local xm = (xa + xb) / 2
      local y = L[2] + (L[4] - L[2]) * (xm - L[1]) / (L[3] - L[1])
      areas[#areas + 1] = { "poly", h = floor(y + 0.5), pts = P }
    end
  end
  return areas
end
-- an outline pulled in by d toward its centroid-ish middle (the walk sits inside the drawn hull)
function M.inset(pts, d)
  local cx, cz = 0, 0
  for _, q in ipairs(pts) do cx, cz = cx + q[1], cz + q[2] end
  cx, cz = cx / #pts, cz / #pts
  local out = {}
  local n = #pts
  for i = 1, n do
    local a, p, b = pts[(i - 2) % n + 1], pts[i], pts[i % n + 1]
    local tx, tz = b[1] - a[1], b[2] - a[2]
    local tl = sqrt(tx * tx + tz * tz)
    local nx, nz = tz / tl, -tx / tl
    -- point the normal inward (toward the middle)
    if (cx - p[1]) * nx + (cz - p[2]) * nz < 0 then nx, nz = -nx, -nz end
    out[i] = { p[1] + nx * d, p[2] + nz * d }
  end
  return out
end
-- a ship's outline: bow at z0 (pointed, curved), the widest beam behind it, the stern at z1 (narrowing; `teeth` jag it)
function M.outline(cx, z0, z1, beam, opts)
  opts = opts or {}
  local pts = {}
  local N = opts.n or 18
  local function hb(u)
    local bow = opts.bow or 0.42
    local w = (u < bow) and (sin(u / bow * pi / 2) ^ 0.75) or 1
    if u > 0.78 then w = w * (1 - 0.18 * (u - 0.78) / 0.22) end
    return beam * w
  end
  for k = 0, N do local u = k / N; pts[#pts + 1] = { cx + hb(u), z0 + (z1 - z0) * u } end
  -- the broken stern: a jagged edge from starboard to port
  local teeth = opts.teeth or 7
  local w1 = hb(1)
  for k = 1, teeth - 1 do
    local x = cx + w1 - 2 * w1 * k / teeth
    pts[#pts + 1] = { x, z1 - ((k % 2 == 1) and (opts.bite or 18) * (0.5 + hash(k, 1, 5) * 0.5) or 0) }
  end
  for k = N, 0, -1 do local u = k / N; if u < 1 or true then pts[#pts + 1] = { cx - hb(u), z0 + (z1 - z0) * u } end end
  -- drop the duplicate bow tip
  if abs(pts[#pts][1] - pts[1][1]) < 1e-6 and abs(pts[#pts][2] - pts[1][2]) < 1e-6 then pts[#pts] = nil end
  return pts
end

return M
