-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 4: HIGHMESA SPIRE's (LQ09, RAYQUAZA r1) in-code pieces REBUILT (COLOSSEUM_PLUS.md 30.5). SpireLook
-- (plus/spire) builds them from plain boxes each frame; these are drop-ins in its own vertex format ({ x, y, z, u, v, r, g, b,
-- a }, LavaLook's SOLID shader: alpha 1 = lit by the room's ambient, alpha < 1 = emissive as is), same anchors / sizes:
--   hatch(v, h)              the crew hatch: bevelled riveted jambs + lintel, a dark doorway with the bulkhead door swung
--                            open on its hinges (a hand wheel, dogs), a hazard sill, a caged red lamp, a conduit
--   post(v, p, lit, t)       a tether post: stepped plinth, an octagonal riveted mast, a bollard head with a shackle eye;
--                            the three glowing bands keep SpireLook's colours and beat (violet / gold)
--   links(v, pts)            the chain's links: real alternating oval links along the sagging chain (was 3 cubes / span)
--   pole(v, pn)              a pennant pole: a socket, a tapering pole, a ball finial, a cleat
--   vent(v, vt)              a well vent: a flanged collar with bolts and a hazard ring, radial louvres over a dark throat
--   gauge(v, ga)             the damper board's cabinet: plinth, bevelled body, lamp panel + hood (SpireLook's lamps sit on
--                            it as before), label plates, a louvred grille, a handle, a conduit to the floor
--   gondola(v, W, s)         the airship's gondola: a bevelled car with a rounded bow / stern, a keel, a roof rail, struts
--   pods(v, W, s, t)         the engine pods: streamlined nacelles on pylons, spinners and three-bladed turning props
-- Static pieces are built ONCE (MpKit, cached per record) and their vertices appended each frame; the gondola / pods are
-- cached in the ship's own frame and moved through SpireLook's W(). Every call returns false with MpKit.OFF (or
-- M.OFF) and SpireLook draws its own boxes. No disc data.
--
-- PROVIDED (RAYQUAZA r1 is running): the hook lines for spire/SpireLook.lua are M.PATCH (anchor -> replacement, each
-- tagged "-- modelsplus4"); M.patchSource(src) applies them (the kit's harness loads SpireLook through it for the shots).
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.OFF = false
M.cache = {}
M.stats = { hits = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus = K.bbox, K.lathe, K.tube, K.torus
local sh = K.sh

local function off() return K.OFF or M.OFF end
local function app(v, list) local n = #v; for i = 1, #list do v[n + i] = list[i] end end
local function cached(key, fn)
  local c = M.cache[key]
  if not c then
    c = {}
    local was = K.RAW; K.RAW = false
    local ok, err = pcall(fn, c)
    K.RAW = was
    if not ok then M.lastError = key .. ": " .. tostring(err); M.cache[key] = false; return nil end
    M.cache[key] = c
    K.note("spire_" .. key:match("^[^:]+"), c, 0)
  end
  return c or nil
end
local function k1(...) local t = { ... }; for i = 1, #t do t[i] = type(t[i]) == "number" and ("%.1f"):format(t[i]) or tostring(t[i]) end; return table.concat(t, ",") end

local STEEL, STEEL_D, STEEL_L = { 0.42, 0.42, 0.46, 1 }, { 0.26, 0.26, 0.29, 1 }, { 0.58, 0.58, 0.62, 1 }
local DARK = { 0.04, 0.035, 0.04, 0.5 }
local YEL, BLK = { 0.86, 0.68, 0.14, 1 }, { 0.12, 0.12, 0.13, 1 }

-- ---- the crew hatch ---------------------------------------------------------------------------------------------------------------
function M.hatch(v, h)
  if off() then return false end
  local c = cached("hatch:" .. k1(h.x, h.y or 0, h.z, h.w or 26, h.h or 36), function(c)
    local x, y, z, w, ht = h.x, h.y or 0, h.z, h.w or 26, h.h or 36
    K.begin(y, { seed = 3, grime = 0.12, aoH = 16, aoK = 0.25 })
    for _, s in ipairs({ -1, 1 }) do
      local xa, xb = x + s * (w / 2), x + s * (w / 2 + 4.5)
      bbox(c, min(xa, xb), y, z - 3.4, max(xa, xb), y + ht + 4.5, z + 3.2, STEEL, 0.8)
      K.bolts(c, x + s * (w / 2 + 2.25), y + 3, z + 3.2, x + s * (w / 2 + 2.25), y + ht, z + 3.2, 6, "z", 0.45, STEEL_L)
    end
    bbox(c, x - w / 2 - 5, y + ht, z - 3.6, x + w / 2 + 5, y + ht + 5.5, z + 3.4, sh(STEEL, 0.9), 0.9)
    K.bolts(c, x - w / 2 - 2, y + ht + 2.75, z + 3.4, x + w / 2 + 2, y + ht + 2.75, z + 3.4, 7, "z", 0.45, STEEL_L)
    -- the dark doorway (emissive black) and its inner frame
    K.glow(c, x - w / 2, y, x + w / 2, y + ht, z - 2, DARK)
    bbox(c, x - w / 2, y + ht - 1.2, z - 2.2, x + w / 2, y + ht, z + 0.5, STEEL_D, 0.3)
    -- the bulkhead door swung open on its left hinges, back toward the rock (150 deg: the way in stays clear)
    local door = {}
    bbox(door, 0, 0.6, -0.7, w - 0.6, ht - 1.4, 0.7, sh(STEEL, 1.05), 0.9)
    for k = 1, 3 do bbox(door, 1.2, ht * k / 4 - 0.8, 0.7, w - 1.8, ht * k / 4 + 0.8, 1.2, STEEL_D, 0.25) end
    K.wheel(door, w * 0.5, ht * 0.55, 1.6, 4.2, 0.3, STEEL_D, nil, { spokes = 4, seg = 14 })
    for _, yy in ipairs({ ht * 0.2, ht * 0.85 }) do bbox(door, w - 2.4, yy - 1, 0.6, w - 0.8, yy + 1, 1.6, STEEL_L, 0.2) end
    K.place(door, math.rad(-150), x - w / 2 + 0.2, y, z + 0.6)
    app(c, door)
    for _, yy in ipairs({ y + ht * 0.2, y + ht * 0.8 }) do tube(c, { { x - w / 2 - 0.6, yy - 2, z + 1.2 }, { x - w / 2 - 0.6, yy + 2, z + 1.2 } }, 0.9, 8, STEEL_D, { caps = true }) end
    -- a hazard sill
    bbox(c, x - w / 2 - 1, y, z - 2, x + w / 2 + 1, y + 1.4, z + 4.2, STEEL_D, 0.3)
    K.hazard(c, x - w / 2 - 1, y + 0.1, x + w / 2 + 1, y + 1.3, z + 4.25, 2.4, YEL, BLK)
    -- the caged lamp over it and its conduit
    bbox(c, x - 4, y + ht + 5.5, z - 1, x + 4, y + ht + 6.6, z + 3, STEEL_D, 0.3)
    lathe(c, x, z + 1, { { 0.01, y + ht + 6.6 }, { 2.4, y + ht + 7 }, { 2.6, y + ht + 9 }, { 1.6, y + ht + 10.2 }, { 0.01, y + ht + 10.6 } }, 10, { 1, 0.25, 0.18, 0.5 }, {})
    for k = 0, 3 do
      local a = k / 4 * 2 * pi + pi / 4
      tube(c, { { x + sin(a) * 2.9, y + ht + 6.6, z + 1 + cos(a) * 2.9 }, { x + sin(a) * 2.9, y + ht + 9.6, z + 1 + cos(a) * 2.9 }, { x, y + ht + 11, z + 1 } }, 0.18, 3, STEEL_D)
    end
    tube(c, { { x + 4, y + ht + 6, z + 1 }, { x + w / 2 + 6, y + ht + 6, z + 1 }, { x + w / 2 + 6.5, y + ht + 5, z + 1 }, { x + w / 2 + 6.5, y, z + 1 } }, 0.55, 6, STEEL_D)
  end)
  if not c then return false end
  app(v, c); M.stats.hits = M.stats.hits + 1
  return true
end

-- ---- a tether post ------------------------------------------------------------------------------------------------------------------
local VIOLET, GOLD = { 0.62, 0.24, 0.95 }, { 1.0, 0.8, 0.36 }
function M.post(v, p, lit, t)
  if off() then return false end
  local h = p.h or 60
  local key = "post:" .. k1(p.x, p.z, h)
  local c = cached(key, function(c)
    K.begin(0, { seed = floor(p.x + p.z), grime = 0.12, aoH = 18, aoK = 0.25 })
    lathe(c, p.x, p.z, { { 9, 0 }, { 9, 2.4 }, { 8.2, 3 }, { 7.4, 3 }, { 7.4, 5 }, { 6.4, 5.6 } }, 8, STEEL_D, { faceted = true, cap1 = STEEL_D })
    lathe(c, p.x, p.z, { { 5.6, 5.6 }, { 4.6, h }, { 4.6, h + 0.01 } }, 8, { 0.34, 0.35, 0.38, 1 }, { faceted = true })
    for k = 0, 3 do K.boltRing(c, p.x, p.z, 5.5 - k * (1.0 / 4) * (h - 5.6) / h, 8 + k * (h - 14) / 3, 8, 0.4, STEEL_L) end
    -- the head: a collar, a bollard drum with a lip, a shackle eye (where the tether hangs)
    lathe(c, p.x, p.z, { { 6.5, h }, { 7.6, h + 0.8 }, { 7.6, h + 2.2 }, { 4.2, h + 2.6 }, { 4.2, h + 4.6 }, { 5.2, h + 5.2 }, { 5.2, h + 6 }, { 0.01, h + 6.2 } }, 10, { 0.28, 0.28, 0.3, 1 }, { faceted = true })
    torus(c, p.x, h + 2.2, p.z + 6.6, 1.8, 0.5, "x", 10, 4, STEEL_L)
  end)
  if not c then return false end
  app(v, c)
  -- the three glowing bands (SpireLook's colours and beat), rebuilt per frame (12 sides)
  for i = 1, 3 do
    local y = h * (0.35 + i * 0.18)
    local k = 0.6 + 0.4 * sin(t * 5 + i)
    local col = lit and { GOLD[1] * k, GOLD[2] * k, GOLD[3] * k, 0.5 } or { VIOLET[1] * k, VIOLET[2] * k, VIOLET[3] * k, 0.5 }
    local n = K.LOW and 6 or 10
    for s = 0, n - 1 do
      local a0, a1 = s / n * 2 * pi, (s + 1) / n * 2 * pi
      local r = 5.9 - 1.0 * y / h
      local function P(a, yy, rr) return { p.x + sin(a) * rr, yy, p.z + cos(a) * rr, 0, 0, col[1], col[2], col[3], 0.5 } end
      K.quad(v, P(a0, y - 1.8, r + 1.7), P(a1, y - 1.8, r + 1.7), P(a1, y + 1.8, r + 1.7), P(a0, y + 1.8, r + 1.7))
      K.quad(v, P(a0, y + 1.8, r + 1.7), P(a1, y + 1.8, r + 1.7), P(a1, y + 1.8, r), P(a0, y + 1.8, r))
      K.quad(v, P(a0, y - 1.8, r + 1.7), P(a1, y - 1.8, r + 1.7), P(a1, y - 1.8, r), P(a0, y - 1.8, r))
    end
  end
  M.stats.hits = M.stats.hits + 1
  return true
end

-- ---- chain links ---------------------------------------------------------------------------------------------------------------------
-- the links along a chain polyline (SpireLook's spacing: three per span), alternating flat / upright oval links
function M.links(v, pts, colour)
  if off() or #pts < 2 then return false end
  local a, b, m = pts[1], pts[#pts], pts[floor(#pts / 2) + 1]
  local key = "links:" .. k1(#pts, a[1], a[2], a[3], b[1], b[2], b[3], m[2])
  local c = cached(key, function(c)
    K.begin(-1000, { seed = 5, grime = 0.1, aoH = 1, aoK = 0 })
    local col = colour or { 0.3, 0.3, 0.33, 1 }
    local nseg = K.LOW and 6 or 8
    local idx = 0
    for i = 1, #pts - 1 do
      local p, q = pts[i], pts[i + 1]
      local dx, dy, dz = q[1] - p[1], q[2] - p[2], q[3] - p[3]
      local L = sqrt(dx * dx + dy * dy + dz * dz)
      if L > 1e-6 then
        dx, dy, dz = dx / L, dy / L, dz / L
        -- two axes across the chain: e1 roughly horizontal, e2 = d x e1
        local e1x, e1y, e1z = -dz, 0, dx
        local l1 = sqrt(e1x * e1x + e1z * e1z); if l1 < 1e-6 then e1x, e1y, e1z, l1 = 1, 0, 0, 1 end
        e1x, e1z = e1x / l1, e1z / l1
        local e2x, e2y, e2z = dy * e1z - dz * e1y, dz * e1x - dx * e1z, dx * e1y - dy * e1x
        local Lh = min(3.2, L / 3 * 0.75)
        for k = 0, 2 do
          local u = k / 3
          local cx, cy, cz = p[1] + (q[1] - p[1]) * u, p[2] + (q[2] - p[2]) * u, p[3] + (q[3] - p[3]) * u
          local ex, ey, ez = e1x, e1y, e1z
          if idx % 2 == 1 then ex, ey, ez = e2x, e2y, e2z end
          local ring = {}
          for s = 0, nseg do
            local an = s / nseg * 2 * pi
            local ca, sa = cos(an) * Lh, sin(an) * 1.7
            ring[#ring + 1] = { cx + dx * ca + ex * sa, cy + dy * ca + ey * sa, cz + dz * ca + ez * sa }
          end
          tube(c, ring, 0.55, 3, sh(col, 0.9 + 0.2 * (idx % 2)))
          idx = idx + 1
        end
      end
    end
  end)
  if not c then return false end
  app(v, c)
  return true
end

-- ---- a pennant pole --------------------------------------------------------------------------------------------------------------------
function M.pole(v, pn)
  if off() then return false end
  local c = cached("pole:" .. k1(pn.x, pn.z), function(c)
    local wood, iron = { 0.5, 0.42, 0.32, 1 }, { 0.3, 0.3, 0.32, 1 }
    K.begin(0, { seed = 9, grime = 0.08, aoH = 10, aoK = 0.2 })
    lathe(c, pn.x, pn.z, { { 2.6, 0 }, { 2.6, 0.8 }, { 1.6, 1.4 }, { 1.4, 4.2 }, { 1.7, 4.6 } }, 8, iron, { cap1 = iron })
    lathe(c, pn.x, pn.z, { { 1.2, 4.6 }, { 0.75, 39.6 } }, 8, wood, {})
    lathe(c, pn.x, pn.z, { { 0.9, 39.4 }, { 0.9, 40 } }, 8, iron, { cap1 = iron })
    lathe(c, pn.x, pn.z, { { 0.01, 40 }, { 0.9, 40.4 }, { 1.1, 41 }, { 0.9, 41.6 }, { 0.01, 42 } }, 8, { 0.8, 0.64, 0.3, 1 }, {})
    bbox(c, pn.x - 0.4, 12, pn.z + 1.0, pn.x + 0.4, 15, pn.z + 1.7, iron, 0.15)
    tube(c, { { pn.x + 0.6, 39, pn.z + 0.4 }, { pn.x + 0.5, 14, pn.z + 1.5 } }, 0.1, 3, { 0.8, 0.76, 0.66, 1 })
  end)
  if not c then return false end
  app(v, c)
  return true
end

-- ---- a well vent -------------------------------------------------------------------------------------------------------------------------
function M.vent(v, vt)
  if off() then return false end
  local y, r = vt.y or 0, vt.r or 12
  local c = cached("vent:" .. k1(vt.x, y, vt.z, r), function(c)
    K.begin(y, { seed = 11, grime = 0.14, aoH = 4, aoK = 0.2 })
    local R = r + 1.5                                                     -- (the old boxes' outer edge: 11 + 2.5)
    lathe(c, vt.x, vt.z, { { R, y }, { R, y + 0.8 }, { R - 0.6, y + 1.4 }, { R - 4.2, y + 1.4 }, { R - 4.6, y + 0.8 } }, 16, STEEL_D, {})
    K.boltRing(c, vt.x, vt.z, R - 1.0, y + 1.45, 12, 0.35, STEEL_L)
    -- a hazard ring: alternating sectors on the collar top
    local n = K.LOW and 8 or 16
    for s = 0, n - 1 do
      local a0, a1 = s / n * 2 * pi, (s + 1) / n * 2 * pi
      local r0, r1 = R - 3.8, R - 2.2
      K.face(c, { { vt.x + sin(a0) * r0, y + 1.47, vt.z + cos(a0) * r0 }, { vt.x + sin(a1) * r0, y + 1.47, vt.z + cos(a1) * r0 },
        { vt.x + sin(a1) * r1, y + 1.47, vt.z + cos(a1) * r1 }, { vt.x + sin(a0) * r1, y + 1.47, vt.z + cos(a0) * r1 } }, { 0, 1, 0 }, s % 2 == 0 and YEL or BLK)
    end
    -- the throat (dark) and radial louvres over it, a hub
    local nd = K.LOW and 8 or 14
    for s = 0, nd - 1 do
      local a0, a1 = s / nd * 2 * pi, (s + 1) / nd * 2 * pi
      K.face(c, { { vt.x, y + 0.2, vt.z }, { vt.x + sin(a0) * (R - 4.4), y + 0.2, vt.z + cos(a0) * (R - 4.4) }, { vt.x + sin(a1) * (R - 4.4), y + 0.2, vt.z + cos(a1) * (R - 4.4) } }, { 0, 1, 0 }, DARK, true)
    end
    for s = 0, 9 do
      local b = {}
      bbox(b, -0.35, 0.3, 1.6, 0.35, 1.2, R - 4.4, STEEL, 0.12)
      K.place(b, s / 10 * 2 * pi, vt.x, y, vt.z)
      app(c, b)
    end
    torus(c, vt.x, y + 0.9, vt.z, (R - 4.4) * 0.55, 0.3, "y", 14, 3, STEEL)
    lathe(c, vt.x, vt.z, { { 1.6, y + 0.3 }, { 1.6, y + 1.3 }, { 0.01, y + 1.5 } }, 8, STEEL_L, {})
  end)
  if not c then return false end
  app(v, c)
  return true
end

-- ---- the damper board's cabinet (SpireLook's lamps sit on its +z face at y + 14 .. 19) -----------------------------------------------
function M.gauge(v, ga)
  if off() then return false end
  local y = ga.y or 0
  local c = cached("gauge:" .. k1(ga.x, y, ga.z), function(c)
    local x, z = ga.x, ga.z
    K.begin(y, { seed = 13, grime = 0.12, aoH = 12, aoK = 0.22 })
    bbox(c, x - 14.6, y, z - 3.6, x + 14.6, y + 1.6, z + 3.6, STEEL_D, 0.4)
    bbox(c, x - 14, y + 1.6, z - 3, x + 14, y + 22, z + 3, { 0.3, 0.3, 0.33, 1 }, 0.8)
    bbox(c, x - 12.6, y + 12.4, z + 2.6, x + 12.6, y + 20.4, z + 3.05, { 0.16, 0.16, 0.18, 1 }, 0.2)     -- the lamp panel
    bbox(c, x - 13.4, y + 20.2, z + 0.5, x + 13.4, y + 21.2, z + 6, STEEL, 0.3)                          -- the hood
    for i = 1, 4 do
      local lx = x - 10.5 + (i - 1) * 7
      bbox(c, lx - 2.6, y + 10.4, z + 2.9, lx + 2.6, y + 12.2, z + 3.4, { 0.82, 0.8, 0.72, 1 }, 0.15)     -- label plates
    end
    K.grille(c, x - 11, y + 3.4, x + 3, y + 8.8, z + 3.05, 5, { 0.36, 0.36, 0.4, 1 })
    tube(c, { { x + 7, y + 6.2, z + 3.1 }, { x + 7, y + 6.2, z + 4.6 }, { x + 11, y + 6.2, z + 4.6 }, { x + 11, y + 6.2, z + 3.1 } }, 0.35, 5, STEEL_L)
    K.bolts(c, x - 13, y + 21.2, z + 3.05, x + 13, y + 21.2, z + 3.05, 6, "z", 0.35, STEEL_L)
    tube(c, { { x + 14, y + 18, z }, { x + 15.5, y + 18, z }, { x + 15.5, y + 0.2, z } }, 0.7, 6, STEEL_D)
  end)
  if not c then return false end
  app(v, c)
  return true
end

-- ---- the airship's gondola and engine pods (local frame: x along the ship, y up, z across; W(lx, ly, lz) -> world) -------------------
local function moved(v, list, W)
  local n = #v
  for i = 1, #list do
    local q = list[i]
    local x, y, z = W(q[1], q[2], q[3])
    v[n + i] = { x, y, z, q[4], q[5], q[6], q[7], q[8], q[9] }
  end
end
function M.gondola(v, W, s)
  if off() then return false end
  s = s or 1
  local c = cached("gondola:" .. k1(s), function(c)
    local hull, trim, rail = { 0.36, 0.27, 0.22, 1 }, { 0.55, 0.12, 0.12, 1 }, { 0.62, 0.58, 0.5, 1 }
    K.begin(-7 * s, { seed = 17, grime = 0.06, aoH = 18 * s, aoK = 0.2 })
    bbox(c, -38 * s, -5 * s, -10 * s, 38 * s, 10 * s, 10 * s, hull, 2.2 * s)
    bbox(c, -38.6 * s, 0.4 * s, -10.3 * s, 38.6 * s, 1.4 * s, 10.3 * s, trim, 0.4 * s)                   -- the trim band (under the windows)
    bbox(c, -30 * s, -7.4 * s, -6 * s, 30 * s, -5 * s, 6 * s, sh(hull, 0.8), 1 * s)                      -- the keel
    -- rounded bow / stern: lathed caps lying along x (built upright, then turned)
    for _, e in ipairs({ -1, 1 }) do
      local cap = {}
      lathe(cap, 0, 0, { { 9.6 * s, 0 }, { 9 * s, 3 * s }, { 7 * s, 6 * s }, { 3.6 * s, 8.4 * s }, { 0.01, 9 * s } }, 12, hull, {})
      -- upright (y) -> along +-x: (x, y, z) -> (e * y, x * 0.78 + 2.5 s, z)
      local seen = {}
      for _, q in ipairs(cap) do
        if not seen[q] then seen[q] = true; local x, y = q[1], q[2]; q[1], q[2] = e * (38 * s + y * 0.9), x * 0.78 + 2.5 * s end
      end
      app(c, cap)
    end
    -- the roof rail and struts up to the envelope
    for _, zz in ipairs({ -8.6 * s, 8.6 * s }) do
      tube(c, { { -34 * s, 12 * s, zz }, { 34 * s, 12 * s, zz } }, 0.35 * s, 5, rail)
      for k = -3, 3 do tube(c, { { k * 10 * s, 10 * s, zz }, { k * 10 * s, 12 * s, zz } }, 0.25 * s, 4, rail) end
    end
    for _, xx in ipairs({ -24 * s, 0, 24 * s }) do
      for _, zz in ipairs({ -1, 1 }) do tube(c, { { xx, 10 * s, zz * 7 * s }, { xx + 3 * s, 18 * s, zz * 4 * s } }, 0.45 * s, 5, rail) end
    end
  end)
  if not c then return false end
  moved(v, c, W)
  return true
end
function M.pods(v, W, s, t)
  if off() then return false end
  s = s or 1
  local c = cached("pods:" .. k1(s), function(c)
    local pod, metal = { 0.3, 0.3, 0.33, 1 }, { 0.5, 0.5, 0.54, 1 }
    K.begin(-10 * s, { seed = 19, grime = 0.06, aoH = 10 * s, aoK = 0.1 })
    for _, sd in ipairs({ -1, 1 }) do
      local nac = {}
      lathe(nac, 0, 0, { { 0.01, 0 }, { 2.6 * s, 1.5 * s }, { 4 * s, 5 * s }, { 4 * s, 13 * s }, { 3 * s, 18 * s }, { 1.2 * s, 21 * s } }, 12, pod, {})
      local seen = {}
      for _, q in ipairs(nac) do   -- upright -> along x (nose at -x), centred on (-14..7, 2, sd * 16)
        if not seen[q] then seen[q] = true; local x, y, z = q[1], q[2], q[3]; q[1], q[2], q[3] = -14 * s + y, 2 * s + x, sd * 16 * s + z end
      end
      app(c, nac)
      bbox(c, -8 * s, 0.5 * s, sd * 9.5 * s - 0.8 * s, 2 * s, 3.5 * s, sd * 12.5 * s + 0.8 * s, sh(pod, 1.1), 0.5 * s)   -- the pylon
      tube(c, { { -14.4 * s, 2 * s, sd * 16 * s }, { -16.6 * s, 2 * s, sd * 16 * s } }, { 1.4 * s, 0.2 * s }, 8, metal)     -- the spinner
    end
  end)
  if not c then return false end
  moved(v, c, W)
  -- three-bladed props, turning (built per frame in the ship's frame)
  local bl = {}
  local was = K.RAW; K.RAW = false
  K.begin(-10 * s, { seed = 23, grime = 0, aoH = 1, aoK = 0 })
  for _, sd in ipairs({ -1, 1 }) do
    local ang = t * 14 + sd
    for b = 0, 2 do
      local a = ang + b * 2 * pi / 3
      local cy, cz = cos(a), sin(a)
      local ty, tz = -sin(a) * 1.6 * s, cos(a) * 1.6 * s
      local r0, r1 = 1.2 * s, 12 * s
      K.face(bl, { { -15.4 * s, 2 * s + cy * r0 - ty * 0.5, sd * 16 * s + cz * r0 - tz * 0.5 }, { -15.4 * s, 2 * s + cy * r1 - ty * 0.25, sd * 16 * s + cz * r1 - tz * 0.25 },
        { -15.6 * s, 2 * s + cy * r1 + ty * 0.25, sd * 16 * s + cz * r1 + tz * 0.25 }, { -15.6 * s, 2 * s + cy * r0 + ty * 0.5, sd * 16 * s + cz * r0 + tz * 0.5 } }, { -1, 0, 0 }, { 0.22, 0.22, 0.24, 1 })
    end
  end
  K.RAW = was
  moved(v, bl, W)
  return true
end

-- ---- the hook lines for spire/SpireLook.lua (PROVIDED: anchor -> replacement, applied by the owner or by patchSource) ------------------
M.PATCH = {
  { 'local VIOLET, GOLD = { 0.62, 0.24, 0.95 }, { 1.0, 0.8, 0.36 }\n',
    'local VIOLET, GOLD = { 0.62, 0.24, 0.95 }, { 1.0, 0.8, 0.36 }\nlocal function MP4() local m = package.loaded["src.colosseum.plus.modelsplus.MpSpire4"]; if m == nil then local ok, r = pcall(require, "src.colosseum.plus.modelsplus.MpSpire4"); m = ok and r or false end; return m or nil end -- modelsplus4: the rebuilt hatch / posts / links / poles / vents / board / rocks / gondola (plus/modelsplus/MpSpire4)\n' },
  { '  local x, y, z, w, ht = h.x, h.y or 0, h.z, h.w or 26, h.h or 36\n',
    '  local mp = MP4(); if mp and mp.hatch(v, h) then return end -- modelsplus4\n  local x, y, z, w, ht = h.x, h.y or 0, h.z, h.w or 26, h.h or 36\n' },
  { '  B(-40 * s, -6 * s, -10 * s, 40 * s, 10 * s, 10 * s, { 0.32, 0.24, 0.2, 1 })\n',
    '  local mp = MP4(); if not (mp and mp.gondola(v, W, s)) then B(-40 * s, -6 * s, -10 * s, 40 * s, 10 * s, 10 * s, { 0.32, 0.24, 0.2, 1 }) end -- modelsplus4\n' },
  { '  for _, sd in ipairs({ -1, 1 }) do\n    B(-14 * s, -2 * s, sd * 16 * s - 4 * s, 6 * s, 6 * s, sd * 16 * s + 4 * s, { 0.3, 0.3, 0.33, 1 })\n',
    '  for _, sd in ipairs({ -1, 1 }) do if mp and mp.pods(v, W, s, t) then break end -- modelsplus4\n    B(-14 * s, -2 * s, sd * 16 * s - 4 * s, 6 * s, 6 * s, sd * 16 * s + 4 * s, { 0.3, 0.3, 0.33, 1 })\n' },
  { '  -- links: small blocks along the chain\n  local n = 0\n',
    '  -- links: small blocks along the chain\n  local n = 0\n  local mp = MP4(); if mp and mp.links(v, pts) then M.stats.links = M.stats.links + (#pts - 1) * 3; return end -- modelsplus4\n' },
  { '  local lit = test(p.lit)\n  local h = p.h or 60\n',
    '  local lit = test(p.lit)\n  local mp = MP4(); if mp and mp.post(v, p, lit, t) then return end -- modelsplus4\n  local h = p.h or 60\n' },
  { '  box(v, { pn.x - 1.2, 0, pn.z - 1.2, pn.x + 1.2, 40, pn.z + 1.2 }, { 0.5, 0.42, 0.32, 1 })\n',
    '  local mp = MP4(); if not (mp and mp.pole(v, pn)) then box(v, { pn.x - 1.2, 0, pn.z - 1.2, pn.x + 1.2, 40, pn.z + 1.2 }, { 0.5, 0.42, 0.32, 1 }) end -- modelsplus4\n' },
  { '      local y = vt.y or 0\n      for k = 0, 7 do\n',
    '      local y = vt.y or 0\n      local mp = MP4(); local mpv = mp and mp.vent(v, vt); for k = 0, mpv and -1 or 7 do -- modelsplus4\n' },
  { '      box(v, { vt.x - 9, y + 0.1, vt.z - 9, vt.x + 9, y + 0.4, vt.z + 9 }, { 0.05, 0.05, 0.06, 0.5 })\n',
    '      if not mpv then box(v, { vt.x - 9, y + 0.1, vt.z - 9, vt.x + 9, y + 0.4, vt.z + 9 }, { 0.05, 0.05, 0.06, 0.5 }) end -- modelsplus4\n' },
  { '      box(v, { ga.x - 14, ga.y or 0, ga.z - 3, ga.x + 14, (ga.y or 0) + 22, ga.z + 3 }, { 0.3, 0.3, 0.33, 1 })\n',
    '      local mp = MP4(); if not (mp and mp.gauge(v, ga)) then box(v, { ga.x - 14, ga.y or 0, ga.z - 3, ga.x + 14, (ga.y or 0) + 22, ga.z + 3 }, { 0.3, 0.3, 0.33, 1 }) end -- modelsplus4\n' },
}
-- apply the hook lines to SpireLook's source; returns the patched text and the number of anchors applied (each must match once)
function M.patchSource(src)
  local n = 0
  for _, p in ipairs(M.PATCH) do
    local i, j = src:find(p[1], 1, true)
    if i and not src:find(p[1], j + 1, true) then src = src:sub(1, i - 1) .. p[2] .. src:sub(j + 1); n = n + 1 end
  end
  return src, n
end
-- (the kit's harness) load SpireLook through the patch into package.loaded; returns the number of anchors applied
function M.installPatched(path)
  local fh = io.open(path or "src/colosseum/plus/spire/SpireLook.lua", "rb")
  local src
  if fh then src = fh:read("*a"); fh:close() elseif love and love.filesystem then src = love.filesystem.read(path or "src/colosseum/plus/spire/SpireLook.lua") end
  if not src then return 0, "no source" end
  if src:find("-- modelsplus4", 1, true) then return #M.PATCH, "already in the owner's file" end
  local out, n = M.patchSource(src)
  local fn, err = (loadstring or load)(out, "@src/colosseum/plus/spire/SpireLook.lua")
  if not fn then return 0, err end
  package.loaded["src.colosseum.plus.spire.SpireLook"] = fn()
  return n
end
return M
