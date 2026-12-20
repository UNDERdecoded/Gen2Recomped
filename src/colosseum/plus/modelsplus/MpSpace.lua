-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 1: the SPACE pieces rebuilt (LQ14 "The Fallen Star", plus/space/SpaceLook). Same footprints,
-- anchors and signatures as the coded originals, built from plus/modelsplus/MpKit (bevels, smooth lathes, bolts, seams,
-- wear in the vertex colour). Installed by one "-- modelsplus1" line at the end of SpaceLook (M.install(SpaceLook)):
--   crateVerts   CARGO CRATE: skids, a bevelled corrugated shell, a lid, corner castings, ratchet straps + buckles,
--                a stencil plate and a hazard corner
--   consoleVerts CONSOLE DESK: kick recess, bevelled body with vent grilles and door seams, a sloped key deck (keys,
--                knobs, a lit status row), side cheeks, the screens' riser with bezels (SpaceLook.consoleScreens draws the
--                screens where they always were), a cable loom out the back
--   ptankVerts   PROPELLANT TANK: smooth ellipsoidal heads, weld seams, the coloured band, I-beam legs with foot plates
--                and bracing, a caged ladder, the top railing + relief valve, the outlet pipe with its wheel
--   landerVerts  SURVEY LANDER: shock-strut legs with dish footpads, a foil-wrapped octagonal descent stage, a smooth
--                engine bell, the faceted ascent cabin with framed windows, the docking tunnel, RCS quads, the
--                antenna dish, a railed porch and ladder
--   domeVerts    SURVEY DOME: a bolted footing, a smooth shell with meridian ribs and latitude rings, a cupola + mast,
--                a ribbed airlock tunnel with a round hatch and wheel, beacon posts, a utility box
--   capsuleVerts RETURN CAPSULE: a domed heat shield with ablator rim, a smooth cone with seams and stringers, framed
--                windows, the hatch, RCS ports, a billowed parachute (16 gores, vent) on its lines
--   cacheVerts   O2 CACHE: a sled on bent skids, two smooth canisters with domed caps, valve heads + wheels, straps,
--                the green lamp housing, handles
-- M.OFF (MpKit.OFF) falls back to the originals (before / after shots).
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, bolt, cyl = K.bbox, K.lathe, K.tube, K.torus, K.bolt, K.cyl

local function mul(c, k) return { min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), c[4] or 1 } end
local STEEL, DARK, BRIGHT, RUBBER = { 0.42, 0.44, 0.48, 1 }, { 0.17, 0.17, 0.19, 1 }, { 0.72, 0.73, 0.75, 1 }, { 0.1, 0.1, 0.11, 1 }
local YEL = { 0.88, 0.7, 0.14, 1 }

-- rotate the vertices made after n0 about (cx, cz) by f degrees (0 = no turn)
local function turn(v, n0, cx, cz, f)
  if not f or f == 0 then return end
  local a = math.rad(f)
  local ca, sa = cos(a), sin(a)
  local seen = {}
  for i = n0 + 1, #v do
    local q = v[i]
    if not seen[q] then
      seen[q] = true
      local dx, dz = q[1] - cx, q[3] - cz
      q[1], q[3] = cx + dx * ca + dz * sa, cz - dx * sa + dz * ca
    end
  end
end
M.turn = turn

-- ---- CARGO CRATE ---------------------------------------------------------------------------------------------------------
function M.crateVerts(v, c, i)
  local n0 = #v
  local paints = { { 0.52, 0.56, 0.6, 1 }, { 0.62, 0.5, 0.28, 1 }, { 0.36, 0.46, 0.52, 1 } }
  local col = paints[(i or 1) % 3 + 1]
  local x0, z0, x1, z1 = c[1] or c.x0, c[2] or c.z0, c[3] or c.x1, c[4] or c.z1
  local h = c[5] or c.h or 22
  K.begin(0, { seed = (i or 1) * 7 + 3, grime = 0.12 })
  -- skids (two runners along x)
  for _, zz in ipairs({ z0 + 2.5, z1 - 5.5 }) do bbox(v, x0 + 1.5, 0, zz, x1 - 1.5, 2.2, zz + 3, DARK, 0.5) end
  -- the shell + lid
  bbox(v, x0 + 0.8, 2, z0 + 0.8, x1 - 0.8, h - 1.8, z1 - 0.8, col, 1.1)
  bbox(v, x0 + 0.4, h - 2, z0 + 0.4, x1 - 0.4, h, z1 - 0.4, mul(col, 0.82), 0.7, { top = mul(col, 0.9) })
  -- corrugation ribs on the long faces (cheap: flat-chamfer slabs)
  local ribC = mul(col, 1.06)
  local nx = max(2, floor((x1 - x0 - 8) / 4.5))
  for k = 0, nx - 1 do
    local xx = x0 + 4 + (x1 - x0 - 8) * (k + 0.5) / nx
    bbox(v, xx - 0.8, 4, z1 - 1.2, xx + 0.8, h - 4, z1 - 0.2, ribC, 0)
    bbox(v, xx - 0.8, 4, z0 + 0.2, xx + 0.8, h - 4, z0 + 1.2, ribC, 0)
  end
  local nz = max(2, floor((z1 - z0 - 8) / 4.5))
  for k = 0, nz - 1 do
    local zz = z0 + 4 + (z1 - z0 - 8) * (k + 0.5) / nz
    bbox(v, x0 + 0.2, 4, zz - 0.8, x0 + 1.2, h - 4, zz + 0.8, ribC, 0)
    bbox(v, x1 - 1.2, 4, zz - 0.8, x1 - 0.2, h - 4, zz + 0.8, ribC, 0)
  end
  -- corner castings (dark blocks, a lifting hole on the camera side)
  for _, q in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
    for _, yy in ipairs({ 2, h - 2.6 }) do
      local sx, sz = q[1] == x0 and 1 or -1, q[2] == z0 and 1 or -1
      bbox(v, q[1] + (sx > 0 and 0 or -2.8), yy, q[2] + (sz > 0 and 0 or -2.8), q[1] + (sx > 0 and 2.8 or 0), yy + 2.6, q[2] + (sz > 0 and 2.8 or 0), DARK, 0.35)
      if q[2] == z1 then K.glow(v, q[1] + (sx > 0 and 0.8 or -2), yy + 0.8, q[1] + (sx > 0 and 2 or -0.8), yy + 1.8, z1 + 0.05, { 0.04, 0.04, 0.05, 1 }) end
    end
  end
  -- ratchet straps over the top and down both long faces, a buckle on the front
  local mx = (x0 + x1) / 2
  for _, sx in ipairs({ -4.5, 4.5 }) do
    local a, b = mx + sx - 1.4, mx + sx + 1.4
    bbox(v, a, h - 0.1, z0 - 0.1, b, h + 0.35, z1 + 0.1, { 0.85, 0.48, 0.1, 1 }, 0.1)
    bbox(v, a, 2.4, z1 - 0.1, b, h, z1 + 0.35, { 0.85, 0.48, 0.1, 1 }, 0.1)
    bbox(v, a, 2.4, z0 - 0.35, b, h, z0 + 0.1, { 0.85, 0.48, 0.1, 1 }, 0.1)
    bbox(v, a - 0.5, h * 0.42, z1 + 0.2, b + 0.5, h * 0.42 + 3, z1 + 1.1, BRIGHT, 0.3)
  end
  -- a stencil plate (pale, dark ID marks) and a hazard corner on the front
  local px0, px1 = x0 + 4, min(x1 - 4, x0 + 4 + (x1 - x0) * 0.32)
  bbox(v, px0, h * 0.55, z1 - 0.2, px1, h * 0.75, z1 + 0.5, { 0.86, 0.85, 0.8, 1 }, 0.2)
  for k = 0, 2 do K.glow(v, px0 + 1 + k * (px1 - px0 - 2) / 3, h * 0.6, px0 + 0.6 + (k + 1) * (px1 - px0 - 2) / 3, h * 0.7, z1 + 0.55, { 0.12, 0.12, 0.14, 1 }) end
  K.hazard(v, x1 - 10, 2.4, x1 - 2.2, 5.2, z1 + 0.06, 1.6)
  K.note("crate", v, n0)
