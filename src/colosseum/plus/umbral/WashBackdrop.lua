-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 8: a DESERT WASH's land past the room (coordinator's critique of round 7: "a flat orange
-- backdrop behind Odric's camp scene"). A room's `backdrop = { kind = "mesas", ... }` (plus/prologue/P1Backdrop draws it
-- under the room) is built here instead of P1Backdrop's ring of flat walls:
--   * the BANKS: the desert plain the wash is cut into rises from the room's edges in stepped STRATA (three benches per
--     40 u segment, each higher and further out, banded red / ochre / pale sandstone) up to the plain's rim (`rim` u; the
--     camera's own south side stays LOW so it never covers Wes), sand drifted on the treads, rubble at the feet;
--   * the PLAIN out to the haze (a sand slab at the rim's height) with scattered rock and scrub;
--   * a ring of MESAS and BUTTES on the horizon: flat-topped tables in strata (each layer a little narrower, a cap rock
--     overhanging), spires beside some - the open desert sky view above them.
-- The banks' feet follow the room's levels (ground.levels) so a raised tier meets its own bench. Original geometry
-- (road/RoadGate boxes, vertex colours, CmdlFormat / CmdlMesh like P1Backdrop / umbral/E12Summit); nothing from the disc.
-- Installed once at load: P1Backdrop.build answers kind "mesas" through M.build (P1Backdrop itself is not edited).

local M = {}
M.stats = { builds = 0, boxes = 0, installed = 0 }
local floor, min, max, sin, cos, sqrt = math.floor, math.min, math.max, math.sin, math.cos, math.sqrt

M.KIND = { floor = { 176, 138, 100 }, wall = { 168, 124, 88 }, wall2 = { 132, 94, 66 }, y0 = -4, margin = 0, h = 0 }
local STRATA = { { 150, 82, 56 }, { 176, 112, 72 }, { 196, 152, 104 }, { 128, 70, 50 }, { 164, 100, 66 } }   -- (postgame9: deeper reds, no pastel)
local SAND, SAND2 = { 214, 182, 136 }, { 200, 164, 118 }
local RUBBLE, CAP = { 132, 96, 74 }, { 120, 82, 62 }
local SCRUB = { 112, 112, 70 }

local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash

function M.levelAt(levels, x, z)
  local y = 0
  for _, l in ipairs(levels or {}) do if x >= l[1] and x <= l[3] and z >= l[2] and z <= l[4] and (l[5] or 0) > y then y = l[5] end end
  return y
end

-- the banks (pure; the tests read it): { cx, cz, y0, y1, hw, hd, col, yaw }
function M.banks(spec)
  local out = {}
  local x0, z0, x1, z1 = spec.x0 or -200, spec.z0 or -200, spec.x1 or 200, spec.z1 or 200
  local rim = spec.rim or 120
  local seg = spec.seg or 26
  local inset = spec.inset or 24
  local function side(ax, az, bx, bz, ox, oz, south)
    local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local n = math.max(1, floor(L / seg + 0.5))
    for k = 0, n - 1 do
      local t = (k + 0.5) / n
      local px, pz = ax + (bx - ax) * t, az + (bz - az) * t
      local base = M.levelAt(spec.levels, px - ox * 12, pz - oz * 12)
      local top = south and (spec.southTop or -2) or max(base + 30, rim * 0.45)
      local cum = 0
      for tier = 1, 3 do
        local w = 40 + tier * 30 + hash(k, tier, 5) * 24
        local prev = cum
        cum = cum + w
        local half = L / n / 2 + 3 + hash(k, tier, 7) * 5
        local d, halfN = (cum - inset) / 2, (cum + inset) / 2
        local hw = (ox ~= 0) and halfN or half
        local hd = (oz ~= 0) and halfN or half
        local col = STRATA[(k + tier) % #STRATA + 1]
        local v = 0.88 + hash(k, tier, 25) * 0.2
        if south then
          out[#out + 1] = { px + ox * d, pz + oz * d, -6, top, hw, hd, { col[1] * v, col[2] * v, col[3] * v }, 0, tier = tier, k = k }
        else
          -- postgame9: the bench as a ROCK MASS (a jagged cone, E12Summit.cone: ridged faces, a broken top), not a flat-topped box
          -- (from a low camera a stack of boxes read as pink plates); a box core keeps the silhouette closed underneath
          local rr = math.max(hw, hd) * 0.95
          out[#out + 1] = { px + ox * d, pz + oz * d, -6, top * 0.7, hw * 0.8, hd * 0.8, { col[1] * v * 0.8, col[2] * v * 0.8, col[3] * v * 0.8 }, 0, tier = tier, k = k, core = true }
          out[#out + 1] = { cone = true, x = px + ox * d, z = pz + oz * d, y0 = -6, y1 = top + 10 + hash(k, tier, 6) * 26, r = rr, sides = 7, seed = k * 13 + tier,
            col = { col[1] * v, col[2] * v, col[3] * v }, col2 = STRATA[(k + tier + 2) % #STRATA + 1], tier = tier, k = k }
        end
        -- a band of a second stratum a third of the way up (the layered look)
        if false and not south then
          local bc = STRATA[(k + tier + 2) % #STRATA + 1]
          local by = top * (0.3 + hash(k, tier, 8) * 0.25)
          out[#out + 1] = { px + ox * (d + 1), pz + oz * (d + 1), by, by + 4 + hash(k, tier, 9) * 5, hw + 0.6, hd + 0.6, bc, 0, band = true }
        end
        -- drifted sand on the tread, rubble at the foot of the step
        if spec.treads and hash(k, tier, 11) < 0.6 then   -- (postgame9: off by default - flat plates on the treads read as floating boxes)
          local ds = prev + w * (0.3 + hash(k, tier, 13) * 0.5)
          local along = (hash(k, tier, 15) - 0.5) * half * 1.4
          out[#out + 1] = { px + ox * ds + (oz ~= 0 and along or 0), pz + oz * ds + (ox ~= 0 and along or 0), top, top + 2 + hash(k, tier, 17) * 3,
            8 + hash(k, tier, 19) * 10, 5 + hash(k, tier, 21) * 6, SAND, hash(k, tier, 23) * 3, sand = true }
        end
        if south and hash(k, tier, 27) < 0.5 then
          local ds = prev - 3
          local along = (hash(k, tier, 29) - 0.5) * half * 1.6
          out[#out + 1] = { px + ox * ds + (oz ~= 0 and along or 0), pz + oz * ds + (ox ~= 0 and along or 0), M.levelAt(spec.levels, px, pz) - 2, M.levelAt(spec.levels, px, pz) + 3 + hash(k, tier, 31) * 5,
            3 + hash(k, tier, 33) * 4, 2 + hash(k, tier, 35) * 3, RUBBLE, hash(k, tier, 37) * 3, rubble = true }
        end
        -- postgame9: a ragged skyline - every third segment carries a rock spire (a jagged cone, umbral/E12Summit.cone) on its
        -- bench, and the benches' tops jump unevenly
        if not south and tier >= 2 and hash(k, tier, 41) < 0.45 then
          local ds = prev + w * 0.5
          local along = (hash(k, tier, 43) - 0.5) * half
          local sh = 30 + hash(k, tier, 45) * 60
          out[#out + 1] = { cone = true, x = px + ox * ds + (oz ~= 0 and along or 0), z = pz + oz * ds + (ox ~= 0 and along or 0), y0 = top - 4, y1 = top + sh,
            r = 14 + hash(k, tier, 47) * 16, sides = 6, seed = k * 7 + tier, col = STRATA[(k + tier) % #STRATA + 1], col2 = STRATA[(k + tier + 1) % #STRATA + 1], spireTop = true }
        end
        if south then top = top - 2 else top = top + 10 + hash(k, tier, 39) * 46 end
      end
    end
  end
  side(x0, z0, x1, z0, 0, -1, false)   -- north
  side(x0, z1, x1, z1, 0, 1, true)     -- south (the camera side: low)
  side(x0, z0, x0, z1, -1, 0, false)   -- west
  side(x1, z0, x1, z1, 1, 0, false)    -- east
  for _, c in ipairs({ { x0, z0, -1, -1, false }, { x1, z0, 1, -1, false }, { x0, z1, -1, 1, true }, { x1, z1, 1, 1, true } }) do
    out[#out + 1] = { c[1] + c[3] * 60, c[2] + c[4] * 60, -6, c[5] and (spec.southTop or -2) or rim * 0.8, 90, 90, STRATA[2], 0, corner = true }
  end
  return out
end

-- the plain and the horizon's mesas / buttes (pure). postgame9 (coordinator: "flat pink boxes"): each landform is a
-- STACK of strata - a wide talus foot, then layers that step in unevenly (each shifted and turned a little), a dark cap rock;
-- buttes are narrow towers of the same; a far second ring stands lower and paler. Colours fade toward the sky's HAZE with
-- distance (atmospheric perspective).
local HAZE = { 196, 196, 204 }
local function haze(col, r)
  local k = math.max(0, math.min(0.72, (r - 500) / 2300))
  return { col[1] + (HAZE[1] - col[1]) * k, col[2] + (HAZE[2] - col[2]) * k, col[3] + (HAZE[3] - col[3]) * k }
end
local function landform(out, k, px, pz, r, base, hgt, w, d, yaw, butte, tag)
  -- postgame9 b: the SLOPES as jagged cones (E12Summit.cone: ridged talus faces), the cliff band and CAP ROCK as a short
  -- stack of strata on top - a butte's silhouette (sloped skirts, a sheer band, a flat lid), not a stack of plates
  local h = hgt - base
  local R = math.max(w, d)
  local c1, c2 = haze(STRATA[(k + 1) % #STRATA + 1], r), haze(STRATA[(k + 3) % #STRATA + 1], r)
  out[#out + 1] = { cone = true, x = px, z = pz, y0 = base - 12, y1 = base + h * 0.78, r = R * 0.95, sides = 9, seed = k * 3 + 1, col = c1, col2 = c2, [tag] = k }
  for s = -1, 1, 2 do
    local a = yaw + s * (0.9 + hash(k, s + 3, 61) * 0.5)
    out[#out + 1] = { cone = true, x = px + math.cos(a) * R * 0.55, z = pz + math.sin(a) * R * 0.45, y0 = base - 12, y1 = base + h * (0.42 + hash(k, s + 5, 63) * 0.2),
      r = R * (0.5 + hash(k, s + 7, 65) * 0.2), sides = 7, seed = k * 3 + 2 + s, col = c1, col2 = c2, [tag] = k }
  end
  -- the cliff band (two strata, set back) and the cap
  local y = base + h * 0.7
  local layers = butte and 2 or 3
  for l = 1, layers do
    local y1 = y + h * (0.3 / layers)
    local sh = (butte and 0.42 or 0.5) - 0.05 * l
    out[#out + 1] = { px, pz, y, y1, w * sh, d * sh, haze(STRATA[(k + l) % #STRATA + 1], r), yaw + (hash(k, l, 59) - 0.5) * 0.2, [tag] = k }
    y = y1
  end
  out[#out + 1] = { px, pz, y, y + 5, w * (butte and 0.36 or 0.42), d * (butte and 0.38 or 0.44), haze(CAP, r), yaw, cap = k }
end
function M.horizon(spec)
  local out = {}
  local cx, cz = ((spec.x0 or -200) + (spec.x1 or 200)) / 2, ((spec.z0 or -200) + (spec.z1 or 200)) / 2
  local rim = spec.rim or 120
  local n = spec.mesas or 14
  for k = 1, n do
    local a = (k - 1) / n * 2 * math.pi + hash(k, 1, 41) * 0.35
    local southArc = sin(a) > 0.55
    local r = (southArc and 1100 or 560) + hash(k, 2, 43) * 380   -- (postgame9: nearer - inside the view)
    local px, pz = cx + cos(a) * r, cz + sin(a) * r
    local w = 140 + hash(k, 3, 45) * 220
    local d = 90 + hash(k, 4, 47) * 140
    local hgt = rim + (southArc and 120 or 200) + hash(k, 5, 49) * 220   -- (postgame9: tall - their faces stand above the camera, a skyline)
    local yaw = hash(k, 7, 53) * 3
    landform(out, k, px, pz, r, rim - 10, hgt, w, d, yaw, false, "mesa")
    if hash(k, 9, 59) < 0.6 then   -- a butte beside it
      local sa = a + (hash(k, 10, 61) - 0.5) * 0.6
      local sx, sz = px + cos(sa + 1.57) * (w + 60), pz + sin(sa + 1.57) * (w + 60)
      local sh2 = rim + (hgt - rim) * (0.5 + hash(k, 11, 63) * 0.45)
      local col = haze(STRATA[(k + 2) % #STRATA + 1], r)
      out[#out + 1] = { cone = true, x = sx, z = sz, y0 = rim - 10, y1 = sh2, r = 40 + hash(k, 12, 65) * 30, sides = 7, seed = k + 300, col = col,
        col2 = haze(STRATA[(k + 3) % #STRATA + 1], r), spire = k }   -- a butte as a jagged spire (E12Summit.cone)
    end
  end
  -- the far ring: lower, paler (the haze takes them)
  for k = 1, (spec.far or 18) do
    local a = (k - 1) / (spec.far or 18) * 2 * math.pi + hash(k, 21, 91) * 0.3
    if sin(a) < 0.5 then
      local r = 1300 + hash(k, 22, 93) * 600
      local px, pz = cx + cos(a) * r, cz + sin(a) * r
      landform(out, k + 100, px, pz, r, rim - 10, rim + 160 + hash(k, 23, 95) * 200, 220 + hash(k, 24, 97) * 260, 120 + hash(k, 25, 99) * 120, hash(k, 26, 101) * 3, false, "far")
    end
  end
  -- rock and scrub on the plain
  for k = 1, (spec.scatter or 0) do   -- (postgame9: 0 by default - flat bits on the plain read as boxes)
    local a = hash(k, 1, 71) * 2 * math.pi
    local r = 420 + hash(k, 2, 73) * 900
    local px, pz = cx + cos(a) * r, cz + sin(a) * r
    if sin(a) < 0.55 or r > 700 then
      local isRock = hash(k, 3, 75) < 0.6
      out[#out + 1] = { px, pz, rim - 2, rim + (isRock and (4 + hash(k, 4, 77) * 14) or (2 + hash(k, 4, 77) * 4)),
        isRock and (6 + hash(k, 5, 79) * 14) or (4 + hash(k, 5, 79) * 6), isRock and (5 + hash(k, 6, 81) * 10) or (3 + hash(k, 6, 81) * 5),
        haze(isRock and RUBBLE or SCRUB, r), hash(k, 7, 83) * 3, plainBit = true }
    end
  end
  return out
end

function M.boxes(spec)
  local all = {}
  local cx, cz = ((spec.x0 or -200) + (spec.x1 or 200)) / 2, ((spec.z0 or -200) + (spec.z1 or 200)) / 2
  local rim = spec.rim or 120
  -- the plain (at the rim) and the low ground in front of the mouth (south, under the camera)
  -- (each slab starts past the banks' third bench - about 260 u out from the room's edge - so it never roofs the room)
  local x0, z0, x1, z1 = spec.x0 or -200, spec.z0 or -200, spec.x1 or 200, spec.z1 or 200
  local out = 250
  all[#all + 1] = { cx, z0 - out - 1300, rim - 4, rim - 2, 3200, 1300, haze(SAND2, 900), 0, plain = true }                       -- north
  all[#all + 1] = { x0 - out - 1300, cz, rim - 4, rim - 2, 1300, 1900, SAND2, 0, plain = true }                       -- west
  all[#all + 1] = { x1 + out + 1300, cz, rim - 4, rim - 2, 1300, 1900, SAND2, 0, plain = true }                       -- east
  all[#all + 1] = { cx, z1 + 40 + 900, -8, -4, (x1 - x0) / 2 + out, 900, SAND, 0, plain = true }                      -- the low ground south of the mouth
  for _, list in ipairs({ M.banks(spec), M.horizon(spec) }) do for _, b in ipairs(list) do all[#all + 1] = b end end
  return all
end

function M.build(spec)
  if spec.land then return nil end -- cpmap2: `land` = the room draws its own cliffs, far ridge + ground past the edge (polish/LandEdge2)
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local list = M.boxes(spec)
  local okE, E12 = pcall(require, "src.colosseum.plus.umbral.E12Summit")
  for _, b in ipairs(list) do
    if b.cone then if okE then E12.cone(B, b) end else RG.box(B, fr, b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] or 0) end
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.builds = M.stats.builds + 1
  M.stats.boxes = #list
  return ok and mesh or nil
end

function M.install()
  local ok, P = pcall(require, "src.colosseum.plus.prologue.P1Backdrop")
  if not ok or type(P) ~= "table" then return false end
  P.KINDS.mesas = P.KINDS.mesas or M.KIND
  if rawget(P, "_pg8mesas") then return true end
  local orig = P.build
  P.build = function(spec)
    if type(spec) == "table" and spec.kind == "mesas" then return M.build(spec) end
    return orig(spec)
  end
  rawset(P, "_pg8mesas", true)
  M.stats.installed = M.stats.installed + 1
  return true
end
M.install()

return M
