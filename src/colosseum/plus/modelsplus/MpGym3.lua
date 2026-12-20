-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 3: the next PUZZLE pieces rebuilt (COLOSSEUM_PLUS.md 30.2 "type-puzzle kinds" + "GymMech14 ..."
-- rows, R4-5), ranked by placements (generator 10, metal plate 7, mirror 17, receiver 10, pump 8, rubble 4, ice wall 4, ice
-- walk 4, gust pad 5, brazier 2, rope line 2, basin, rusted lock, fire wall, raft). Same route as round 2's MpGym2: each
-- kind keeps its footprint, height, facing (+z = the camera face) and arguments, built from MpKit in RAW mode (HmModels'
-- 12-number vertex, lit by the field's lights), and MpGym2's patch swaps it into HmModels.KINDS (MpKit.OFF = originals):
--   tp_generator(_done)     a skid with bolts, a louvred housing, a front panel with three lamps + a gauge, three
--                           insulator coils with copper windings at the back (bright when humming), an exhaust stack
--   tp_metal_plate(_done)   the gap's stone coping + pit; a riveted tread plate with lifting rings (beside / across)
--   tp_rubble(_done)        faceted rock lumps under a split timber beam / the beam propped on a cut stone pier
--   tp_ice_wall             leaning faceted ice slabs, frost caps, icicles
--   tp_ice_walk(_done)      the water gap with coping / a frozen walkway with frosted rims and cracks
--   tp_brazier(_done)       three splayed legs, a lathed bowl with a rim, cold coals / flame tongues
--   tp_basin(_done)         a lathed stone basin with a moulded rim and a foot (dry sand / water)
--   tp_rope_line(_done)     timber posts with caps and a rope coil / a plank bridge on two sagging hand ropes
--   tp_rusted_lock(_done)   a barred gate (round bars, rails, rivets, a padlock and hasp) / corroded stubs + acid pool
--   tp_fire_wall(_done)     a framed iron grate (bars, rivets) with flame tongues / cooled
--   tp_ghost_path(_done)    the gap with three sunk markers and wisps / hovering spectral flagstones with halo rings
--   g14_mirror0/1           a round base, a turned post with a yoke, a framed mirror (bright glass, dark back) at +-45
--   g14_receiver(_on)       a fluted iron base with claws, a faceted crystal cluster (pale gold when lit)
--   g14_pump                a flanged pump barrel with bands, a motor, a hand wheel and pipes
--   g14_raft, g14_gust      a lashed log raft with a mast / a gust pad (a ringed vent with vanes)
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl
local c8, sh = K.c8, K.sh

local function TP() return (package.loaded["src.colosseum.plus.puzzle.TypePuzzle"] or {}).PAL or {} end
local function GP() return (package.loaded["src.colosseum.plus.puzzle.GymMech14"] or {}).PAL or {} end
local function pal(t, k, d) return c8(t[k] or d) end
local function arg3(a, w, d, h) if type(a) == "table" then return a[1] or w, a[2] or d, a[3] or h end return w, d, h end
local function gapKind(a) return type(a) == "table" and (a.gap or a[4]) or nil end

-- a rough faceted rock (a jittered lathe: the jitter is a hash of the position, so shared corners stay shared)
local function rock(v, x, z, y0, r, h, c, seed)
  local n0 = #v
  local prof = { { r * 0.85, y0 }, { r, y0 + h * 0.3 }, { r * 0.8, y0 + h * 0.75 }, { r * 0.35, y0 + h } }
  lathe(v, x, z, prof, 6, c, { faceted = true, cap1 = sh(c, 1.05) })
  local seen = {}
  for i = n0 + 1, #v do
    local q = v[i]
    if not seen[q] then
      seen[q] = true
      local kx = (K.hash(floor(q[1] * 4), floor(q[2] * 4) + seed, floor(q[3] * 4)) - 0.5) * r * 0.36
      local kz = (K.hash(floor(q[3] * 4) + seed, floor(q[1] * 4), floor(q[2] * 4)) - 0.5) * r * 0.36
      if q[2] > y0 + 0.01 then q[1], q[3] = q[1] + kx, q[3] + kz end
    end
  end
end
-- a flat disc facing +z at (x, y, z)
local function discZ(v, x, y, z, r, seg, c)
  seg = K.seg(seg)
  for k = 0, seg - 1 do
    local a0, a1 = k / seg * 2 * pi, (k + 1) / seg * 2 * pi
    K.face(v, { { x, y, z }, { x + cos(a0) * r, y + sin(a0) * r, z }, { x + cos(a1) * r, y + sin(a1) * r, z } }, { 0, 0, 1 }, c)
  end
end
-- the gap's surface and its two stone copings (TypePuzzle's gapFloor: rims at +-(w / 2 + 1))
local function gap(v, w, d, kind)
  if kind == "deck" then return end
  local P = TP()
  local c = (kind == "water" and pal(P, "water", { 70, 150, 176 })) or (kind == "lava" and pal(P, "lava", { 230, 96, 30 })) or pal(P, "pit", { 22, 18, 16 })
  bbox(v, -w / 2, -0.6, -d / 2, w / 2, 0.25, d / 2, c, 0)
  if kind == "water" then for i = 1, 3 do bbox(v, -w / 2 + w * i / 4 - 2, 0.25, -d / 2 + 2, -w / 2 + w * i / 4 + 2, 0.3, d / 2 - 2, sh(c, 1.25), 0) end end
  local st = pal(P, "stoneDark", { 120, 104, 86 })
  for _, s in ipairs({ -1, 1 }) do
    local x = s * (w / 2 + 1)
    local nb = max(2, floor(d / 10))
    for i = 0, nb - 1 do
      local z0 = -d / 2 + i * d / nb + 0.15
      bbox(v, x - 1.2, 0, z0, x + 1.2, 1.0 + 0.15 * K.hash(i, s, 3), z0 + d / nb - 0.3, sh(st, 0.92 + 0.16 * K.hash(i, s, 7)), 0.35)
    end
  end
