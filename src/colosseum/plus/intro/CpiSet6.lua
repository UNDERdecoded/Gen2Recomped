-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro6): MORE DETAIL ON THE AERIE AND ITS HALL (the user: "polish the crash site and
-- cutscenes and models in it some more make it more detailed"). Built in code into CpiSet's own geometry buffers (no
-- disc data, original shapes), so every shot that draws the sets gets it:
--   * aerie(g, low): the exterior flyby model - a command deck ring of modules with lit window bands round the dome
--     collar, raised hull plating with dark seams, a landing pad, a sensor-dish pair and an antenna farm, a crane gantry,
--     an upper row of small lit windows, strobe lights on the pylon heads, and under the belly radial ribs, a hangar bay
--     door, heat-vent grilles and down-lights;
--   * lab(g, low): the containment hall - consoles with bezelled split screens showing UI lines, keyboards, side vents,
--     a status strip and a cable run to the dais; wall racks with LED rows between the panels; vertical pipes and
--     conduits; a ceiling truss ring with hanging cables over the tubes; floor grates and hazard stripes round the dais.
-- Everything stays out of the captors' floor (CpiShots2.labClear: only flush floor pieces inside r 95) and keeps the
-- 2.2 gallery path (r 94) clear (wall pieces at r >= 100). Phones (low) skip the smallest pieces. -- cpintro6

local M = {}
local sin, cos, pi, rad, sqrt, max, min = math.sin, math.cos, math.pi, math.rad, math.sqrt, math.max, math.min

local function rotY(a) local c, s = cos(a), sin(a); return function(p, n) local q = { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c }; if n then return q, { n[1] * c - n[3] * s, n[2], n[1] * s + n[3] * c } end; return q end end
-- yaw a, then lift to y and tilt about the local z axis by `tilt` (radians) round the pivot radius r0. p is in the
-- piece's own frame: x along the radius from the pivot, y off the surface (cpintro8: the pieces were built that way but
-- this subtracted r0 a second time, so the plating, the belly ribs, the hangar door and the vents sat near the hull's
-- axis, buried inside it - the "flat dark belly")
local function onSlope(a, r0, y0, tilt)
  local f = rotY(a)
  local ct, st = cos(tilt), sin(tilt)
  return function(p)
    local x, y = p[1], p[2] -- cpintro8: was p[1] - r0
    return f({ r0 + x * ct - y * st, y0 + x * st + y * ct, p[3] })
  end
end

M.stats = { aerieVerts = 0, labVerts = 0 }

-- a thin square beam from p to q (half-width r): cables, braces
function M.beam(geo, p, q, r, col, e)
  local d = { q[1] - p[1], q[2] - p[2], q[3] - p[3] }
  local L = sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
  if L < 1e-4 then return end
  d = { d[1] / L, d[2] / L, d[3] / L }
  local up = math.abs(d[2]) > 0.9 and { 1, 0, 0 } or { 0, 1, 0 }
  local s = { d[2] * up[3] - d[3] * up[2], d[3] * up[1] - d[1] * up[3], d[1] * up[2] - d[2] * up[1] }
  local sl = sqrt(s[1] * s[1] + s[2] * s[2] + s[3] * s[3]); s = { s[1] / sl * r, s[2] / sl * r, s[3] / sl * r }
  local t = { d[2] * s[3] - d[3] * s[2], d[3] * s[1] - d[1] * s[3], d[1] * s[2] - d[2] * s[1] }
  local function at(o, k1, k2) return { o[1] + s[1] * k1 + t[1] * k2, o[2] + s[2] * k1 + t[2] * k2, o[3] + s[3] * k1 + t[3] * k2 } end
  local c = { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }
  for i = 1, 4 do
    local a, b = c[i], c[i % 4 + 1]
    geo:quad(at(p, a[1], a[2]), at(q, a[1], a[2]), at(q, b[1], b[2]), at(p, b[1], b[2]), col, e)
  end
end

