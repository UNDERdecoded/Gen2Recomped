-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro1): THE SETS, built in code (no disc geometry, nothing from any game):
--   * aerie()  - THE AERIE, the floating lab: a lens hull (white top, gunmetal belly), gold rim trim and running lights, a
--                glass dome, two counter-rotating rotor rings on pylons, four engine pods, the belly hatch and spire;
--   * lab()    - its CONTAINMENT HALL: a round, polished hall (dark mirror floor with light inlays, ribbed walls with light
--                strips, a ceiling light ring), the stepped dais with the TWO TUBES (base, glass, fluid, caps, feed lines),
--                six consoles with screens, two concentrate tanks, four alarm beacons;
--   * wreck()  - the Aerie's ruins half-buried in the desert: a tilted hull shell, a broken rotor-ring arch, debris.
-- Units: Mewtwo stands ~22 u. Each builder returns { parts = { name = mesh }, ... places } and is built once per play.
-- Colours are original. -- cpintro1

local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local M = {}
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad

M.C = {
  white = { 0.88, 0.9, 0.94 }, pearl = { 0.78, 0.8, 0.86 }, gunmetal = { 0.22, 0.25, 0.3 }, dark = { 0.08, 0.09, 0.12 },
  gold = { 0.85, 0.64, 0.27 }, cyan = { 0.35, 0.85, 1.0 }, red = { 1.0, 0.18, 0.12 }, green = { 0.2, 1.0, 0.45 },
  floor = { 0.06, 0.07, 0.09 }, wall = { 0.34, 0.37, 0.42 }, glass = { 0.55, 0.85, 1.0 }, fluid = { 0.25, 0.8, 0.85 }, -- cpintro2: wall satin grey (was 0.62..0.72: blew out under the alarm) glass = { 0.55, 0.85, 1.0 }, fluid = { 0.25, 0.8, 0.85 },
  violet = { 0.45, 0.12, 0.85 }, steel = { 0.45, 0.48, 0.54 }, sand = { 0.78, 0.6, 0.4 }, rust = { 0.42, 0.3, 0.24 },
}
local C = M.C

-- rotate a point / normal about y by angle a (radians)
local function rotY(a) local c, s = cos(a), sin(a); return function(p, n) local q = { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c }; if n then return q, { n[1] * c - n[3] * s, n[2], n[1] * s + n[3] * c } end; return q end end