end

-- ---- ELECTRIC: the generator ----------------------------------------------------------------------------------------------------
function M.generator(v, on)
  local P = TP()
  local iron, ironD, panel = pal(P, "iron", { 84, 88, 96 }), pal(P, "ironDark", { 52, 54, 60 }), pal(P, "panel", { 96, 108, 96 })
  local spark = pal(P, "spark", { 255, 236, 90 })
  K.begin(0, { seed = 7, grime = 0.12, aoH = 10, aoK = 0.25 })
  bbox(v, -13, 0, -9, 13, 2, 9, ironD, 0.5)                                     -- the skid
  for _, x in ipairs({ -11.5, 11.5 }) do for _, z in ipairs({ -7.5, 7.5 }) do K.bolt(v, x, 2, z, "y", 0.5, iron) end end
  bbox(v, -11, 2, -7, 11, 18, 7, panel, 0.8)                                    -- the housing
  K.grille(v, -9.4, 4, -3.2, 15, 7.02, 6, panel)                                -- louvres (front, left)
  bbox(v, -1.8, 3.2, 6.6, 9.6, 16.2, 7.5, ironD, 0.4)                           -- the panel
  for i = -1, 1 do                                                               -- three lamps
    local lc = on and c8({ 90, 230, 110 }) or c8({ 170, 50, 40 })
    lathe(v, 3.9 + i * 3.4, 7.9, { { 0.01, 12.1 }, { 1.0, 12.4 }, { 1.05, 13.6 }, { 0.01, 13.9 } }, 8, lc, {})
  end
  -- a round gauge and a breaker lever
  discZ(v, 1.4, 9.5, 7.55, 2.2, 12, c8({ 228, 224, 210 }))
  tube(v, { { 1.4, 9.5, 7.6 }, { 2.6, 10.6, 7.6 } }, 0.15, 3, c8({ 180, 30, 20 }))
  torus(v, 1.4, 9.5, 7.75, 2.3, 0.35, "z", 12, 4, iron)
  tube(v, { { 7.4, 6, 7.6 }, { 7.4, 9.2, 8.8 } }, 0.35, 5, iron); K.bolt(v, 7.4, 9.2, 8.8, "z", 0.7, c8({ 200, 40, 30 }))
  -- three insulator coils at the back with copper windings
  local cu = on and spark or c8({ 176, 104, 56 })
  for i = -1, 1 do
    local x, z = i * 7, -7.5
    lathe(v, x, z, { { 2.8, 18 }, { 2.8, 18.6 }, { 1.6, 19 }, { 1.6, 28 } }, 10, ironD, { cap1 = ironD })
    for k = 0, 3 do torus(v, x, 20 + k * 2, z, 2.3, 0.55, "y", 10, 4, cu) end
    lathe(v, x, z, { { 1.4, 28 }, { 0.6, 30 } }, 8, c8({ 228, 224, 210 }), { cap1 = c8({ 228, 224, 210 }) })
  end
  bbox(v, -12, 18, -8, 12, 20, 8, iron, 0.6)                                    -- the top cap
  tube(v, { { 8, 20, 4 }, { 8, 26, 4 } }, 1.2, 8, ironD, { caps = true })       -- the exhaust stack
  torus(v, 8, 26, 4, 1.3, 0.3, "y", 8, 3, iron)
  tube(v, { { -11, 6, 5 }, { -13.5, 4, 6 }, { -15, 0.4, 7 } }, 0.6, 5, c8({ 30, 30, 34 }))   -- the cable to the floor
  return v
end

-- ---- STEEL: the plate -------------------------------------------------------------------------------------------------------
local function treadPlate(v, x0, z0, x1, z1, y, steel, iron)
  bbox(v, x0, y, z0, x1, y + 1.4, z1, steel, 0.35)
  local nx, nz = max(2, floor((x1 - x0) / 5)), max(2, floor((z1 - z0) / 5))
  for i = 0, nx - 1 do for j = 0, nz - 1 do
    local cx, cz = x0 + (i + 0.5) * (x1 - x0) / nx, z0 + (j + 0.5) * (z1 - z0) / nz
    local o = (i + j) % 2 == 0
    bbox(v, cx - (o and 1.4 or 0.3), y + 1.4, cz - (o and 0.3 or 1.4), cx + (o and 1.4 or 0.3), y + 1.65, cz + (o and 0.3 or 1.4), sh(steel, 1.12), 0)
  end end
  for _, q in ipairs({ { x0 + 1.2, z0 + 1.2 }, { x1 - 1.2, z0 + 1.2 }, { x1 - 1.2, z1 - 1.2 }, { x0 + 1.2, z1 - 1.2 } }) do K.bolt(v, q[1], y + 1.4, q[2], "y", 0.45, iron) end