-- ---- THE AERIE (exterior) ---------------------------------------------------------------------------------------------
function M.aerie(g, low, C, R)
  local hull, trim, lights, glow, belly = g.hull, g.trim, g.lights, g.glow, g.belly
  local v0 = #trim.v + #lights.v + #hull.v + #belly.v
  local function hY(r) return R * 0.2 * sqrt(max(0, 1 - (r / R) ^ 2)) end -- the lens top's height at radius r
  local function slopeAt(r) local e = 2; return math.atan((hY(r + e) - hY(r - e)) / (2 * e)) end
  local seam = { 0.6, 0.62, 0.68 }
  local plate = { 0.93, 0.94, 0.97 }
  -- raised hull plating: two rings of plates (offset), each a slab laid on the slope with a darker seam frame
  local rings = low and { { 150, 196, 16 } } or { { 128, 168, 20 }, { 172, 214, 28 }, { 218, 246, 36 } }
  for ri, rr in ipairs(rings) do
    local r0, r1, n = rr[1], rr[2], rr[3]
    local rm = (r0 + r1) / 2
    local tilt = slopeAt(rm)
    for i = 0, n - 1 do
      local a = (i + (ri % 2) * 0.5) / n * 2 * pi
      local half = rm * math.tan(pi / n) * 0.84
      local f = onSlope(a, rm, hY(rm) + 0.2, tilt)
      hull:box(r0 - rm + 1, 0, -half, r1 - rm - 1, 1.1, half, (i % 3 == 0) and seam or plate, 0, f)
      if not low and i % 4 == 1 then -- a vent hatch on every fourth plate
        trim:box(-6, 1.1, -half * 0.35, 6, 1.6, half * 0.35, C.gunmetal, 0, f)
        for k = -2, 2 do trim:box(-5, 1.6, k * half * 0.12 - 0.4, 5, 1.9, k * half * 0.12 + 0.4, C.dark, 0, f) end
      end
    end
  end
  -- the command deck: modules round the dome collar (r 96-128), each with a lit window band and a roof unit
  local nM = low and 8 or 12
  for i = 0, nM - 1 do
    local a = (i + 0.5) / nM * 2 * pi
    local f = rotY(a)
    local base = hY(112)
    local half = 112 * math.tan(pi / nM) * 0.78
    trim:box(97, base - 2, -half, 126, base + 13, half, C.pearl, 0, f)
    trim:box(97.5, base + 13, -half * 0.92, 124, base + 15, half * 0.92, C.gunmetal, 0, f) -- the roof lip
    lights:box(125.6, base + 6, -half * 0.86, 126.4, base + 9.5, half * 0.86, C.gold, 0.85, f) -- the window band
    if not low then
      trim:box(104, base + 15, -4, 114, base + 19, 4, C.steel, 0, f) -- a roof unit
      lights:box(126.3, base + 1, -half * 0.86, 126.6, base + 1.8, half * 0.86, C.cyan, 0.6, f) -- the deck line
    end
  end
  -- an upper row of small lit portholes near the rim
  local nW = low and 40 or 96
  for i = 0, nW - 1 do
    local a = (i + 0.5) / nW * 2 * pi
    local r = R * 0.935
    local y = hY(r)
    if i % 8 ~= 0 then lights:box(-1.5, -0.4, -1.6, 1.5, 1.4, 1.6, { 1.0, 0.86, 0.6 }, 0.7, onSlope(a, r, y, slopeAt(r))) end -- cpintro8: the piece's own frame (was absolute r / y)
  end
  -- a landing pad (pad, gold ring, a lit "H" bar pair) and a crane gantry beside the dome
  do
    local a, r = rad(35), 176
    local x, z, y = cos(a) * r, sin(a) * r, hY(r) + 0.9
    hull:cyl(x, z, 26, 26, y, y + 1.4, low and 16 or 28, C.gunmetal, 0, true)
    trim:torus(x, y + 1.5, z, 22, 0.8, low and 16 or 28, 4, C.gold, 0.5)
    local f = rotY(a)
    lights:box(r - 9, y + 1.45, -1.2, r + 9, y + 1.7, 1.2, C.cyan, 0.8, f)
    lights:box(r - 9, y + 1.45, -9, r - 7, y + 1.7, 9, C.cyan, 0.8, f)
    lights:box(r + 7, y + 1.45, -9, r + 9, y + 1.7, 9, C.cyan, 0.8, f)
    if not low then for k = 0, 7 do local b = k / 8 * 2 * pi; lights:sphere(x + cos(b) * 24, y + 1.8, z + sin(b) * 24, 0.9, 6, 3, C.red, 1) end end
    -- the gantry: two legs, a boom and a hook block
    local ga = rad(-60)
    local gf = rotY(ga)
    local gy = hY(140)
    trim:box(136, gy - 2, -3, 141, gy + 40, 3, C.steel, 0, gf)
    trim:box(150, hY(150) - 2, -3, 155, gy + 40, 3, C.steel, 0, gf)
    trim:box(120, gy + 40, -4, 182, gy + 46, 4, C.gold, 0.15, gf)
    if not low then
      for k = 0, 5 do trim:box(137 + k * 0, gy + 4 + k * 6, -3.4, 154, gy + 5 + k * 6, -2.6, C.steel, 0, gf) end -- cross braces
      trim:box(176, gy + 22, -2.5, 181, gy + 40, -1.5, C.dark, 0, gf) -- the hoist cable
      trim:box(174, gy + 17, -4, 183, gy + 22, 4, C.gunmetal, 0, gf) -- the hook block
    end
  end
  -- sensor dishes on short masts + an antenna farm round the main mast
  for k, d in ipairs({ { rad(150), 150, 15 }, { rad(250), 132, 11 } }) do
    local a, r, s = d[1], d[2], d[3]
    local x, z, y = cos(a) * r, sin(a) * r, hY(r)
    trim:cyl(x, z, 2, 1.5, y, y + 16, 8, C.steel, 0)
    -- the dish: a shallow bowl (a squashed half sphere), tipped toward the sky by building it flat, then the rim
    hull:sphere(x, y + 16 + s * 0.35, z, s, low and 10 or 16, low and 3 or 5, C.white, 0, -pi / 2, -0.2, 0.35)
    trim:torus(x, y + 16 + s * 0.3, z, s * 0.97, 0.6, low and 10 or 16, 4, C.gunmetal, 0)
    trim:cyl(x, z, 0.6, 0.3, y + 16, y + 16 + s * 0.9, 6, C.steel, 0)
    lights:sphere(x, y + 16 + s * 0.92, z, 1.0, 6, 3, C.red, 1)
  end
  for k = 0, (low and 3 or 7) do
    local a = k / (low and 4 or 8) * 2 * pi + 0.3
    local x, z = cos(a) * 14, sin(a) * 14
    trim:cyl(x, z, 0.9, 0.4, 104, 120 + (k % 3) * 9, 6, C.steel, 0)
    if k % 2 == 0 then trim:box(x - 3, 116 + (k % 3) * 9, z - 0.3, x + 3, 117 + (k % 3) * 9, z + 0.3, C.steel, 0) end
  end
  -- strobe lights on the pylon heads and their tips
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local f = rotY(a)
    lights:sphere(f({ R + 70, 15.5, 0 })[1], 15.5, f({ R + 70, 15.5, 0 })[3], 2.0, 8, 4, { 1, 1, 1 }, 1)
    if not low then
      for k = 1, 3 do -- pylon fairing ribs
        trim:box(R + k * 16 - 2, -5, -7.6, R + k * 16, 5, 7.6, C.gunmetal, 0, f)
      end
    end
  end
  -- under the belly: radial ribs, the hangar door, vent grilles, down-lights
  local function bY(r) return -R * 0.34 * sqrt(max(0, 1 - (r / R) ^ 2)) end
  local nR = low and 8 or 16
  for i = 0, nR - 1 do
    local a = (i + 0.5) / nR * 2 * pi
    local f = rotY(a)
    for _, seg in ipairs({ { 70, 120 }, { 120, 170 }, { 170, 220 } }) do
      local r = (seg[1] + seg[2]) / 2
      local y = bY(r)
      local tilt = math.atan((bY(seg[2]) - bY(seg[1])) / (seg[2] - seg[1]))
      belly:box(seg[1] - r, -2.2, -2.5, seg[2] - r, 0.2, 2.5, C.dark, 0, onSlope(a, r, y, tilt))
    end
  end
  do -- the hangar bay door: a dark recessed panel with a lit frame, between two engine pods
    local a = rad(45)
    local r = 120
    local y = bY(r)
    local f = onSlope(a, r, y, math.atan((bY(r + 2) - bY(r - 2)) / 4))
    belly:box(-26, -1.5, -20, 26, 0.3, 20, { 0.05, 0.055, 0.07 }, 0, f)
    for _, zz in ipairs({ -20.5, 20.5 }) do lights:box(-26, -1.8, zz - 0.6, 26, -1.2, zz + 0.6, C.gold, 0.7, f) end
    for k = -3, 3 do belly:box(-25, -1.9, k * 5.5 - 0.3, 25, -1.6, k * 5.5 + 0.3, C.gunmetal, 0, f) end -- the door's slats
  end
  if not low then
    for i = 0, 5 do -- vent grilles (dark slats) and down-lights round the belly
      local a = i / 6 * 2 * pi + rad(15)
      local r = 190
      local f = onSlope(a, r, bY(r), math.atan((bY(r + 2) - bY(r - 2)) / 4))
      for k = -3, 3 do belly:box(-10, -1.2, k * 2.4 - 0.5, 10, 0.2, k * 2.4 + 0.5, C.dark, 0, f) end
      local p = rotY(a + 0.26)({ 205, 0, 0 })
      glow:sphere(p[1], bY(205) - 1, p[3], 2.2, 8, 4, { 1.0, 0.92, 0.75 }, 1)
    end
  end
  M.stats.aerieVerts = #trim.v + #lights.v + #hull.v + #belly.v - v0
