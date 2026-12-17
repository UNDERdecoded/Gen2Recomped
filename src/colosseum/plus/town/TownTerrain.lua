-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 13 (CINDERSTEP POLISH): the TERRAIN of an assembled room past its flat slabs (COLOSSEUM_PLUS.md 16.18).
--
-- hm/HmDress builds an assembled room as axis boxes: a flat floor, flat-topped LEVELS with plain vertical sides, flat
-- PLATES. A room's `ground.terrain` record adds, at build time, to the same dressed mesh (so the field's own light
-- set lights it):
--
--   terrain = {
--     surfaces = { rock = <dress record>, bank = ..., steel = ..., rail = ..., <patch names> = ... },   -- BY REFERENCE
--     sink = u,            -- LAVA CHANNELS sunk u below the walkway: the floor (and level tops) under every fx.lava
--                          -- rect is cut away, banks of `bank` (rock fading to the glow) line the cut, a fall's
--                          -- level face is notched so the channel pours out of it (town/TownFx lowers the lava)
--     cliffs = { surface = "rock", skip = { { x0, z0, x1, z1 } } }, -- ROCK FACES on every level side that drops
--                          -- (jagged, displaced, an uneven lip over the slab's edge, scree at the foot); not where a
--                          -- ramp / a fall meets the face, not inside the room's walls
--     patches = { { x, z, r, y?, s = "ash", tint = { r, g, b }?, seed? } },      -- ground cover: irregular blobs
--     paths = { { pts = { { x, z } ... }, w = u, y?, s = "paving", tint? } },    -- walkways (paving / scorched)
--     bridges = { { x0, z0, x1, z1, y, axis = "x" | "z" } },  -- METAL bridges over the plates of the same box: riveted
--                          -- girders under the deck's long sides, posts + two rails (drawn only: the lava's blocks keep
--                          -- everyone on the deck; nothing here collides)
--     lumps = { { x, z, y?, r, h, n? } },  -- rock mounds (the foreground, the pools' rims)
--   }
--
-- Everything is original geometry; every picture is a disc atlas sub-rectangle named by room / material / texels
-- (hm/HmDress.resolve) - nothing from the disc is stored. Pure helpers are exported for the tests.

local M = {}
M.stats = { builds = 0, cut = 0, banks = 0, cliffs = 0, patches = 0, bridges = 0, lumps = 0, tris = 0, ms = 0 }
local sin, cos, floor, min, max, abs, sqrt = math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.sqrt
local EPS = 0.01

-- ---- noise --------------------------------------------------------------------------------------------------
local function hash2(x, z, s)
  local n = sin(x * 12.9898 + z * 78.233 + (s or 0) * 37.719) * 43758.5453
  return n - floor(n)
end
M.hash2 = hash2
local function vnoise(x, z, s)
  local ix, iz = floor(x), floor(z)
  local fx, fz = x - ix, z - iz
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b, c, d = hash2(ix, iz, s), hash2(ix + 1, iz, s), hash2(ix, iz + 1, s), hash2(ix + 1, iz + 1, s)
  return a + (b - a) * fx + (c - a) * fz + (a - b - c + d) * fx * fz
end
M.vnoise = vnoise

-- ---- vertex writing (HmModels' layout: x y z, u v, r g b a (bytes), nx ny nz) -------------------------------------
local function put(B, p, u, v, c, n)
  local t, k = B.v, B.n
  t[k + 1], t[k + 2], t[k + 3] = p[1], p[2], p[3]
  t[k + 4], t[k + 5] = u, v
  t[k + 6], t[k + 7], t[k + 8], t[k + 9] = c[1], c[2], c[3], c[4] or 255
  t[k + 10], t[k + 11], t[k + 12] = n[1], n[2], n[3]
  B.n = k + 12
end
local function norm(x, y, z)
  local l = sqrt(x * x + y * y + z * z)
  if l < 1e-9 then return { 0, 1, 0 } end
  return { x / l, y / l, z / l }
end
-- a quad p1..p4 with uvs uv1..uv4, its flat normal turned toward `want`
local function quad(B, p1, p2, p3, p4, uv1, uv2, uv3, uv4, c, want)
  local ax, ay, az = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
  local bx, by, bz = p4[1] - p1[1], p4[2] - p1[2], p4[3] - p1[3]
  local n = norm(ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx)
  if want and n[1] * want[1] + n[2] * want[2] + n[3] * want[3] < 0 then n = { -n[1], -n[2], -n[3] } end
  put(B, p1, uv1[1], uv1[2], c, n); put(B, p2, uv2[1], uv2[2], c, n); put(B, p3, uv3[1], uv3[2], c, n)
  put(B, p1, uv1[1], uv1[2], c, n); put(B, p3, uv3[1], uv3[2], c, n); put(B, p4, uv4[1], uv4[2], c, n)
end
-- a texel rect r = { u0, u1, v0, v1 }: the uv of tile-fractions (fa across, fb up; fb = 0 the image's lower edge)
local function ruv(r, fa, fb) return { r[1] + (r[2] - r[1]) * fa, r[4] - (r[4] - r[3]) * fb } end

-- a GRID surface: P(a, b) -> point over a in [0, lu], b in [0, lv]; cells of da x db that never straddle a tile
-- (tu x tv); each cell shows its part of the rectangle (so a partial tile shows a partial picture, nothing stretches)
local function cuts(len, step, tile)
  local out, a = { 0 }, 0
  while a < len - EPS do
    local nxt = min(len, (floor(a / step + EPS) + 1) * step)
    local tb = (floor(a / tile + EPS) + 1) * tile
    if tb < nxt - EPS then nxt = tb end
    out[#out + 1] = nxt
    a = nxt
  end
  return out
end
M.cuts = cuts
local function grid(B, S, lu, lv, da, db, tu, tv, P, c, want, colorAt)
  local as, bs = cuts(lu, da, tu), cuts(lv, db, tv)
  local pts = {}
  for i = 1, #as do pts[i] = {}; for j = 1, #bs do pts[i][j] = P(as[i], bs[j]) end end
  local r = S.rect
  local n = 0
  for i = 1, #as - 1 do
    local ta = floor(as[i] / tu + EPS) * tu
    for j = 1, #bs - 1 do
      local tb = floor(bs[j] / tv + EPS) * tv
      local fa0, fa1 = (as[i] - ta) / tu, (as[i + 1] - ta) / tu
      local fb0, fb1 = (bs[j] - tb) / tv, (bs[j + 1] - tb) / tv
      local cc = colorAt and colorAt(as[i], bs[j]) or c
      quad(B, pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1],
        ruv(r, fa0, fb0), ruv(r, fa1, fb0), ruv(r, fa1, fb1), ruv(r, fa0, fb1), cc, want)
      n = n + 2
    end
  end
  return n
end
M.grid = grid

-- ---- interval helpers --------------------------------------------------------------------------------------------
-- [a, b] minus a list of { c, d } intervals -> list of { a', b' } (pieces shorter than minLen dropped)
function M.subtract(a, b, list, minLen)
  local segs = { { a, b } }
  for _, cut in ipairs(list or {}) do
    local c, d = min(cut[1], cut[2]), max(cut[1], cut[2])
    local nx = {}
    for _, s in ipairs(segs) do
      if d <= s[1] + EPS or c >= s[2] - EPS then nx[#nx + 1] = s
      else
        if c > s[1] + EPS then nx[#nx + 1] = { s[1], c } end
        if d < s[2] - EPS then nx[#nx + 1] = { d, s[2] } end
      end
    end
    segs = nx
  end
  local out = {}
  for _, s in ipairs(segs) do if s[2] - s[1] >= (minLen or 0.5) then out[#out + 1] = s end end
  return out
end

-- the lava rects of a room as HOLES { x0, z0, x1, z1, y }
function M.holes(fx)
  local out = {}
  for _, l in ipairs(fx and fx.lava or {}) do
    out[#out + 1] = { min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4]), l[5] or 0 }
  end
  return out
end

-- the ground height at (x, z) from the room's levels (the highest level holding the point; 0 outside)
function M.heightAt(def, x, z)
  local h = 0
  for _, l in ipairs(def.levels or {}) do
    if x >= l[1] - EPS and x <= l[3] + EPS and z >= l[2] - EPS and z <= l[4] + EPS and (l[5] or 30) > h then h = l[5] or 30 end
  end
  return h
end
local function inWalls(def, x, z)
  for _, w in ipairs(def.walls or {}) do if x > w[1] + EPS and x < w[3] - EPS and z > w[2] + EPS and z < w[4] - EPS then return true end end
  return x < def.x0 - EPS or x > def.x1 + EPS or z < def.z0 - EPS or z > def.z1 + EPS
end

-- ---- CUTTING: the floor / level tops under the sunk lava, and the level faces behind a fall ----------------------
-- a quad of 6 verts (M.face order: p1, p2, p3, p1, p3, p4) starting at vertex index k (0-based) of a part's array
local function quadAt(t, k)
  local function V(i) local o = (k + i) * 12; return { t[o + 1], t[o + 2], t[o + 3], t[o + 4], t[o + 5], t[o + 6], t[o + 7], t[o + 8], t[o + 9], t[o + 10], t[o + 11], t[o + 12] } end
  return V(0), V(1), V(2), V(5)
end
-- bilinear attribute over an axis rect from its four corners (any order): attr(x, y) with x / y the plane's axes
local function bilinear(cs, ia, ib)
  local a0, a1, b0, b1 = math.huge, -math.huge, math.huge, -math.huge
  for _, c in ipairs(cs) do a0, a1, b0, b1 = min(a0, c[ia]), max(a1, c[ia]), min(b0, c[ib]), max(b1, c[ib]) end
  local function corner(wa, wb)
    for _, c in ipairs(cs) do if abs(c[ia] - wa) < 1e-4 and abs(c[ib] - wb) < 1e-4 then return c end end
    return cs[1]
  end
  local c00, c10, c11, c01 = corner(a0, b0), corner(a1, b0), corner(a1, b1), corner(a0, b1)
  return a0, a1, b0, b1, function(a, b, idx)
    local s = (a1 - a0) > 1e-6 and (a - a0) / (a1 - a0) or 0
    local u = (b1 - b0) > 1e-6 and (b - b0) / (b1 - b0) or 0
    return (c00[idx] * (1 - s) + c10[idx] * s) * (1 - u) + (c01[idx] * (1 - s) + c11[idx] * s) * u
  end
end
-- cut holes (axis rects in a plane) out of a part: plane = "y" (horizontal quads at height h) or "z" (vertical
-- quads at z = c); holes = { { a0, b0, a1, b1, at } } in the plane's axes (y: x / z; z: x / y), `at` the plane value
function M.cutPart(t, nverts, holes, plane)
  local ia, ib, ic = 1, 3, 2
  if plane == "z" then ia, ib, ic = 1, 2, 3 end
  local out, on = {}, 0
  local cutN = 0
  local function emit(v)
    for i = 1, 12 do out[on + i] = v[i] end
    on = on + 12
  end
  local k = 0
  while k + 6 <= nverts do
    local p1, p2, p3, p4 = quadAt(t, k)
    local cs = { p1, p2, p3, p4 }
    local flat = abs(p1[ic] - p2[ic]) < 0.02 and abs(p1[ic] - p3[ic]) < 0.02 and abs(p1[ic] - p4[ic]) < 0.02
    local hits = {}
    if flat then
      local a0, a1, b0, b1 = math.huge, -math.huge, math.huge, -math.huge
      for _, c in ipairs(cs) do a0, a1, b0, b1 = min(a0, c[ia]), max(a1, c[ia]), min(b0, c[ib]), max(b1, c[ib]) end
      for _, h in ipairs(holes) do
        if abs((h[5] or 0) - p1[ic]) < 0.6 and h[3] > a0 + EPS and h[1] < a1 - EPS and h[4] > b0 + EPS and h[2] < b1 - EPS then hits[#hits + 1] = h end
      end
    end
    if #hits == 0 then
      for i = 0, 5 do local o = (k + i) * 12; for j = 1, 12 do out[on + j] = t[o + j] end; on = on + 12 end
    else
      cutN = cutN + 1
      local a0, a1, b0, b1, at = bilinear(cs, ia, ib)
      local as, bs = { a0, a1 }, { b0, b1 }
      for _, h in ipairs(hits) do
        if h[1] > a0 and h[1] < a1 then as[#as + 1] = h[1] end
        if h[3] > a0 and h[3] < a1 then as[#as + 1] = h[3] end
        if h[2] > b0 and h[2] < b1 then bs[#bs + 1] = h[2] end
        if h[4] > b0 and h[4] < b1 then bs[#bs + 1] = h[4] end
      end
      table.sort(as); table.sort(bs)
      local c = p1[ic]
      local nrm = { p1[10], p1[11], p1[12] }
      for i = 1, #as - 1 do
        for j = 1, #bs - 1 do
          local x0, x1, y0, y1 = as[i], as[i + 1], bs[j], bs[j + 1]
          if x1 - x0 > EPS and y1 - y0 > EPS then
            local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            local inHole = false
            for _, h in ipairs(hits) do if cx > h[1] and cx < h[3] and cy > h[2] and cy < h[4] then inHole = true; break end end
            if not inHole then
              local function V(a, b)
                local v = {}
                v[ia], v[ib], v[ic] = a, b, c
                for idx = 4, 9 do v[idx] = at(a, b, idx) end
                v[10], v[11], v[12] = nrm[1], nrm[2], nrm[3]
                return v
              end
              local q1, q2, q3, q4 = V(x0, y0), V(x1, y0), V(x1, y1), V(x0, y1)
              emit(q1); emit(q2); emit(q3); emit(q1); emit(q3); emit(q4)
            end
          end
        end
      end
    end
    k = k + 6
  end
  -- (a trailing partial group, if any, is kept)
  for i = k, nverts - 1 do local o = i * 12; for j = 1, 12 do out[on + j] = t[o + j] end; on = on + 12 end
  return out, on / 12, cutN
end

-- ---- building blocks --------------------------------------------------------------------------------------------
-- the bank walls of the sunk channels: for every hole side, the parts not joined to another hole at the same level
-- nor under a fall, a wall from y - sink to y facing the lava
function M.bankSegments(holes, falls, sink)
  local out = {}
  for hi, h in ipairs(holes) do
    local y = h[5]
    local sides = {
      { axis = "z", c = h[2], a0 = h[1], a1 = h[3], out = -1 },   -- north side (z0), the lava lies at +z
      { axis = "z", c = h[4], a0 = h[1], a1 = h[3], out = 1 },    -- south side (z1)
      { axis = "x", c = h[1], a0 = h[2], a1 = h[4], out = -1 },   -- west
      { axis = "x", c = h[3], a0 = h[2], a1 = h[4], out = 1 },    -- east
    }
    for _, sd in ipairs(sides) do
      local cutsL = {}
      for oi, o in ipairs(holes) do
        if oi ~= hi and abs(o[5] - y) < 0.6 then
          if sd.axis == "z" then
            local beyond = (sd.out > 0) and (o[4] > sd.c + EPS) or (o[2] < sd.c - EPS)
            if o[2] <= sd.c + EPS and o[4] >= sd.c - EPS and beyond then cutsL[#cutsL + 1] = { o[1], o[3] } end
          else
            local beyond = (sd.out > 0) and (o[3] > sd.c + EPS) or (o[1] < sd.c - EPS)
            if o[1] <= sd.c + EPS and o[3] >= sd.c - EPS and beyond then cutsL[#cutsL + 1] = { o[2], o[4] } end
          end
        end
      end
      for _, fl in ipairs(falls or {}) do
        local top = max(fl[4], fl[5])
        if sd.axis == "z" and abs(fl[3] - sd.c) < 2 and abs(top - y) < 0.6 then cutsL[#cutsL + 1] = { fl[1], fl[2] } end
      end
      for _, s in ipairs(M.subtract(sd.a0, sd.a1, cutsL, 0.5)) do
        out[#out + 1] = { axis = sd.axis, c = sd.c, a0 = s[1], a1 = s[2], y0 = y - sink, y1 = y, inward = -sd.out }
      end
    end
  end
  return out
end

-- the visible drops of the levels: { axis, c, a0, a1, y0 (foot), y1 (top), out = +-1 } per side piece
function M.cliffSegments(def, fx, skip)
  local out = {}
  local ramps = def.ramps or {}
  for _, l in ipairs(def.levels or {}) do
    local top = l[5] or 30
    local sides = {
      { axis = "z", c = l[2], a0 = l[1], a1 = l[3], out = -1 },
      { axis = "z", c = l[4], a0 = l[1], a1 = l[3], out = 1 },
      { axis = "x", c = l[1], a0 = l[2], a1 = l[4], out = -1 },
      { axis = "x", c = l[3], a0 = l[2], a1 = l[4], out = 1 },
    }
    for _, sd in ipairs(sides) do
      -- sample the ground just outside the side every 8 u: runs of the same foot height with a real drop
      local cutsL = {}
      for _, r in ipairs(ramps) do
        if sd.axis == "z" and r[1] < sd.a1 and r[3] > sd.a0 and (abs(r[2] - sd.c) < 3 or abs(r[4] - sd.c) < 3) then cutsL[#cutsL + 1] = { r[1] - 3, r[3] + 3 } end
        if sd.axis == "x" and r[2] < sd.a1 and r[4] > sd.a0 and (abs(r[1] - sd.c) < 3 or abs(r[3] - sd.c) < 3) then cutsL[#cutsL + 1] = { r[2] - 3, r[4] + 3 } end
      end
      for _, fl in ipairs(fx and fx.falls or {}) do
        if sd.axis == "z" and abs(fl[3] - sd.c) < 2 then cutsL[#cutsL + 1] = { fl[1] - 1, fl[2] + 1 } end
      end
      for _, h in ipairs(M.holes(fx)) do -- (a sunk channel running out over the edge is its own bank)
        if sd.axis == "z" and h[2] <= sd.c + EPS and h[4] >= sd.c - EPS then cutsL[#cutsL + 1] = { h[1], h[3] } end
        if sd.axis == "x" and h[1] <= sd.c + EPS and h[3] >= sd.c - EPS then cutsL[#cutsL + 1] = { h[2], h[4] } end
      end
      for _, s in ipairs(skip or {}) do
        if sd.axis == "z" and sd.c >= s[2] and sd.c <= s[4] then cutsL[#cutsL + 1] = { s[1], s[3] } end
        if sd.axis == "x" and sd.c >= s[1] and sd.c <= s[3] then cutsL[#cutsL + 1] = { s[2], s[4] } end
      end
      for _, seg in ipairs(M.subtract(sd.a0, sd.a1, cutsL, 6)) do
        local a = seg[1]
        local runStart, runFoot = nil, nil
        local function flush(aEnd)
          if runStart and runFoot and top - runFoot > 3 and aEnd - runStart >= 6 then
            out[#out + 1] = { axis = sd.axis, c = sd.c, a0 = runStart, a1 = aEnd, y0 = runFoot, y1 = top, out = sd.out }
          end
        end
        while a < seg[2] - EPS do
          local b = min(seg[2], a + 8)
          local m = (a + b) / 2
          local px, pz
          if sd.axis == "z" then px, pz = m, sd.c + sd.out * 2 else px, pz = sd.c + sd.out * 2, m end
          local foot = nil
          if not inWalls(def, px, pz) then foot = M.heightAt(def, px, pz) end
          if foot ~= runFoot or foot == nil then
            flush(a)
            runStart, runFoot = (foot ~= nil) and a or nil, foot
          end
          a = b
        end
        flush(seg[2])
      end
    end
  end
  return out
end

-- a rock face over a cliff segment: displaced outward, an uneven lip curling over the top edge, scree at the foot
local function cliffFace(B, S, sg, seed)
  local L, H = sg.a1 - sg.a0, sg.y1 - sg.y0
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local o = sg.out
  local function P(a, b)
    local wa = sg.a0 + a
    local t = b / H
    local n1 = vnoise(wa / 9, (sg.y0 + b) / 7, seed)
    local n2 = vnoise(wa / 23, (sg.y0 + b) / 17, seed + 3)
    local n3 = vnoise(wa / 4, (sg.y0 + b) / 4, seed + 9)
    local d = 0.6 + 3.4 * n1 + 2.6 * n2 + 1.2 * n3
    -- scree flare at the foot, a lip over the top (it rises past the slab's edge a little, unevenly)
    d = d + 4.5 * max(0, 1 - t * 4) ^ 2
    local y = sg.y0 + b
    -- the ends tuck back into the face (no floating edge)
    local endK = min(1, a / 3, (L - a) / 3)
    d = d * max(0, endK)
    if b >= H - 0.01 then y = sg.y1 + (0.4 + 3.0 * vnoise(wa / 5, 1, seed + 7)) * endK; d = d * 0.55 end
    if b <= 0.01 then y = sg.y0 - 0.2 end
    if sg.axis == "z" then return { wa, y, sg.c + o * d } end
    return { sg.c + o * d, y, wa }
  end
  local want = sg.axis == "z" and { 0, 0, o } or { o, 0, 0 }
  local c = { 214, 206, 200 }
  local n = grid(B, S, L, H, tu / 4, tv / 3, tu, tv, P, c, want, function(a, b)
    local k = 0.78 + 0.3 * vnoise((sg.a0 + a) / 13, (sg.y0 + b) / 11, seed + 11)
    local top = (b > H - tv / 3) and 1.08 or 1
    return { min(255, floor(214 * k * top)), min(255, floor(204 * k * top)), min(255, floor(198 * k * top)) }
  end)
  -- the lip: a short overhanging cap from the face back onto the top (breaks the slab's straight edge)
  local function Q(a, b)
    local wa = sg.a0 + a
    local endK = min(1, a / 3, (L - a) / 3)
    local back = (b / 2) * (2 + 3 * vnoise(wa / 7, 3, seed + 5))
    local y = sg.y1 + (0.4 + 3.0 * vnoise(wa / 5, 1, seed + 7)) * endK * (1 - b / 2 * 0.7)
    local d = (0.6 + 3.4 * vnoise(wa / 9, sg.y1 / 7, seed) + 2.6 * vnoise(wa / 23, sg.y1 / 17, seed + 3) + 1.2 * vnoise(wa / 4, sg.y1 / 4, seed + 9)) * 0.55 * max(0, endK)
    local off = d - back
    if sg.axis == "z" then return { wa, y, sg.c + o * off } end
    return { sg.c + o * off, y, wa }
  end
  n = n + grid(B, S, L, 2, tu / 4, 2, tu, tv, Q, c, { 0, 1, 0 })
  return n
end

-- a ground blob (patch): grid cells of the surface's tile clipped by an uneven radius (a ragged outline)
local function patch(B, S, p, seed)
  local r = p.r
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local step = max(3, min(6, min(tu, tv) / 4)) -- (small cells: a rounder outline)
  local y = (p.y or 0) + (p.lift or 0.12)
  local x0, z0 = p.x - r, p.z - r
  local function rad(ang) return r * (0.62 + 0.38 * vnoise(cos(ang) * 1.7 + 5, sin(ang) * 1.7 + 5, seed)) end
  local c = p.tint or { 236, 236, 236 }
  local n = 0
  local rect = S.rect
  local nx, nz = math.ceil(2 * r / step), math.ceil(2 * r / step)
  for i = 0, nx - 1 do
    for j = 0, nz - 1 do
      local ax, az = x0 + i * step, z0 + j * step
      local cx, cz = ax + step / 2, az + step / 2
      local dx, dz = cx - p.x, cz - p.z
      local d = sqrt(dx * dx + dz * dz)
      if d <= rad(math.atan2(dz, dx)) and not (p.clip and not p.clip(cx, cz)) then
        local bx, bz = ax + step, az + step
        local fu0 = (ax - floor(ax / tu) * tu) / tu
        local fu1 = fu0 + step / tu
        local fv0 = (az - floor(az / tv) * tv) / tv
        local fv1 = fv0 + step / tv
        if fu1 > 1 + EPS then fu0, fu1 = 0, step / tu end
        if fv1 > 1 + EPS then fv0, fv1 = 0, step / tv end
        quad(B, { ax, y, az }, { bx, y, az }, { bx, y, bz }, { ax, y, bz }, ruv(rect, fu0, fv0), ruv(rect, fu1, fv0), ruv(rect, fu1, fv1), ruv(rect, fu0, fv1), c, { 0, 1, 0 })
        n = n + 2
      end
    end
  end
  return n
end

-- a walkway strip along a polyline (paving / scorched earth), cut into tile-sized pieces
local function path(B, S, p)
  local w = p.w or 20
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local y = (p.y or 0) + (p.lift or 0.16)
  local c = p.tint or { 236, 236, 236 }
  local n = 0
  for i = 1, #p.pts - 1 do
    local a, b = p.pts[i], p.pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local L = sqrt(dx * dx + dz * dz)
    if L > 0.5 then
      local ux, uz = dx / L, dz / L
      local px, pz = -uz, ux
      local ya, yb = a[3] or y, b[3] or y
      local ext = (i < #p.pts - 1) and w / 2 or 0 -- overlap the joints
      local function P(s, t)
        local k = s / (L + ext)
        local yy = ya + (yb - ya) * min(1, k)
        return { a[1] + ux * s + px * (t - w / 2), yy, a[2] + uz * s + pz * (t - w / 2) }
      end
      n = n + grid(B, S, L + ext, w, tu, tv, tu, tv, P, c, { 0, 1, 0 })
    end
  end
  return n
end

-- a rock mound: a ring of displaced vertices around a raised centre (planar uv into the rock rectangle)
local function lump(B, S, k, seed)
  local N = k.n or 9
  local r, h = k.r or 8, k.h or 5
  local y = k.y or 0
  local ring, top = {}, {}
  for i = 0, N - 1 do
    local a = i / N * math.pi * 2
    local rr = r * (0.75 + 0.45 * hash2(i, seed, 3))
    ring[i] = { k.x + cos(a) * rr, y - 0.5, k.z + sin(a) * rr }
    local tr = rr * (0.35 + 0.25 * hash2(i, seed, 5))
    top[i] = { k.x + cos(a + 0.3) * tr, y + h * (0.65 + 0.35 * hash2(i, seed, 7)), k.z + sin(a + 0.3) * tr }
  end
  local apex = { k.x + (hash2(seed, 1, 9) - 0.5) * r * 0.3, y + h, k.z + (hash2(seed, 2, 9) - 0.5) * r * 0.3 }
  local rect = S.rect
  local function uv(p) local fu = ((p[1] - k.x) / (2.2 * r)) + 0.5; local fv = ((p[2] - y) / (h * 1.4)) * 0.5 + ((p[3] - k.z) / (4.4 * r)) + 0.25; return ruv(rect, max(0, min(1, fu)), max(0, min(1, fv))) end
  local c = k.tint or { 196, 188, 182 }
  local n = 0
  for i = 0, N - 1 do
    local j = (i + 1) % N
    local p1, p2, p3, p4 = ring[i], ring[j], top[j], top[i]
    local mx, mz = (p1[1] + p2[1]) / 2 - k.x, (p1[3] + p2[3]) / 2 - k.z
    quad(B, p1, p2, p3, p4, uv(p1), uv(p2), uv(p3), uv(p4), c, { mx, 0.4, mz })
    quad(B, p4, p3, apex, apex, uv(p4), uv(p3), uv(apex), uv(apex), { min(255, c[1] + 18), min(255, c[2] + 18), min(255, c[3] + 18) }, { mx, 1, mz })
    n = n + 4
  end
  return n
end

-- a textured axis box (sides, top, bottom) -> tris
function M.sbox(B, S, ax, ay, az, bx, by, bz)
  local n = 0
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local faces = {
    { { ax, ay, bz }, { 1, 0, 0 }, bx - ax, { 0, 0, 1 } }, { { bx, ay, az }, { -1, 0, 0 }, bx - ax, { 0, 0, -1 } },
    { { ax, ay, az }, { 0, 0, 1 }, bz - az, { -1, 0, 0 } }, { { bx, ay, bz }, { 0, 0, -1 }, bz - az, { 1, 0, 0 } },
  }
  for _, fc in ipairs(faces) do
    local o, U, L, nn = fc[1], fc[2], fc[3], fc[4]
    n = n + grid(B, S, L, by - ay, tu, tv, tu, tv, function(a, b) return { o[1] + U[1] * a, o[2] + b, o[3] + U[3] * a } end, { 210, 206, 204 }, nn)
  end
  n = n + grid(B, S, bx - ax, bz - az, tu, tv, tu, tv, function(a, b) return { ax + a, by, az + b } end, { 226, 222, 220 }, { 0, 1, 0 })
  n = n + grid(B, S, bx - ax, bz - az, tu, tv, tu, tv, function(a, b) return { ax + a, ay, az + b } end, { 150, 146, 144 }, { 0, -1, 0 })
  return n
end

-- a RAILING along an axis line (posts every 12 u, a top rail and a mid rail) -> tris
function M.railing(B, S, r)
  local x0, z0, x1, z1, y = r[1], r[2], r[3], r[4], r[5] or 0
  local n = 0
  if abs(z1 - z0) < abs(x1 - x0) then
    local a, b = min(x0, x1), max(x0, x1)
    for x = a, b + 0.1, 12 do local xx = min(x, b - 1.2); n = n + M.sbox(B, S, xx, y, z0 - 0.6, xx + 1.2, y + 10, z0 + 0.6) end
    n = n + M.sbox(B, S, a, y + 9, z0 - 0.5, b, y + 10.4, z0 + 0.5)
    n = n + M.sbox(B, S, a, y + 4.5, z0 - 0.35, b, y + 5.4, z0 + 0.35)
  else
    local a, b = min(z0, z1), max(z0, z1)
    for z = a, b + 0.1, 12 do local zz = min(z, b - 1.2); n = n + M.sbox(B, S, x0 - 0.6, y, zz, x0 + 0.6, y + 10, zz + 1.2) end
    n = n + M.sbox(B, S, x0 - 0.5, y + 9, a, x0 + 0.5, y + 10.4, b)
    n = n + M.sbox(B, S, x0 - 0.35, y + 4.5, a, x0 + 0.35, y + 5.4, b)
  end
  return n
end

-- a METAL BRIDGE over its plate: girders under both long sides, cross beams, posts and two rails each side
local function bridge(Bs, Ss, br)
  local x0, z0, x1, z1, y = br[1], br[2], br[3], br[4], br[5] or 1.4
  local along = br.axis or ((z1 - z0) >= (x1 - x0) and "z" or "x")
  local steel, rail = Ss.steel, Ss.rail or Ss.steel
  local Bst, Brl = Bs.steel, Bs.rail or Bs.steel
  local n = 0
  local function box(B, S, ax, ay, az, bx, by, bz) n = n + M.sbox(B, S, ax, ay, az, bx, by, bz) end
  local depth = br.depth or 6
  if along == "z" then
    for _, sx in ipairs({ x0, x1 - 2.2 }) do
      box(Bst, steel, sx, y - depth, z0 - 4, sx + 2.2, y, z1 + 4)                       -- girder
      for z = z0, z1 + 0.1, 12 do
        local zz = min(z, z1 - 1.2)
        box(Brl, rail, sx + 0.4, y, zz, sx + 1.8, y + 11, zz + 1.4)                     -- post
      end
      box(Brl, rail, sx + 0.5, y + 10, z0, sx + 1.7, y + 11.4, z1)                       -- top rail
      box(Brl, rail, sx + 0.7, y + 5, z0, sx + 1.5, y + 6, z1)                           -- mid rail
    end
    for z = z0 + 6, z1 - 4, 14 do box(Bst, steel, x0 + 2, y - depth * 0.6, z, x1 - 2, y - 0.2, z + 2) end -- cross beams
  else
    for _, sz in ipairs({ z0, z1 - 2.2 }) do
      box(Bst, steel, x0 - 4, y - depth, sz, x1 + 4, y, sz + 2.2)
      for x = x0, x1 + 0.1, 12 do
        local xx = min(x, x1 - 1.2)
        box(Brl, rail, xx, y, sz + 0.4, xx + 1.4, y + 11, sz + 1.8)
      end
      box(Brl, rail, x0, y + 10, sz + 0.5, x1, y + 11.4, sz + 1.7)
      box(Brl, rail, x0, y + 5, sz + 0.7, x1, y + 6, sz + 1.5)
    end
    for x = x0 + 6, x1 - 4, 14 do box(Bst, steel, x, y - depth * 0.6, z0 + 2, x + 2, y - 0.2, z1 - 2) end
  end
  return n
end

-- a TUNNEL MOUTH into a face at z (the face looking +z): the face is notched by the caller; here the recess - floor,
-- sides, ceiling - darkening to black at its back (the way on into the mountain)
local function mouth(B, S, m)
  local x0, x1, y, h, z, dep = m.x0, m.x1, m.y or 0, m.h or 26, m.z, m.depth or 20
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local function shade(b) local k = max(0.03, 1 - b / dep) ^ 1.7; local v = floor(200 * k); return { v, floor(v * 0.9), floor(v * 0.85) } end
  local n = 0
  -- floor (b = depth back from the face)
  n = n + grid(B, S, x1 - x0, dep, tu, tv, tu, tv, function(a, b) return { x0 + a, y + 0.05, z - b } end, nil, { 0, 1, 0 }, function(a, b) return shade(b) end)
  -- ceiling (a slight arch: lower at the sides)
  n = n + grid(B, S, x1 - x0, dep, (x1 - x0) / 4, tv, tu, tv, function(a, b)
    local u = a / (x1 - x0)
    return { x0 + a, y + h - 6 * (2 * u - 1) ^ 2, z - b }
  end, nil, { 0, -1, 0 }, function(a, b) return shade(b) end)
  -- the two sides
  for _, sx in ipairs({ x0, x1 }) do
    n = n + grid(B, S, dep, h, tv, tv, tu, tv, function(a, b) return { sx, y + b, z - a } end, nil, { sx == x0 and 1 or -1, 0, 0 }, function(a, b) return shade(a) end)
  end
  -- the back: black
  n = n + grid(B, S, x1 - x0, h, tu, tv, tu, tv, function(a, b) return { x0 + a, y + b, z - dep } end, { 4, 3, 3 }, { 0, 0, 1 })
  return n
end

-- a SIGN BOARD facing south (+z): a picture by reference on a thin backing
local function board(B, S, sg)
  local w, h = sg.w or 16, sg.h or 10
  local x0, y0, z = sg.x - w / 2, sg.y, sg.z
  local r = S.rect
  quad(B, { x0, y0, z }, { x0 + w, y0, z }, { x0 + w, y0 + h, z }, { x0, y0 + h, z }, ruv(r, 0, 0), ruv(r, 1, 0), ruv(r, 1, 1), ruv(r, 0, 1), sg.tint or { 236, 236, 236 }, { 0, 0, 1 })
  return 2
end

-- ---- the entry point: called by hm/HmGround.dressParts ("-- plus13") after hm/HmDress.build ---------------------
function M.extend(f, def, parts)
  local T = def and def.terrain
  if type(T) ~= "table" or type(parts) ~= "table" then return parts end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local pr = f and f.rec and f.rec.plusRoom
  local fx = (pr and pr.fx) or T.fx or {}
  local S, B = {}, {}
  for name, rec in pairs(T.surfaces or {}) do
    local r, why = D.resolve(f, rec)
    if r then S[name] = r; B[name] = Models.buf()
    else M.stats.missing = (M.stats.missing or "") .. name .. ": " .. tostring(why) .. "; " end
  end
  local tris = 0
  local sink = tonumber(T.sink) or 0
  -- 0. the tunnel mouths: notch the faces (below), the recess drawn here
  local notches = {}
  for _, m in ipairs(T.mouths or {}) do
    notches[#notches + 1] = { m.x0, m.y or 0, m.x1, (m.y or 0) + (m.h or 26), m.z }
    local s = S[m.s or "rock"]
    if s then tris = tris + mouth(B[m.s or "rock"], s, m) end
  end
  for _, sg in ipairs(T.signs or {}) do
    local s = S[sg.s or "sign"]
    if s then tris = tris + board(B[sg.s or "sign"], s, sg) end
  end
  if #notches > 0 and sink <= 0 then
    for _, p in ipairs(parts) do
      if p.surface == "wall" or p.surface == "band" then
        local nt, nn, cn = M.cutPart(p.verts, #p.verts / 12, notches, "z")
        p.verts = nt
        M.stats.cut = M.stats.cut + cn
      end
    end
  end
  -- 1. the sunk channels: cut the floor and the level tops, notch the faces behind the falls, line the cut with banks
  if sink > 0 then
    local holes = M.holes(fx)
    local TF = require("src.colosseum.plus.town.TownFx")
    for _, fl in ipairs(fx.falls or {}) do
      local top = max(fl[4], fl[5])
      if TF.fallEnds(fx, fl) then notches[#notches + 1] = { min(fl[1], fl[2]), top - sink, max(fl[1], fl[2]), top + 0.5, fl[3] } end
    end
    for _, p in ipairs(parts) do
      if p.surface == "floor" then
        local nv = #p.verts / 12
        local nt, nn, cn = M.cutPart(p.verts, nv, holes, "y")
        p.verts = nt
        M.stats.cut = M.stats.cut + cn
      elseif p.surface == "wall" or p.surface == "band" then
        local nv = #p.verts / 12
        local nt, nn, cn = M.cutPart(p.verts, nv, notches, "z")
        p.verts = nt
        M.stats.cut = M.stats.cut + cn
      end
    end
    local bank = S.bank or S.rock
    local Bb = B.bank or B.rock
    if bank then
      for _, sg in ipairs(M.bankSegments(holes, fx.falls, sink)) do
        local L = sg.a1 - sg.a0
        local function P(a, b)
          local w = sg.a0 + a
          if sg.axis == "z" then return { w, sg.y0 + b, sg.c } end
          return { sg.c, sg.y0 + b, w }
        end
        local want = sg.axis == "z" and { 0, 0, sg.inward } or { sg.inward, 0, 0 }
        tris = tris + grid(Bb, bank, L, sg.y1 - sg.y0, bank.tile / 2, sg.y1 - sg.y0, bank.tile, sg.y1 - sg.y0, P, { 236, 230, 226 }, want)
        M.stats.banks = M.stats.banks + 1
      end
    end
  end
  -- 2. the rock faces of the terraces
  local CL = T.cliffs
  if CL and S[CL.surface or "rock"] then
    local seed = 1
    local skip = {}
    for _, s in ipairs(CL.skip or {}) do skip[#skip + 1] = s end
    for _, m in ipairs(T.mouths or {}) do skip[#skip + 1] = { m.x0 - 4, m.z - 1, m.x1 + 4, m.z + 1 } end
    for _, sg in ipairs(M.cliffSegments(def, fx, skip)) do
      seed = seed + 1
      tris = tris + cliffFace(B[CL.surface or "rock"], S[CL.surface or "rock"], sg, seed)
      M.stats.cliffs = M.stats.cliffs + 1
    end
  end
  -- 3. ground cover and walkways
  for i, p in ipairs(T.patches or {}) do
    local s = S[p.s or "ash"]
    if s then tris = tris + patch(B[p.s or "ash"], s, p, p.seed or i * 7); M.stats.patches = M.stats.patches + 1 end
  end
  for _, p in ipairs(T.paths or {}) do
    local s = S[p.s or "paving"]
    if s then tris = tris + path(B[p.s or "paving"], s, p) end
  end
  -- 4. rock mounds
  for i, k in ipairs(T.lumps or {}) do
    local s = S[k.s or "rock"]
    if s then tris = tris + lump(B[k.s or "rock"], s, k, k.seed or i * 13); M.stats.lumps = M.stats.lumps + 1 end
  end
  -- 5. the metal bridges, the railings
  if S.steel then
    for _, br in ipairs(T.bridges or {}) do tris = tris + bridge(B, S, br); M.stats.bridges = M.stats.bridges + 1 end
  end
  if S.rail or S.steel then
    for _, r in ipairs(T.railings or {}) do tris = tris + M.railing(B.rail or B.steel, S.rail or S.steel, r) end
  end
  for name, buf in pairs(B) do
    if buf.n > 0 then parts[#parts + 1] = { verts = buf.v, tex = S[name].tex, surface = "terrain_" .. name } end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return parts
end

return M