end
function M.metal_plate(v, a, done)
  local w, d = arg3(a, 30, 44)
  local P = TP()
  local steel, iron = pal(P, "steel", { 168, 176, 186 }), pal(P, "iron", { 84, 88, 96 })
  K.begin(0, { seed = floor(w + d), grime = 0.12, aoH = 4, aoK = 0.2 })
  if done then
    gap(v, w + 4, d, gapKind(a))
    treadPlate(v, -w / 2 - 2, -d / 2 - 4, w / 2 + 2, d / 2 + 4, 0, steel, iron)
    for _, s in ipairs({ -1, 1 }) do bbox(v, s * (w / 2 + 2) - 0.8, 0, -d / 2 - 4, s * (w / 2 + 2) + 0.8, 2.2, d / 2 + 4, iron, 0.25) end
  else
    gap(v, w, d, gapKind(a))
    local x = w / 2 + 14
    treadPlate(v, x - 9, -d / 2 + 2, x + 9, d / 2 - 2, 0, steel, iron)
    for _, z in ipairs({ -d / 4, d / 4 }) do torus(v, x + 9.6, 1.4, z, 1.1, 0.3, "z", 10, 4, iron) end
  end
  return v
end

-- ---- ROCK: rubble under a beam / the beam propped -----------------------------------------------------------------------------
function M.rubble(v, a, done)
  local w, d, h = arg3(a, 44, 16, 30)
  local P = TP()
  local rk, rkD, wood, stone = pal(P, "rock", { 150, 120, 98 }), pal(P, "rockDark", { 104, 82, 68 }), pal(P, "wood", { 138, 104, 70 }), pal(P, "stone", { 176, 156, 128 })
  K.begin(0, { seed = floor(w * 2 + h), grime = 0.12, aoH = h * 0.6, aoK = 0.3 })
  local function beam(x0, y0, x1, y1, r)
    tube(v, { { x0, y0, 0 }, { x1, y1, 0 } }, r, 6, wood, { caps = true })
    for t = 0.2, 0.8, 0.3 do torus(v, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0, r * 1.05, 0.25, "x", 6, 3, sh(wood, 0.7)) end
  end
  if done then
    for _, s in ipairs({ -1, 1 }) do
      local x = s * (w / 2 + 2)
      local nb = 4
      for i = 0, nb - 1 do bbox(v, x - 4.4 + 0.3 * (i % 2), i * h / nb, -4, x + 4.4 - 0.3 * (i % 2), (i + 1) * h / nb - 0.2, 4, sh(stone, 0.9 + 0.12 * K.hash(i, s, 1)), 0.6) end
    end
    beam(-w / 2 - 6, h + 2, w / 2 + 6, h + 2, 2.6)
    rock(v, w / 2 + 8, 3, 0, 4, 5, rkD, 3)
  else
    for i = 1, 8 do
      local x, z = -w / 2 + (i - 0.5) * w / 8, sin(i * 2.3) * d * 0.3
      local hh = h * (0.35 + 0.25 * ((i * 5) % 3))
      rock(v, x, z, 0, 5.6 - (i % 3) * 0.6, hh, (i % 2 == 0) and rk or rkD, i)
    end
    for i = 1, 5 do rock(v, -w / 2 + i * w / 6, d * 0.45, 0, 2, 2.4, rkD, 20 + i) end
    beam(-w / 2 - 4, h * 0.5, w / 2 + 4, h * 0.78, 2.4)
  end
  return v
end

-- ---- FIRE: the ice wall ------------------------------------------------------------------------------------------------------
function M.ice_wall(v, a)
  local w, d, h = arg3(a, 48, 12, 30)
  local P = TP()
  local ice, hi, dk = pal(P, "ice", { 186, 222, 238 }), pal(P, "iceHi", { 236, 248, 255 }), pal(P, "iceDark", { 120, 170, 200 })
  K.begin(0, { seed = floor(w + h), grime = 0.03, aoH = h * 0.5, aoK = 0.2 })
  local n = max(3, floor(w / 10))
  for i = 1, n do
    local x = -w / 2 + (i - 0.5) * w / n
    local hh = h * (0.78 + 0.22 * sin(i * 2.1))
    local hw = w / n / 2 + 0.6
    bbox(v, x - hw, 0, -d / 2, x + hw, hh, d / 2, (i % 3 == 0) and dk or ice, 1.2, { yaw = 4 * ((i % 2 == 0) and 1 or -1), cx = x, cz = 0, top = hi })
    bbox(v, x - hw + 1, hh - 0.2, -d / 2 + 1, x + hw - 1, hh + 1.4, d / 2 - 1, hi, 0.6)           -- the frost cap
    bbox(v, x - hw * 0.5, hh * 0.25, d / 2 - 0.3, x - hw * 0.3, hh * 0.85, d / 2 + 0.25, hi, 0.1)  -- a gloss streak
    for k = 0, 1 do                                                                               -- icicles off the cap
      local ix = x - hw * 0.5 + k * hw
      lathe(v, ix, d / 2 - 1, { { 0.9, hh + 0.2 }, { 0.6, hh - 2 }, { 0.05, hh - 4.5 - 2 * K.hash(i, k, 2) } }, 5, hi, { faceted = true })
    end
  end
  for i = 1, 4 do rock(v, -w / 2 + i * w / 5, d / 2 + 2, 0, 1.8, 1.6, hi, 40 + i) end
  return v