-- ---- THE AERIE (exterior) ---------------------------------------------------------------------------------------
M.HULL_R = 260
function M.aerie(lowGfx)
  local seg = lowGfx and 28 or 48
  local hull, belly, trim, lights, glass, rings, glow = Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo()
  local R = M.HULL_R
  -- the lens: a low white upper shell and a deeper gunmetal belly; a pearl band where they meet
  hull:sphere(0, 0, 0, R, seg, lowGfx and 6 or 10, C.white, 0, 0, pi / 2, 0.2)
  belly:sphere(0, 0, 0, R, seg, lowGfx and 6 or 9, C.gunmetal, 0, -pi / 2, 0, 0.34)
  trim:cyl(0, 0, R + 2, R + 2, -6, 4, seg, C.pearl, 0)
  trim:torus(0, 4, 0, R - 2, 3.2, seg, 6, C.gold, 0.55)
  trim:torus(0, -7, 0, R - 1, 2.4, seg, 6, C.gold, 0.55)
  -- panel lines on the upper shell: concentric gold rings + radial seams
  for _, rr in ipairs({ 0.45, 0.7, 0.88 }) do
    local r = R * rr
    local y = R * 0.2 * math.sqrt(1 - rr * rr) + 0.8
    trim:torus(0, y, 0, r, 1.1, seg, 4, C.gold, 0.25)
  end
  -- the dome (glass) on a gunmetal collar; the lab's light shows through
  trim:cyl(0, 0, 96, 92, 46, 54, seg, C.gunmetal, 0)
  glass:sphere(0, 54, 0, 90, seg, lowGfx and 5 or 8, C.glass, 0.15, 0, pi / 2, 0.62)
  glow:cyl(0, 0, 80, 80, 47, 50, seg, C.cyan, 0.9, true)
  -- the antenna mast
  trim:cyl(0, 0, 3, 1, 108, 160, 8, C.steel, 0)
  lights:sphere(0, 162, 0, 3, 8, 4, C.red, 1)
  -- running lights round the rim (alternate red / white), gold window strip
  local nL = lowGfx and 24 or 48
  for i = 0, nL - 1 do
    local a = i / nL * 2 * pi
    local x, z = cos(a) * (R + 3), sin(a) * (R + 3)
    lights:sphere(x, -1, z, 2.2, 6, 3, (i % 6 == 0) and C.red or C.cyan, 1)
  end
  for i = 0, 35 do -- the observation windows: emissive slots under the rim
    local a = (i + 0.5) / 36 * 2 * pi
    local f = rotY(a)
    lights:box(R - 6, -20, -9, R - 2, -14, 9, C.gold, 0.85, f)
  end
  -- four pylons out to the rotor ring
  for i = 0, 3 do
    local f = rotY(i * pi / 2 + pi / 4)
    trim:box(R - 10, -4, -7, R + 70, 4, 7, C.pearl, 0, f)
    trim:box(R + 62, -14, -9, R + 78, 14, 9, C.gunmetal, 0, f)
  end
  -- the two rotor rings (drawn rotating): an outer white ring with gold light bands, an inner gunmetal one
  rings:torus(0, 0, 0, R + 70, 6.5, seg + 16, 8, C.white, 0)
  for i = 0, 11 do
    local a0 = i / 12 * 2 * pi
    rings:box(R + 63, -7.5, -14, R + 77, 7.5, 14, C.gold, 0.7, rotY(a0))
  end
  local ring2 = Gfx.geo()
  ring2:torus(0, -22, 0, R - 40, 4, seg + 8, 6, C.gunmetal, 0)
  for i = 0, 7 do ring2:box(R - 46, -26, -6, R - 34, -18, 6, C.cyan, 0.9, rotY(i / 8 * 2 * pi)) end
  -- the belly: engine pods, the hatch ring and the spire
  for i = 0, 3 do
    local a = i * pi / 2
    local x, z = cos(a) * (R * 0.62), sin(a) * (R * 0.62)
    belly:cyl(x, z, 22, 18, -78, -48, 20, C.gunmetal, 0, true)
    trim:torus(x, -50, z, 21, 2, 20, 4, C.gold, 0.4)
    glow:cyl(x, z, 16, 16, -80, -78, 20, C.cyan, 1, true)
  end
  belly:cyl(0, 0, 44, 6, -110, -210, 24, C.gunmetal, 0)
  trim:torus(0, -88, 0, 50, 3, 32, 6, C.gold, 0.4)
  glow:sphere(0, -212, 0, 7, 10, 6, C.cyan, 1)
  if M.DETAIL6 ~= false then -- cpintro6: command deck, plating, pad, dishes, gantry, belly ribs / hangar / vents (CpiSet6)
    pcall(require("src.colosseum.plus.intro.CpiSet6").aerie, { hull = hull, trim = trim, lights = lights, glow = glow, belly = belly }, lowGfx, C, R)
  end
  if M.DETAIL8 ~= false then -- cpintro8: belly plates / seam + runway lights / hatch collar / pod fins / spire bands, hull wear (CpiSet8)
    local S8 = require("src.colosseum.plus.intro.CpiSet8")
    local okB, eB = pcall(S8.aerieBelly, { hull = hull, trim = trim, lights = lights, glow = glow, belly = belly }, lowGfx, C, R)
    local okW, eW = pcall(S8.hullWear, { hull = hull }, lowGfx, C, R)
    if not (okB and okW) then M.err8 = tostring(eB) .. " / " .. tostring(eW) end
  end
  return {
    hull = hull:mesh(), belly = belly:mesh(), trim = trim:mesh(), lights = lights:mesh(), glass = glass:mesh(), glow = glow:mesh(),
    ring = rings:mesh(), ring2 = ring2:mesh(),
    engines = { { R * 0.62, -80, 0 }, { 0, -80, R * 0.62 }, { -R * 0.62, -80, 0 }, { 0, -80, -R * 0.62 } },
  }