end

-- ---- CONSOLE DESK ---------------------------------------------------------------------------------------------------------
function M.consoleVerts(v, c)
  local n0 = #v
  local x0, z0, x1, z1, h = c[1] or c.x0, c[2] or c.z0, c[3] or c.x1, c[4] or c.z1, c.h or c[5] or 12
  K.begin(0, { seed = floor(x0 + z0), grime = 0.07 })
  local body, deck, riser = { 0.21, 0.22, 0.27, 1 }, { 0.33, 0.34, 0.39, 1 }, { 0.17, 0.18, 0.21, 1 }
  -- the kick recess + hazard kick strip
  bbox(v, x0 + 1.2, 0, z0 + 5, x1 - 1.2, 2.4, z1 - 1.4, { 0.08, 0.08, 0.09, 1 }, 0.2)
  K.hazard(v, x0 + 1.4, 0.3, x1 - 1.4, 2.1, z1 - 1.3, 2.4)
  -- the body: bevelled, a recessed front panel with door seams and vent grilles
  bbox(v, x0, 2.4, z0 + 4, x1, h, z1, body, 1.0)
  local W = x1 - x0
  local nd = max(1, floor(W / 26))
  for k = 0, nd - 1 do
    local a, b = x0 + 2 + (W - 4) * k / nd, x0 + 2 + (W - 4) * (k + 1) / nd
    K.glow(v, b - 0.25, 3.4, b + 0.25, h - 1.4, z1 + 0.04, { 0.07, 0.07, 0.08, 1 })
    K.grille(v, a + 3, 3.6, min(b - 3, a + 12), 6.6, z1 + 0.05, 3, mul(body, 1.25))
    bbox(v, b - 3.4, h * 0.5, z1, b - 2.2, h * 0.5 + 2.6, z1 + 0.9, BRIGHT, 0.25) -- door pull
  end
  -- the sloped key deck: front lip low, rising to the riser
  local yF, yB = h + 0.4, h + 2.4
  local zF, zB = z1 + 1.2, z0 + 4
  K.face(v, { { x0 - 0.6, yF, zF }, { x1 + 0.6, yF, zF }, { x1 + 0.6, yB, zB }, { x0 - 0.6, yB, zB } }, { 0, 0.92, 0.38 }, deck)
  K.face(v, { { x0 - 0.6, h - 0.6, zF + 0.4 }, { x1 + 0.6, h - 0.6, zF + 0.4 }, { x1 + 0.6, yF, zF }, { x0 - 0.6, yF, zF } }, { 0, 0.2, 1 }, mul(deck, 0.8))
  for _, xx in ipairs({ x0 - 0.6, x1 + 0.6 }) do K.face(v, { { xx, h - 0.6, zF + 0.4 }, { xx, yF, zF }, { xx, yB, zB }, { xx, h - 0.6, zB } }, { xx < x0 and -1 or 1, 0, 0 }, mul(deck, 0.7)) end
  -- keys (two rows) + knobs on the deck
  local function deckY(zz) return yF + (yB - yF) * (zF - zz) / (zF - zB) end
  local nk = min(16, floor((W - 8) / 5.5))
  for row = 0, 1 do
    local zz = zF - 2.2 - row * 2.6
    local yy = deckY(zz)
    for k = 0, nk - 1 do
      local xx = x0 + 4 + (W - 8) * (k + 0.5) / nk
      local kc = (k + row) % 7 == 3 and { 0.75, 0.3, 0.12, 1 } or { 0.46, 0.47, 0.52, 1 }
      bbox(v, xx - 1.6, yy - 0.1, zz - 0.9, xx + 1.6, yy + 0.55, zz + 0.9, kc, 0)
    end
  end
  for k = 0, max(1, floor(W / 40)) do
    local xx = x0 + 6 + k * 36
    if xx < x1 - 4 then local zz = zB + 1.6; K.cyl(v, xx, zz, 1.1, deckY(zz) - 0.2, deckY(zz) + 1.3, 8, { 0.12, 0.12, 0.13, 1 }, 0.3) end
  end
  -- the riser (screens are SpaceLook.consoleScreens at z0 + 4.2, y h+2..h+10): bevelled back, bezels round the screens
  bbox(v, x0, h, z0, x1, h + 11.5, z0 + 4, riser, 0.9, { top = mul(riser, 1.3) })
  local n = c.screens or max(1, floor(W / 22))
  local w = W / n
  local bez = { 0.11, 0.11, 0.13, 1 }
  bbox(v, x0 + 0.4, h + 0.6, z0 + 3.9, x1 - 0.4, h + 1.9, z0 + 4.7, bez, 0.3)
  bbox(v, x0 + 0.4, h + 10.1, z0 + 3.9, x1 - 0.4, h + 11.3, z0 + 4.7, bez, 0.3)
  for k = 0, n do
    local xx = x0 + k * w
    bbox(v, max(x0 + 0.4, xx - 1.9), h + 1.9, z0 + 3.9, min(x1 - 0.4, xx + 1.9), h + 10.1, z0 + 4.7, bez, 0.3)
  end
  -- a status lamp row on the riser's top lip (lit: the field's light is the Look's tint, these stay bright)
  for k = 0, n - 1 do
    local xx = x0 + (k + 0.5) * w
    K.glow(v, xx - 1.2, h + 10.5, xx + 1.2, h + 11.0, z0 + 4.75, k % 2 == 0 and { 0.95, 0.65, 0.2, 1 } or { 0.35, 0.9, 0.45, 1 })
  end
  -- side cheeks (rounded ends) and the cable loom out the back
  for _, s in ipairs({ -1, 1 }) do
    local xa = s < 0 and x0 - 1.4 or x1
    bbox(v, xa, 0, z0 + 0.5, xa + 1.4, h + 2.2, z1 + 0.4, mul(body, 0.85), 0.6)
  end
  tube(v, { { x0 + W * 0.3, h + 4, z0 - 0.2 }, { x0 + W * 0.3, h * 0.5, z0 - 2.6 }, { x0 + W * 0.3 + 4, 0.8, z0 - 4 } }, 1.1, 6, RUBBER)
  tube(v, { { x0 + W * 0.3 + 2.6, h + 4, z0 - 0.2 }, { x0 + W * 0.3 + 2.6, h * 0.5, z0 - 2.4 }, { x0 + W * 0.3 + 7, 0.8, z0 - 3.6 } }, 0.8, 6, { 0.45, 0.12, 0.1, 1 })
  K.note("console", v, n0)
end