end

-- ---- ICE: the water gap / the frozen walk ------------------------------------------------------------------------------------
function M.ice_walk(v, a, done)
  local w, d = arg3(a, 32, 52)
  local P = TP()
  local ice, hi = pal(P, "ice", { 186, 222, 238 }), pal(P, "iceHi", { 236, 248, 255 })
  K.begin(0, { seed = floor(w + d), grime = 0.03, aoH = 3, aoK = 0.15 })
  if not done then gap(v, w, d, "water"); return v end
  gap(v, w + 6, d, "water")
  bbox(v, -w / 2, 0, -d / 2, w / 2, 0.9, d / 2, ice, 0.4, { top = sh(ice, 1.06) })
  for _, s in ipairs({ -1, 1 }) do bbox(v, s * w / 2 - 1.6, 0.5, -d / 2, s * w / 2 + 1.6, 1.3, d / 2, hi, 0.5) end
  for i = 1, 6 do -- crack lines
    local z = -d / 2 + i * d / 7
    bbox(v, -w * 0.3 + 3 * sin(i), 0.9, z - 0.2, w * 0.15 + 3 * cos(i), 0.97, z + 0.2, sh(ice, 0.75), 0, { yaw = 25 * sin(i * 1.7), cx = 0, cz = z })
  end
  for i = 1, 5 do bbox(v, (i - 3) * w / 6 - 0.6, 0.9, -d * 0.3, (i - 3) * w / 6 + 0.6, 1.0, d * 0.3, hi, 0) end
  return v
end

-- ---- FIRE: the brazier --------------------------------------------------------------------------------------------------------
function M.brazier(v, lit)
  local P = TP()
  local iron, ironD, coal = pal(P, "iron", { 84, 88, 96 }), pal(P, "ironDark", { 52, 54, 60 }), pal(P, "coal", { 58, 40, 34 })
  K.begin(0, { seed = 5, grime = 0.12, aoH = 8, aoK = 0.25 })
  lathe(v, 0, 0, { { 5.6, 0 }, { 5.6, 0.8 }, { 4.6, 1.6 }, { 4.2, 2.6 } }, 12, ironD, { cap1 = ironD })
  for k = 0, 2 do
    local an = k / 3 * 2 * pi
    tube(v, { { cos(an) * 4, 2.4, sin(an) * 4 }, { cos(an) * 2.2, 10, sin(an) * 2.2 }, { cos(an) * 3.2, 16.4, sin(an) * 3.2 } }, 0.55, 5, iron)
  end
  torus(v, 0, 9.5, 0, 2.3, 0.4, "y", 12, 4, iron)
  lathe(v, 0, 0, { { 1.4, 15.6 }, { 4.4, 16.4 }, { 7.2, 18.6 }, { 8.2, 20.4 }, { 7.6, 20.6 }, { 6.6, 19.2 } }, 14, ironD, { cap0 = ironD })
  torus(v, 0, 20.5, 0, 8.0, 0.5, "y", 16, 4, iron)
  for k = 0, 7 do K.bolt(v, cos(k / 8 * 2 * pi) * 7.4, 19.4, sin(k / 8 * 2 * pi) * 7.4, "y", 0.4, iron) end
  if lit then
    local fl, fh = pal(P, "flame", { 255, 150, 48 }), pal(P, "flameHi", { 255, 224, 120 })
    lathe(v, 0, 0, { { 6.4, 19.2 }, { 6.6, 19.8 } }, 12, sh(coal, 1.6), { cap1 = c8({ 220, 90, 40 }) })
    for k = 0, 4 do
      local an = k / 5 * 2 * pi
      lathe(v, cos(an) * 2.6, sin(an) * 2.6, { { 2.2, 19.8 }, { 1.6, 23 }, { 0.05, 26 + 2 * K.hash(k, 1, 1) } }, 6, fl, { faceted = true })
    end
    lathe(v, 0, 0, { { 3.2, 19.8 }, { 2.4, 24 }, { 0.05, 29 } }, 7, fh, { faceted = true })
  else
    for k = 0, 6 do rock(v, cos(k * 2.2) * 3.4, sin(k * 2.2) * 3.4, 19.2, 1.5, 1.4, coal, 60 + k) end
  end
  return v
end

-- ---- WATER: the basin ---------------------------------------------------------------------------------------------------------
function M.basin(v, full)
  local P = TP()
  local st, sd = pal(P, "stone", { 176, 156, 128 }), pal(P, "stoneDark", { 120, 104, 86 })
  K.begin(0, { seed = 9, grime = 0.1, aoH = 8, aoK = 0.25 })
  lathe(v, 0, 0, { { 10.8, 0 }, { 10.8, 1.2 }, { 9.6, 1.8 }, { 8.8, 3 }, { 10.6, 6.4 }, { 12.4, 7.6 }, { 12.8, 8.4 }, { 12.4, 8.9 }, { 10.6, 8.9 }, { 10.2, 8.3 } }, 18, st, { cols = { sd, sd, st, st, st, st, st, st, st, st } })
  local fill = full and pal(P, "water", { 70, 150, 176 }) or pal(P, "sandDark", { 176, 142, 98 })
  lathe(v, 0, 0, { { 10.2, full and 7.8 or 2.6 }, { 0.01, full and 7.9 or 2.4 } }, 18, fill, {})
  lathe(v, 0, 0, { { 10.2, 8.3 }, { 9.8, full and 7.8 or 2.6 } }, 18, sd, {})
  if full then torus(v, 0, 7.92, 0, 7, 0.12, "y", 18, 3, sh(fill, 1.4)) end
  return v