end

-- ---- THE CONTAINMENT HALL (interior) ------------------------------------------------------------------------------
M.LAB_R, M.LAB_H = 110, 64
-- cpintro2: wider tubes (Mewtwo's long tail sweeps ~25 u from his root over the idle clip; the shots also size and centre
-- each Pokemon on its measured animated reach, CpiShots.inTube) - was r 9 at x -17 / 17
M.TUBES = { { -27, 0 }, { 27, 0 } } -- x, z of the two tubes (Mewtwo left, Mew right from the console side)
M.TUBE_R, M.TUBE_Y0, M.TUBE_Y1 = 17, 8, 46
function M.lab(lowGfx)
  local seg = lowGfx and 32 or 56
  local shell, floor, glow, dais, glass, fluid, cons, screens = Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo()
  local R, H = M.LAB_R, M.LAB_H
  -- the polished floor (dark, specular) and its light inlays
  floor:cyl(0, 0, R, R, -1, 0, seg, C.floor, 0, true)
  for _, r in ipairs({ 46, 74, 100 }) do glow:torus(0, 0.15, 0, r, 0.6, seg, 4, C.cyan, 1) end
  for i = 0, 11 do glow:box(34, 0.05, -0.5, R - 6, 0.25, 0.5, C.cyan, 0.6, rotY(i / 12 * 2 * pi)) end
  -- walls: a ring of tall pale panels with dark gaps and vertical light strips
  shell:cyl(0, 0, R + 1, R + 1, 0, H, seg, C.dark, 0)
  local nP = 20
  for i = 0, nP - 1 do
    local f = rotY((i + 0.5) / nP * 2 * pi)
    local half = R * math.tan(pi / nP) * 0.82
    shell:box(R - 5, 4, -half, R - 1, H - 6, half, C.wall, 0, f)
    glow:box(R - 6, 6, -0.7, R - 5, H - 10, 0.7, C.cyan, 0.85, rotY(i / nP * 2 * pi))
    shell:box(R - 9, 0, -half * 0.9, R - 1, 4, half * 0.9, C.gunmetal, 0, f) -- the skirting
  end
  -- ceiling and its light ring
  shell:cyl(0, 0, R + 1, 30, H, H + 10, seg, C.gunmetal, 0)
  glow:torus(0, H - 1, 0, 70, 1.4, seg, 6, { 0.85, 0.95, 1.0 }, 1)
  shell:cyl(0, 0, 30, 30, H + 10, H + 12, seg, C.gunmetal, 0, true)
  -- the stepped dais
  local TR = M.TUBE_R -- cpintro2: the dais and the tube fittings follow the tube radius
  dais:cyl(0, 0, 58, 58, 0, 2.5, seg, C.gunmetal, 0, true)
  dais:cyl(0, 0, 50, 50, 2.5, 5, seg, M.DETAIL11 ~= false and { 0.5, 0.52, 0.57 } or C.pearl, 0, true) -- cpintro11: satin grey top (pearl blew out white under the tube lights in 2.3 / 2.5)
  glow:torus(0, 2.6, 0, 57.5, 0.5, seg, 4, C.gold, 0.9)
  -- the two tubes: base, cap, glass, fluid, feed lines up to the ceiling
  for _, t in ipairs(M.TUBES) do
    local x, z = t[1], t[2]
    dais:cyl(x, z, TR + 3, TR + 2, 5, M.TUBE_Y0, 32, C.steel, 0, true)
    glow:torus(x, M.TUBE_Y0, z, TR + 1.2, 0.6, 32, 4, C.cyan, 1)
    dais:cyl(x, z, TR + 2, TR + 3, M.TUBE_Y1, M.TUBE_Y1 + 5, 32, C.steel, 0, true)
    glow:torus(x, M.TUBE_Y1, z, TR + 1.2, 0.6, 32, 4, C.cyan, 1)
    if M.DETAIL11 == false then glass:cyl(x, z, TR, TR, M.TUBE_Y0, M.TUBE_Y1, 36, C.glass, 0.1) end -- cpintro11: CpiSet11's capsule glass (tglass) instead
    fluid:cyl(x, z, TR - 0.6, TR - 0.6, M.TUBE_Y0, M.TUBE_Y1 - 2, 36, { 1, 1, 1 }, 0.6)
    for k = 0, 2 do
      local a = k / 3 * 2 * pi + 0.4
      local px, pz = x + cos(a) * (TR - 4), z + sin(a) * (TR - 4)
      dais:cyl(px, pz, 1.2, 1.2, M.TUBE_Y1 + 5, H + 10, 8, C.gunmetal, 0)
    end
  end
  -- consoles (a ring facing the dais) and their screens
  M.CONSOLES = {}
  for i = 0, 5 do
    local a = rad(200 + i * 28) -- the arc on the camera side
    local f = rotY(a)
    if M.DETAIL6 ~= false then -- cpintro6: the detailed console (same footprint r 60-70, +-8.4): bezelled split screens, keys, vents
      require("src.colosseum.plus.intro.CpiSet6").console({ cons = cons, screens = screens, glow = glow }, a, C, lowGfx)
    else
    cons:box(62, 0, -8, 70, 10, 8, C.gunmetal, 0, f)
    cons:box(60, 10, -8, 68, 12, 8, C.pearl, 0, function(p) local q = { p[1] + (p[2] - 10) * 0.8, p[2], p[3] }; return f(q) end)
    screens:box(64.5, 13, -6, 65.2, 21, 6, C.cyan, 1, f)
    end
    M.CONSOLES[#M.CONSOLES + 1] = { cos(a) * 64, 16, sin(a) * 64 }
  end
  -- concentrate tanks behind the dais (the far side), feeding the tubes
  for _, s in ipairs({ -1, 1 }) do
    local x, z = s * 52, 58
    dais:cyl(x, z, 11, 11, 0, 4, 24, C.gunmetal, 0, true)
    glass:cyl(x, z, 9, 9, 4, 50, 24, C.glass, 0.1)
    fluid:cyl(x, z, 8.4, 8.4, 4, 47, 24, { 1, 1, 1 }, 0.7)
    dais:cyl(x, z, 10, 10, 50, 54, 24, C.gunmetal, 0, true)
    dais:box(x - 1.5, 0.5, z - 40, x + 1.5, 3.5, z - 8, C.steel, 0) -- the floor duct to the dais
  end
  -- alarm beacons (the lamp glows red while the alarm runs: drawn with emitMul)
  local beacons = Gfx.geo()
  M.BEACONS = {}
  for i = 0, 3 do
    local a = i / 4 * 2 * pi + pi / 4
    local x, z = cos(a) * (R - 8), sin(a) * (R - 8)
    beacons:sphere(x, H - 8, z, 3, 10, 6, C.red, 1)
    M.BEACONS[#M.BEACONS + 1] = { x, H - 8, z }
  end
  if M.DETAIL6 ~= false then -- cpintro6: wall racks + LEDs, pipes, the ceiling truss + tube cables, floor grates, hazard stripes
    pcall(require("src.colosseum.plus.intro.CpiSet6").lab, { shell = shell, glow = glow, dais = dais, cons = cons, tubes = M.TUBES, tubeR = M.TUBE_R, tubeY1 = M.TUBE_Y1 }, lowGfx, C, R, H)
  end
  local shafts -- cpintro8: the ceiling spots' light shafts (additive, drawn with the glass) + their fixtures
  if M.DETAIL8 ~= false then
    local S8 = require("src.colosseum.plus.intro.CpiSet8")
    pcall(S8.fixtures, { shell = shell, glow = glow }, C, lowGfx)
    local okS, mS = pcall(S8.shafts, Gfx, lowGfx)
    if okS then shafts = mS end
  end
  local caps -- cpintro11: the detailed containment capsules (fittings into dais; glass / frost / highlights / lights / burst)
  if M.DETAIL11 ~= false then
    local okC, cC = pcall(require("src.colosseum.plus.intro.CpiSet11").tubes, { dais = dais }, { tubes = M.TUBES, r = M.TUBE_R, y0 = M.TUBE_Y0, y1 = M.TUBE_Y1, H = H }, C, lowGfx)
    if okC then caps = cC else M.err11 = tostring(cC); for _, t in ipairs(M.TUBES) do glass:cyl(t[1], t[2], TR, TR, M.TUBE_Y0, M.TUBE_Y1, 36, C.glass, 0.1) end end
  end
  local L = { shell = shell:mesh(), floor = floor:mesh(), glow = glow:mesh(), dais = dais:mesh(), glass = glass:mesh(), fluid = fluid:mesh(),
    cons = cons:mesh(), screens = screens:mesh(), beacons = beacons:mesh(), shafts = shafts }
  for k2, v in pairs(caps or {}) do L[k2] = v end
  return L
end

-- ---- THE WRECK (deep desert) -----------------------------------------------------------------------------------------
-- cpintro4: the wreck from the ORIGINAL Blender pieces (make_library_models_cpintro4.py; the same models stand in the
-- SABLE DEEP as the AERIE WRECK landmark), scaled up to the cinematic's Aerie (its hull R 260 vs the field piece's 150).
-- Placed along the impact furrow, fronts turned toward the 4.4 camera (from -x / +z). The procedural boxes below stay
-- as the fallback when a .glb can't be read.
-- The placement is CpiWreckLayout's (the same crash site a field room builds), times WRECK_K, turned WRECK_F toward the
-- 4.4 camera.
M.WRECK_K, M.WRECK_F, M.WRECK_Y = 2.2, -20, -3
M.WRECK_TINT = { 0.56, 0.53, 0.52 }
function M.wreckGlb(lowGfx)
  local Glb = require("src.colosseum.plus.intro.CpiGlb")
  local Lay = require("src.colosseum.plus.intro.CpiWreckLayout")
  local hull, arch = Gfx.geo(), Gfx.geo()
  local n = 0
  local K = M.WRECK_K
  -- cpintro5: the detail companions + the set dressing too (Lay.props all); phones skip the small dressing and the far
  -- debris fields' detail. fx = the glowing / sparking bits in world space (the 4.4 shot flickers them)
  local fxl = {}
  local nDebris = 0
  for _, p in ipairs(Lay.props(0, 0, M.WRECK_F, { all = true })) do
    local base = p.detailOf or p.piece:gsub("^aerie%.", "")
    if base == "debris" and not p.detailOf then nDebris = nDebris + 1 end
    local skip = lowGfx and (nDebris > 2 and base == "debris" or p.piece == "aerie.scatter" or p.piece == "aerie.shards")
    if not skip then
      local id = Lay.modelOf(p.piece)
      -- (the baked light + the shot's own low sun blew the white hull out: tinted down like the old procedural hull)
      local y = p.piece == "aerie.crater" and 0.2 or M.WRECK_Y -- (the flat trench would sink under the sand clip at y 0)
      if Glb.add((base == "ring") and arch or hull, id, p.x * K, y, p.z * K, p.f, p.scale * K, { tint = M.WRECK_TINT }) then n = n + 1 end
      for _, q in ipairs(Lay.fxOf({ piece = p.piece, x = p.x, z = p.z, f = p.f, scale = p.scale })) do
        fxl[#fxl + 1] = { kind = q[1], pos = { q[2] * K, M.WRECK_Y + q[3] * K, q[4] * K } }
      end
    end
  end
  if n < 3 or #hull.v == 0 then return nil end
  local glow = Gfx.geo()
  glow:sphere(0, 60, 0, 1, 4, 2, C.red, 0.3)
  return { hull = hull:mesh(), arch = #arch.v > 0 and arch:mesh() or nil, glow = glow:mesh(), glb = n, fx = fxl }
end

function M.wreck(lowGfx)
  if M.USE_GLB ~= false then local w = M.wreckGlb(lowGfx); if w then return w end end -- cpintro4
  local seg = lowGfx and 24 or 40
  local g, trim, glow = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local R = M.HULL_R * 0.9
  -- the hull, tilted 24 degrees, sunk 60 % into the sand (clipY = 0 cuts it): a broken lens
  local tilt = rad(24)
  local function tf(p, n)
    local c, s = cos(tilt), sin(tilt)
    local q = { p[1], p[2] * c - p[3] * s - 40, p[2] * s + p[3] * c }
    if n then return q, { n[1], n[2] * c - n[3] * s, n[2] * s + n[3] * c } end
    return q
  end
  local hull = Gfx.geo()
  hull:sphere(0, 0, 0, R, seg, 8, { 0.62, 0.58, 0.54 }, 0, 0, pi / 2, 0.2) -- the white hull, sand-scoured
  hull:sphere(0, 0, 0, R, seg, 8, C.rust, 0, -pi / 2, 0, 0.34)
  for _, v in ipairs(hull.v) do
    local p, n = tf({ v[1], v[2], v[3] }, { v[4], v[5], v[6] })
    -- sand-scoured: the colour darkens toward the ground, burnt streaks
    local k = math.max(0, math.min(1, (p[2] + 10) / 80))
    local burn = (math.sin(v[1] * 0.05) * math.cos(v[3] * 0.07) > 0.55) and 0.45 or 1
    v[1], v[2], v[3], v[4], v[5], v[6] = p[1], p[2], p[3], n[1], n[2], n[3]
    v[7], v[8], v[9] = v[7] * (0.6 + 0.4 * k) * burn, v[8] * (0.58 + 0.42 * k) * burn, v[9] * (0.55 + 0.45 * k) * burn
  end
  for _, v in ipairs(hull.v) do g.v[#g.v + 1] = v end
  -- the broken rotor ring arching out of a dune (a partial torus, upright)
  local arch = Gfx.geo()
  arch:torus(0, 0, 0, M.HULL_R + 70, 7, seg + 8, 8, C.pearl, 0)
  local keep = {}
  for i = 1, #arch.v, 3 do
    local a, b, c = arch.v[i], arch.v[i + 1], arch.v[i + 2]
    local ang = math.atan2(a[3], a[1])
    if ang > -0.4 and ang < 1.9 then keep[#keep + 1] = a; keep[#keep + 1] = b; keep[#keep + 1] = c end
  end
  for _, v in ipairs(keep) do
    -- stand it up (about x) and move it off to the side
    local y, z = v[2], v[3]
    v[2], v[3] = z - 120, -y
    v[1] = v[1] + 320
    local ny, nz = v[5], v[6]; v[5], v[6] = nz, -ny
    trim.v[#trim.v + 1] = v
  end
  -- debris: hull plates and struts strewn along the impact furrow
  local rnd = love and love.math and love.math.newRandomGenerator(150151) or nil
  local function r(a, b) return a + (b - a) * (rnd and rnd:random() or 0.5) end
  for i = 1, lowGfx and 26 or 60 do
    local x, z = r(-600, 900), r(-200, 500)
    local s = r(4, 22)
    local ang = r(0, 2 * pi)
    g:box(-s, -2, -s * 0.6, s, s * 0.25, s * 0.6, (i % 3 == 0) and C.rust or C.gunmetal, 0, function(p) local f = rotY(ang); local q = f(p); return { q[1] + x, q[2], q[3] + z } end)
  end
  -- a dead tube on its dais, half full of sand, near the arch
  g:cyl(240, 160, 14, 14, -2, 6, 20, C.steel, 0, true)
  g:cyl(240, 160, 10, 10, 6, 18, 20, C.rust, 0)
  glow:sphere(0, 60, 0, 1, 4, 2, C.red, 0.3) -- (a faint ember: scale only)
  return { hull = g:mesh(), arch = trim:mesh(), glow = glow:mesh() }
end

return M
