-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 2: the captive RIG's clamp towers and the SHADOW COIL rebuilt (LQ04 / LQ12, plus/lava/LavaLook's
-- `rigs` / `coils`) - PROVIDED for its owner (LavaLook belongs to REGISTEEL / GROUDON): nothing changes until the owner adds
--   pcall(function() require("src.colosseum.plus.modelsplus.MpLava2").install(M) end) -- modelsplus2
-- at the end of plus/lava/LavaLook.lua, after the modelsplus1 line. install wraps LavaLook.draw3d once more:
--   RIG   the four clamp towers (one 10 u box each) -> lattice columns (four round chords, rings + diagonal braces, a bolted
--         foot, a winch head); the arms (six stacked cubes) -> a box girder on the same slope with a hydraulic ram under
--         it; the clamp (a red cube) -> a jaw housing with two pads and a hazard band. The original pass still draws the
--         rig's drain CROWN (its conduits read lv.rigs): only the rig's own boxes are left out (LavaLook.boxVerts is
--         filtered for that pass by the rig's three colours inside each visible rig's radius).
--   COIL  384 cubes a frame -> a static core (a fluted drum, flanges, four spine bars, a crown and a plinth with bolts)
--         and the bands as glowing tori per frame (the original's colours, beat and lit easing; about 1.5k triangles).
-- The rig's towers are built once per visible set; MpKit.OFF / LavaLook.OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { rigBuilds = 0, coilBuilds = 0, frames = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl

local STEEL, STEEL_D, STEEL_L = { 0.3, 0.28, 0.27, 1 }, { 0.2, 0.19, 0.19, 1 }, { 0.5, 0.48, 0.46, 1 }
local ARM = { 0.4, 0.33, 0.3, 1 }
local RED = { 0.55, 0.15, 0.11, 1 }

-- ---- the rig (pure) ---------------------------------------------------------------------------------------------------------------
function M.rigVerts(v, rg)
  local n0 = #v
  local x, z, r, H = rg.x, rg.z, rg.r or 50, rg.h or 100
  K.begin(-6, { seed = floor(x + z), grime = 0.12, aoH = 40, aoK = 0.25 })
  for k = 0, 3 do
    local a = (k + 0.5) / 4 * 2 * pi
    local cx, cz = x + cos(a) * r, z + sin(a) * r
    local top = H * 0.9
    -- the foot: a bolted plate, a short plinth
    bbox(v, cx - 7, -6, cz - 7, cx + 7, -3.5, cz + 7, STEEL_D, 0.5)
    for _, q in ipairs({ { -5.6, -5.6 }, { 5.6, -5.6 }, { 5.6, 5.6 }, { -5.6, 5.6 } }) do K.bolt(v, cx + q[1], -3.5, cz + q[2], "y", 0.6, STEEL_L) end
    -- the lattice column: four round chords, rings every 12 u, diagonal braces on each face
    local cs = { { -4, -4 }, { 4, -4 }, { 4, 4 }, { -4, 4 } }
    for _, c in ipairs(cs) do tube(v, { { cx + c[1], -3.5, cz + c[2] }, { cx + c[1], top, cz + c[2] } }, 0.9, 6, STEEL) end
    local nb = max(2, floor((top + 3.5) / 12))
    for i = 0, nb do
      local y = -3.5 + (top + 3.5) * i / nb
      for j = 1, 4 do
        local p, q = cs[j], cs[j % 4 + 1]
        tube(v, { { cx + p[1], y, cz + p[2] }, { cx + q[1], y, cz + q[2] } }, 0.5, 4, STEEL_D)
        if i < nb then
          local y2 = -3.5 + (top + 3.5) * (i + 1) / nb
          local A, B = (i % 2 == 0) and p or q, (i % 2 == 0) and q or p
          tube(v, { { cx + A[1], y, cz + A[2] }, { cx + B[1], y2, cz + B[2] } }, 0.4, 4, STEEL_D)
        end
      end
    end
    -- the winch head on top: a cap plate, a drum, a cable down toward the clamp
    bbox(v, cx - 6, top, cz - 6, cx + 6, top + 3, cz + 6, STEEL_D, 0.6)
    local ix, iz = x + cos(a) * r * 0.45, z + sin(a) * r * 0.45
    local dx, dz = (ix - cx) / r, (iz - cz) / r
    tube(v, { { cx - dz * 4, top + 6, cz + dx * 4 }, { cx + dz * 4, top + 6, cz - dx * 4 } }, 2.6, 10, ARM, { caps = true })
    -- the arm: a box girder from the column (0.82 H) down to the jaw (0.57 H), a ram under it
    local y0, y1 = H * 0.82, H * 0.82 - 0.25 * H * 0.86
    local p0 = { cx, y0, cz }
    local p1 = { cx + (ix - cx) * 0.86, y1, cz + (iz - cz) * 0.86 }
    local ux, uy, uz = p1[1] - p0[1], p1[2] - p0[2], p1[3] - p0[3]
    local L = sqrt(ux * ux + uy * uy + uz * uz)
    -- the girder as a square tube (4 sides) with flanges every 10 u
    tube(v, { p0, p1 }, 3.4, 4, ARM)
    for t = 0.15, 0.95, 0.2 do torus(v, p0[1] + ux * t, p0[2] + uy * t, p0[3] + uz * t, 3.6, 0.5, "y", 4, 3, STEEL_D) end
    tube(v, { { cx + dx * 3, H * 0.55, cz + dz * 3 }, { p0[1] + ux * 0.6, p0[2] + uy * 0.6 - 3.6, p0[3] + uz * 0.6 } }, 1.4, 8, STEEL_L)
    tube(v, { { cx + dx * 3, H * 0.55, cz + dz * 3 }, { p0[1] + ux * 0.3, p0[2] + uy * 0.3 - 3.6, p0[3] + uz * 0.3 } }, 2.0, 8, STEEL_D)
    tube(v, { { cx - dz * 4, top + 6, cz + dx * 4 }, { p1[1], p1[2] + 3, p1[3] } }, 0.25, 4, { 0.12, 0.12, 0.12, 1 })
    -- the jaw: a red housing (turned toward the captive), two pads, a hazard band
    local yaw = math.deg(math.atan2(dx, dz))
    local hy0, hy1 = H * 0.5, H * 0.6
    bbox(v, ix - 6, hy0, iz - 6, ix + 6, hy1, iz + 6, RED, 1.2, { yaw = yaw, cx = ix, cz = iz })
    bbox(v, ix - 7, hy0 + 1.5, iz - 7.4, ix + 7, hy1 - 1.5, iz - 5.6, STEEL_D, 0.5, { yaw = yaw, cx = ix, cz = iz })
    bbox(v, ix - 7, hy0 + 1.5, iz + 5.6, ix + 7, hy1 - 1.5, iz + 7.4, STEEL_D, 0.5, { yaw = yaw, cx = ix, cz = iz })
    bbox(v, ix - 6.4, hy1 - 2.2, iz - 6.4, ix + 6.4, hy1 - 0.8, iz + 6.4, { 0.85, 0.68, 0.12, 1 }, 0.3, { yaw = yaw, cx = ix, cz = iz })
  end
  K.note("lava_rig", v, n0)
  return v
end

-- ---- the coil (pure): the static core / the per-frame bands -----------------------------------------------------------------------
function M.coilStatic(v, co)
  local n0 = #v
  local x, z, r, h = co.x, co.z, co.r or 24, co.h or 140
  K.begin(-8, { seed = floor(x - z), grime = 0.1, aoH = 40, aoK = 0.2 })
  -- the plinth with a bolt ring, the base flange
  lathe(v, x, z, { { r + 9, -8 }, { r + 9, -5 }, { r + 7, -3.4 }, { r + 4, -3.4 }, { r + 4, -1 } }, 20, STEEL_D, { sharp = true, cap1 = STEEL_D })
  K.boltRing(v, x, z, r + 7.6, -4.2, 16, 0.7, STEEL_L)
  -- the core: a fluted drum (r * 0.5) with flanges every 3 bands
  lathe(v, x, z, { { r * 0.55, -1 }, { r * 0.5, 2 }, { r * 0.5, h - 2 }, { r * 0.55, h } }, 16, { 0.16, 0.14, 0.16, 1 }, { cap1 = { 0.16, 0.14, 0.16, 1 } })
  for b = 0, floor(h / 36) do torus(v, x, -8 + b * 36 + 6, z, r * 0.56, 1.1, "y", 16, 4, STEEL) end
  -- four spine bars at the coil's radius holding the windings, spacer rings (dark) between bands
  for k = 0, 3 do
    local a = k / 4 * 2 * pi + pi / 4
    local sx, sz = x + cos(a) * (r + 5.6), z + sin(a) * (r + 5.6)
    bbox(v, sx - 1.6, -3.4, sz - 1.6, sx + 1.6, h + 2, sz + 1.6, STEEL, 0.5)
    for y = 6, h - 4, 24 do K.bolt(v, sx, y, sz + 1.6, "z", 0.5, STEEL_L) end
  end
  for b = 0, floor(h / 12) do torus(v, x, -8 + b * 12 + 8, z, r, 3.2, "y", 12, 3, { 0.2, 0.19, 0.2, 1 }) end
  -- the crown: a top ring, a cap disc, the terminal
  torus(v, x, h + 2, z, r + 2, 2.2, "y", 18, 5, STEEL)
  lathe(v, x, z, { { r + 2, h + 2 }, { r * 0.6, h + 6 }, { 4, h + 8 }, { 3, h + 14 }, { 0.01, h + 15 } }, 16, STEEL_D)
  K.note("lava_coil", v, n0)
  return v
end
-- the bands for this frame: t = time, k0 = the lit easing (0..1), the original's colours and beat
function M.coilBands(v, co, t, k0)
  local x, z, r, h = co.x, co.z, co.r or 24, co.h or 140
  K.begin(0, { seed = 1, grime = 0, aoK = 0 })
  for b = 0, floor(h / 12) do
    local y0 = -8 + b * 12
    local beat = 0.5 + 0.5 * sin(t * 3 - b * 0.7)
    local m = 0.45 + 0.55 * beat
    local col = { (0.55 + 0.45 * k0) * m, (0.16 + 0.6 * k0) * m, (0.9 - 0.62 * k0) * m, 0.99 }
    torus(v, x, y0 + 2, z, r + 0.6, 2.4, "y", 16, 4, col, { emissive = true })
  end
  return v
end

-- ---- drawing (LavaLook's kit) -----------------------------------------------------------------------------------------------------
local function meshOf(v)
  if #v == 0 then return nil end
  local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
  local ok, m = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
  return ok and m or nil
end
local cache = setmetatable({}, { __mode = "k" }) -- lv -> { key = visible set, rigs = mesh, coils = mesh }
local function draw(LL, st, f, vp, s, lv, rigs)
  local kit = LL.kit()
  local ss = kit.shader("solid", kit.SH_SOLID)
  if not ss then return end
  local g = love.graphics
  local c = cache[lv] or {}
  cache[lv] = c
  local key = {}
  for _, rg in ipairs(rigs) do key[#key + 1] = tostring(rg) end
  key = table.concat(key, ",")
  if c.key ~= key then
    if c.rigs then pcall(c.rigs.release, c.rigs) end
    K.LOW = K.lowGfx()
    local v = {}
    for _, rg in ipairs(rigs) do M.rigVerts(v, rg) end
    c.rigs, c.key = meshOf(v), key
    M.stats.rigBuilds = M.stats.rigBuilds + 1
  end
  if lv.coils and not c.coils then
    K.LOW = K.lowGfx()
    local v = {}
    for _, co in ipairs(lv.coils) do M.coilStatic(v, co) end
    c.coils = meshOf(v) or false
    M.stats.coilBuilds = M.stats.coilBuilds + 1
  end
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  g.setShader(ss); kit.sendVP(ss, vp); ss:send("amb", kit.ambOf(st))
  g.setDepthMode("lequal", true); g.setBlendMode("alpha")
  if c.rigs then g.draw(c.rigs) end
  if c.coils then g.draw(c.coils) end
  local v = {}
  for _, co in ipairs(lv.coils or {}) do
    local lit = co.lit ~= nil and kit.test(co.lit)
    s.coilLit = s.coilLit or {}
    local k0 = s.coilLit[co] or (lit and 1 or 0)
    k0 = k0 + ((lit and 1 or 0) - k0) * 0.025
    s.coilLit[co] = k0
    M.coilBands(v, co, s.t or 0, k0)
  end
  if #v > 0 then kit.drawVerts(v, nil) end
  g.pop()
  M.stats.frames = M.stats.frames + 1
end

-- the rig's own colours in LavaLook's pass (the tower, the arm cubes, the clamp)
local RIGCOL = { { 0.24, 0.22, 0.21 }, { 0.36, 0.3, 0.28 }, { 0.5, 0.14, 0.1 } }
local function isRigBox(b, c, rigs)
  local hit = false
  for _, rc in ipairs(RIGCOL) do if abs(c[1] - rc[1]) < 1e-6 and abs(c[2] - rc[2]) < 1e-6 and abs(c[3] - rc[3]) < 1e-6 then hit = true end end
  if not hit then return false end
  local mx, mz = (b[1] + b[4]) / 2, (b[3] + b[6]) / 2
  for _, rg in ipairs(rigs) do
    local R = (rg.r or 50) + 10
    if (mx - rg.x) ^ 2 + (mz - rg.z) ^ 2 <= R * R then return true end
  end
  return false
end

function M.install(LL)
  if not LL or LL._mp2 then return end
  local orig = LL.draw3d
  LL._mp2 = { orig = orig }
  LL.draw3d = function(st, f, vp, view, ...)
    if K.OFF or LL.OFF then return orig(st, f, vp, view, ...) end
    local LF = package.loaded["src.colosseum.plus.lava.LavaField"]
    local lv = LF and LF.def and LF.def(f)
    local s = LF and LF.state
    if not (lv and s and s.f == f) or not (lv.rigs or lv.coils) then return orig(st, f, vp, view, ...) end
    local kit = LL.kit()
    local rigs = {}
    for _, rg in ipairs(lv.rigs or {}) do if rg.when == nil or kit.test(rg.when) then rigs[#rigs + 1] = rg end end
    local coils = lv.coils
    local bv = LL.boxVerts
    lv.coils = nil
    if #rigs > 0 then LL.boxVerts = function(v, b, c, ...) if isRigBox(b, c, rigs) then return v end; return bv(v, b, c, ...) end end
    local ok, err = pcall(orig, st, f, vp, view, ...)
    LL.boxVerts = bv
    lv.coils = coils
    if not ok then error(err, 0) end
    local okD, eD = pcall(draw, LL, st, f, vp, s, lv, rigs)
    if not okD then M.lastError = tostring(eD) end
  end
end
return M