end

-- ---- FLYING: the rope line ----------------------------------------------------------------------------------------------------
function M.rope_line(v, a, done)
  local w, d = arg3(a, 26, 56)
  local P = TP()
  local wood, rope = pal(P, "wood", { 138, 104, 70 }), pal(P, "rope", { 196, 160, 104 })
  K.begin(0, { seed = floor(w + d), grime = 0.12, aoH = 6, aoK = 0.25 })
  gap(v, w, d, gapKind(a))
  local function post(x, z)
    lathe(v, x, z, { { 1.7, 0 }, { 1.6, 13 }, { 1.9, 13.4 }, { 0.6, 15 } }, 7, wood, { faceted = true })
    torus(v, x, 11.5, z, 1.7, 0.35, "y", 8, 3, rope)
  end
  local ends = { { -w / 2 + 2, -d / 2 - 3 }, { w / 2 - 2, -d / 2 - 3 }, { -w / 2 + 2, d / 2 + 3 }, { w / 2 - 2, d / 2 + 3 } }
  for _, p in ipairs(ends) do post(p[1], p[2]) end
  if not done then
    for k = 0, 3 do torus(v, 0, 0.7 + k * 0.9, -d / 2 - 6, 4.2 - k * 0.5, 0.55, "y", 12, 4, rope) end
    return v
  end
  local n = max(5, floor(d / 5))
  for _, s in ipairs({ -1, 1 }) do   -- the hand ropes, sagging between the posts
    local pts = {}
    for i = 0, 8 do local t = i / 8; pts[#pts + 1] = { s * (w / 2 - 2), 12 - 2.5 * sin(t * pi), -d / 2 - 3 + (d + 6) * t } end
    tube(v, pts, 0.38, 4, rope)
  end
  for i = 0, n - 1 do
    local z = -d / 2 + (i + 0.5) * d / n
    local sag = 0.5 * sin((i + 0.5) / n * pi)
    bbox(v, -w / 2 + 2, 0.5 - sag, z - d / n / 2 + 0.5, w / 2 - 2, 1.5 - sag, z + d / n / 2 - 0.5, sh(wood, 0.9 + 0.18 * K.hash(i, 3, 3)), 0.3)
  end
  for _, s in ipairs({ -1, 1 }) do tube(v, { { s * (w / 2 - 3), 0.7, -d / 2 - 3 }, { s * (w / 2 - 3), 0.7, d / 2 + 3 } }, 0.3, 4, rope) end
  return v
end

-- ---- POISON: the rusted lock -----------------------------------------------------------------------------------------------------
function M.rusted_lock(v, a, done)
  local w, d, h = arg3(a, 40, 8, 28)
  local P = TP()
  local rust, rustD, acid = pal(P, "rust", { 160, 82, 44 }), pal(P, "rustDark", { 110, 56, 32 }), pal(P, "acid", { 130, 200, 90 })
  K.begin(0, { seed = floor(w + h), grime = 0.18, aoH = h * 0.5, aoK = 0.25 })
  local n = 8
  if done then
    for i = 0, n do tube(v, { { -w / 2 + i * w / n, 0, 0 }, { -w / 2 + i * w / n, 3 + (i % 3), 0 } }, 0.8, 6, rustD, { caps = true }) end
    lathe(v, 0, 4, { { 0.01, 0.12 }, { 8, 0.1 } }, 14, acid, {})
    return v
  end
  for i = 0, n do tube(v, { { -w / 2 + i * w / n, 0, 0 }, { -w / 2 + i * w / n, h, 0 } }, 0.85, 6, rustD, { caps = true }) end
  for _, y in ipairs({ 3, h - 1 }) do
    bbox(v, -w / 2 - 0.5, y - 1, -1.2, w / 2 + 0.5, y + 1, 1.2, rust, 0.35)
    K.bolts(v, -w / 2 + 2, y, 1.2, w / 2 - 2, y, 1.2, 7, "z", 0.4, rustD)
  end
  -- the hasp and padlock
  bbox(v, -3, h * 0.48, 1, 3, h * 0.6, 2, rustD, 0.3)
  bbox(v, -4, h * 0.36, 2, 4, h * 0.54, 5, rust, 0.8)
  torus(v, 0, h * 0.58, 3.5, 2.6, 0.7, "z", 10, 4, rustD)
  discZ(v, 0, h * 0.42, 5.05, 0.8, 8, c8({ 30, 24, 20 }))
  return v
end

-- ---- WATER: the fire wall's grate ----------------------------------------------------------------------------------------------
function M.fire_wall(v, a, done)
  local w, d, h = arg3(a, 44, 10, 24)
  local P = TP()
  local iron, ironD = pal(P, "iron", { 84, 88, 96 }), pal(P, "ironDark", { 52, 54, 60 })
  K.begin(0, { seed = floor(w), grime = 0.14, aoH = 3, aoK = 0.25 })
  bbox(v, -w / 2, 0, -d / 2, w / 2, 1.0, d / 2, ironD, 0.3)
  for _, s in ipairs({ -1, 1 }) do bbox(v, -w / 2 - 0.6, 0, s * d / 2 - 0.8, w / 2 + 0.6, 1.6, s * d / 2 + 0.8, iron, 0.3) end
  for i = -5, 5 do tube(v, { { i * w / 12, 1.2, -d / 2 + 0.8 }, { i * w / 12, 1.2, d / 2 - 0.8 } }, 0.42, 5, iron) end
  K.bolts(v, -w / 2 + 2, 1.6, d / 2 + 0.8, w / 2 - 2, 1.6, d / 2 + 0.8, 8, "z", 0.4, iron)
  if done then
    for i = 1, 3 do lathe(v, -w / 3 + i * w / 6 - w / 6, 0, { { 2.6, 1.6 }, { 0.05, 2.4 } }, 6, c8({ 200, 200, 200 }), { faceted = true }) end
    return v
  end
  local fl, fh = pal(P, "flame", { 255, 150, 48 }), pal(P, "flameHi", { 255, 224, 120 })
  for i = 1, 7 do
    local x = -w / 2 + (i - 0.5) * w / 7
    local hh = h * (0.7 + 0.3 * sin(i * 1.3))
    lathe(v, x, 0, { { 3.6, 1.4 }, { 2.4, hh * 0.55 }, { 0.05, hh } }, 6, fl, { faceted = true })
    lathe(v, x + 0.3, 0.8, { { 2.0, 1.4 }, { 1.2, hh * 0.35 }, { 0.05, hh * 0.6 } }, 5, fh, { faceted = true })
  end
  return v
end

-- ---- GHOST: the ghost path (i8_oreline, e2) ---------------------------------------------------------------------------------
function M.ghost_path(v, a, done)
  local w, d = arg3(a, 28, 56)
  local P = TP()
  local gh, ghD = pal(P, "ghost", { 150, 120, 210 }), pal(P, "ghostDark", { 90, 70, 140 })
  K.begin(0, { seed = floor(w + d * 3), grime = 0.05, aoH = 2, aoK = 0.15 })
  gap(v, w, d, gapKind(a))
  if not done then
    for i = 1, 3 do -- a faint trace: three sunk, cracked markers and a wisp over each
      local z = -d / 2 + i * d / 4
      lathe(v, 0, z, { { 3.2, 0.2 }, { 3.0, 0.5 }, { 0.01, 0.55 } }, 8, ghD, { faceted = true })
      lathe(v, 0.6, z, { { 0.9, 1.2 }, { 0.5, 3.0 }, { 0.05, 4.4 } }, 5, sh(gh, 0.8), { faceted = true })
    end
    return v
  end
  local n = max(4, floor(d / 9))
  for i = 0, n - 1 do -- spectral flagstones hovering over the drop, a soft halo ring under each
    local z = -d / 2 + (i + 0.5) * d / n
    local x = sin(i * 1.3) * 2
    local hw, hd = w / 2 - 2, d / n / 2 - 0.8
    bbox(v, x - hw, -0.4, z - hd, x + hw, 1.0, z + hd, (i % 2 == 0) and gh or sh(gh, 0.86), 0.5, { yaw = 6 * sin(i), cx = x, cz = z, top = sh(gh, 1.15) })
    bbox(v, x - hw * 0.6, 1.0, z - 0.25, x + hw * 0.6, 1.08, z + 0.25, sh(ghD, 0.8), 0) -- a carved groove
    torus(v, x, -0.9, z, min(hw, hd) * 0.9, 0.3, "y", 10, 3, sh(gh, 1.2))
  end
  return v
end

-- ---- GymMech14 ------------------------------------------------------------------------------------------------------------------
function M.mirror(v, s)
  local P = GP()
  local iron, ironHi = pal(P, "iron", { 72, 74, 80 }), pal(P, "ironHi", { 150, 154, 160 })
  local glass, back = pal(P, "mirror", { 210, 230, 240 }), pal(P, "mirrorBack", { 90, 96, 110 })
  K.begin(0, { seed = 11 + s, grime = 0.08, aoH = 8, aoK = 0.25 })
  lathe(v, 0, 0, { { 5.2, 0 }, { 5.2, 1 }, { 4.2, 1.8 }, { 3.6, 3 } }, 14, iron, { cap1 = iron })
  for k = 0, 5 do K.bolt(v, sin(k / 6 * 2 * pi) * 4.6, 1.1, cos(k / 6 * 2 * pi) * 4.6, "y", 0.4, ironHi) end
  lathe(v, 0, 0, { { 1.4, 3 }, { 1.1, 6 }, { 1.4, 6.4 }, { 1.0, 9.6 } }, 10, ironHi, {})
  -- the yoke and the framed mirror (built facing +z, turned to the state's angle)
  local w = {}
  local yaw = s == 1 and -pi / 4 or pi / 4
  bbox(w, -9.6, 8.6, -1.2, 9.6, 10, 1.2, iron, 0.4)
  for _, x in ipairs({ -9.2, 9.2 }) do bbox(w, x - 0.6, 9.4, -0.9, x + 0.6, 26.4, 0.9, iron, 0.25) end
  bbox(w, -8.6, 9.6, -1.0, 8.6, 26.6, -0.2, back, 0.3)
  bbox(w, -8.6, 9.6, -0.2, 8.6, 10.4, 0.9, iron, 0.2); bbox(w, -8.6, 25.8, -0.2, 8.6, 26.6, 0.9, iron, 0.2)
  bbox(w, -8.0, 10.4, -0.2, 8.0, 25.8, 0.6, glass, 0.1)
  bbox(w, -6, 12, 0.6, -4.8, 24, 0.7, sh(glass, 1.12), 0) -- a sheen
  for _, x in ipairs({ -9.2, 9.2 }) do K.bolt(w, x, 18, 0.9, "z", 0.5, ironHi) end
  K.place(w, yaw, 0, 0, 0)
  for i = 1, #w do v[#v + 1] = w[i] end
  return v
end
function M.receiver(v, lit)
  local P = GP()
  local iron = pal(P, "iron", { 72, 74, 80 })
  local cr = lit and pal(P, "crystalLit", { 255, 240, 170 }) or pal(P, "crystal", { 150, 120, 220 })
  K.begin(0, { seed = 13, grime = 0.08, aoH = 6, aoK = 0.25 })
  lathe(v, 0, 0, { { 7, 0 }, { 7, 1.2 }, { 6, 2 }, { 5.4, 5.2 }, { 6.2, 6 } }, 8, iron, { faceted = true, cap1 = iron })
  for k = 0, 3 do
    local an = k / 4 * 2 * pi + pi / 4
    tube(v, { { cos(an) * 5.6, 5.6, sin(an) * 5.6 }, { cos(an) * 4.6, 9.6, sin(an) * 4.6 }, { cos(an) * 3.2, 11, sin(an) * 3.2 } }, 0.5, 4, iron)
  end
  lathe(v, 0, 0, { { 3.6, 6 }, { 4.4, 10 }, { 3.0, 15 }, { 0.05, 19 } }, 6, cr, { faceted = true })
  for k = 0, 2 do
    local an = k / 3 * 2 * pi + 0.4
    local x, z = cos(an) * 3.6, sin(an) * 3.6
    lathe(v, x, z, { { 1.6, 6 }, { 1.8, 8.4 }, { 0.05, 12 + 1.5 * k } }, 5, sh(cr, 0.9), { faceted = true })
  end
  return v
end
function M.pump(v)
  local P = GP()
  local body, iron, ironHi = pal(P, "pump", { 70, 120, 140 }), pal(P, "iron", { 72, 74, 80 }), pal(P, "ironHi", { 150, 154, 160 })
  K.begin(0, { seed = 17, grime = 0.12, aoH = 10, aoK = 0.25 })
  bbox(v, -8, 0, -7, 8, 1.6, 7, iron, 0.4)
  lathe(v, 0, 0, { { 6.6, 1.6 }, { 7.0, 2.4 }, { 6.2, 3 }, { 6.2, 17 }, { 7, 17.6 }, { 7, 19 } }, 14, body, {})
  for _, y in ipairs({ 6.5, 11.5 }) do torus(v, 0, y, 0, 6.3, 0.45, "y", 14, 4, iron) end
  K.boltRing(v, 0, 0, 6.6, 18.3, 10, 0.45, ironHi)
  lathe(v, 0, 0, { { 7.6, 19 }, { 7.6, 20.4 }, { 5, 21.4 }, { 4, 22 } }, 14, iron, { cap1 = iron })
  tube(v, { { 0, 22, 0 }, { 0, 24, 0 } }, 2.6, 10, iron, { caps = true })   -- the motor
  K.wheel(v, 0, 12, 6.8, 3.2, 0.3, ironHi, iron, { spokes = 4 })            -- the hand wheel on the camera face
  tube(v, { { 6, 4, 0 }, { 9.6, 4, 0 }, { 9.6, 0.4, 0 } }, 1.1, 8, iron)    -- the outlet pipe
  torus(v, 7.2, 4, 0, 1.4, 0.3, "x", 8, 3, ironHi)
  return v
end
function M.raft(v)
  local P = GP()
  local raft, dark = pal(P, "raft", { 140, 104, 66 }), pal(P, "cartDark", { 84, 50, 34 })
  K.begin(0, { seed = 19, grime = 0.12, aoH = 3, aoK = 0.2 })
  for i = -2, 2 do tube(v, { { i * 4.2, 1.9, -13 }, { i * 4.2, 1.9, 13 } }, 1.8, 7, (i % 2 == 0) and raft or sh(raft, 0.85), { caps = true }) end
  for _, z in ipairs({ -9, 9 }) do
    bbox(v, -11, 3.4, z - 1, 11, 4.4, z + 1, dark, 0.3)
    for i = -2, 2 do torus(v, i * 4.2, 1.9, z, 2.0, 0.25, "z", 8, 3, c8({ 196, 170, 120 })) end
  end
  tube(v, { { 8, 4.4, 9 }, { 8, 13, 9 } }, 0.55, 6, dark, { caps = true })
  return v
end
function M.gust(v)
  local P = GP()
  local iron, ironHi = pal(P, "iron", { 72, 74, 80 }), pal(P, "ironHi", { 150, 154, 160 })
  K.begin(0, { seed = 23, grime = 0.1, aoH = 2, aoK = 0.15 })
  lathe(v, 0, 0, { { 14, 0 }, { 14, 0.6 }, { 13, 1.1 }, { 10.4, 1.1 }, { 10, 0.4 }, { 0.01, 0.3 } }, 18, iron, {})
  torus(v, 0, 1.1, 0, 12, 0.5, "y", 18, 4, ironHi)
  for i = 0, 5 do
    local an = i / 6 * 2 * pi
    local w = {}
    bbox(w, -0.5, 0.3, 1.6, 0.5, 1.3, 9.4, ironHi, 0.2, { yaw = 0 })
    K.place(w, an, 0, 0, 0)
    for k = 1, #w do v[#v + 1] = w[k] end
  end
  lathe(v, 0, 0, { { 2, 0.3 }, { 2, 1.6 }, { 0.01, 2.2 } }, 10, iron, {})
  return v
end

-- ---- the kinds table ---------------------------------------------------------------------------------------------------------
M.KINDS = {
  tp_generator = function(v) return M.generator(v, false) end, tp_generator_done = function(v) return M.generator(v, true) end,
  tp_metal_plate = function(v, a) return M.metal_plate(v, a, false) end, tp_metal_plate_done = function(v, a) return M.metal_plate(v, a, true) end,
  tp_rubble = function(v, a) return M.rubble(v, a, false) end, tp_rubble_done = function(v, a) return M.rubble(v, a, true) end,
  tp_ice_wall = function(v, a) return M.ice_wall(v, a) end,
  tp_ice_walk = function(v, a) return M.ice_walk(v, a, false) end, tp_ice_walk_done = function(v, a) return M.ice_walk(v, a, true) end,
  tp_brazier = function(v) return M.brazier(v, false) end, tp_brazier_done = function(v) return M.brazier(v, true) end,
  tp_basin = function(v) return M.basin(v, false) end, tp_basin_done = function(v) return M.basin(v, true) end,
  tp_rope_line = function(v, a) return M.rope_line(v, a, false) end, tp_rope_line_done = function(v, a) return M.rope_line(v, a, true) end,
  tp_rusted_lock = function(v, a) return M.rusted_lock(v, a, false) end, tp_rusted_lock_done = function(v, a) return M.rusted_lock(v, a, true) end,
  tp_fire_wall = function(v, a) return M.fire_wall(v, a, false) end, tp_fire_wall_done = function(v, a) return M.fire_wall(v, a, true) end,
  tp_ghost_path = function(v, a) return M.ghost_path(v, a, false) end, tp_ghost_path_done = function(v, a) return M.ghost_path(v, a, true) end,
  g14_mirror0 = function(v) return M.mirror(v, 0) end, g14_mirror1 = function(v) return M.mirror(v, 1) end,
  g14_receiver = function(v) return M.receiver(v, false) end, g14_receiver_on = function(v) return M.receiver(v, true) end,
  g14_pump = function(v) return M.pump(v) end, g14_raft = function(v) return M.raft(v) end,
  g14_gust = function(v) return M.gust(v) end, g14_updraft = function(v) return M.gust(v) end,
}
M.BUDGET_OF = { tp_generator = "tp_generator", tp_generator_done = "tp_generator", tp_metal_plate = "tp_metal_plate", tp_metal_plate_done = "tp_metal_plate",
  tp_rubble = "tp_rubble", tp_rubble_done = "tp_rubble", tp_ice_wall = "tp_ice_wall", tp_ice_walk = "tp_ice_walk", tp_ice_walk_done = "tp_ice_walk",
  tp_brazier = "tp_brazier", tp_brazier_done = "tp_brazier", tp_basin = "tp_basin", tp_basin_done = "tp_basin", tp_rope_line = "tp_rope_line",
  tp_rope_line_done = "tp_rope_line", tp_rusted_lock = "tp_rusted_lock", tp_rusted_lock_done = "tp_rusted_lock", tp_fire_wall = "tp_fire_wall",
  tp_fire_wall_done = "tp_fire_wall", tp_ghost_path = "tp_ghost_path", tp_ghost_path_done = "tp_ghost_path", g14_mirror0 = "g14_mirror", g14_mirror1 = "g14_mirror", g14_receiver = "g14_receiver", g14_receiver_on = "g14_receiver",
  g14_pump = "g14_pump", g14_raft = "g14_raft", g14_gust = "g14_gust", g14_updraft = "g14_gust" }
local B3 = { tp_generator = 2600, tp_metal_plate = 2400, tp_rubble = 2200, tp_ice_wall = 1800, tp_ice_walk = 1400, tp_brazier = 2200, tp_basin = 1200,
  tp_rope_line = 2000, tp_rusted_lock = 1800, tp_fire_wall = 1600, tp_ghost_path = 1400, g14_mirror = 1400, g14_receiver = 900, g14_pump = 2000, g14_raft = 900, g14_gust = 900 }
for k, n in pairs(B3) do K.BUDGET[k] = n end

-- join MpGym2's table (its patch swaps HmModels.KINDS lazily; GymMech14 / TypePuzzle register theirs when they load)
function M.install()
  local ok, G2 = pcall(require, "src.colosseum.plus.modelsplus.MpGym2")
  if not ok or not G2.KINDS then return false end
  for k, fn in pairs(M.KINDS) do G2.KINDS[k] = fn; G2.BUDGET_OF[k] = M.BUDGET_OF[k] end
  local okM, Models = pcall(require, "src.colosseum.plus.hm.HmModels")
  if okM and Models._mp2 then G2.patch(Models) end
  return true
end
M.rock, M.gap, M.discZ = rock, gap, discZ -- modelsplus4: shared with MpGym4 (the faceted rock, the gap's coping, a disc)
return M