-- ---- PROPELLANT TANK -----------------------------------------------------------------------------------------------------
function M.ptankVerts(v, k)
  local n0 = #v
  local x, z, r, h = k.x, k.z, k.r or 18, k.h or 90
  K.begin(0, { seed = floor(x * 3 + z), grime = 0.06, aoH = 26 })
  local W = { 0.9, 0.9, 0.88, 1 }
  local band = k.band == "lox" and { 0.25, 0.45, 0.85, 1 } or { 0.9, 0.45, 0.12, 1 }
  local yb, yt = 16, 16 + h * 0.9
  -- the shell: an ellipsoidal bottom head, the barrel (band rings coloured), an ellipsoidal top head and the neck
  local prof, cols = {}, {}
  local function add(rr, yy, cc) prof[#prof + 1] = { rr, yy }; cols[#prof] = cc end
  for i = 0, 5 do local a = (5 - i) / 5 * pi / 2; add(max(r * 0.12, r * cos(a)), yb - r * 0.32 * sin(a), W) end
  add(r, yb + h * 0.35, band); add(r * 1.008, yb + h * 0.35, band); add(r * 1.008, yb + h * 0.45, W); add(r, yb + h * 0.45, W)
  add(r, yt, W)
  for i = 1, 6 do local a = i / 6 * pi / 2; add(max(r * 0.14, r * cos(a)), yt + r * 0.36 * sin(a), W) end
  add(r * 0.14, yt + r * 0.36 + 2.2, { 0.7, 0.7, 0.68, 1 })
  lathe(v, x, z, prof, 22, W, { cols = cols, cap1 = { 0.7, 0.7, 0.68, 1 } })
  -- weld seams (thin proud rings) on the barrel
  for _, f in ipairs({ 0.12, 0.62, 0.8 }) do
    local yy = yb + h * f
    lathe(v, x, z, { { r, yy - 0.35 }, { r + 0.35, yy }, { r, yy + 0.35 } }, 22, { 0.72, 0.72, 0.7, 1 })
  end
  -- the stiffener ring where the legs meet the shell
  lathe(v, x, z, { { r * 0.98, yb - 1.4 }, { r + 1.2, yb - 0.8 }, { r + 1.2, yb + 1.2 }, { r * 0.99, yb + 1.8 } }, 22, STEEL, { sharp = true })
  -- legs: I-beams (web + flanges), a foot plate with two bolts, bracing between them
  local legs = {}
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local lx, lz = x + sin(a) * r * 0.86, z + cos(a) * r * 0.86
    legs[#legs + 1] = { lx, lz }
    bbox(v, lx - 1.6, 1.2, lz - 1.6, lx + 1.6, yb, lz + 1.6, { 0.3, 0.31, 0.34, 1 }, 0.4)
    bbox(v, lx - 2.4, 1.2, lz - 0.5, lx + 2.4, yb - 0.2, lz + 0.5, { 0.34, 0.35, 0.38, 1 }, 0.2)
    bbox(v, lx - 3.6, 0, lz - 3.6, lx + 3.6, 1.2, lz + 3.6, DARK, 0.3)
    bolt(v, lx - 2.4, 1.2, lz + 2.4, "y", 0.6); bolt(v, lx + 2.4, 1.2, lz - 2.4, "y", 0.6)
  end
  for i = 1, 4 do
    local a, b = legs[i], legs[i % 4 + 1]
    tube(v, { { a[1], 3, a[2] }, { b[1], 11, b[2] } }, 0.45, 5, STEEL)
    tube(v, { { a[1], 11, a[2] }, { b[1], 3, b[2] } }, 0.45, 5, STEEL)
  end
  -- the caged ladder up the camera side
  local lz = z + r + 2.4
  local yTop = yt + r * 0.2
  for _, s in ipairs({ -2.2, 2.2 }) do tube(v, { { x + s, 0.5, lz }, { x + s, yTop, lz } }, 0.42, 5, { 0.5, 0.51, 0.55, 1 }) end
  for yy = 3, yTop - 1, 3 do bbox(v, x - 2.2, yy - 0.25, lz - 0.25, x + 2.2, yy + 0.25, lz + 0.25, { 0.6, 0.6, 0.62, 1 }, 0) end
  for yy = 26, yTop, 13 do
    local pts = {}
    for q = 0, 6 do local a = pi + q / 6 * pi; pts[#pts + 1] = { x + cos(a) * 3.6, yy, lz + 1.2 - sin(a) * 3.2 } end
    tube(v, pts, 0.32, 4, YEL)
  end
  for _, s in ipairs({ -3.4, 0, 3.4 }) do
    local zz = s == 0 and lz + 4.4 or lz + 2.2
    tube(v, { { x + s, 26, zz }, { x + s, yTop, zz } }, 0.26, 4, YEL)
  end
  -- the top: a railing ring on posts, a relief valve, a vent pipe
  local ry = yt + r * 0.3
  torus(v, x, ry + 5, z, r * 0.62, 0.3, "y", 20, 4, YEL)
  for q = 0, 5 do local a = q / 6 * 2 * pi + 0.3; tube(v, { { x + sin(a) * r * 0.62, ry - 1, z + cos(a) * r * 0.62 }, { x + sin(a) * r * 0.62, ry + 5, z + cos(a) * r * 0.62 } }, 0.28, 4, YEL) end
  K.cyl(v, x + r * 0.25, z - r * 0.2, 1.6, yt + r * 0.3, yt + r * 0.3 + 4, 10, STEEL, 0.4)
  K.cyl(v, x + r * 0.25, z - r * 0.2, 2.4, yt + r * 0.3 + 4, yt + r * 0.3 + 5, 10, { 0.75, 0.15, 0.12, 1 }, 0.3)
  tube(v, { { x - r * 0.3, yt + r * 0.25, z }, { x - r * 0.3, yt + r * 0.36 + 7, z }, { x - r * 0.3 - 3, yt + r * 0.36 + 9, z } }, 0.9, 7, STEEL, { caps = true })
  -- the outlet: down from the bottom head, out toward -x, a flange and a hand wheel
  tube(v, { { x, yb - r * 0.32, z }, { x, 5, z }, { x - r * 1.1, 5, z } }, 1.4, 8, STEEL)
  torus(v, x - r * 0.6, 5, z, 1.9, 0.5, "x", 10, 4, DARK)
  K.wheel(v, x - r * 0.6, 9.5, z + 0.5, 2.6, 0.4, { 0.75, 0.14, 0.1, 1 }, nil, { seg = 12, knurl = 0 })
  K.note("ptank", v, n0)
end

-- ---- SURVEY LANDER ---------------------------------------------------------------------------------------------------------
function M.landerVerts(v, x, z, sc, y)
  local n0 = #v
  y = y or 0
  sc = sc or 1
  K.begin(y, { seed = 17, grime = 0.05, aoH = 10 * sc })
  local GOLD, FOIL, SIL, DK = { 0.84, 0.67, 0.22, 1 }, { 0.66, 0.52, 0.17, 1 }, { 0.78, 0.79, 0.82, 1 }, { 0.15, 0.15, 0.17, 1 }
  local R = 14 * sc
  -- legs: a main strut with its shock sleeve (foil), two side struts, a dish footpad
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local ox, oz = sin(a), cos(a)
    local top = { x + ox * R * 0.82, y + 15 * sc, z + oz * R * 0.82 }
    local mid = { x + ox * R * 1.35, y + 8 * sc, z + oz * R * 1.35 }
    local foot = { x + ox * R * 1.9, y + 2.2 * sc, z + oz * R * 1.9 }
    tube(v, { top, mid }, 1.25 * sc, 7, FOIL)
    tube(v, { mid, foot }, 0.7 * sc, 7, SIL)
    local px, pz = cos(a), -sin(a)
    for _, s in ipairs({ -1, 1 }) do
      tube(v, { { x + ox * R * 0.95 + px * s * R * 0.45, y + 10 * sc, z + oz * R * 0.95 + pz * s * R * 0.45 }, mid }, 0.38 * sc, 5, SIL)
    end
    lathe(v, foot[1], foot[3], { { 0.3 * sc, y + 0.1 }, { 3.6 * sc, y + 0.4 * sc }, { 3.8 * sc, y + 1.1 * sc }, { 1.0 * sc, y + 1.6 * sc }, { 0.75 * sc, foot[2] } }, 12, SIL, { cap0 = DK })
  end
  -- the descent stage: a faceted octagon in crinkled foil, black seams at the corners, a deck plate
  K.begin(y, { seed = 19, grime = 0.22, aoH = 10 * sc })
  local oct = { { R * 0.94, y + 10 * sc }, { R, y + 11 * sc }, { R, y + 13.5 * sc }, { R * 1.005, y + 16 * sc }, { R, y + 18.5 * sc }, { R, y + 21 * sc }, { R * 0.94, y + 22 * sc } }
  lathe(v, x, z, oct, 8, GOLD, { faceted = true, a0 = pi / 8, a1 = pi / 8 + 2 * pi, cols = { FOIL, GOLD, GOLD, GOLD, GOLD, FOIL }, cap0 = DK })
  K.begin(y, { seed = 21, grime = 0.05, aoH = 10 * sc })
  for i = 0, 7 do
    local a = pi / 8 + i * pi / 4
    local cx, cz = x + sin(a) * R * 1.0, z + cos(a) * R * 1.0
    bbox(v, cx - 0.45 * sc, y + 10.4 * sc, cz - 0.45 * sc, cx + 0.45 * sc, y + 21.6 * sc, cz + 0.45 * sc, DK, 0.15 * sc)
  end
  lathe(v, x, z, { { R * 0.96, y + 22 * sc }, { R * 0.96, y + 22.8 * sc } }, 8, SIL, { faceted = true, a0 = pi / 8, a1 = pi / 8 + 2 * pi, cap1 = { 0.6, 0.61, 0.64, 1 } })
  -- the descent engine's bell (smooth, its throat dark)
  lathe(v, x, z, { { R * 0.62, y + 3.6 * sc }, { R * 0.56, y + 5 * sc }, { R * 0.44, y + 7 * sc }, { R * 0.3, y + 9 * sc }, { R * 0.24, y + 10 * sc } }, 16, DK, { cols = { { 0.24, 0.23, 0.22, 1 }, DK, DK, DK } })
  torus(v, x, y + 3.6 * sc, z, R * 0.62, 0.35 * sc, "y", 16, 4, { 0.45, 0.4, 0.33, 1 })
  -- the ascent stage: a bevelled faceted cabin, framed triangular windows south, hatch, the docking tunnel
  local cy0, cy1 = y + 22.8 * sc, y + 34 * sc
  bbox(v, x - R * 0.8, cy0, z - R * 0.6, x + R * 0.8, cy1, z + R * 0.5, SIL, 1.6 * sc)
  bbox(v, x - R * 0.62, cy0 + 4.6 * sc, z + R * 0.45, x + R * 0.62, cy1 - 0.4 * sc, z + R * 0.5 + 1.2 * sc, { 0.66, 0.67, 0.7, 1 }, 0.5 * sc) -- the face plate
  for _, s in ipairs({ -1, 1 }) do
    local wx = x + s * R * 0.34
    local wz = z + R * 0.5 + 1.2 * sc
    -- a framed triangular window (dark frame, blue-black glass), its apex leaning out
    K.face(v, { { wx - 3.6 * sc, y + 28.6 * sc, wz + 0.15 }, { wx + 3.6 * sc, y + 28.6 * sc, wz + 0.15 }, { wx + s * 2.2 * sc, y + 33.6 * sc, wz + 0.15 } }, { 0, 0.2, 1 }, DK)
    K.face(v, { { wx - 2.8 * sc, y + 29.2 * sc, wz + 0.3 }, { wx + 2.8 * sc, y + 29.2 * sc, wz + 0.3 }, { wx + s * 1.8 * sc, y + 32.8 * sc, wz + 0.3 } }, { 0, 0.2, 1 }, { 0.1, 0.18, 0.3, 1 })
    K.face(v, { { wx - 1.6 * sc, y + 29.8 * sc, wz + 0.35 }, { wx - 0.6 * sc, y + 29.8 * sc, wz + 0.35 }, { wx + s * 1.0 * sc - 0.3, y + 31.6 * sc, wz + 0.35 } }, { 0, 0.2, 1 }, { 0.42, 0.55, 0.7, 1 }) -- a glint
    bbox(v, x + s * R * 0.84, y + 29 * sc, z - 2.2 * sc, x + s * R * 0.84 + s * 1.8 * sc, y + 33 * sc, z + 2.2 * sc, DK, 0.3 * sc)
    for q = -1, 1, 2 do -- RCS quad nozzles
      lathe(v, x + s * (R * 0.84 + 2.6 * sc), z + q * 1.2 * sc, { { 0.3 * sc, y + 31 * sc }, { 0.7 * sc, y + 33.4 * sc } }, 6, { 0.55, 0.5, 0.45, 1 })
    end
  end
  bbox(v, x - 3 * sc, cy0, z + R * 0.5, x + 3 * sc, y + 28.5 * sc, z + R * 0.62, { 0.55, 0.55, 0.57, 1 }, 0.3 * sc) -- hatch
  tube(v, { { x - 1.6 * sc, y + 26 * sc, z + R * 0.66 }, { x + 1.6 * sc, y + 26 * sc, z + R * 0.66 } }, 0.25 * sc, 4, BRIGHT)
  K.cyl(v, x, z - R * 0.1, R * 0.32, cy1, cy1 + 4 * sc, 14, SIL, 0.5 * sc)
  torus(v, x, cy1 + 4 * sc, z - R * 0.1, R * 0.32, 0.5 * sc, "y", 14, 4, { 0.5, 0.5, 0.53, 1 })
  -- the antenna dish on its boom, a whip
  tube(v, { { x + R * 0.5, cy1, z - R * 0.3 }, { x + R * 0.7, y + 44 * sc, z - R * 0.4 } }, 0.35 * sc, 5, SIL)
  lathe(v, x + R * 0.7, z - R * 0.4, { { 0.4 * sc, y + 44 * sc }, { 1.8 * sc, y + 44.6 * sc }, { 3.2 * sc, y + 45.8 * sc }, { 3.4 * sc, y + 46.2 * sc } }, 14, { 0.9, 0.9, 0.9, 1 })
  tube(v, { { x + R * 0.7, y + 44.6 * sc, z - R * 0.4 }, { x + R * 0.7, y + 47.6 * sc, z - R * 0.4 } }, 0.18 * sc, 4, SIL)
  tube(v, { { x - R * 0.6, cy1, z }, { x - R * 0.6, y + 46 * sc, z } }, 0.18 * sc, 4, SIL)
  -- the porch (railed) and the ladder down the south leg
  local lx, lz = x, z + R
  bbox(v, lx - 3.4 * sc, y + 20 * sc, lz - 1, lx + 3.4 * sc, y + 21 * sc, lz + 4.4 * sc, SIL, 0.25 * sc)
  for _, s in ipairs({ -1, 1 }) do
    tube(v, { { lx + s * 3.2 * sc, y + 21 * sc, lz }, { lx + s * 3.2 * sc, y + 25 * sc, lz + 0.5 * sc }, { lx + s * 3.2 * sc, y + 25 * sc, lz + 4.2 * sc } }, 0.2 * sc, 4, SIL)
    tube(v, { { lx + s * 2.4 * sc, y + 2 * sc, lz + 4.4 * sc }, { lx + s * 2.4 * sc, y + 20 * sc, lz + 3.6 * sc } }, 0.28 * sc, 4, SIL)
  end
  for q = 0, 4 do bbox(v, lx - 2.4 * sc, y + (3 + q * 3.6) * sc, lz + (4.2 - q * 0.15) * sc, lx + 2.4 * sc, y + (3.5 + q * 3.6) * sc, lz + (4.7 - q * 0.15) * sc, SIL, 0) end
  K.note("lander", v, n0)
end

-- ---- SURVEY DOME -------------------------------------------------------------------------------------------------------------
function M.domeVerts(v, d)
  local n0 = #v
  local x, z, r, h = d.x, d.z, d.r or 60, d.h or 44
  K.begin(0, { seed = 31, grime = 0.07, aoH = 18 })
  local W, W2, RIB, DK = { 0.82, 0.82, 0.8, 1 }, { 0.75, 0.76, 0.75, 1 }, { 0.56, 0.57, 0.61, 1 }, { 0.2, 0.2, 0.23, 1 }
  -- the footing: a bevelled ring wall (concrete) with a bolt ring
  lathe(v, x, z, { { r * 1.07, 0 }, { r * 1.07, 5 }, { r * 1.045, 7.2 }, { r * 1.0, 8 } }, 32, { 0.52, 0.51, 0.5, 1 }, { sharp = true })
  K.boltRing(v, x, z, r * 1.075, 3.6, 24, 0.7, { 0.36, 0.36, 0.38, 1 })
  -- the shell: smooth, alternating panel tints
  local prof, cols = {}, {}
  local nR = 10
  for i = 0, nR do local a = i / nR * pi / 2; prof[#prof + 1] = { max(r * 0.12, r * cos(a)), 8 + h * sin(a) }; cols[#prof] = (i % 2 == 0) and W or W2 end
  lathe(v, x, z, prof, 32, W, { cols = cols })
  -- meridian ribs (smooth tubes on the curve), two latitude rings
  for i = 0, 11 do
    local a = i / 12 * 2 * pi
    local pts = {}
    for k = 0, 8 do local e = k / 8 * pi / 2 * 0.94; pts[#pts + 1] = { x + sin(a) * r * cos(e) * 1.012, 8 + h * sin(e), z + cos(a) * r * cos(e) * 1.012 } end
    tube(v, pts, 0.9, 5, RIB)
  end
  for _, e in ipairs({ 0.32, 0.7 }) do
    local ee = e * pi / 2
    torus(v, x, 8 + h * sin(ee), z, r * cos(ee) * 1.012, 0.75, "y", 32, 4, RIB)
  end
  -- the cupola, a mast with a beacon cap
  local top = 8 + h
  K.cyl(v, x, z, r * 0.14, top - 1.2, top + 2.4, 16, RIB, 0.6)
  K.cyl(v, x + r * 0.05, z - r * 0.05, 1.2, top + 2.4, top + 9, 8, STEEL, 0.3)
  tube(v, { { x - r * 0.04, top + 2.4, z }, { x - r * 0.04, top + 22, z } }, 0.45, 5, BRIGHT)
  lathe(v, x - r * 0.04, z, { { 0.3, top + 22 }, { 1.3, top + 22.6 }, { 1.3, top + 24.4 }, { 0.3, top + 25 } }, 8, { 0.95, 0.35, 0.15, 1 }, { cap1 = { 0.95, 0.35, 0.15, 1 } })
  -- the airlock tunnel (built facing +z, turned to f): a ribbed half-buried tube, a round hatch with its wheel
  local m0 = #v
  local tz0, tz1 = z + r - 8, z + r + 22
  local TR = 13
  tube(v, { { x, TR - 1, tz0 }, { x, TR - 1, tz1 } }, TR, 20, { 0.72, 0.72, 0.71, 1 })
  for k = 0, 3 do torus(v, x, TR - 1, tz0 + 4 + k * 8.5, TR + 0.4, 0.8, "z", 22, 4, RIB) end
  bbox(v, x - TR - 1, 0, tz0, x + TR + 1, 4, tz1 + 1, { 0.5, 0.49, 0.48, 1 }, 0.8)
  torus(v, x, TR - 1, tz1 + 0.2, TR - 1.2, 1.4, "z", 22, 5, RIB)
  K.face(v, (function() local t = {}; for q = 0, 15 do local a = q / 16 * 2 * pi; t[#t + 1] = { x + cos(a) * 9.5, TR - 1 + sin(a) * 9.5, tz1 + 0.6 } end; return t end)(), { 0, 0, 1 }, { 0.42, 0.43, 0.46, 1 })
  K.wheel(v, x, TR - 1, tz1 + 1.4, 4.2, 0.3, { 0.78, 0.14, 0.1, 1 }, nil, { seg = 14, knurl = 6 })
  K.hazard(v, x - 10, 1.0, x + 10, 3.4, tz1 + 1.05, 2.2)
  turn(v, m0, x, z, d.f)
  -- beacon posts either side of the tunnel mouth, a utility box with a conduit to the shell
  local f = math.rad(d.f or 0)
  local fx, fz, px, pz = sin(f), cos(f), cos(f), -sin(f)
  for _, b in ipairs({ -24, 24 }) do
    local bx, bz = x + fx * (r + 26) + px * b, z + fz * (r + 26) + pz * b
    lathe(v, bx, bz, { { 2.4, 0 }, { 2.4, 1 }, { 0.8, 1.6 }, { 0.8, 26 }, { 1.4, 26.4 }, { 1.4, 30 }, { 0.6, 30.6 } }, 8, { 0.55, 0.55, 0.58, 1 },
      { cols = { DK, DK, { 0.55, 0.55, 0.58, 1 }, { 0.55, 0.55, 0.58, 1 }, { 0.98, 0.5, 0.18, 1 }, { 0.98, 0.5, 0.18, 1 } } })
  end
  local ux, uz = x + fx * (r * 0.75) + px * (r * 0.62), z + fz * (r * 0.75) + pz * (r * 0.62)
  bbox(v, ux - 5, 0, uz - 3.5, ux + 5, 12, uz + 3.5, { 0.62, 0.62, 0.6, 1 }, 0.8)
  K.grille(v, ux - 3.4, 2, ux + 3.4, 6, uz + 3.55, 3, { 0.62, 0.62, 0.6, 1 })
  tube(v, { { ux, 10, uz - 3.5 }, { ux - (ux - x) * 0.08, 14, uz - (uz - z) * 0.08 - 3 }, { x + (ux - x) * 0.9, 12, z + (uz - z) * 0.9 } }, 0.8, 6, RUBBER)
  K.note("dome", v, n0)
end

-- ---- RETURN CAPSULE -----------------------------------------------------------------------------------------------------------
function M.capsuleVerts(v)
  local n0 = #v
  K.begin(-1.6, { seed = 41, grime = 0.12, aoH = 6 })
  local SH, HULL, SEAM = { 0.33, 0.21, 0.12, 1 }, { 0.87, 0.87, 0.85, 1 }, { 0.62, 0.62, 0.62, 1 }
  -- the heat shield: domed underside, the ablator rim (scorched)
  lathe(v, 0, 0, { { 0.5, -1.6 }, { 6, -1.2 }, { 11, -0.3 }, { 13.4, 0.6 }, { 14.2, 2.0 }, { 14, 3.0 } }, 24, SH, { cols = { { 0.2, 0.14, 0.1, 1 }, { 0.24, 0.16, 0.1, 1 }, SH, SH, { 0.4, 0.27, 0.15, 1 } }, cap0 = { 0.2, 0.14, 0.1, 1 } })
  -- the cone (smooth), seams, the top
  local prof = { { 14, 3 }, { 12.8, 6.5 }, { 11, 11 }, { 9.3, 15 }, { 7.6, 19 }, { 6.3, 22 }, { 5.6, 23 }, { 5.6, 25 }, { 4.2, 26.4 }, { 3.4, 27 } }
  lathe(v, 0, 0, prof, 24, HULL, { cols = { HULL, HULL, HULL, HULL, HULL, { 0.72, 0.72, 0.72, 1 }, { 0.72, 0.72, 0.72, 1 }, { 0.6, 0.6, 0.6, 1 }, { 0.6, 0.6, 0.6, 1 } }, cap1 = { 0.5, 0.5, 0.5, 1 } })
  for _, yy in ipairs({ 6.5, 15 }) do
    local rr = 14 - (yy - 3) * (8.4 / 19)
    lathe(v, 0, 0, { { rr + 0.05, yy - 0.3 }, { rr + 0.35, yy }, { rr + 0.05, yy + 0.3 } }, 24, SEAM)
  end
  for i = 0, 11 do -- stringers down the cone
    local a = (i + 0.5) / 12 * 2 * pi
    tube(v, { { sin(a) * 13.7, 3.6, cos(a) * 13.7 }, { sin(a) * 6.5, 21.4, cos(a) * 6.5 } }, 0.22, 3, SEAM)
  end
  -- windows (framed) toward the camera, the hatch, RCS ports
  for _, a in ipairs({ -0.4, 0.4 }) do
    local cx, cz = sin(a) * 10.1, cos(a) * 10.1
    K.bbox(v, cx - 2.6, 10.4, cz - 0.6, cx + 2.6, 15.6, cz + 1.2, { 0.55, 0.55, 0.57, 1 }, 0.35, { yaw = math.deg(a), cx = cx, cz = cz })
    K.bbox(v, cx - 2, 11, cz - 0.4, cx + 2, 15, cz + 1.5, { 0.1, 0.17, 0.26, 1 }, 0.3, { yaw = math.deg(a), cx = cx, cz = cz })
  end
  K.bbox(v, -12.6, 6, -3.8, -10.4, 14.6, 3.8, { 0.78, 0.78, 0.77, 1 }, 0.4, { yaw = 8, cx = -11.5, cz = 0 })
  tube(v, { { -12.9, 9, -1.5 }, { -13.4, 9, -1.5 }, { -13.4, 11.5, -1.5 }, { -12.9, 11.5, -1.5 } }, 0.25, 4, BRIGHT)
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local rx, rz = sin(a) * 6.9, cos(a) * 6.9
    lathe(v, rx, rz, { { 0.3, 19.5 }, { 0.9, 20.2 }, { 0.9, 21.2 } }, 6, DARK)
  end
  -- the parachute: 16 billowed gores (alternate red / white pairs), the vent, the lines, the riser
  local cy, R = 92, 46
  local seg = 16
  local function gore(i)
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    local c = (floor(i / 2) % 2 == 0) and { 0.86, 0.2, 0.14, 1 } or { 0.95, 0.95, 0.93, 1 }
    local rows = { { 1.0, 0 }, { 0.86, 9 }, { 0.66, 16 }, { 0.42, 21 }, { 0.12, 24.5 } }
    for q = 1, #rows - 1 do
      local A, B = rows[q], rows[q + 1]
      local function P(row, t, bul)
        local a = a0 + (a1 - a0) * t
        local rr = R * row[1] * (1 + bul)
        return { sin(a) * rr, cy + row[2], cos(a) * rr }
      end
      for s = 0, 1 do
        local t0, t1 = s * 0.5, (s + 1) * 0.5
        local b0 = s == 0 and 0 or 0.045
        local b1 = s == 0 and 0.045 or 0
        local p1, p2, p3, p4 = P(A, t0, b0), P(A, t1, b1), P(B, t1, b1 * 0.8), P(B, t0, b0 * 0.8)
        local am = a0 + (a1 - a0) * (t0 + t1) / 2
        local nrm = { sin(am) * 0.6, 0.8 - q * 0.08, cos(am) * 0.6 }
        K.quad(v, K.vc(p1[1], p1[2], p1[3], nrm[1], nrm[2], nrm[3], c), K.vc(p2[1], p2[2], p2[3], nrm[1], nrm[2], nrm[3], c), K.vc(p3[1], p3[2], p3[3], nrm[1], nrm[2], nrm[3], c), K.vc(p4[1], p4[2], p4[3], nrm[1], nrm[2], nrm[3], c))
      end
    end
  end
  K.begin(cy - 10, { seed = 43, grime = 0.03, aoH = 1, aoK = 0 })
  for i = 0, seg - 1 do gore(i) end
  torus(v, 0, cy, 0, R, 0.5, "y", 32, 4, { 0.85, 0.85, 0.82, 1 }) -- the skirt band
  K.begin(0, { seed = 45, grime = 0.02, aoH = 1, aoK = 0 })
  for i = 0, seg - 1, 2 do
    local a = i / seg * 2 * pi
    tube(v, { { 0, 34, 0 }, { sin(a) * R, cy, cos(a) * R } }, 0.15, 3, { 0.82, 0.82, 0.78, 1 })
  end
  tube(v, { { 0, 27, 0 }, { 0, 34, 0 } }, 0.45, 5, { 0.85, 0.7, 0.2, 1 })
  K.note("capsule", v, n0)
end

-- ---- O2 CACHE --------------------------------------------------------------------------------------------------------------------
function M.cacheVerts(v, c)
  local n0 = #v
  local x, z = c[1], c[2]
  K.begin(0, { seed = floor(x + z * 3), grime = 0.1, aoH = 6 })
  -- the sled: bent skids, a deck plate with bolts
  for _, s in ipairs({ -4.6, 4.6 }) do tube(v, { { x - 9, 0.9, z + s }, { x + 7.5, 0.9, z + s }, { x + 9.6, 2.6, z + s } }, 0.7, 6, DARK) end
  bbox(v, x - 9, 1.4, z - 6, x + 9, 2.6, z + 6, { 0.38, 0.38, 0.41, 1 }, 0.5)
  K.bolts(v, x - 8, 2.6, z + 5, x + 8, 2.6, z + 5, 5, "y", 0.45)
  -- two canisters: smooth, domed caps, the green band, straps
  for _, s in ipairs({ -4.2, 4.2 }) do
    local cx = x + s
    local prof = { { 3.6, 2.6 }, { 4, 3.4 }, { 4, 13.2 } }
    K.domeProf(prof, 4, 13.2, 2.6, 4, 1.2)
    prof[#prof + 1] = { 1.2, 16.4 }
    lathe(v, cx, z, prof, 14, { 0.86, 0.86, 0.83, 1 })
    lathe(v, cx, z, { { 4.08, 5.8 }, { 4.12, 6 }, { 4.12, 8 }, { 4.08, 8.2 } }, 14, { 0.2, 0.55, 0.26, 1 }, { sharp = true })
    for _, yy in ipairs({ 4.6, 11.6 }) do lathe(v, cx, z, { { 4.06, yy - 0.5 }, { 4.16, yy - 0.4 }, { 4.16, yy + 0.4 }, { 4.06, yy + 0.5 } }, 14, DARK, { sharp = true }) end
    K.cyl(v, cx, z, 0.8, 16.4, 18, 8, BRIGHT, 0.2)
    torus(v, cx, 18.3, z, 1.5, 0.3, "y", 10, 4, { 0.2, 0.55, 0.26, 1 })
  end
  -- the lamp housing between them (lit green face toward the camera), handles at the ends
  bbox(v, x - 1.6, 11, z - 1.4, x + 1.6, 15, z + 1.4, DARK, 0.3)
  K.glow(v, x - 1.1, 11.6, x + 1.1, 14.4, z + 1.45, { 0.35, 1.0, 0.45, 1 })
  for _, s in ipairs({ -1, 1 }) do tube(v, { { x + s * 9, 2.6, z - 3 }, { x + s * 10.4, 5.4, z - 3 }, { x + s * 10.4, 5.4, z + 3 }, { x + s * 9, 2.6, z + 3 } }, 0.35, 4, YEL) end
  K.note("cache", v, n0)
end

-- ---- MOON BUGGY + SURVEY BEACON (plus/space/SpaceMoon: M.buggyVerts / M.beaconVerts, used by its two "-- modelsplus1"
-- call sites) ----------------------------------------------------------------------------------------------------------------
-- the survey buggy (b = { x, z, f }, y = the regolith under it): a tube space-frame chassis on four wire wheels (tyre tori,
-- spokes, hubs) under fenders, two bucket seats, the hand controller post, a gold-foil battery box, the high-gain dish
-- on its mast, a camera mast, a tool rack at the back with two tools
function M.buggyVerts(v, b, y)
  local n0 = #v
  local x, z = b.x, b.z
  y = y or 0
  K.begin(y, { seed = 51, grime = 0.14, aoH = 6 })
  local SIL, DK, GOLD, TYRE = { 0.74, 0.74, 0.76, 1 }, { 0.2, 0.2, 0.22, 1 }, { 0.82, 0.65, 0.22, 1 }, { 0.32, 0.32, 0.34, 1 }
  -- wheels (local frame: x across, z along; front = -z)
  for _, w in ipairs({ { -12, -11 }, { 12, -11 }, { -12, 11 }, { 12, 11 } }) do
    local wx, wz = x + w[1], z + w[2]
    torus(v, wx, y + 4.6, wz, 3.6, 1.0, "x", 18, 6, TYRE)
    for k = 0, 7 do local a = k / 8 * 2 * pi; tube(v, { { wx, y + 4.6, wz }, { wx, y + 4.6 + sin(a) * 3.4, wz + cos(a) * 3.4 } }, 0.18, 3, SIL) end
    K.cyl(v, wx - (w[1] < 0 and 0.9 or -0.9) * 0.5, wz, 1.0, y + 4.1, y + 5.1, 8, DK, 0.2)
    -- fender over it
    local pts = {}
    for k = 0, 6 do local a = pi * 0.15 + k / 6 * pi * 0.7; pts[#pts + 1] = { wx, y + 4.6 + sin(a) * 5.4, wz + cos(a) * 5.4 } end
    tube(v, pts, 0.5, 4, GOLD)
    tube(v, { { wx, y + 7, wz }, { x + w[1] * 0.75, y + 6, wz } }, 0.4, 5, SIL)
  end
  -- the chassis: two side rails + cross members + the deck
  for _, s in ipairs({ -9, 9 }) do tube(v, { { x + s, y + 6, z - 15 }, { x + s, y + 6, z + 15 } }, 0.6, 6, SIL) end
  for _, zz in ipairs({ -14, -4, 6, 14 }) do tube(v, { { x - 9, y + 6, z + zz }, { x + 9, y + 6, z + zz } }, 0.45, 5, SIL) end
  bbox(v, x - 8.6, y + 6.2, z - 13, x + 8.6, y + 7, z + 13, { 0.55, 0.55, 0.58, 1 }, 0.25)
  -- seats (bucket: seat + back), the hand controller post
  for _, s in ipairs({ -4.4, 4.4 }) do
    bbox(v, x + s - 3.2, y + 7, z - 1, x + s + 3.2, y + 8.6, z + 4.4, DK, 0.5)
    bbox(v, x + s - 3.2, y + 8.6, z + 3.4, x + s + 3.2, y + 14, z + 4.6, DK, 0.5)
    tube(v, { { x + s - 3.2, y + 12, z + 4 }, { x + s - 3.2, y + 12, z }, { x + s + 3.2, y + 12, z }, { x + s + 3.2, y + 12, z + 4 } }, 0.25, 4, SIL)
  end
  tube(v, { { x, y + 7, z - 4 }, { x, y + 12, z - 4.6 } }, 0.35, 5, SIL)
  bbox(v, x - 1.4, y + 12, z - 6, x + 1.4, y + 13.6, z - 3.6, DK, 0.3)
  -- the gold-foil battery box at the front, the dish mast + high-gain dish, the camera mast
  K.begin(y, { seed = 53, grime = 0.22, aoH = 6 })
  bbox(v, x - 8, y + 7, z - 14.6, x + 8, y + 10.6, z - 7.4, GOLD, 0.6)
  K.begin(y, { seed = 55, grime = 0.06, aoH = 6 })
  tube(v, { { x - 5, y + 7, z - 11 }, { x - 5, y + 21, z - 12 } }, 0.35, 5, SIL)
  local dx, dyy, dz = x - 5, y + 21, z - 12
  lathe(v, dx, dz, { { 0.4, dyy }, { 2.6, dyy + 0.5 }, { 4.4, dyy + 1.7 }, { 4.6, dyy + 2.1 } }, 16, { 0.92, 0.92, 0.9, 1 })
  tube(v, { { dx, dyy + 0.5, dz }, { dx, dyy + 4.4, dz } }, 0.16, 4, SIL)
  tube(v, { { x + 5, y + 7, z - 10 }, { x + 5, y + 16, z - 10 } }, 0.3, 5, SIL)
  bbox(v, x + 3.4, y + 16, z - 11.6, x + 6.6, y + 18.4, z - 8.8, DK, 0.3)
  K.glow(v, x + 4.2, y + 16.6, x + 5.8, y + 17.8, z - 11.65, { 0.2, 0.25, 0.32, 1 })
  -- the tool rack at the back, a scoop and a rake
  bbox(v, x - 8, y + 7, z + 9, x + 8, y + 9.4, z + 14.4, { 0.45, 0.45, 0.48, 1 }, 0.3)
  for _, s in ipairs({ -6, 6 }) do tube(v, { { x + s, y + 7, z + 14 }, { x + s, y + 15, z + 14.2 } }, 0.3, 4, SIL) end
  tube(v, { { x - 6, y + 15, z + 14.2 }, { x + 6, y + 15, z + 14.2 } }, 0.3, 4, SIL)
  tube(v, { { x - 3, y + 9.4, z + 14.8 }, { x - 3, y + 19, z + 15.2 } }, 0.22, 4, { 0.6, 0.6, 0.62, 1 })
  bbox(v, x - 4.4, y + 19, z + 14.6, x - 1.6, y + 20.4, z + 16, SIL, 0.2)
  tube(v, { { x + 3, y + 9.4, z + 14.8 }, { x + 3, y + 19.5, z + 15.2 } }, 0.22, 4, { 0.6, 0.6, 0.62, 1 })
  for k = -2, 2 do tube(v, { { x + 3 + k * 0.7, y + 19.5, z + 15.2 }, { x + 3 + k * 0.7, y + 18, z + 16.4 } }, 0.1, 3, SIL) end
  turn(v, n0, x, z, b.f)
  K.note("buggy", v, n0)
end
-- a survey beacon: a tripod with foot pads, the post, a solar fin, a lamp housing with a lens (the blink is SpaceMoon's)
function M.beaconVerts(v, x, z, y)
  local n0 = #v
  y = y or 0
  K.begin(y, { seed = floor(x + z), grime = 0.08, aoH = 6 })
  local SIL = { 0.66, 0.66, 0.68, 1 }
  for i = 0, 2 do
    local a = i * 2 * pi / 3
    tube(v, { { x + sin(a) * 5.4, y + 0.6, z + cos(a) * 5.4 }, { x, y + 12, z } }, 0.32, 4, SIL)
    K.cyl(v, x + sin(a) * 5.6, z + cos(a) * 5.6, 0.9, y, y + 0.6, 6, { 0.3, 0.3, 0.32, 1 }, 0.15)
  end
  tube(v, { { x, y, z }, { x, y + 26, z } }, 0.45, 6, { 0.76, 0.76, 0.78, 1 })
  bbox(v, x + 0.4, y + 16, z - 0.2, x + 5.6, y + 22, z + 0.2, { 0.12, 0.16, 0.3, 1 }, 0.1)
  K.cyl(v, x, z, 1.7, y + 26, y + 28.6, 8, { 0.25, 0.25, 0.27, 1 }, 0.3)
  lathe(v, x, z, { { 1.3, y + 28.6 }, { 1.4, y + 29.8 }, { 0.5, y + 30.5 } }, 8, { 0.95, 0.45, 0.2, 1 }, { cap1 = { 0.95, 0.45, 0.2, 1 } })
  K.note("beacon", v, n0)
end

-- ---- modelsplus2: CABLE RUNS and CATWALK RAILINGS (deoxys2's square beams -> round, clamped, flanged) ----------------------------
-- cableVerts: the same bundle (n cables offset as before, the middle one red), each a smooth round cable sagging over 6 steps
--   per span; at every point a clamp saddle with two bolts; `pipe` = one steel conduit with flanged collars + bolt rings
function M.cableVerts(v, cb)
  local n0 = #v
  local pts = cb.pts or {}
  if #pts < 2 then return end
  local n = cb.pipe and 1 or (cb.n or 3)
  local r = cb.r or (cb.pipe and 1.6 or 0.55)
  local col = cb.pipe and { 0.5, 0.52, 0.56, 1 } or { 0.1, 0.1, 0.12, 1 }
  K.begin(pts[1][2] - 20, { seed = floor(pts[1][1] + pts[1][3]), grime = 0.06, aoH = 30, aoK = 0.1 })
  local sag = cb.sag or 0
  for k = 1, n do
    local o = (k - (n + 1) / 2) * r * 2.4
    local line = {}
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local steps = sag > 0 and 6 or 1
      for j = (i == 1) and 0 or 1, steps do
        local t = j / steps
        line[#line + 1] = { a[1] + (b[1] - a[1]) * t + o, a[2] + (b[2] - a[2]) * t - sag * 4 * t * (1 - t), a[3] + (b[3] - a[3]) * t + o * 0.3 }
      end
    end
    tube(v, line, r, cb.pipe and 10 or 6, (k == 2 and not cb.pipe) and { 0.45, 0.12, 0.1, 1 } or col)
  end
  for _, q in ipairs(pts) do
    if cb.pipe then
      torus(v, q[1], q[2], q[3], r * 1.25, r * 0.35, "x", 12, 4, { 0.36, 0.37, 0.4, 1 })
      bbox(v, q[1] - r * 0.8, q[2] - r * 2.6, q[3] - r * 0.8, q[1] + r * 0.8, q[2] - r * 1.2, q[3] + r * 0.8, { 0.3, 0.31, 0.34, 1 }, r * 0.2)
    else
      local w = r * n * 1.4 + r * 1.2
      bbox(v, q[1] - w, q[2] - r * 1.8, q[3] - r * 1.6, q[1] + w, q[2] - r * 0.9, q[3] + r * 1.6, { 0.85, 0.7, 0.15, 1 }, r * 0.3)
      bbox(v, q[1] - w, q[2] + r * 0.9, q[3] - r * 1.6, q[1] + w, q[2] + r * 1.8, q[3] + r * 1.6, { 0.85, 0.7, 0.15, 1 }, r * 0.3)
      K.bolt(v, q[1] - w + r * 0.6, q[2] + r * 1.8, q[3], "y", r * 0.5, { 0.55, 0.55, 0.56, 1 })
      K.bolt(v, q[1] + w - r * 0.6, q[2] + r * 1.8, q[3], "y", r * 0.5, { 0.55, 0.55, 0.56, 1 })
    end
  end
  K.note("cable", v, n0)
end
-- catwalkVerts: round posts on base flanges every <= 16 u, a yellow top rail, a mid rail, a kick plate, the edge stringer
function M.catwalkVerts(v, cw)
  local n0 = #v
  local x0, z0, x1, z1 = cw[1], cw[2], cw[3], cw[4]
  local alongZ = (z1 - z0) >= (x1 - x0)
  local Y, P = { 0.85, 0.7, 0.15, 1 }, { 0.4, 0.42, 0.46, 1 }
  K.begin(-3, { seed = floor(x0 + z0), grime = 0.08, aoH = 14, aoK = 0.15 })
  local sides = alongZ and { { x0, z0, x0, z1 }, { x1, z0, x1, z1 } } or { { x0, z0, x1, z0 }, { x0, z1, x1, z1 } }
  for _, sd in ipairs(sides) do
    local ax, az, bx, bz = sd[1], sd[2], sd[3], sd[4]
    local L = max(abs(bx - ax), abs(bz - az))
    local n = max(1, floor(L / 16))
    for k = 0, n do
      local t = k / n
      local px, pz = ax + (bx - ax) * t, az + (bz - az) * t
      K.cyl(v, px, pz, 0.45, 0, 11, 6, P, 0.1, { noBottom = true })
      bbox(v, px - 1.1, 0, pz - 1.1, px + 1.1, 0.4, pz + 1.1, P, 0.15)
    end
    tube(v, { { ax, 11.2, az }, { bx, 11.2, bz } }, 0.55, 8, Y, { caps = true })
    tube(v, { { ax, 6, az }, { bx, 6, bz } }, 0.32, 6, P, { caps = true })
    local ex, ez = alongZ and 0.25 or 0, alongZ and 0 or 0.25
    bbox(v, min(ax, bx) - ex, 0, min(az, bz) - ez, max(ax, bx) + ex, 2.4, max(az, bz) + ez, { 0.3, 0.31, 0.34, 1 }, 0.1)
    bbox(v, min(ax, bx) - ex * 3, -3, min(az, bz) - ez * 3, max(ax, bx) + ex * 3, -1, max(az, bz) + ez * 3, { 0.25, 0.25, 0.28, 1 }, 0.3)
  end
  K.note("catwalk", v, n0)
end

-- ---- install (one line at the end of SpaceLook) -----------------------------------------------------------------------------------
M.NAMES = { "crateVerts", "consoleVerts", "ptankVerts", "landerVerts", "domeVerts", "capsuleVerts", "cacheVerts", "cableVerts", "catwalkVerts" } -- modelsplus2: + the cable runs / catwalks
function M.install(SL)
  if not SL or SL._mp1 then return end
  SL._mp1 = { orig = {} }
  for _, nm in ipairs(M.NAMES) do
    local orig, new = SL[nm], M[nm]
    if orig and new then
      SL._mp1.orig[nm] = orig
      SL[nm] = function(...)
        if K.OFF then return orig(...) end
        K.LOW = K.lowGfx()
        return new(...)
      end
    end
  end
  -- the moon's buggy + beacons (SpaceMoon's two call sites ask these first; nil = draw the original)
  local okM, SM = pcall(require, "src.colosseum.plus.space.SpaceMoon")
  if okM and type(SM) == "table" then
    SM.buggyVerts = function(v, b, y) if K.OFF then return nil end; K.LOW = K.lowGfx(); M.buggyVerts(v, b, y); return true end
    SM.beaconVerts = function(v, x, z, y) if K.OFF then return nil end; K.LOW = K.lowGfx(); M.beaconVerts(v, x, z, y); return true end
  end
end
return M
