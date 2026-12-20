-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 1: the UMBRAL lab pieces rebuilt (E17 / LQ14's dark labs, plus/umbral/UmbralLook). Same
-- footprints and anchors as the coded originals (the pods' glass, the tubes' lamps, the wheels' pointer), built from
-- plus/modelsplus/MpKit. Installed by one "-- modelsplus1" line at the end of UmbralLook (M.install(UmbralLook)):
--   podSteel     CAPTIVE POD: a bevelled plinth with a hazard edge, a chamfered footing with a bolt ring, lower /
--                upper collars, three cage uprights outside the glass, a domed cap with the socket's flange, the dosing
--                hoses with clamp rings, a status panel facing the camera
--   tubeFittings TUBE FITTINGS: flanged clamp collars with bolt tabs; bevelled junction boxes with corner bolts and a
--                bezel round the status lamp (the lamps' list is the original's)
--   wheelVerts   VALVE WHEEL: a knurled rim, tapered spokes, the hub and nut, a backing flange on its stem, the white
--                pointer with an arrowhead (same rest angle and radius)
--   filmFrame    FILM FRAME: bevelled posts on bolted base plates with a seal channel, the header with a cable tray,
--                two warning lamp housings, hazard bands and the brass seal plate
-- M.OFF (MpKit.OFF) falls back to the originals (before / after shots).
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus = K.bbox, K.lathe, K.tube, K.torus

local STEEL = { 0.345, 0.337, 0.384, 1 }
local STEEL_D = { 0.204, 0.196, 0.235, 1 }
local STEEL_L = { 0.46, 0.45, 0.5, 1 }
local BRASS = { 0.47, 0.39, 0.27, 1 }
local BLACK = { 0.11, 0.105, 0.125, 1 }
local RED = { 0.62, 0.1, 0.08, 1 }

-- ---- CAPTIVE POD ---------------------------------------------------------------------------------------------------------
function M.podSteel(v, p)
  local n0 = #v
  local x, z, r, h = p.x, p.z, p.r or 10, p.h or 26
  K.begin(0, { seed = floor(x + z), grime = 0.1, aoH = 8 })
  -- the plinth: two bevelled steps, a hazard band on its camera edge
  bbox(v, x - r - 5, 0, z - r - 5, x + r + 5, 1.4, z + r + 5, { 0.13, 0.12, 0.15, 1 }, 0.4)
  K.hazard(v, x - r - 4.4, 0.25, x + r + 4.4, 1.15, z + r + 5.05, 2.2)
  -- the footing (chamfered), its bolt ring, the lower collar (glass seat at r)
  lathe(v, x, z, { { r + 3.4, 1.4 }, { r + 3.4, 2.6 }, { r + 2.2, 4 }, { r + 1.9, 4 }, { r + 1.9, 6.2 }, { r - 0.4, 6.2 } }, 24, STEEL_D,
    { sharp = true, cols = { STEEL_D, STEEL_D, STEEL, STEEL, STEEL } })
  K.boltRing(v, x, z, r + 3.0, 2.2, 14, 0.55, STEEL_L)
  -- the upper collar + domed cap + socket flange
  lathe(v, x, z, { { r - 0.4, h + 6 }, { r + 1.9, h + 6 }, { r + 2.2, h + 6.6 }, { r + 2.2, h + 9.4 }, { r + 1.6, h + 10 } }, 24, STEEL, { sharp = true })
  local prof = {}
  K.domeProf(prof, r + 1.6, h + 10, 3.2, 4, 2.8)
  prof[#prof + 1] = { 2.8, h + 13.6 }
  lathe(v, x, z, prof, 20, STEEL_D)
  K.cyl(v, x, z, 2.5, h + 13.2, h + 15, 10, STEEL, 0.4)
  lathe(v, x, z, { { 2.5, h + 15 }, { 3.6, h + 15 }, { 3.6, h + 15.8 }, { 2.2, h + 15.8 } }, 10, STEEL_L, { sharp = true })
  K.boltRing(v, x, z, r + 2.35, h + 8, 12, 0.5, STEEL_L)
  -- three cage uprights outside the glass (none on the camera side)
  for _, a in ipairs({ pi * 0.5, pi, pi * 1.5 }) do
    local ux, uz = x + sin(a) * (r + 1.3), z + cos(a) * (r + 1.3)
    bbox(v, ux - 0.8, 6, uz - 0.8, ux + 0.8, h + 6, uz + 0.8, STEEL_D, 0.3)
  end
  -- the dosing hoses down the back (clamp rings), into a manifold box on the plinth
  for s = -1, 1, 2 do
    local pts = { { x + s * r * 0.55, h + 11, z - r * 0.55 }, { x + s * (r + 2.6), h + 6, z - r * 0.7 }, { x + s * (r + 2.6), 8, z - r * 0.7 }, { x + s * (r * 0.5), 2.8, z - r - 2.4 } }
    tube(v, pts, 0.8, 6, BLACK)
    for _, t in ipairs({ 0.35, 0.7 }) do
      local yy = h + 6 - (h - 2) * t
      K.cyl(v, x + s * (r + 2.6), z - r * 0.7, 1.15, yy - 0.5, yy + 0.5, 8, STEEL_L, 0.2)
    end
  end
  bbox(v, x - r * 0.7, 1.4, z - r - 4.6, x + r * 0.7, 4.6, z - r - 1.4, STEEL_D, 0.5)
  -- the status panel on the footing (dark screen, a keypad) toward the camera
  bbox(v, x - 3.4, 1.4, z + r + 2.6, x + 3.4, 6.4, z + r + 4.2, STEEL, 0.4)
  K.glow(v, x - 2.6, 3.8, x + 0.6, 5.8, z + r + 4.25, { 0.08, 0.06, 0.12, 1 })
  for q = 0, 2 do K.glow(v, x + 1.2 + q * 0.6, 2.4, x + 1.6 + q * 0.6, 5.6, z + r + 4.25, { 0.3, 0.3, 0.34, 1 }) end
  K.note("pod", v, n0)
end

-- ---- TUBE FITTINGS ------------------------------------------------------------------------------------------------------
function M.tubeFittings(v, tb, lamps)
  local n0 = #v
  local r = tb.r or 2.2
  K.begin(0, { seed = 7, grime = 0.08, aoH = 10, aoK = 0.15 })
  for i = 1, #tb.pts - 1 do
    local a, b = tb.pts[i], tb.pts[i + 1]
    local ax, ay, az, bx, by, bz = a[1], a[2] or 0, a[3], b[1], b[2] or 0, b[3]
    local l = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2 + (bz - az) ^ 2)
    if l > 0.01 then
      local dx, dy, dz = (bx - ax) / l, (by - ay) / l, (bz - az) / l
      local s = 18
      while s < l - 6 do
        local cx, cy, cz = ax + dx * s, ay + dy * s, az + dz * s
        -- a flanged collar: a thick middle, two thin flanges
        tube(v, { { cx - dx * 1.6, cy - dy * 1.6, cz - dz * 1.6 }, { cx - dx * 1.0, cy - dy * 1.0, cz - dz * 1.0 }, { cx + dx * 1.0, cy + dy * 1.0, cz + dz * 1.0 }, { cx + dx * 1.6, cy + dy * 1.6, cz + dz * 1.6 } },
          { r + 1.25, r + 0.8, r + 0.8, r + 1.25 }, 10, STEEL_D)
        -- the bolt tabs (up / down of the collar, a bolt each)
        local tx, ty, tz = 0, 1, 0
        if abs(dy) > 0.9 then tx, ty, tz = 1, 0, 0 end
        for _, sg in ipairs({ -1, 1 }) do
          local px, py, pz = cx + tx * sg * (r + 1.6), cy + ty * sg * (r + 1.6), cz + tz * sg * (r + 1.6)
          bbox(v, px - 1, py - 1, pz - 1, px + 1, py + 1, pz + 1, STEEL, 0.3)
        end
        s = s + 36
      end
    end
    if i > 1 and not tb.noBoxes then
      local q = 1.25 * r + 1.6
      local y = a[2] or 0
      bbox(v, a[1] - q, y - q, a[3] - q, a[1] + q, y + q, a[3] + q, { 0.2, 0.19, 0.23, 1 }, q * 0.18)
      for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do K.bolt(v, a[1] + c[1] * q * 0.72, y + c[2] * q * 0.72, a[3] + q, "z", 0.45, STEEL_L) end
      torus(v, a[1], y + q * 0.3, a[3] + q + 0.15, max(0.7, q * 0.28), 0.25, "z", 10, 4, STEEL_L)
      if lamps then lamps[#lamps + 1] = { a[1], y + q * 0.3, a[3] + q + 0.4, tube = tb.id } end
    end
  end
  K.note("fittings", v, n0)
end

-- ---- VALVE WHEEL ------------------------------------------------------------------------------------------------------------
function M.wheelVerts(v, w, ang)
  local n0 = #v
  local R = w.r or 7
  local x, y, z = w.x, w.y or 20, w.z
  K.begin(y - 20, { seed = 3, grime = 0.05, aoK = 0 })
  -- the backing flange on its stem (behind the wheel)
  tube(v, { { x, y, z - 6 }, { x, y, z - 1.2 } }, 1.3, 8, STEEL_D)
  K.wheel(v, x, y, z, R, ang, { 0.66, 0.11, 0.08, 1 }, { 0.3, 0.28, 0.32, 1 }, { seg = 18, knurl = 8, rim = 0.95 })
  -- the pointer: a white arrow along the first spoke, past the rim, its head a flat triangle
  local a = ang
  local ex, ey = x + cos(a) * (R + 3), y + sin(a) * (R + 3)
  tube(v, { { x + cos(a) * (R - 1), y + sin(a) * (R - 1), z + 1.3 }, { ex, ey, z + 1.3 } }, 0.6, 5, { 0.95, 0.93, 0.85, 1 })
  local px, py = -sin(a), cos(a)
  K.face(v, { { ex + px * 1.6, ey + py * 1.6, z + 1.35 }, { ex - px * 1.6, ey - py * 1.6, z + 1.35 }, { ex + cos(a) * 2.6, ey + sin(a) * 2.6, z + 1.35 } }, { 0, 0, 1 }, { 0.95, 0.93, 0.85, 1 })
  K.note("wheel", v, n0)
  return v
end

-- ---- FILM FRAME ---------------------------------------------------------------------------------------------------------------
function M.filmFrame(v, fm)
  local n0 = #v
  local h = fm.h or 40
  K.begin(0, { seed = floor(fm.x0), grime = 0.1, aoH = 12 })
  for _, s in ipairs({ { fm.x0 - 4, fm.x0 }, { fm.x1, fm.x1 + 4 } }) do
    bbox(v, s[1] - 1.6, 0, fm.z - 4.6, s[2] + 1.6, 1.2, fm.z + 4.6, BLACK, 0.3)
    K.bolt(v, s[1] - 0.6, 1.2, fm.z + 3.4, "y", 0.5, STEEL_L); K.bolt(v, s[2] + 0.6, 1.2, fm.z + 3.4, "y", 0.5, STEEL_L)
    bbox(v, s[1], 1.2, fm.z - 3, s[2], h + 4, fm.z + 3, STEEL_D, 0.6)
    -- the seal channel (dark slot on the post's inner face)
    local inner = s[1] == fm.x0 - 4 and s[2] or s[1]
    local sx = s[1] == fm.x0 - 4 and 1 or -1
    bbox(v, inner - (sx > 0 and 0.2 or -0.2) - 0.4, 2, fm.z - 0.9, inner + (sx > 0 and 0.2 or -0.2) + 0.4, h, fm.z + 0.9, BLACK, 0)
    K.hazard(v, s[1] + 0.3, 4, s[2] - 0.3, 12, fm.z + 3.05, 1.4)
  end
  -- the header: bevelled beam, a cable tray on top, two warning lamp housings, the brass seal plate
  bbox(v, fm.x0 - 5, h, fm.z - 3.4, fm.x1 + 5, h + 5.4, fm.z + 3.4, STEEL, 0.7)
  bbox(v, fm.x0 - 3, h + 5.4, fm.z - 2.4, fm.x1 + 3, h + 6.6, fm.z + 2.4, STEEL_D, 0.2)
  tube(v, { { fm.x0 - 3, h + 7.2, fm.z }, { fm.x1 + 3, h + 7.2, fm.z } }, 0.7, 6, BLACK)
  tube(v, { { fm.x0 - 3, h + 7.4, fm.z + 1.4 }, { fm.x1 + 3, h + 7.4, fm.z + 1.4 } }, 0.5, 6, { 0.45, 0.12, 0.1, 1 })
  for _, lx in ipairs({ fm.x0 - 2, fm.x1 + 2 }) do
    K.cyl(v, lx, fm.z + 1.2, 1.5, h + 5.4, h + 8.6, 10, BLACK, 0.3)
    lathe(v, lx, fm.z + 1.2, { { 1.2, h + 8.6 }, { 1.25, h + 9.6 }, { 0.6, h + 10.4 } }, 10, { 0.95, 0.55, 0.15, 1 }, { cap1 = { 0.95, 0.55, 0.15, 1 } })
  end
  local mx = (fm.x0 + fm.x1) / 2
  bbox(v, mx - 6, h + 1, fm.z + 3, mx + 6, h + 5, fm.z + 4.2, BRASS, 0.4)
  K.bolts(v, mx - 5, h + 1.8, fm.z + 4.2, mx + 5, h + 1.8, fm.z + 4.2, 2, "z", 0.4, STEEL_L)
  K.bolts(v, mx - 5, h + 4.2, fm.z + 4.2, mx + 5, h + 4.2, fm.z + 4.2, 2, "z", 0.4, STEEL_L)
  K.hazard(v, fm.x0 - 4.4, h + 0.6, mx - 7, h + 4.6, fm.z + 3.45, 2.6)
  K.hazard(v, mx + 7, h + 0.6, fm.x1 + 4.4, h + 4.6, fm.z + 3.45, 2.6)
  K.note("film", v, n0)
end

-- ---- modelsplus2: the TRENCH LIP (four thin boxes -> a bevelled steel coping with bolts, a hazard band on its camera face,
-- corner caps) - the same frame (w 2.2 out, 1.2 high) round the trench
function M.trenchLip(v, tr)
  local n0 = #v
  local x0, z0, x1, z1 = tr.x0, tr.z0, tr.x1, tr.z1
  local w, hgt = 2.2, 1.2
  K.begin(0, { seed = floor(x0 + z1), grime = 0.12, aoH = 3, aoK = 0.2 })
  bbox(v, x0 - w, 0, z0 - w, x1 + w, hgt, z0, STEEL_D, 0.35)
  bbox(v, x0 - w, 0, z1, x1 + w, hgt, z1 + w, STEEL_D, 0.35)
  bbox(v, x0 - w, 0, z0, x0, hgt, z1, STEEL_D, 0.35)
  bbox(v, x1, 0, z0, x1 + w, hgt, z1, STEEL_D, 0.35)
  K.hazard(v, x0 - w + 0.3, 0.15, x1 + w - 0.3, hgt - 0.15, z1 + w + 0.02, 2.0)
  for _, c in ipairs({ { x0 - w, z0 - w }, { x1, z0 - w }, { x0 - w, z1 }, { x1, z1 } }) do bbox(v, c[1] - 0.2, hgt - 0.1, c[2] - 0.2, c[1] + w + 0.2, hgt + 0.5, c[2] + w + 0.2, STEEL, 0.2) end
  local L = x1 - x0
  local nb = max(2, floor(L / 10))
  K.bolts(v, x0 + 2, hgt, z0 - w * 0.5, x1 - 2, hgt, z0 - w * 0.5, nb, "y", 0.35, STEEL_L)
  K.bolts(v, x0 + 2, hgt, z1 + w * 0.5, x1 - 2, hgt, z1 + w * 0.5, nb, "y", 0.35, STEEL_L)
  K.note("trench", v, n0)
end

M.NAMES = { "podSteel", "tubeFittings", "wheelVerts", "filmFrame", "trenchLip" } -- modelsplus2: + the trench lip
function M.install(UL)
  if not UL or UL._mp1 then return end
  UL._mp1 = { orig = {} }
  for _, nm in ipairs(M.NAMES) do
    local orig, new = UL[nm], M[nm]
    if orig and new then
      UL._mp1.orig[nm] = orig
      UL[nm] = function(...)
        if K.OFF then return orig(...) end
        K.LOW = K.lowGfx()
        return new(...)
      end
    end
  end
end
return M
