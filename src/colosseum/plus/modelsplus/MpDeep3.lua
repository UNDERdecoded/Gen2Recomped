-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 3: the DEEP LAB's inline pieces rebuilt (LQ12, plus/deeplab/DeepLook.draw3d - COLOSSEUM_PLUS.md 30.2
-- "DeepLook pylons, laser posts, vault pivot / dial", R5). DeepLook draws them as plain boxes every frame; here:
--   STATIC (one mesh per room, built once: MpKit's bevelled / lathed parts with the TEV-like baked light)
--     plate slab    a two-layer riveted slab: a dark base course, a tread top inset inside the glowing rim, corner bolts,
--                   copper winding bands on the camera face (the rim + chevron stay DeepLook's: they pulse)
--     charge post   a bolted plinth, an octagonal column, five ceramic insulator discs, a flanged cap (the crown glow
--                   stays DeepLook's)
--     emitter post  a footed column with panel seams, a cable conduit, three lens housings aimed along the curtain, a cap
--                   (the lamp band stays DeepLook's)
--     vault pivot   a plinth, two raked legs, the knife-edge hub across the beam, bolts
--     ingot rack    legs, rails, slatted top with cradle stops
--     dial cabinet  a plinth, the cabinet, a round gauge with ticks and a needle, a hood over the two lamps
--   PER FRAME (they move)
--     shutter       a roll-up door: ribbed slats rising with the lift, side guide rails, a bottom bar with a handle, the roll box
--     pan           three hanger rods from the beam's hook down to a lathed dish
--     ingot         a tapered cast bar (top narrower) with a bevelled rim
-- Hooked by "-- modelsplus3" lines in DeepLook (REGISTEEL's file; owner idle this round): each returns false when
-- MpKit.OFF or DeepLook.MP3_OFF is set and the original boxes draw again (before / after).
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { staticBuilds = 0, staticTris = 0, frames = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl

local STEEL, STEEL_D, STEEL_L = { 0.42, 0.43, 0.46, 1 }, { 0.26, 0.26, 0.29, 1 }, { 0.62, 0.63, 0.66, 1 }
local COPPER, CERAMIC, BRASS = { 0.62, 0.36, 0.2, 1 }, { 0.82, 0.8, 0.74, 1 }, { 0.72, 0.58, 0.3, 1 }
local PAINT = { 0.36, 0.33, 0.3, 1 }

function M.on()
  if K.OFF then return false end
  local DL = package.loaded["src.colosseum.plus.deeplab.DeepLook"]
  return not (DL and DL.MP3_OFF)
end

-- ---- static pieces (pure) ---------------------------------------------------------------------------------------------------------
function M.plateSlab(v, x0, z0, x1, z1, y)
  local n0 = #v
  K.begin(y, { seed = floor(x0 * 3 + z0), grime = 0.1, aoH = 3, aoK = 0.2 })
  bbox(v, x0 + 1.5, y, z0 + 1.5, x1 - 1.5, y + 1.7, z1 - 1.5, STEEL_D, 0.5)
  -- the tread top inside the rim strips (rims at +1 .. +3.2 from the cell edge)
  bbox(v, x0 + 3.4, y + 1.5, z0 + 3.4, x1 - 3.4, y + 2.2, z1 - 3.4, STEEL, 0.35)
  local w = x1 - x0 - 8
  for k = 1, 3 do -- raised tread bars
    local zz = z0 + 4 + (z1 - z0 - 8) * k / 4
    bbox(v, x0 + 5, y + 2.2, zz - 0.4, x0 + 5 + w * 0.22, y + 2.45, zz + 0.4, STEEL_L, 0)
    bbox(v, x1 - 5 - w * 0.22, y + 2.2, zz - 0.4, x1 - 5, y + 2.45, zz + 0.4, STEEL_L, 0)
  end
  for _, q in ipairs({ { x0 + 4.6, z0 + 4.6 }, { x1 - 4.6, z0 + 4.6 }, { x1 - 4.6, z1 - 4.6 }, { x0 + 4.6, z1 - 4.6 } }) do
    K.bolt(v, q[1], y + 2.2, q[2], "y", 0.55, STEEL_L)
  end
  -- copper windings on the camera face
  for k = 0, 4 do
    local xx = x0 + 4 + (x1 - x0 - 8) * (k + 0.5) / 5
    bbox(v, xx - 1.6, y + 0.3, z1 - 1.75, xx + 1.6, y + 1.4, z1 - 1.3, COPPER, 0)
  end
  K.note("deep_plate", v, n0)
  return v
end
function M.postBody(v, px, pz, y)
  local n0 = #v
  K.begin(y, { seed = floor(px + pz), grime = 0.1, aoH = 10, aoK = 0.25 })
  bbox(v, px - 5, y, pz - 5, px + 5, y + 2, pz + 5, STEEL_D, 0.5)
  for _, q in ipairs({ { -3.8, -3.8 }, { 3.8, -3.8 }, { 3.8, 3.8 }, { -3.8, 3.8 } }) do K.bolt(v, px + q[1], y + 2, pz + q[2], "y", 0.5, STEEL_L) end
  lathe(v, px, pz, { { 3.6, y + 2 }, { 3.4, y + 3 }, { 2.4, y + 3.6 }, { 2.4, y + 17.4 } }, 8, STEEL, { faceted = true })
  for k = 0, 4 do -- the insulator stack
    local yy = y + 5 + k * 2.6
    lathe(v, px, pz, { { 2.5, yy - 0.6 }, { 3.6, yy - 0.2 }, { 3.7, yy + 0.2 }, { 2.5, yy + 0.6 } }, 12, CERAMIC, {})
  end
  lathe(v, px, pz, { { 2.4, y + 17.4 }, { 5.5, y + 18 }, { 5.5, y + 19.4 }, { 3.2, y + 20 } }, 12, STEEL_D, { sharp = true, cap1 = STEEL_D })
  K.note("deep_post", v, n0)
  return v
end
-- an emitter post at (x, z); (dx, dz) = the curtain's direction (unit, along the beams)
function M.emitterBody(v, x, z, dx, dz)
  local n0 = #v
  K.begin(0, { seed = floor(x - z), grime = 0.12, aoH = 14, aoK = 0.25 })
  bbox(v, x - 6, 0, z - 6, x + 6, 2.4, z + 6, STEEL_D, 0.6)
  bbox(v, x - 4, 2.4, z - 4, x + 4, 29.8, z + 4, PAINT, 0.6)
  for _, yy in ipairs({ 10.8, 19 }) do bbox(v, x - 4.25, yy - 0.3, z - 4.25, x + 4.25, yy + 0.3, z + 4.25, STEEL_D, 0.15) end
  bbox(v, x - 4.4, 33, z - 4.4, x + 4.4, 36, z + 4.4, STEEL_D, 0.5)
  lathe(v, x, z, { { 3.2, 36 }, { 2.2, 37.6 }, { 0.6, 38.2 } }, 8, STEEL, { faceted = true })
  -- the conduit down the back face (away from the beams' direction) into the foot
  local bx, bz = x - dx * 4.8, z - dz * 4.8
  tube(v, { { bx, 0.2, bz }, { bx, 2.6, bz }, { bx, 31, bz } }, 0.8, 6, { 0.18, 0.18, 0.2, 1 })
  for _, yy in ipairs({ 8, 16, 24 }) do torus(v, bx, yy, bz, 1.05, 0.25, "y", 8, 3, STEEL_L) end
  -- lens housings at three beam heights aimed along (dx, dz)
  for _, hh in ipairs({ 7, 15, 23 }) do
    local fx, fz = x + dx * 4, z + dz * 4
    tube(v, { { fx, hh, fz }, { fx + dx * 2.2, hh, fz + dz * 2.2 } }, 1.7, 10, STEEL_D, { caps = true })
    tube(v, { { fx + dx * 2.2, hh, fz + dz * 2.2 }, { fx + dx * 2.5, hh, fz + dz * 2.5 } }, 1.15, 10, { 0.55, 0.12, 0.1, 1 }, { caps = true })
  end
  K.note("deep_emitter", v, n0)
  return v
end
function M.pivot(v, px, pz)
  local n0 = #v
  K.begin(0, { seed = floor(px + pz * 2), grime = 0.1, aoH = 16, aoK = 0.25 })
  bbox(v, px - 12, 0, pz - 9, px + 12, 3, pz + 9, STEEL_D, 0.8)
  K.bolts(v, px - 10, 3, pz + 7.4, px + 10, 3, pz + 7.4, 4, "y", 0.6, STEEL_L)
  K.bolts(v, px - 10, 3, pz - 7.4, px + 10, 3, pz - 7.4, 4, "y", 0.6, STEEL_L)
  for _, s in ipairs({ -1, 1 }) do
    tube(v, { { px - 8, 3, pz + s * 6 }, { px - 1.5, 29, pz + s * 4 } }, 1.4, 6, STEEL)
    tube(v, { { px + 8, 3, pz + s * 6 }, { px + 1.5, 29, pz + s * 4 } }, 1.4, 6, STEEL)
    bbox(v, px - 3, 27.5, pz + s * 4 - 1.2, px + 3, 31, pz + s * 4 + 1.2, STEEL_D, 0.4)
  end
  tube(v, { { px, 32, pz - 5.6 }, { px, 32, pz + 5.6 } }, 2.4, 12, STEEL_L, { caps = true })
  K.bolt(v, px, 32, pz + 5.6, "z", 0.9, BRASS)
  K.note("deep_pivot", v, n0)
  return v
end
function M.rack(v, rx, rz)
  local n0 = #v
  K.begin(0, { seed = floor(rx + rz), grime = 0.12, aoH = 8, aoK = 0.25 })
  local wood = { 0.44, 0.34, 0.24, 1 }
  for _, sx in ipairs({ -24, 24 }) do for _, sz in ipairs({ -4.6, 4.6 }) do bbox(v, rx + sx - 1.2, 0, rz + sz - 1.2, rx + sx + 1.2, 11, rz + sz + 1.2, STEEL_D, 0.3) end end
  for _, sz in ipairs({ -4.6, 4.6 }) do bbox(v, rx - 26, 9, rz + sz - 1.4, rx + 26, 11, rz + sz + 1.4, STEEL, 0.4) end
  bbox(v, rx - 25, 2.4, rz - 4.6, rx + 25, 3.4, rz + 4.6, STEEL_D, 0.3)
  for k = 0, 5 do
    local xx = rx - 22 + k * 8.8
    bbox(v, xx - 4.1, 11, rz - 6, xx + 4.1, 12, rz + 6, K.sh(wood, 0.92 + 0.14 * K.hash(k, 2, 3)), 0.25)
    bbox(v, xx + 4.1, 11.8, rz - 5.4, xx + 4.4, 13.2, rz + 5.4, STEEL_L, 0.1)
  end
  K.note("deep_rack", v, n0)
  return v
end
-- a flat disc facing +z at (x, y, z) radius r (a fan)
local function discZ(v, x, y, z, r, seg, c)
  for k = 0, seg - 1 do
    local a0, a1 = k / seg * 2 * pi, (k + 1) / seg * 2 * pi
    K.face(v, { { x, y, z }, { x + cos(a0) * r, y + sin(a0) * r, z }, { x + cos(a1) * r, y + sin(a1) * r, z } }, { 0, 0, 1 }, c)
  end
end
function M.dial(v, dx, dz)
  local n0 = #v
  K.begin(0, { seed = floor(dx - dz), grime = 0.1, aoH = 14, aoK = 0.25 })
  bbox(v, dx - 12, 0, dz - 4.4, dx + 12, 2.2, dz + 4.4, STEEL_D, 0.5)
  bbox(v, dx - 10, 2.2, dz - 3, dx + 10, 29, dz + 3, PAINT, 0.7)
  bbox(v, dx - 10.6, 29, dz - 3.6, dx + 10.6, 30.6, dz + 5.2, STEEL_D, 0.4)
  local gy, gz = 12.5, dz + 3.05
  discZ(v, dx, gy, gz, 6, K.seg(18), CERAMIC)
  torus(v, dx, gy, gz + 0.3, 6.3, 0.65, "z", 18, 5, BRASS)
  for k = 0, 8 do
    local a = pi * 1.25 - k / 8 * pi * 1.5
    local cx, cy = dx + cos(a) * 4.9, gy + sin(a) * 4.9
    bbox(v, cx - 0.3, cy - 0.3, gz, cx + 0.3, cy + 0.3, gz + 0.25, { 0.12, 0.12, 0.14, 1 }, 0.05)
  end
  tube(v, { { dx, gy, gz + 0.35 }, { dx + 3.6, gy + 2.2, gz + 0.35 } }, 0.28, 4, { 0.7, 0.12, 0.08, 1 })
  K.bolt(v, dx, gy, gz + 0.35, "z", 0.6, STEEL_L)
  K.grille(v, dx - 7, 4.5, dx + 7, 8.5, dz + 3.05, 4, STEEL)
  K.note("deep_dial", v, n0)
  return v
end

-- ---- per-frame pieces (pure) ------------------------------------------------------------------------------------------------------
-- the roll-up shutter: box x0..x1 / z0..z1 (z1 = the camera face), bottom edge yb, top h
function M.shutter(v, x0, z0, x1, z1, yb, h)
  if not M.on() then return false end
  local n0 = #v
  K.begin(0, { seed = floor(x0 + z0), grime = 0.12, aoH = h, aoK = 0.18 })
  local zc = (z0 + z1) / 2
  -- the guide rails (fixed) and the roll box over the opening
  for _, gx in ipairs({ x0, x1 }) do bbox(v, gx - 2.2, 0, z0 - 0.5, gx + 2.2, h, z1 + 0.5, STEEL_D, 0.5) end
  bbox(v, x0 - 2.6, h, z0 - 1.2, x1 + 2.6, h + 4.6, z1 - 0.6, STEEL, 0.9)
  -- the curtain: a back sheet and ribs every 3 u from yb up
  if h - yb > 0.5 then
    bbox(v, x0 + 1, yb, zc - 1.6, x1 - 1, h, zc + 1.6, { 0.4, 0.39, 0.41, 1 }, 0.2)
    local nR = max(1, floor((h - yb) / 3))
    for k = 0, nR - 1 do
      local yy = yb + 1.5 + k * 3
      if yy < h - 0.6 then tube(v, { { x0 + 1, yy, zc + 1.6 }, { x1 - 1, yy, zc + 1.6 } }, 0.75, 4, (k % 4 == 0) and { 0.3, 0.3, 0.32, 1 } or { 0.5, 0.49, 0.5, 1 }) end
    end
    -- the bottom bar and the handle
    bbox(v, x0 + 0.6, yb, zc - 2.2, x1 - 0.6, yb + 2, zc + 2.2, STEEL_D, 0.4)
    tube(v, { { (x0 + x1) / 2 - 4, yb + 1, zc + 2.2 }, { (x0 + x1) / 2 - 4, yb + 1, zc + 3.4 }, { (x0 + x1) / 2 + 4, yb + 1, zc + 3.4 }, { (x0 + x1) / 2 + 4, yb + 1, zc + 2.2 } }, 0.4, 5, STEEL_L)
    if yb < 0.5 then K.hazard(v, x0 + 1, yb + 2.2, x1 - 1, yb + 4.2, zc + 2.45, 3) end
  end
  K.note("deep_shutter", v, n0)
  return true
end
-- a pan hanging from the beam's hook (hx, hy) at pz: three hanger rods, a ring, the dish at hy - 16 .. hy - 14
function M.pan(v, hx, hy, pz)
  if not M.on() then return false end
  local n0 = #v
  K.begin(hy - 16, { seed = floor(hx), grime = 0.06, aoK = 0 })
  K.bolt(v, hx, hy - 0.5, pz, "y", 0.9, STEEL_L)
  for k = 0, 2 do
    local a = k / 3 * 2 * pi + pi / 6
    tube(v, { { hx, hy - 1, pz }, { hx + cos(a) * 8, hy - 14.2, pz + sin(a) * 8 } }, 0.22, 3, { 0.3, 0.3, 0.32, 1 })
  end
  lathe(v, hx, pz, { { 0.01, hy - 16.2 }, { 6, hy - 16.1 }, { 8.6, hy - 15.2 }, { 9.2, hy - 14 }, { 8.6, hy - 14 }, { 6, hy - 15.1 }, { 0.01, hy - 15.2 } }, K.seg(14), { 0.6, 0.52, 0.36, 1 }, {})
  K.note("deep_pan", v, n0)
  return true
end
-- an ingot: a tapered bar centred at (x, z) on y0, half-sizes hw / hd at the foot, height h
function M.ingot(v, x, y0, z, hw, hd, h)
  if not M.on() then return false end
  K.begin(y0, { seed = floor(x * 7 + z), grime = 0.05, aoH = 2, aoK = 0.15 })
  local c = { 0.66, 0.64, 0.7, 1 }
  local tw, td = hw * 0.78, hd * 0.74
  local b = { { x - hw, y0, z - hd }, { x + hw, y0, z - hd }, { x + hw, y0, z + hd }, { x - hw, y0, z + hd } }
  local t = { { x - tw, y0 + h, z - td }, { x + tw, y0 + h, z - td }, { x + tw, y0 + h, z + td }, { x - tw, y0 + h, z + td } }
  K.face(v, { t[1], t[4], t[3], t[2] }, { 0, 1, 0 }, K.sh(c, 1.12))
  local nz = (hd - td) / h
  local nx = (hw - tw) / h
  K.face(v, { b[4], b[3], t[3], t[4] }, { 0, nz, 1 }, c)
  K.face(v, { b[2], b[1], t[1], t[2] }, { 0, nz, -1 }, c)
  K.face(v, { b[3], b[2], t[2], t[3] }, { 1, nx, 0 }, c)
  K.face(v, { b[1], b[4], t[4], t[1] }, { -1, nx, 0 }, c)
  -- a stamped mark on the top
  bbox(v, x - tw * 0.4, y0 + h, z - td * 0.3, x + tw * 0.4, y0 + h + 0.15, z + td * 0.3, K.sh(c, 0.8), 0.05)
  return true
end

-- ---- the static mesh per room -----------------------------------------------------------------------------------------------------
-- the room's static verts from its deep def `d` (DeepField's grid / rect helpers D)
function M.staticVerts(d, D)
  local v = {}
  local grid, mg = D.grid(d)
  if grid then
    local Rules = require("src.colosseum.plus.deeplab.DeepRules")
    local C, y = mg.cell, mg.y or 0
    for r = 1, grid.h do
      for c = 1, grid.w do
        local cell = Rules.cell(grid, r, c)
        local cx, cz = Rules.cellCenter(mg, r, c)
        if cell and cell.kind == "plate" then M.plateSlab(v, cx - C / 2, cz - C / 2, cx + C / 2, cz + C / 2, y)
        elseif cell and cell.kind == "post" then M.postBody(v, cx - C / 2 + 6, cz - C / 2 + 6, y) end
      end
    end
  end
  local cu = d.curtains
  for _, k in ipairs(cu and cu.list or {}) do
    local r = D.rectOf(k)
    local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
    local alongX = (x1 - x0) >= (z1 - z0)
    if alongX then
      M.emitterBody(v, x0, (z0 + z1) / 2, 1, 0); M.emitterBody(v, x1, (z0 + z1) / 2, -1, 0)
    else
      M.emitterBody(v, (x0 + x1) / 2, z0, 0, 1); M.emitterBody(v, (x0 + x1) / 2, z1, 0, -1)
    end
  end
  local vt = d.vault
  if vt then
    M.pivot(v, vt.x, vt.z)
    if vt.rack then M.rack(v, vt.rack[1], vt.rack[2]) end
    local dx, dz = vt.dialAt and vt.dialAt[1] or vt.x, vt.dialAt and vt.dialAt[2] or (vt.z - 40)
    M.dial(v, dx, dz)
  end
  return v
end
-- which of DeepLook's boxes the static mesh replaces (DeepLook asks before adding them)
function M.covers(what) return M.on() and not M.failed and (what == "plate" or what == "post" or what == "emitter" or what == "pivot" or what == "rack" or what == "dial") end

local cache = setmetatable({}, { __mode = "k" }) -- d -> { mesh, low }
function M.drawStatic(d, D, kit, ss, vp, amb)
  if not M.on() then return false end
  local c = cache[d]
  local low = K.lowGfx()
  if not c or c.low ~= low then
    if c and c.mesh then pcall(c.mesh.release, c.mesh) end
    K.LOW = low
    local ok, v = pcall(M.staticVerts, d, D)
    K.LOW = false
    local mesh = nil
    if ok and #v > 0 then
      local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
      local okM, m = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
      mesh = okM and m or nil
      M.stats.staticTris = floor(#v / 3)
    elseif not ok then M.lastError = tostring(v) end
    M.failed = (not ok) or (#v > 0 and not mesh) or false
    c = { mesh = mesh or false, low = low }
    cache[d] = c
    M.stats.staticBuilds = M.stats.staticBuilds + 1
  end
  if not c.mesh then return false end
  local g = love.graphics
  g.setShader(ss); kit.sendVP(ss, vp); ss:send("amb", amb)
  g.setDepthMode("lequal", true); g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  g.draw(c.mesh)
  M.stats.frames = M.stats.frames + 1
  return true
end
return M