end

-- ---- THE CONTAINMENT HALL -----------------------------------------------------------------------------------------------
-- a detailed console at angle a (radians), front face toward the dais (replaces CpiSet.lab's plain box console)
function M.console(g, a, C, low)
  local cons, screens, glow = g.cons, g.screens, g.glow
  local f = rotY(a)
  local desk = function(p) local q = { p[1] + (p[2] - 10) * 0.8, p[2], p[3] }; return f(q) end -- the slanted desk (as before)
  cons:box(63, 0, -8, 70, 1.2, 8, C.dark, 0, f)                 -- the recessed kick plate
  cons:box(62, 1.2, -8, 70, 10, 8, C.gunmetal, 0, f)            -- the cabinet
  cons:box(61.6, 2.5, -7.2, 62.1, 8.6, -0.6, { 0.16, 0.18, 0.22 }, 0, f) -- two door panels with a seam
  cons:box(61.6, 2.5, 0.6, 62.1, 8.6, 7.2, { 0.16, 0.18, 0.22 }, 0, f)
  cons:box(60, 10, -8.4, 68.4, 11.2, 8.4, C.pearl, 0, desk)     -- the desk slab
  cons:box(60.4, 11.2, -7.6, 63.2, 11.6, 7.6, { 0.12, 0.13, 0.16 }, 0, desk) -- the keyboard deck
  if not low then
    for row = 0, 2 do for col = -6, 5 do -- keys (dim lit)
      local z0 = col * 1.2 + 0.15
      glow:box(60.7 + row * 0.85, 11.6, z0, 61.35 + row * 0.85, 11.85, z0 + 0.9, { 0.25, 0.4, 0.5 }, 0.35, desk)
    end end
  end
  -- the screen housing: a dark bezel, two screens split by a mullion, each showing UI lines of different lengths
  cons:box(64.2, 12.2, -7.4, 65.6, 22.4, 7.4, C.dark, 0, f)
  cons:box(64.0, 16.9, -7.6, 64.3, 17.5, 7.6, C.gunmetal, 0, f) -- the mullion
  local base = { 0.08, 0.22, 0.3 }
  screens:box(63.95, 12.8, -6.8, 64.05, 16.6, 6.8, base, 0.55, f)
  screens:box(63.95, 17.8, -6.8, 64.05, 21.8, 6.8, base, 0.55, f)
  local seed = math.floor(a * 1000) % 97
  for li = 0, (low and 3 or 7) do
    local y = 13.3 + li * 1.05 + (li >= 4 and 0.8 or 0)
    local L = 2 + ((seed * (li + 3) * 7) % 9)
    local col = (li % 4 == 0) and { 1.0, 0.75, 0.3 } or { 0.45, 0.95, 1.0 }
    screens:box(63.9, y, -6.2, 63.95, y + 0.4, -6.2 + L, col, 1, f)
  end
  -- side vents, a status light strip, the cable run to the dais (flush with the floor)
  if not low then
    for k = 0, 3 do cons:box(64 + k * 1.4, 3, 8.0, 64.8 + k * 1.4, 8, 8.4, C.dark, 0, f) end
    for k = 0, 5 do glow:box(61.9, 9.1, -6 + k * 2.2, 62.0, 9.5, -5 + k * 2.2, (k % 3 == 2) and C.red or C.green, 0.9, f) end
  end
  cons:box(58 - 0.5, 0, -0.9, 62, 0.35, 0.9, { 0.1, 0.11, 0.13 }, 0, f)
  -- the back (the 2.2 gallery looks at it): an access panel with vent slats, a cable port, a service light, the housing's
  -- cooling fins
  cons:box(70, 1.8, -6.5, 70.35, 8.8, 6.5, { 0.15, 0.17, 0.2 }, 0, f)
  for k = 0, (low and 2 or 5) do cons:box(70.35, 2.6 + k * 1.05, -5.6, 70.6, 3.1 + k * 1.05, 5.6, C.dark, 0, f) end
  cons:box(70.2, 0, -1.6, 72.4, 1.1, 1.6, { 0.1, 0.11, 0.13 }, 0, f) -- the cable port and its floor run
  glow:box(70.4, 8.2, 4.6, 70.6, 8.7, 5.6, C.green, 0.9, f)
  -- the housing's back cover: a pearl shell with a recessed dark centre and a thin status strip (seen from the gallery)
  cons:box(65.6, 12.6, -7.0, 65.9, 22.0, 7.0, C.pearl, 0, f)
  cons:box(65.9, 14.2, -5.2, 66.05, 20.4, 5.2, { 0.2, 0.22, 0.26 }, 0, f)
  glow:box(65.95, 21.0, -5.2, 66.1, 21.4, 5.2, C.cyan, 0.7, f)
end

function M.lab(g, low, C, R, H)
  local shell, glow, dais, cons = g.shell, g.glow, g.dais, g.cons
  local v0 = #shell.v + #glow.v + #dais.v + #cons.v
  local nP = 20
  -- wall racks in every other panel bay (thin, r 100-105, waist to head height) with LED rows; pipes between bays
  for i = 0, nP - 1 do
    local aBay = (i + 0.5) / nP * 2 * pi
    local f = rotY(aBay)
    local half = R * math.tan(pi / nP) * 0.82
    if i % 2 == 0 then
      shell:box(R - 9, 4, -half * 0.62, R - 5, 34, half * 0.62, { 0.1, 0.11, 0.14 }, 0, f) -- the rack
      for k = 0, (low and 3 or 7) do
        local y = 7 + k * 3.4
        shell:box(R - 9.3, y, -half * 0.58, R - 9, y + 2.4, half * 0.58, { 0.18, 0.2, 0.24 }, 0, f) -- a unit front
        if not low or k % 2 == 0 then
          for j = 0, 4 do
            local z = -half * 0.5 + j * half * 0.22
            glow:box(R - 9.45, y + 0.9, z, R - 9.3, y + 1.4, z + 0.8, (j + k) % 5 == 0 and { 1.0, 0.6, 0.15 } or C.green, 0.9, f)
          end
        end
      end
    end
    -- a pipe pair at the seam between panels (vertical, floor to ceiling) with collars
    local fs = rotY(i / nP * 2 * pi)
    for _, dz in ipairs({ -2.2, 2.2 }) do
      local p = fs({ R - 7, 0, dz })
      shell:cyl(p[1], p[3], 0.9, 0.9, 0, H, 8, C.steel, 0)
      if not low then for y = 10, H - 10, 18 do shell:cyl(p[1], p[3], 1.25, 1.25, y, y + 1.2, 8, C.gunmetal, 0) end end
    end
  end
  -- the ceiling truss ring (two chords + diagonals) and cables hanging from it to the tube caps
  dais:torus(0, H - 4, 0, 88, 1.0, low and 32 or 56, 4, C.gunmetal, 0)
  dais:torus(0, H - 9, 0, 88, 1.0, low and 32 or 56, 4, C.gunmetal, 0)
  local nT = low and 16 or 32
  for i = 0, nT - 1 do
    local a = i / nT * 2 * pi
    local f = rotY(a)
    shell:box(87, H - 9, -0.5, 89, H - 4, 0.5, C.steel, 0, f)
    if not low then shell:box(87.5, H - 8.5, -0.4, 88.5, H - 4.5, 4.5, C.steel, 0, function(p) local q = { p[1], p[2] + (p[3] * 0.9), p[3] }; return f(q) end) end
  end
  for _, t in ipairs(g.tubes or {}) do
    for k = 0, (low and 2 or 4) do
      local a = k / 5 * 2 * pi + 1.1
      local x0, z0 = t[1] + cos(a) * (g.tubeR - 6), t[2] + sin(a) * (g.tubeR - 6)
      -- a sagging cable: a few short segments from the cap (y ~51) up to the truss (y H-9), bowed outward
      -- the truss point: out along the cable's own bearing from the hall's centre, on the truss ring (r 88)
      local bl = sqrt(x0 * x0 + z0 * z0) + 1e-3
      local tx, tz = x0 / bl * 88, z0 / bl * 88
      local px, pz, py = x0, z0, g.tubeY1 + 5
      for s = 1, 6 do -- short straight runs, sagging a little in the middle
        local u = s / 6
        local nx, nz = x0 + (tx - x0) * u, z0 + (tz - z0) * u
        local ny = g.tubeY1 + 5 + (H - 9 - g.tubeY1 - 5) * u - sin(u * pi) * 3
        M.beam(dais, { px, py, pz }, { nx, ny, nz }, 0.4, C.dark)
        px, pz, py = nx, nz, ny
      end
    end
  end
  -- floor: grates in the ring between the dais and the console arc (flush), hazard stripes on the dais edge
  local nG = low and 12 or 24
  for i = 0, nG - 1 do
    local a = (i + 0.5) / nG * 2 * pi
    local f = rotY(a)
    cons:box(78, 0.02, -4, 92, 0.12, 4, { 0.12, 0.13, 0.15 }, 0, f)
    if not low then for k = 0, 5 do cons:box(78.5 + k * 2.3, 0.12, -3.6, 79.3 + k * 2.3, 0.2, 3.6, { 0.05, 0.05, 0.06 }, 0, f) end end
  end
  local nS = low and 24 or 48
  for i = 0, nS - 1 do
    local a0 = i / nS * 2 * pi
    local f = rotY(a0)
    local yellow = i % 2 == 0
    dais:box(57.6, 0.4, -3.4, 58.6, 2.4, 3.4, yellow and { 0.95, 0.75, 0.15 } or { 0.08, 0.08, 0.09 }, 0, f)
  end
  M.stats.labVerts = #shell.v + #glow.v + #dais.v + #cons.v - v0
end

return M
