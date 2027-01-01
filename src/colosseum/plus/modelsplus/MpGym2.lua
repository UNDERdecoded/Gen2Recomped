-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 2: the GYM / HM obstacle pieces rebuilt (user 2026-12-19: "another round of models+, check for
-- more models"). The coded originals (hm/HmModels, hm/HmGym11, puzzle/GymMech14, puzzle/TypePuzzle) are the 15.9.2
-- palette's plain boxes; these keep each kind's footprint, height, facing (+z = the face the actor shows the camera) and
-- arguments, and are built from plus/modelsplus/MpKit in its RAW mode (HmModels' 12-number vertex, lit by the field's
-- lights - no baked key light, only AO / grime / edge wear):
--   sign         GYM SIGN: round timber posts on concrete footings, a framed board with an inset panel, the gym's
--                colour header with bolts, a drip cap
--   gate         STONE GATE: three staggered courses of chamfered cut blocks, a capstone with a drip edge, iron cramps
--   lantern(_on) LANTERN POST: an octagonal plinth, a fluted post with collars, a four-bar cage with glass panes (warm when
--                lit), a hipped roof with a finial
--   switch(_on)  FLOOR SWITCH: a chamfered stone plate, a bronze ring (bright when pressed), a boss, corner studs
--   lever(_on)   RAIL LEVER: a bolted base, a quadrant guide with notches, a round throw bar, a ball grip
--   fan(_on)     WIND FAN: a bolted frame, a round shroud with a guard grille, four pitched blades on a hub, a status lamp
--   ice          ICE SHEET: a bevelled sheet, a frosted border, crack lines, gloss streaks, rime lumps at the edges
--   g14_lamp     BEAM LAMP: a flanged post, a yoke, a lamp drum with a lens and cooling fins
--   g14_statue   DRAGON STATUE: a stepped plinth, a coiled body rising into the neck, a horned head (eyes / veins lit)
--   tp_heavy_crate  BANDED CRATE: corner posts, planks with gaps, two steel bands with bolts, a hasp
--   tp_glyph     GLYPH STELE: a tapered stele with a plinth and cap, a carved ring + strokes (glowing when awake)
--   tp_shadow_door  SHADOW DOOR: stacked-stone jambs, a keystone lintel, a plank door with straps and a violet sigil
--   tp_dragon_seal  DRAGON SEAL: turned columns with bases and capitals, a banded lintel, the slab with a raised coil
-- Installed by MpInstall2 (one PlusBoot line, "-- modelsplus2"): HmModels.model is wrapped so each kind is swapped the
-- first time it is built (GymMech14 / TypePuzzle register theirs when they load). MpKit.OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl
local c8, sh = K.c8, K.sh

local WOOD = c8({ 138, 106, 76 })
local WOOD_D = c8({ 96, 70, 48 })
local CONC = c8({ 168, 160, 146 })
local WHITE = c8({ 232, 226, 212 })
local IRON = c8({ 70, 72, 80 })
local IRON_D = c8({ 46, 47, 54 })
local IRON_L = c8({ 128, 130, 138 })
local BRONZE = c8({ 150, 112, 64 })

-- ---- gyms 1-4 + HM (HmModels) ------------------------------------------------------------------------------------------
function M.sign(v, accent)
  local P = (package.loaded["src.colosseum.plus.hm.HmModels"] or {}).PAL or {}
  local acc = c8(accent or { 196, 120, 60 })
  local stone = c8(P.stoneDark or { 168, 140, 108 })
  K.begin(0, { seed = 3, grime = 0.08, aoH = 10, aoK = 0.25 })
  for _, s in ipairs({ -14, 14 }) do
    bbox(v, s - 2.8, 0, -2.8, s + 2.8, 2.2, 2.8, CONC, 0.6)                   -- footing
    cyl(v, s, 0, 1.7, 2.2, 31.2, 10, WOOD, 0.4)                              -- round post
    lathe(v, s, 0, { { 1.9, 31.2 }, { 2.1, 31.6 }, { 0.2, 33.2 } }, 10, WOOD_D, { sharp = true }) -- post cap
    torus(v, s, 17.4, 0, 1.75, 0.35, "y", 10, 4, IRON)                       -- a strap ring under the board
  end
  -- the board: a frame (wood), the inset white panel, the colour header and a dark rule
  bbox(v, -17, 17.4, -1.6, 17, 32.4, 1.6, WOOD_D, 0.6)
  bbox(v, -15.6, 18.6, 0.4, 15.6, 26.2, 1.9, WHITE, 0.3)
  bbox(v, -15.6, 26.8, 0.4, 15.6, 31.2, 2.0, acc, 0.35)
  bbox(v, -12, 20.1, 1.9, 12, 21.4, 2.3, stone, 0.2)
  bbox(v, -8, 22.6, 1.9, 8, 23.6, 2.3, stone, 0.2)
  for _, q in ipairs({ { -14.6, 29 }, { 14.6, 29 }, { -14.6, 19.6 }, { 14.6, 19.6 } }) do K.bolt(v, q[1], q[2], 1.9, "z", 0.5, IRON_L) end
  -- a drip cap over the board
  bbox(v, -18, 32.4, -2.4, 18, 33.4, 2.6, WOOD_D, 0.4)
  return v
end

function M.gate(v, w)
  w = w or 40
  local P = (package.loaded["src.colosseum.plus.hm.HmModels"] or {}).PAL or {}
  local slab, dark = c8(P.slab or { 201, 164, 124 }), c8(P.stoneDark or { 168, 140, 108 })
  K.begin(0, { seed = floor(w), grime = 0.12, aoH = 14, aoK = 0.3 })
  local rows = { { 0, 7.6 }, { 7.6, 15 }, { 15, 22 } }
  for r, row in ipairs(rows) do
    local nb = min(7, max(2, floor(w / 14 + 0.5)))
    local edges = { -w / 2 }
    for x = (r % 2 == 0) and 0.5 or 1, nb - 0.25, 1 do edges[#edges + 1] = -w / 2 + x * w / nb end
    edges[#edges + 1] = w / 2
    for i = 1, #edges - 1 do
      local a, b = edges[i] + 0.2, edges[i + 1] - 0.2
      if b - a > 1.5 then
        local k = 0.9 + 0.16 * K.hash(i, r, w)
        bbox(v, a, row[1] + 0.15, -3.5 + 0.2 * K.hash(r, i, 1), b, row[2] - 0.15, 3.5, sh(slab, k), 0.9)
      end
    end
  end
  -- the capstone with a drip edge and two iron cramps on the camera face
  bbox(v, -w / 2 - 1, 22, -4.2, w / 2 + 1, 24, 4.2, dark, 0.7)
  bbox(v, -w / 2 - 0.4, 24, -3.6, w / 2 + 0.4, 24.8, 3.6, sh(dark, 1.08), 0.4)
  for _, x in ipairs({ -w / 4, w / 4 }) do
    bbox(v, x - 2.2, 13.6, 3.4, x + 2.2, 16.4, 4.1, IRON_D, 0.3)
    K.bolt(v, x - 1.2, 15, 4.1, "z", 0.45, IRON_L); K.bolt(v, x + 1.2, 15, 4.1, "z", 0.45, IRON_L)
  end
  return v
end

function M.lantern(v, lit)
  K.begin(0, { seed = 9, grime = 0.06, aoH = 8 })
  local post = c8({ 56, 58, 66 })
  lathe(v, 0, 0, { { 3.6, 0 }, { 3.6, 1.2 }, { 3.0, 2.0 }, { 2.2, 2.4 }, { 1.2, 3.4 } }, 8, sh(post, 1.05), { sharp = true, faceted = true })
  cyl(v, 0, 0, 1.0, 3.2, 26, 8, post, 0.2, { noBottom = true })
  for _, y in ipairs({ 6, 18 }) do torus(v, 0, y, 0, 1.15, 0.3, "y", 8, 4, IRON_L) end
  -- the lamp: a base pan, four corner bars, the glass panes (warm when lit), a hipped roof + finial
  lathe(v, 0, 0, { { 1.0, 25.6 }, { 3.4, 26.4 }, { 3.6, 27.2 } }, 8, post, { sharp = true, faceted = true, cap1 = post })
  local glass = lit and { 1.0, 0.84, 0.47, 1 } or { 0.3, 0.34, 0.38, 1 }
  for _, q in ipairs({ { -2.6, -2.6 }, { 2.6, -2.6 }, { 2.6, 2.6 }, { -2.6, 2.6 } }) do bbox(v, q[1] - 0.45, 27.2, q[2] - 0.45, q[1] + 0.45, 33.2, q[2] + 0.45, post, 0.15) end
  bbox(v, -2.3, 27.4, -2.3, 2.3, 33, 2.3, glass, 0.2)
  if lit then bbox(v, -0.8, 28.4, -0.8, 0.8, 31, 0.8, { 1, 0.97, 0.82, 1 }, 0.3) end
  lathe(v, 0, 0, { { 3.8, 33.2 }, { 3.9, 33.8 }, { 2.2, 35.4 }, { 0.6, 36.4 } }, 4, post, { sharp = true, faceted = true, cap0 = post })
  lathe(v, 0, 0, { { 0.01, 36.2 }, { 0.7, 36.6 }, { 0.6, 37.2 }, { 0.01, 37.6 } }, 6, IRON_L)
  return v
end

function M.switch(v, lit)
  local P = (package.loaded["src.colosseum.plus.hm.HmModels"] or {}).PAL or {}
  local stone, dark = c8(P.stone or { 205, 187, 155 }), c8(P.stoneDark or { 168, 140, 108 })
  local ring = c8(lit and (P.ringLit or { 159, 230, 255 }) or (P.ring or { 79, 163, 200 }))
  K.begin(0, { seed = 4, grime = 0.1, aoH = 3, aoK = 0.2 })
  bbox(v, -11, 0, -11, 11, 1.2, 11, dark, 0.5)
  bbox(v, -9.6, 1.2, -9.6, 9.6, 1.7, 9.6, stone, 0.35)
  torus(v, 0, 1.9, 0, 6.4, 0.75, "y", 20, 5, ring)
  for k = 0, 3 do
    local a = k * pi / 2
    bbox(v, sin(a) * 6.4 - 0.9, 1.7, cos(a) * 6.4 - 0.9, sin(a) * 6.4 + 0.9, 2.5, cos(a) * 6.4 + 0.9, sh(ring, 0.85), 0.3)
  end
  cyl(v, 0, 0, 2.1, 1.7, 2.5, 12, ring, 0.35)
  for _, q in ipairs({ { -8.3, -8.3 }, { 8.3, -8.3 }, { 8.3, 8.3 }, { -8.3, 8.3 } }) do K.bolt(v, q[1], 1.7, q[2], "y", 0.6, BRONZE) end
  return v
end

function M.lever(v, thrown)
  local P = (package.loaded["src.colosseum.plus.hm.HmModels"] or {}).PAL or {}
  local base = c8(P.graniteDark or { 112, 100, 92 })
  K.begin(0, { seed = 6, grime = 0.1, aoH = 6 })
  bbox(v, -5, 0, -4, 5, 3, 4, base, 0.6)
  for _, q in ipairs({ { -3.8, -2.8 }, { 3.8, -2.8 }, { -3.8, 2.8 }, { 3.8, 2.8 } }) do K.bolt(v, q[1], 3, q[2], "y", 0.45, IRON_L) end
  -- the quadrant guide (a curved plate either side of the bar, notched at the two throws)
  local steel = c8({ 90, 100, 112 })
  for _, s in ipairs({ -1.3, 1.3 }) do
    local pts = {}
    for k = 0, 8 do local a = -0.7 + 1.4 * k / 8; pts[#pts + 1] = { sin(a) * 5.4, 4.4 + cos(a) * 5.4 } end
    for k = 1, #pts - 1 do
      local a, b = pts[k], pts[k + 1]
      K.face(v, { { a[1] * 0.2, 3, s }, { b[1] * 0.2, 3, s }, { b[1], b[2], s }, { a[1], a[2], s } }, { 0, 0, s > 0 and 1 or -1 }, steel)
    end
    local rim = {}
    for _, p in ipairs(pts) do rim[#rim + 1] = { p[1], p[2], s } end
    tube(v, rim, 0.35, 5, sh(steel, 1.1))
  end
  K.cyl(v, 0, 0, 1.6, 3, 4.6, 8, IRON_D, 0.3)
  -- the bar (pivot at y 6, leaning +-0.5 rad toward x), a ferrule, the ball grip
  local lean = thrown and -0.5 or 0.5
  local tx, ty = sin(lean) * 17.6, 6 + 17.6
  tube(v, { { 0, 4.4, 0 }, { tx * 0.98, ty - 0.4, 0 } }, { 0.85, 0.65 }, 8, c8({ 70, 76, 86 }), { caps = true })
  tube(v, { { tx * 0.12, 4.4 + (ty - 4.4) * 0.12, 0 }, { tx * 0.2, 4.4 + (ty - 4.4) * 0.2, 0 } }, 1.05, 8, IRON_L)
  local grip = c8(thrown and (P.ringLit or { 159, 230, 255 }) or { 200, 70, 50 })
  local prof = {}
  for k = 0, 6 do local a = -pi / 2 + pi * k / 6; prof[#prof + 1] = { max(0.01, cos(a) * 1.9), 24 + sin(a) * 1.9 } end
  lathe(v, tx, 0, prof, 10, grip)
  return v
end

-- ---- gyms 5-8 (HmGym11) ------------------------------------------------------------------------------------------------
function M.fan(v, on)
  local P = (package.loaded["src.colosseum.plus.hm.HmGym11"] or {}).PAL or {}
  local dark, steel, blade = c8(P.steelDark or { 72, 76, 86 }), c8(P.steel or { 104, 110, 120 }), c8(P.blade or { 186, 190, 196 })
  K.begin(0, { seed = 11, grime = 0.08, aoH = 10 })
  bbox(v, -14.6, 0, -4, 14.6, 2, 4, steel, 0.6)
  for _, s in ipairs({ -13, 13 }) do
    bbox(v, s - 1.6, 2, -3, s + 1.6, 24, 3, dark, 0.45)
    K.bolts(v, s, 4, 3, s, 22, 3, 4, "z", 0.4, IRON_L)
  end
  bbox(v, -14.6, 24, -3, 14.6, 27, 3, dark, 0.6)
  -- the shroud (a ring round the blades) on four struts, the guard grille (a ring + four bars)
  torus(v, 0, 13, 0.6, 10.2, 1.1, "z", 22, 6, steel)
  for k = 0, 3 do
    local a = k * pi / 2 + pi / 4
    tube(v, { { cos(a) * 11.1, 13 + sin(a) * 11.1, 0.6 }, { cos(a) * 12.6 * 1.05, 13 + sin(a) * 12.6 * 1.05, 0.6 } }, 0.6, 5, dark)
  end
  torus(v, 0, 13, 2.6, 6.2, 0.25, "z", 16, 4, IRON_L)
  for k = 0, 3 do local a = k * pi / 2; tube(v, { { cos(a) * 1.6, 13 + sin(a) * 1.6, 2.6 }, { cos(a) * 10, 13 + sin(a) * 10, 2.6 } }, 0.22, 4, IRON_L) end
  -- the hub and four pitched blades (turned by `on` like the original)
  tube(v, { { 0, 13, -1.8 }, { 0, 13, 1.6 } }, 2.4, 10, steel, { caps = true })
  local spin = on and 0.4 or 0
  for k = 0, 3 do
    local a = k * pi / 2 + spin
    local ca, sa = cos(a), sin(a)
    local function P3(r, w, dz) return { ca * r - sa * w, 13 + sa * r + ca * w, dz } end
    local q1, q2, q3, q4 = P3(2.2, -1.0, 0.9), P3(9.2, -2.2, 0.2), P3(9.2, 2.2, -0.6), P3(2.2, 1.0, -0.3)
    K.face(v, { q1, q2, q3, q4 }, { 0.15, 0, 1 }, blade)
    K.face(v, { q4, q3, q2, q1 }, { -0.15, 0, -1 }, sh(blade, 0.8))
  end
  -- the status lamp: a cage on top, green when on
  local lamp = on and c8(P.green or { 70, 200, 90 }) or c8(P.red or { 210, 60, 46 })
  cyl(v, 0, 0, 1.9, 27, 27.6, 10, dark, 0.2)
  local prof = {}
  K.domeProf(prof, 1.5, 27.6, 1.9, 4)
  lathe(v, 0, 0, prof, 10, lamp)
  return v
end

function M.ice(v, a)
  local w, d = 48, 48
  if type(a) == "table" then w, d = a[1] or w, a[2] or d end
  local P = (package.loaded["src.colosseum.plus.hm.HmGym11"] or {}).PAL or {}
  local ice, line, rim = c8(P.ice or { 196, 226, 240 }), c8(P.iceLine or { 236, 248, 255 }), c8(P.iceRim or { 150, 196, 220 })
  K.begin(-0.2, { seed = floor(w + d), grime = 0.03, aoK = 0 })
  bbox(v, -w / 2, -0.2, -d / 2, w / 2, 0.35, d / 2, ice, 0.18, { noBottom = true })
  -- a frosted border (an inset frame a hair above the sheet)
  local b = 1.8
  for _, r in ipairs({ { -w / 2 + 0.3, -d / 2 + 0.3, w / 2 - 0.3, -d / 2 + b }, { -w / 2 + 0.3, d / 2 - b, w / 2 - 0.3, d / 2 - 0.3 },
    { -w / 2 + 0.3, -d / 2 + b, -w / 2 + b, d / 2 - b }, { w / 2 - b, -d / 2 + b, w / 2 - 0.3, d / 2 - b } }) do
    K.face(v, { { r[1], 0.37, r[4] }, { r[3], 0.37, r[4] }, { r[3], 0.37, r[2] }, { r[1], 0.37, r[2] } }, { 0, 1, 0 }, rim)
  end
  -- crack lines (zig-zags) and gloss streaks
  local n = min(14, max(3, floor(w * d / 500)))
  for i = 1, n do
    local x0 = -w / 2 + b + (w - 2 * b) * K.hash(i, 1, w)
    local z0 = -d / 2 + b + (d - 2 * b) * K.hash(i, 2, d)
    local ang = K.hash(i, 3, 1) * pi
    local x, z = x0, z0
    for s = 1, 4 do
      local a2 = ang + (s % 2 == 0 and 0.6 or -0.6)
      local x2, z2 = x + cos(a2) * 3.2, z + sin(a2) * 3.2
      if abs(x2) > w / 2 - b or abs(z2) > d / 2 - b then break end
      local nx, nz = -sin(a2) * 0.18, cos(a2) * 0.18
      K.face(v, { { x - nx, 0.38, z - nz }, { x2 - nx, 0.38, z2 - nz }, { x2 + nx, 0.38, z2 + nz }, { x + nx, 0.38, z + nz } }, { 0, 1, 0 }, sh(rim, 0.82))
      x, z = x2, z2
    end
  end
  local ns = min(6, max(2, floor(w / 20)))
  for i = 1, ns do
    local x = -w / 2 + (i - 0.5) * w / ns
    local z = ((i % 2 == 0) and 0.12 or -0.18) * d
    local L = d * 0.22
    K.face(v, { { x - 1.2, 0.39, z - L }, { x + 0.2, 0.39, z - L }, { x + 1.6, 0.39, z + L }, { x + 0.2, 0.39, z + L } }, { 0, 1, 0 }, line)
  end
  -- rime lumps along the two long edges
  local nr = min(10, max(2, floor(w / 10)))
  for i = 0, nr do
    local x = -w / 2 + 2 + (w - 4) * i / nr
    for _, s in ipairs({ -1, 1 }) do
      local prof = {}
      K.domeProf(prof, 0.9 + 0.6 * K.hash(i, s, 7), 0.35, 0.6, 2)
      lathe(v, x, s * (d / 2 - 0.9), prof, 6, line)
    end
  end
  return v
end

-- ---- GymMech14 ------------------------------------------------------------------------------------------------------------
local function GP() return (package.loaded["src.colosseum.plus.puzzle.GymMech14"] or {}).PAL or {} end
function M.g14_lamp(v)
  local P = GP()
  local iron, ironHi, lamp = c8(P.iron or { 84, 88, 96 }), c8(P.ironHi or { 130, 134, 142 }), c8(P.lamp or { 255, 236, 160 })
  K.begin(0, { seed = 14, grime = 0.08, aoH = 8 })
  lathe(v, 0, 0, { { 3.8, 0 }, { 3.8, 1.2 }, { 2.4, 2.0 }, { 1.6, 3.2 } }, 12, iron, { sharp = true, cap1 = iron })
  K.boltRing(v, 0, 0, 3.1, 1.3, 6, 0.4, ironHi)
  cyl(v, 0, 0, 1.6, 3.2, 14.6, 10, iron, 0.3, { noBottom = true })
  -- the yoke and the lamp drum along +z (the beam's way), a lens, fins on the back
  bbox(v, -5.2, 13.8, -1.2, 5.2, 15, 1.2, iron, 0.4)
  for _, s in ipairs({ -1, 1 }) do bbox(v, s * 5.2 - 0.7, 14.4, -1.2, s * 5.2 + 0.7, 19.6, 1.2, iron, 0.3) end
  tube(v, { { 0, 18, -4.4 }, { 0, 18, 4.4 } }, 4.2, 14, ironHi, { caps = true })
  torus(v, 0, 18, 4.6, 4.2, 0.7, "z", 14, 5, iron)
  local pts = {}
  for k = 0, 13 do local a = k / 14 * 2 * pi; pts[#pts + 1] = { cos(a) * 3.5, 18 + sin(a) * 3.5, 5.0 } end
  K.face(v, pts, { 0, 0, 1 }, lamp, true)
  for i = 0, 3 do torus(v, 0, 18, -3.6 + i * 1.1, 4.7, 0.35, "z", 14, 4, iron) end
  for _, s in ipairs({ -1, 1 }) do K.bolt(v, s * 5.9, 18, 0, s > 0 and "x" or "-x", 0.7, ironHi) end
  return v
end

function M.g14_statue(v, lit)
  local P = GP()
  local body = c8(P.statue or { 150, 140, 128 })
  local glow = c8(P.statueLit or { 120, 220, 210 })
  local skin = body
  if lit then skin = { body[1] + (glow[1] - body[1]) * 0.45, body[2] + (glow[2] - body[2]) * 0.45, body[3] + (glow[3] - body[3]) * 0.45, body[4] } end -- play1: from the play camera a touched statue looked the same as an untouched one
  K.begin(0, { seed = 21, grime = 0.14, aoH = 14, aoK = 0.3 })
  bbox(v, -9, 0, -9, 9, 3, 9, sh(body, 0.82), 0.8)
  bbox(v, -7.6, 3, -7.6, 7.6, 6, 7.6, sh(body, 0.9), 0.7)
  -- the coiled body: a tube spiralling up 1.5 turns round the plinth's centre, thinning toward the neck
  local pts, rs = {}, {}
  local N = 22
  for i = 0, N do
    local t = i / N
    local a = -pi * 0.5 + t * pi * 3
    local R = 5.2 - 2.0 * t
    pts[#pts + 1] = { cos(a) * R, 7.6 + t * 12, sin(a) * R }
    rs[#rs + 1] = 3.0 - 1.4 * t
  end
  -- the neck rising toward the camera side, the head forward (z +)
  pts[#pts + 1] = { 0, 22, 1.2 }; rs[#rs + 1] = 1.5
  pts[#pts + 1] = { 0, 25.4, 2.2 }; rs[#rs + 1] = 1.5
  tube(v, pts, rs, 9, skin)
  -- the spine ridge (small fins along the coil's top)
  for i = 2, N, 3 do
    local p = pts[i]
    bbox(v, p[1] - 0.35, p[2] + rs[i] - 0.4, p[3] - 0.35, p[1] + 0.35, p[2] + rs[i] + 1.2, p[3] + 0.35, sh(body, 0.75), 0.15)
  end
  -- the head: a skull block, the snout, the jaw, two swept horns, the eyes
  bbox(v, -2.4, 24.2, -0.4, 2.4, 28.6, 4.4, skin, 0.9)
  bbox(v, -1.6, 24.8, 4.0, 1.6, 27.2, 7.6, skin, 0.6)
  bbox(v, -1.4, 23.6, 3.4, 1.4, 24.8, 7.0, sh(skin, 0.85), 0.4)
  for _, s in ipairs({ -1, 1 }) do
    tube(v, { { s * 1.6, 28.2, 0.8 }, { s * 2.6, 30.4, -0.8 }, { s * 3.0, 31.6, -3.0 } }, { 0.7, 0.45, 0.15 }, 6, sh(body, 0.7))
    local eye = lit and glow or c8({ 60, 60, 66 })
    bbox(v, s * 1.6 - 0.55, 26.6, 4.3, s * 1.6 + 0.55, 27.5, 4.8, eye, 0.15)
  end
  -- veins along the coil (lit = glowing)
  if lit then
    for i = 1, N - 1, 2 do
      local p, q = pts[i], pts[i + 1]
      tube(v, { { p[1], p[2] + rs[i] * 0.7, p[3] }, { q[1], q[2] + rs[i + 1] * 0.7, q[3] } }, 0.7, 4, glow) -- play1: 0.28 was too thin to see
    end
  end
  return v
end

-- ---- TypePuzzle ------------------------------------------------------------------------------------------------------------
local function TP() return (package.loaded["src.colosseum.plus.puzzle.TypePuzzle"] or {}).PAL or {} end
local function arg3(a, w, d, h) if type(a) == "table" then return a[1] or w, a[2] or d, a[3] or h end return w, d, h end

function M.tp_heavy_crate(v, a)
  local w, d, h = arg3(a, 30, 24, 26)
  local P = TP()
  local wood, wd, iron = c8(P.wood or { 138, 104, 70 }), c8(P.woodDark or { 96, 70, 48 }), c8(P.ironDark or { 52, 54, 60 })
  K.begin(0, { seed = floor(w * 3 + d), grime = 0.12, aoH = h * 0.5 })
  bbox(v, -w / 2 + 1.2, 0, -d / 2 + 1.2, w / 2 - 1.2, h - 0.2, d / 2 - 1.2, wd, 0.3) -- the inner box (seen through the gaps)
  -- corner posts
  for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
    bbox(v, sx * w / 2 - (sx > 0 and 2.4 or 0), 0, sz * d / 2 - (sz > 0 and 2.4 or 0), sx * w / 2 + (sx < 0 and 2.4 or 0), h, sz * d / 2 + (sz < 0 and 2.4 or 0), wd, 0.45)
  end end
  -- planks on the four sides and the lid
  local np = max(3, floor(h / 5))
  for i = 0, np - 1 do
    local y0, y1 = i * h / np + 0.25, (i + 1) * h / np - 0.25
    local k = 0.9 + 0.18 * K.hash(i, 1, w)
    bbox(v, -w / 2 + 2.4, y0, d / 2 - 1.4, w / 2 - 2.4, y1, d / 2 - 0.2, sh(wood, k), 0.35)
    bbox(v, -w / 2 + 2.4, y0, -d / 2 + 0.2, w / 2 - 2.4, y1, -d / 2 + 1.4, sh(wood, k * 0.95), 0.35)
    bbox(v, -w / 2 + 0.2, y0, -d / 2 + 2.4, -w / 2 + 1.4, y1, d / 2 - 2.4, sh(wood, k * 0.97), 0.35)
    bbox(v, w / 2 - 1.4, y0, -d / 2 + 2.4, w / 2 - 0.2, y1, d / 2 - 2.4, sh(wood, k * 1.02), 0.35)
  end
  local nl = max(3, floor(w / 6))
  for i = 0, nl - 1 do
    local x0, x1 = -w / 2 + 2.4 + i * (w - 4.8) / nl + 0.2, -w / 2 + 2.4 + (i + 1) * (w - 4.8) / nl - 0.2
    bbox(v, x0, h - 1.2, -d / 2 + 1.2, x1, h + 0.2, d / 2 - 1.2, sh(wood, 0.95 + 0.15 * K.hash(i, 9, 2)), 0.3)
  end
  -- two steel bands with bolts, the hasp
  for _, y in ipairs({ 3, h - 4 }) do
    bbox(v, -w / 2 - 0.4, y, -d / 2 - 0.4, w / 2 + 0.4, y + 2, d / 2 + 0.4, iron, 0.3)
    K.bolts(v, -w / 2 + 3, y + 1, d / 2 + 0.4, w / 2 - 3, y + 1, d / 2 + 0.4, max(3, floor(w / 7)), "z", 0.4, IRON_L)
  end
  bbox(v, -1.4, h * 0.36, d / 2 - 0.1, 1.4, h * 0.66, d / 2 + 0.8, iron, 0.25)
  torus(v, 0, h * 0.42, d / 2 + 1.0, 1.2, 0.3, "x", 10, 4, IRON_L)
  return v
end

function M.tp_glyph(v, on)
  local P = TP()
  local stone, dark = c8(P.stone or { 176, 156, 128 }), c8(P.stoneDark or { 120, 104, 86 })
  local c = c8(on and (P.psy or { 232, 120, 200 }) or (P.psyDark or { 150, 70, 140 }))
  K.begin(0, { seed = 31, grime = 0.14, aoH = 12, aoK = 0.3 })
  bbox(v, -10.5, 0, -5.2, 10.5, 2.4, 5.2, sh(dark, 0.9), 0.7)
  -- a tapered stele (a lathe with 4 faceted sides would twist; built as a frustum box of faces)
  local function fr(y, hw, hd) return { { -hw, y, -hd }, { hw, y, -hd }, { hw, y, hd }, { -hw, y, hd } } end
  local A, B = fr(2.4, 9, 4), fr(26, 8, 3.6)
  for i = 1, 4 do
    local j = i % 4 + 1
    local nx, nz = (A[i][1] + A[j][1]) / 2, (A[i][3] + A[j][3]) / 2
    local l = sqrt(nx * nx + nz * nz)
    K.face(v, { A[i], A[j], B[j], B[i] }, { nx / l, 0.05, nz / l }, dark)
  end
  bbox(v, -9.6, 26, -4.4, 9.6, 27.4, 4.4, stone, 0.5)
  lathe(v, 0, 0, { { 8.6, 27.4 }, { 6.0, 29.2 }, { 0.01, 30.2 } }, 4, stone, { sharp = true, faceted = true, a0 = pi / 4, a1 = pi / 4 + 2 * pi })
  -- the carving: a groove ring with strokes (dark lips) and the glyph's light strokes just proud of the face
  local zf = 3.62 + 0.04
  torus(v, 0, 15, zf, 4.6, 0.55, "z", 18, 4, sh(dark, 0.6))
  torus(v, 0, 15, zf + 0.25, 4.6, 0.32, "z", 18, 4, c)
  tube(v, { { 0, 6.5, zf + 0.25 }, { 0, 23.5, zf + 0.25 } }, 0.38, 4, c)
  tube(v, { { -6, 15, zf + 0.25 }, { 6, 15, zf + 0.25 } }, 0.32, 4, c)
  tube(v, { { -3, 9, zf + 0.25 }, { 0, 7.2, zf + 0.25 }, { 3, 9, zf + 0.25 } }, 0.3, 4, c)
  return v
end

function M.tp_shadow_door(v, a, done)
  local w, d, h = arg3(a, 36, 10, 34)
  local P = TP()
  local sha, glyph, dark = c8(P.shadow or { 40, 34, 52 }), c8(P.shadowGlyph or { 150, 90, 220 }), c8(P.stoneDark or { 120, 104, 86 })
  K.begin(0, { seed = floor(w + h), grime = 0.14, aoH = 14, aoK = 0.3 })
  -- jambs of stacked blocks, the lintel with a keystone
  for _, s in ipairs({ -1, 1 }) do
    local x0, x1 = s * (w / 2 + 3) - 3, s * (w / 2 + 3) + 3
    local nb = max(3, floor((h + 4) / 8))
    for i = 0, nb - 1 do
      local y0, y1 = i * (h + 4) / nb, (i + 1) * (h + 4) / nb
      local wide = (i % 2 == 0) and 0.6 or 0
      bbox(v, x0 - wide, y0 + 0.15, -d / 2 - 1, x1 + wide, y1 - 0.15, d / 2 + 1, sh(dark, 0.92 + 0.14 * K.hash(i, s, 3)), 0.8)
    end
  end
  bbox(v, -w / 2 - 6, h, -d / 2 - 1, w / 2 + 6, h + 4, d / 2 + 1, dark, 0.8)
  local kz = d / 2 + 1
  K.face(v, { { -3, h + 4.6, kz + 0.4 }, { 3, h + 4.6, kz + 0.4 }, { 2, h - 0.6, kz + 0.4 }, { -2, h - 0.6, kz + 0.4 } }, { 0, 0, 1 }, sh(dark, 1.12))
  bbox(v, -3, h + 4, -d / 2 - 0.6, 3, h + 5, d / 2 + 0.6, sh(dark, 1.12), 0.4)
  if done then
    bbox(v, -w / 2, 0, -d / 2, w / 2, 1, d / 2, sha, 0.3)
    return v
  end
  -- the door: vertical planks, two iron straps with bolts, the sigil (a ring + a slash) glowing violet
  local np = max(4, floor(w / 5))
  for i = 0, np - 1 do
    local x0, x1 = -w / 2 + i * w / np + 0.15, -w / 2 + (i + 1) * w / np - 0.15
    bbox(v, x0, 0, -d / 2, x1, h, d / 2, sh(sha, 0.9 + 0.2 * K.hash(i, 5, 5)), 0.4)
  end
  for _, y in ipairs({ h * 0.18, h * 0.82 }) do
    bbox(v, -w / 2 + 0.6, y - 1.2, d / 2 - 0.2, w / 2 - 0.6, y + 1.2, d / 2 + 0.5, IRON_D, 0.25)
    K.bolts(v, -w / 2 + 2, y, d / 2 + 0.5, w / 2 - 2, y, d / 2 + 0.5, np, "z", 0.4, IRON_L)
  end
  torus(v, 0, h * 0.52, d / 2 + 0.45, min(w, h) * 0.2, 0.55, "z", 20, 4, glyph)
  tube(v, { { -w * 0.16, h * 0.52 - min(w, h) * 0.26, d / 2 + 0.5 }, { w * 0.16, h * 0.52 + min(w, h) * 0.26, d / 2 + 0.5 } }, 0.5, 4, glyph)
  tube(v, { { 0, h * 0.3, d / 2 + 0.45 }, { 0, h * 0.75, d / 2 + 0.45 } }, 0.42, 4, glyph)
  return v
end

function M.tp_dragon_seal(v, a, done)
  local w, d, h = arg3(a, 44, 12, 40)
  local P = TP()
  local stone, dark = c8(P.stone or { 176, 156, 128 }), c8(P.stoneDark or { 120, 104, 86 })
  local dragon, glyph = c8(P.dragon or { 128, 120, 110 }), c8(P.dragonGlyph or { 90, 200, 190 })
  K.begin(0, { seed = floor(w * 2 + h), grime = 0.14, aoH = 16, aoK = 0.3 })
  -- turned columns: a square base, a shaft with an entasis, a ring capital
  for _, s in ipairs({ -1, 1 }) do
    local x = s * (w / 2 + 4)
    bbox(v, x - 5.4, 0, -5.4, x + 5.4, 2.6, 5.4, dark, 0.6)
    lathe(v, x, 0, { { 5.0, 2.6 }, { 4.4, 3.6 }, { 4.2, h * 0.5 }, { 3.8, h + 2.6 }, { 4.6, h + 3.4 }, { 5.2, h + 5 }, { 5.2, h + 6 } }, 14, dark, { sharp = false, cap1 = dark })
    for _, y in ipairs({ 5, h + 1.6 }) do torus(v, x, y, 0, 4.4, 0.5, "y", 14, 4, sh(dark, 1.1)) end
  end
  -- the lintel with relief bands
  bbox(v, -w / 2 - 8, h, -d / 2 - 1, w / 2 + 8, h + 7, d / 2 + 1, stone, 0.9)
  bbox(v, -w / 2 - 6, h + 2.4, d / 2 + 0.8, w / 2 + 6, h + 3.2, d / 2 + 1.5, sh(stone, 0.8), 0.25)
  bbox(v, -w / 2 - 6, h + 4.4, d / 2 + 0.8, w / 2 + 6, h + 5.2, d / 2 + 1.5, sh(stone, 0.8), 0.25)
  if done then return v end
  -- the slab and its raised coiled dragon (a spiral tube with a head) in the seal's colour
  bbox(v, -w / 2, 0, -d / 2, w / 2, h, d / 2, dragon, 0.9)
  bbox(v, -w / 2 + 2, 2, d / 2 - 0.1, w / 2 - 2, h - 2, d / 2 + 0.3, sh(dragon, 0.88), 0.3)
  local pts, rs = {}, {}
  local cx, cy, zf = 0, h * 0.5, d / 2 + 0.6
  local N = 28
  for i = 0, N do
    local t = i / N
    local an = pi * 0.5 + t * pi * 3.2
    local R = (0.12 + 0.3 * t) * min(w, h)
    pts[#pts + 1] = { cx + cos(an) * R, cy + sin(an) * R * 0.9, zf }
    rs[#rs + 1] = 0.5 + 0.9 * t
  end
  tube(v, pts, rs, 6, glyph)
  local hp = pts[#pts]
  bbox(v, hp[1] - 2.6, hp[2] - 1.6, zf - 0.6, hp[1] + 2.6, hp[2] + 1.8, zf + 1.6, glyph, 0.6)
  tube(v, { { hp[1] - 1.4, hp[2] + 1.6, zf + 0.4 }, { hp[1] - 2.4, hp[2] + 3.6, zf } }, { 0.5, 0.15 }, 4, glyph)
  tube(v, { { hp[1] + 1.4, hp[2] + 1.6, zf + 0.4 }, { hp[1] + 2.4, hp[2] + 3.6, zf } }, { 0.5, 0.15 }, 4, glyph)
  return v
end

-- ---- the kinds table: kind -> builder(v, arg) ------------------------------------------------------------------------------------
M.KINDS = {
  sign = function(v, a) return M.sign(v, a) end,
  gate = function(v, a) return M.gate(v, a) end,
  lantern = function(v) return M.lantern(v, false) end, lantern_on = function(v) return M.lantern(v, true) end,
  switch = function(v) return M.switch(v, false) end, switch_on = function(v) return M.switch(v, true) end,
  lever = function(v) return M.lever(v, false) end, lever_on = function(v) return M.lever(v, true) end,
  fan = function(v) return M.fan(v, false) end, fan_on = function(v) return M.fan(v, true) end,
  ice = function(v, a) return M.ice(v, a) end,
  g14_lamp = function(v) return M.g14_lamp(v) end,
  g14_statue = function(v) return M.g14_statue(v, false) end, g14_statue_on = function(v) return M.g14_statue(v, true) end,
  tp_heavy_crate = function(v, a) return M.tp_heavy_crate(v, a) end,
  tp_glyph = function(v) return M.tp_glyph(v, false) end, tp_glyph_done = function(v) return M.tp_glyph(v, true) end,
  tp_shadow_door = function(v, a) return M.tp_shadow_door(v, a, false) end, tp_shadow_door_done = function(v, a) return M.tp_shadow_door(v, a, true) end,
  tp_dragon_seal = function(v, a) return M.tp_dragon_seal(v, a, false) end, tp_dragon_seal_done = function(v, a) return M.tp_dragon_seal(v, a, true) end,
}
-- the budget name per kind (MpKit.BUDGET)
M.BUDGET_OF = { sign = "gym_sign", gate = "hm_gate", lantern = "gym_lantern", lantern_on = "gym_lantern", switch = "hm_switch", switch_on = "hm_switch",
  lever = "hm_lever", lever_on = "hm_lever", fan = "gym_fan", fan_on = "gym_fan", ice = "gym_ice", g14_lamp = "g14_lamp", g14_statue = "g14_statue",
  g14_statue_on = "g14_statue", tp_heavy_crate = "tp_crate", tp_glyph = "tp_glyph", tp_glyph_done = "tp_glyph", tp_shadow_door = "tp_shadow_door",
  tp_shadow_door_done = "tp_shadow_door", tp_dragon_seal = "tp_dragon_seal", tp_dragon_seal_done = "tp_dragon_seal" }

-- build one kind into an HmModels buffer B (RAW vertices -> 12 numbers); returns true when built
function M.buildInto(B, kind, a1)
  local fn = M.KINDS[kind]
  if not fn then return false end
  K.LOW = K.lowGfx()
  local v = K.raw(function(vv) fn(vv, a1) end)
  K.toF12(B, v)
  K.note(M.BUDGET_OF[kind] or kind, v, 0)
  return true
end

-- the gate in a DRESSED room (HmModels.skinnedGate: the room's own wall sub-texture S): the same cut blocks, each face
-- showing the surface's atlas rectangle once (HmKit's rule), white vertex colour with the AO / grime terms; the capstone
-- and cramps keep their colours (untextured meshes beside it)
function M.gateSkinned(Models, field, w, S)
  w = w or 40
  local r = S.rect or { 0, 1, 0, 1 }
  local tile = S.tile or 32
  local tileH = S.tileH or (tile / max(0.05, S.aspect or 1))
  local tex, plain = {}, {}
  local WH = { 0.96, 0.95, 0.94, 1 }
  local function block(x0, y0, z0, x1, y1, z1, k, e)
    local v = K.raw(function(vv) bbox(vv, x0, y0, z0, x1, y1, z1, sh(WH, k), e) end)
    -- a window of the surface's tile per face (as HmDress tiles it: tile u wide, tileH high), placed by the block's
    -- position and kept inside one tile (no wrap inside a block)
    local function win(a0, a1, t)
      local span = min(1, (a1 - a0) / t)
      local off = (a0 / t) % 1
      if off + span > 1 then off = 1 - span end
      return off, span
    end
    local ux, sx = win(x0 + 1000, x1 + 1000, tile)
    local uz, sz = win(z0 + 1000, z1 + 1000, tile)
    local vy, sy = win(y0, y1, tileH)
    local seen = {}
    for _, q in ipairs(v) do
      if not seen[q] then
        seen[q] = true
        local ax, ay, az = abs(q[10]), abs(q[11]), abs(q[12])
        local s1, s2
        if ay >= ax and ay >= az then s1, s2 = ux + sx * (q[1] - x0) / (x1 - x0), uz + sz * (q[3] - z0) / (z1 - z0)
        elseif ax >= az then s1, s2 = uz + sz * (q[3] - z0) / (z1 - z0), 1 - (vy + sy * (q[2] - y0) / (y1 - y0))
        else s1, s2 = ux + sx * (q[1] - x0) / (x1 - x0), 1 - (vy + sy * (q[2] - y0) / (y1 - y0)) end
        q[4], q[5] = r[1] + (r[2] - r[1]) * s1, r[3] + (r[4] - r[3]) * s2
      end
      tex[#tex + 1] = q
    end
  end
  K.begin(0, { seed = floor(w), grime = 0.1, aoH = 14, aoK = 0.3 })
  local rows = { { 0, 7.6 }, { 7.6, 15 }, { 15, 22 } }
  for ri, row in ipairs(rows) do
    local nb = min(7, max(2, floor(w / 14 + 0.5)))
    local edges = { -w / 2 }
    for x = (ri % 2 == 0) and 0.5 or 1, nb - 0.25, 1 do edges[#edges + 1] = -w / 2 + x * w / nb end
    edges[#edges + 1] = w / 2
    for i = 1, #edges - 1 do
      local a, b = edges[i] + 0.2, edges[i + 1] - 0.2
      if b - a > 1.5 then block(a, row[1] + 0.15, -3.5 + 0.2 * K.hash(ri, i, 1), b, row[2] - 0.15, 3.5, 0.88 + 0.16 * K.hash(i, ri, w), 0.9) end
    end
  end
  block(-w / 2 - 1, 22, -4.2, w / 2 + 1, 24, 4.2, 0.8, 0.7)
  block(-w / 2 - 0.4, 24, -3.6, w / 2 + 0.4, 24.8, 3.6, 0.9, 0.4)
  local pv = K.raw(function(vv)
    for _, x in ipairs({ -w / 4, w / 4 }) do
      bbox(vv, x - 2.2, 13.6, 3.4, x + 2.2, 16.4, 4.1, IRON_D, 0.3)
      K.bolt(vv, x - 1.2, 15, 4.1, "z", 0.45, IRON_L); K.bolt(vv, x + 1.2, 15, 4.1, "z", 0.45, IRON_L)
    end
  end)
  local TB, PB = Models.buf(), Models.buf()
  K.toF12(TB, tex); K.toF12(PB, pv)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = {
    { verts = TB.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = S.tex, wrapS = 0, wrapT = 0 } },
    { verts = PB.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 },
  } }, function(t) return t and t.name or nil end)
  K.note("hm_gate_skinned", tex, 0)
  return require("src.colosseum.render.CmdlMesh").fromBytes(bytes, field.texCache)
end

-- swap the kinds in HmModels.KINDS (lazily: GymMech14 / TypePuzzle add theirs when they load); MpKit.OFF = the originals
M.orig = {}
local function patch(Models)
  local KK = Models.KINDS
  for kind in pairs(M.KINDS) do
    local cur = KK[kind]
    if cur and not M.orig[kind] then
      M.orig[kind] = cur
      KK[kind] = function(B, a1, ...)
        if K.OFF then return cur(B, a1, ...) end
        local ok, err = pcall(M.buildInto, B, kind, a1)
        if not ok then M.lastError = kind .. ": " .. tostring(err); B.v, B.n = {}, 0; return cur(B, a1, ...) end
      end
    end
  end
end
M.patch = patch
function M.install()
  local ok, Models = pcall(require, "src.colosseum.plus.hm.HmModels")
  if not ok or Models._mp2 then return false end
  Models._mp2 = true
  pcall(require, "src.colosseum.plus.hm.HmGym11")
  patch(Models)
  local origSkin = Models.skinnedGate
  if origSkin then
    M.orig.skinnedGate = origSkin
    Models.skinnedGate = function(field, w, ...)
      if K.OFF or not Models.GATE_SKIN then return origSkin(field, w, ...) end
      local ok, m = pcall(M.gateSkinned, Models, field, w, Models.GATE_SKIN)
      if ok and m then return m end
      M.lastError = "skinnedGate: " .. tostring(m)
      return origSkin(field, w, ...)
    end
  end
  local orig = Models.model
  Models.model = function(field, kind, a1, ...)
    if M.KINDS[kind] and not M.orig[kind] then patch(Models) end
    -- MpKit.OFF toggles (the harness's before / after) never reuse the other pass's cached mesh
    if field and M.KINDS[kind] and field._mp2Off ~= K.OFF then field.hmModels = nil; field._mp2Off = K.OFF end
    return orig(field, kind, a1, ...)
  end
  return true
end
return M
