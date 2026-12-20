-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 1: the LAVA lab's steel rebuilt (LQ04 / LQ12, plus/lava/LavaLook) - PROVIDED for its owner
-- (LavaLook belongs to the REGISTEEL / GROUDON agents): nothing in LavaLook changes until its owner adds the one line
--   pcall(function() require("src.colosseum.plus.modelsplus.MpLava").install(M) end) -- modelsplus1
-- at the end of plus/lava/LavaLook.lua (before `return M`). install wraps LavaLook.draw3d: the room's `valves`, `gates`,
-- `pumps` and `bulkheads` are taken out of the original pass for that frame (restored right after, whatever happens) and
-- drawn here from plus/modelsplus/MpKit with LavaLook's own shader and stream (LavaLook.kit()):
--   VALVE      a bolted base plate, a bevelled pedestal with a gauge bezel (the line's pressure needle as before), a
--              flanged bonnet, a knurled hand wheel (a quarter turn when open, green when open)
--   SLUICE GATE  bevelled guide columns with bolt rows, a header beam with a winch drum and chain, the riveted leaf with
--              ribs and a worn lip (rises with its var as before), the gate's own wheel on a post
--   PUMP       a skid with bolts, a ribbed motor drum, the pulsing band (the same colours as before), a flanged
--              discharge, a cap with a vent
--   BULKHEAD   a bevelled frame with hazard jambs, a round dished door with a rivet ring, the black sun and the wheel
--              (it rolls aside as before when its condition holds)
-- Static parts are built once per room into a mesh; only the moving parts are built per frame.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { static = 0, frames = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus = K.bbox, K.lathe, K.tube, K.torus

local DARK, STEEL, STEEL_L, RUST = { 0.22, 0.2, 0.2, 1 }, { 0.36, 0.34, 0.33, 1 }, { 0.5, 0.48, 0.46, 1 }, { 0.46, 0.3, 0.18, 1 }
local RED = { 0.78, 0.12, 0.1, 1 }
-- emissive colours carry alpha 0.99 (LavaLook's SH_SOLID leaves them unlit)
local function emis(c) return { c[1], c[2], c[3], 0.99 } end

-- ---- pure builders (tests) ------------------------------------------------------------------------------------------------
function M.valveStatic(v, vl)
  local x, z = vl.x, vl.z
  K.begin(0, { seed = floor(x + z), grime = 0.12, aoH = 10 })
  bbox(v, x - 9, 0, z - 6.5, x + 9, 1.6, z + 6.5, { 0.17, 0.16, 0.16, 1 }, 0.4)
  for _, q in ipairs({ { -7, -4.8 }, { 7, -4.8 }, { -7, 4.8 }, { 7, 4.8 } }) do K.bolt(v, x + q[1], 1.6, z + q[2], "y", 0.6, STEEL_L) end
  bbox(v, x - 6, 1.6, z - 4, x + 6, 22, z + 4, DARK, 1.0)
  bbox(v, x - 6.6, 18, z - 4.6, x + 6.6, 20, z + 4.6, STEEL, 0.4)
  -- the gauge bezel (the face + needle are drawn per frame at (x, 14, z + 4.6))
  torus(v, x, 14, z + 4.4, 5.1, 0.7, "z", 16, 5, { 0.55, 0.45, 0.3, 1 })
  -- the bonnet: a flanged neck to the wheel
  bbox(v, x - 9, 22, z - 5, x + 9, 25, z + 5, STEEL, 0.6)
  K.bolts(v, x - 7.5, 25, z + 3.6, x + 7.5, 25, z + 3.6, 4, "y", 0.5, STEEL_L)
  tube(v, { { x, 25, z }, { x, 31, z }, { x, 31, z + 4.6 } }, 1.4, 8, STEEL)
  K.note("lava_valve", v, 0)
end
function M.valveDynamic(v, vl, P, isOpen)
  local x, z = vl.x, vl.z
  K.begin(0, { seed = 5, grime = 0.04, aoK = 0 })
  local rot = isOpen and pi / 2 or 0
  K.wheel(v, x, 31, z + 6, 8, rot, isOpen and { 0.3, 0.6, 0.3, 1 } or RED, { 0.3, 0.28, 0.27, 1 }, { seg = 14, knurl = 6, rim = 1.0 })
  -- the gauge face + needle (0..12 bar over 270 degrees), emissive
  local gx, gy, gz = x, 14, z + 4.6
  local face = emis({ 0.92, 0.88, 0.74 })
  local pts = {}
  for k = 0, 13 do local a = k / 14 * 2 * pi; pts[#pts + 1] = { gx + cos(a) * 4.5, gy + sin(a) * 4.5, gz } end
  K.face(v, pts, { 0, 0, 1 }, face, true)
  local ang = pi * 1.25 - (min(12, P or 0) / 12) * pi * 1.5
  local hot = (P or 0) >= 8 and emis({ 1, 0.15, 0.1 }) or emis({ 0.8, 0.1, 0.08 })
  local nx, ny = cos(ang), sin(ang)
  K.face(v, { { gx - ny * 0.5, gy + nx * 0.5, gz + 0.2 }, { gx + ny * 0.5, gy - nx * 0.5, gz + 0.2 }, { gx + nx * 4, gy + ny * 4, gz + 0.2 } }, { 0, 0, 1 }, hot, true)
end

-- a gate's static frame (in its own frame: x across, rotated by gt.f about (x, z) by MpKit's bbox yaw)
function M.gateStatic(v, gt)
  local w, h = gt.w or 40, gt.h or 30
  local x, z, f = gt.x, gt.z, gt.f or 0
  K.begin(0, { seed = floor(x + z * 2), grime = 0.14, aoH = 12 })
  local o = { yaw = f, cx = x, cz = z }
  for _, s in ipairs({ -1, 1 }) do
    local a = s < 0 and x - w / 2 - 6 or x + w / 2
    bbox(v, a, 0, z - 4, a + 6, h + 14, z + 4, DARK, 0.8, o)
    bbox(v, a - 1, 0, z - 5, a + 7, 2, z + 5, { 0.16, 0.15, 0.15, 1 }, 0.4, o)
  end
  bbox(v, x - w / 2 - 7, h + 14, z - 5, x + w / 2 + 7, h + 20, z + 5, DARK, 1.0, o)
  -- the winch drum on the header (along x)
  local n0 = #v
  tube(v, { { x - w * 0.3, h + 23.5, z }, { x + w * 0.3, h + 23.5, z } }, 3, 12, STEEL, { caps = true })
  for _, s in ipairs({ -1, 1 }) do bbox(v, x + s * w * 0.32 - 1, h + 20, z - 3.6, x + s * w * 0.32 + 1, h + 27.5, z + 3.6, DARK, 0.3) end
  require("src.colosseum.plus.modelsplus.MpSpace").turn(v, n0, x, z, f)
  -- gate's own wheel post (wheel drawn per frame)
  local wx, wz = gt.wx or (x + w / 2 + 12), gt.wz or (z + 6)
  bbox(v, wx - 4, 0, wz - 4, wx + 4, 1.4, wz + 4, { 0.16, 0.15, 0.15, 1 }, 0.3)
  bbox(v, wx - 1.6, 1.4, wz - 1.6, wx + 1.6, 16, wz + 1.6, DARK, 0.4)
  K.note("lava_gate", v, 0)
end
-- the leaf at local origin (y = 0 its bottom), along x, thickness on z; drawn translated + turned per frame
function M.gateLeaf(v, gt)
  local w, h = gt.w or 40, gt.h or 30
  K.begin(0, { seed = 9, grime = 0.18, aoK = 0 })
  local H = h * 0.9
  bbox(v, -w / 2, 0, -1.6, w / 2, H, 1.6, STEEL, 0.6)
  for k = 1, 3 do bbox(v, -w / 2 + 0.5, k * h * 0.22, 1.4, w / 2 - 0.5, k * h * 0.22 + 1.8, 2.6, RUST, 0.4) end
  for k = 0, 3 do local xx = -w / 2 + 3 + (w - 6) * k / 3; bbox(v, xx - 0.9, 1, 1.4, xx + 0.9, H - 1, 2.4, { 0.42, 0.38, 0.35, 1 }, 0.3) end
  K.bolts(v, -w / 2 + 2, H - 2, 1.65, w / 2 - 2, H - 2, 1.65, 8, "z", 0.5, STEEL_L)
  K.bolts(v, -w / 2 + 2, 2, 1.65, w / 2 - 2, 2, 1.65, 8, "z", 0.5, STEEL_L)
  bbox(v, -w / 2, -0.8, -1.9, w / 2, 1.2, 1.9, { 0.25, 0.17, 0.12, 1 }, 0.4) -- the worn lip
end
function M.gateWheel(v, gt, cur)
  local w = gt.w or 40
  local wx, wz = gt.wx or (gt.x + w / 2 + 12), gt.wz or (gt.z + 6)
  K.begin(0, { seed = 2, grime = 0.03, aoK = 0 })
  K.wheel(v, wx, 17, wz + 2, 6, cur * pi, RED, nil, { seg = 12, knurl = 0, rim = 0.8 })
end

function M.pumpStatic(v, pm)
  local x, z = pm.x, pm.z
  K.begin(0, { seed = floor(x - z), grime = 0.12, aoH = 10 })
  bbox(v, x - 17, 0, z - 15, x + 17, 3, z + 15, { 0.17, 0.16, 0.16, 1 }, 0.6)
  for _, q in ipairs({ { -14, -12 }, { 14, -12 }, { -14, 12 }, { 14, 12 } }) do K.bolt(v, x + q[1], 3, z + q[2], "y", 0.7, STEEL_L) end
  bbox(v, x - 14, 3, z - 12, x + 14, 10, z + 12, DARK, 1.0)
  -- the motor drum: smooth, cooling ribs
  lathe(v, x, z, { { 9.4, 10 }, { 10.4, 11 }, { 10.4, 19.6 } }, 18, { 0.32, 0.3, 0.29, 1 }, { sharp = true })
  lathe(v, x, z, { { 10.4, 23.4 }, { 10.4, 33 }, { 9.2, 34 } }, 18, { 0.32, 0.3, 0.29, 1 }, { sharp = true, cap1 = { 0.28, 0.26, 0.25, 1 } })
  for k = 0, 11 do
    local a = k / 12 * 2 * pi
    local cx, cz = x + sin(a) * 10.6, z + cos(a) * 10.6
    bbox(v, cx - 0.5, 24, cz - 0.5, cx + 0.5, 32.4, cz + 0.5, { 0.4, 0.38, 0.36, 1 }, 0)
  end
  -- discharge: a flanged elbow out the side, the cap + vent
  tube(v, { { x + 10, 15, z }, { x + 18, 15, z }, { x + 18, 2, z } }, 2.4, 10, STEEL)
  torus(v, x + 14, 15, z, 2.9, 0.6, "x", 12, 4, DARK)
  K.cyl(v, x, z, 4, 34, 46, 12, { 0.26, 0.24, 0.23, 1 }, 0.6)
  lathe(v, x, z, { { 5.4, 46 }, { 5.4, 47.4 }, { 1.4, 48.4 } }, 12, STEEL, { cap1 = STEEL })
  K.note("lava_pump", v, 0)
end
function M.pumpBand(v, pm, col)
  K.begin(0, { seed = 1, grime = 0, aoK = 0 })
  lathe(v, pm.x, pm.z, { { 10.7, 19.6 }, { 10.9, 20.2 }, { 10.9, 22.8 }, { 10.7, 23.4 } }, 18, emis(col), { sharp = true })
  -- (lathe bakes light; the emissive alpha keeps the shader from lighting it again)
end

function M.bulkheadFrame(v, bh)
  local x, z, r = bh.x, bh.z, bh.r or 30
  K.begin(0, { seed = 23, grime = 0.12, aoH = 14 })
  local frame = { 0.2, 0.19, 0.19, 1 }
  bbox(v, x - r - 11, 0, z - 6, x - r - 2, 2 * r + 12, z + 2.6, frame, 1.0)
  bbox(v, x + r + 2, 0, z - 6, x + r + 11, 2 * r + 12, z + 2.6, frame, 1.0)
  bbox(v, x - r - 13, 2 * r + 12, z - 7, x + r + 13, 2 * r + 21, z + 3.2, frame, 1.2)
  K.hazard(v, x - r - 10, 2, x - r - 3, 2 * r + 10, z + 2.65, 3)
  K.hazard(v, x + r + 3, 2, x + r + 10, 2 * r + 10, z + 2.65, 3)
  K.bolts(v, x - r - 8, 2 * r + 16.5, z + 3.25, x + r + 8, 2 * r + 16.5, z + 3.25, 9, "z", 0.7, STEEL_L)
  K.note("lava_bulkhead", v, 0)
end
-- the door at local origin (its centre), facing +z
function M.bulkheadDoor(v, bh)
  local r = bh.r or 30
  K.begin(-r, { seed = 29, grime = 0.14, aoH = 2 * r, aoK = 0.2 })
  local door = { 0.36, 0.33, 0.31, 1 }
  -- a dished disc: rings at z 1 .. 2.4 toward the centre
  local rings = { { r, 1 }, { r * 0.92, 1.8 }, { r * 0.6, 2.4 }, { 0.01, 2.6 } }
  local seg = K.seg(28)
  for i = 1, #rings - 1 do
    local A, B = rings[i], rings[i + 1]
    for k = 0, seg - 1 do
      local a0, a1 = k / seg * 2 * pi, (k + 1) / seg * 2 * pi
      local n = { 0, 0, 1 }
      K.quad(v, K.vc(cos(a0) * A[1], sin(a0) * A[1], A[2], cos(a0) * 0.3, sin(a0) * 0.3, 1, door), K.vc(cos(a1) * A[1], sin(a1) * A[1], A[2], cos(a1) * 0.3, sin(a1) * 0.3, 1, door),
        K.vc(cos(a1) * B[1], sin(a1) * B[1], B[2], n[1], n[2], n[3], door), K.vc(cos(a0) * B[1], sin(a0) * B[1], B[2], n[1], n[2], n[3], door))
    end
  end
  torus(v, 0, 0, 1.2, r, 1.4, "z", 28, 5, { 0.3, 0.28, 0.27, 1 })
  for k = 0, 23 do local a = (k + 0.5) / 24 * 2 * pi; K.bolt(v, cos(a) * (r - 3.4), sin(a) * (r - 3.4), 1.9, "z", 0.9, { 0.52, 0.48, 0.42, 1 }) end
  for k = 0, 11 do local a = k / 12 * 2 * pi; bbox(v, cos(a) * r * 0.5 - 1.6, sin(a) * r * 0.5 - 1.6, 2.4, cos(a) * r * 0.5 + 1.6, sin(a) * r * 0.5 + 1.6, 2.9, { 0.08, 0.07, 0.07, 1 }, 0.3) end
  K.wheel(v, 0, 0, 4.4, r * 0.32, 0, { 0.62, 0.14, 0.1, 1 }, nil, { seg = 18, knurl = 8, rim = 1.3, spokes = 4 })
end

-- ---- drawing (LavaLook's kit) ---------------------------------------------------------------------------------------------------
local cache = setmetatable({}, { __mode = "k" }) -- lv -> { static mesh, leaves, doors }
local function meshOf(v)
  if #v == 0 then return nil end
  local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
  local ok, m = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
  return ok and m or nil
end
local function built(lv)
  local c = cache[lv]
  if c then return c end
  K.LOW = K.lowGfx()
  local v = {}
  for _, vl in ipairs(lv.valves or {}) do M.valveStatic(v, vl) end
  for _, gt in ipairs(lv.gates or {}) do M.gateStatic(v, gt) end
  for _, pm in ipairs(lv.pumps or {}) do M.pumpStatic(v, pm) end
  for _, bh in ipairs(lv.bulkheads or {}) do M.bulkheadFrame(v, bh) end
  c = { static = meshOf(v), leaves = {}, doors = {} }
  for _, gt in ipairs(lv.gates or {}) do local lv2 = {}; M.gateLeaf(lv2, gt); c.leaves[gt] = meshOf(lv2) end
  for _, bh in ipairs(lv.bulkheads or {}) do local dv = {}; M.bulkheadDoor(dv, bh); c.doors[bh] = meshOf(dv) end
  M.stats.static = M.stats.static + 1
  cache[lv] = c
  return c
end
function M.draw(LL, st, f, vp, s, lv)
  local kit = LL.kit()
  local ss = kit.shader("solid", kit.SH_SOLID)
  if not ss then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local c = built(lv)
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  g.setShader(ss); kit.sendVP(ss, vp); ss:send("amb", kit.ambOf(st))
  g.setDepthMode("lequal", true); g.setBlendMode("alpha")
  if c.static then g.draw(c.static) end
  local v = {}
  local t = s.t or 0
  -- gates: the leaf's lift (the original's easing, kept in the Look's state), wheels per frame
  for _, gt in ipairs(lv.gates or {}) do
    local up = gt.var and (kit.test({ var = gt.var, eq = 1 }) and 1 or 0) or 0
    if gt.invert then up = 1 - up end
    s.gateLift = s.gateLift or {}
    local cur = s.gateLift[gt.id] or up
    cur = cur + (up - cur) * min(1, 0.06)
    s.gateLift[gt.id] = cur
    local leaf = c.leaves[gt]
    if leaf then
      local a = math.rad(gt.f or 0)
      local ca, sa = cos(a), sin(a)
      local T = { ca, 0, sa, gt.x, 0, 1, 0, -6 + cur * ((gt.h or 30) + 2), -sa, 0, ca, gt.z, 0, 0, 0, 1 }
      kit.sendVP(ss, MM.mul4(vp, T)); g.draw(leaf); kit.sendVP(ss, vp)
    end
    M.gateWheel(v, gt, cur)
  end
  -- valves: the wheel + gauge per frame (the line's reading)
  if lv.valves and #lv.valves > 0 then
    local A, B, C, open = 0, 0, 0, {}
    local sto = nil
    local LFl = package.loaded["src.colosseum.plus.light.LightField"]
    sto = LFl and LFl.session and LFl.session.store
    if sto then
      local ok, o = pcall(sto.var, sto, "lq04.vorder")
      local Rules = require("src.colosseum.plus.lava.LavaRules")
      local P; P, open = Rules.pressure(ok and o or "")
      A, B, C = P.A, P.B, P.C
    end
    for _, vl in ipairs(lv.valves) do
      local P = ({ A = A, B = B, C = C })[vl.line or "A"] or 0
      M.valveDynamic(v, vl, P, open[vl.line or "A"])
    end
  end
  -- pumps: the pulsing band (the original's colours)
  for _, pm in ipairs(lv.pumps or {}) do
    local lit = pm.lit ~= nil and kit.test(pm.lit)
    local beat = 0.5 + 0.5 * sin(t * (lit and 1.5 or 4) + pm.x)
    local col = lit and { 1.0, 0.75 * (0.7 + 0.3 * beat), 0.3 } or { 0.55 + 0.3 * beat, 0.18, 0.9 }
    M.pumpBand(v, pm, col)
  end
  if #v > 0 then kit.drawVerts(v, nil) end
  -- bulkheads: the door rolls aside (the original's easing)
  for _, bh in ipairs(lv.bulkheads or {}) do
    s.bhOpen = s.bhOpen or {}
    local want = (bh.open ~= nil and kit.test(bh.open)) and 1 or 0
    local o0 = s.bhOpen[bh] or want
    o0 = o0 + (want - o0) * 0.02
    s.bhOpen[bh] = o0
    local r = bh.r or 30
    local door = c.doors[bh]
    if door then
      local T = { 1, 0, 0, bh.x + o0 * (r * 2 + 8), 0, 1, 0, (bh.y or 0) + r + 4, 0, 0, 1, bh.z, 0, 0, 0, 1 }
      kit.sendVP(ss, MM.mul4(vp, T)); g.draw(door); kit.sendVP(ss, vp)
    end
  end
  g.pop()
  M.stats.frames = M.stats.frames + 1
end

M.KEYS = { "valves", "gates", "pumps", "bulkheads" }
function M.install(LL)
  if not LL or LL._mp1 then return end
  LL._mp1 = { orig = LL.draw3d }
  local orig = LL.draw3d
  LL.draw3d = function(st, f, vp, view, ...)
    if K.OFF or LL.OFF then return orig(st, f, vp, view, ...) end
    local LF = package.loaded["src.colosseum.plus.lava.LavaField"]
    local lv = LF and LF.def and LF.def(f)
    local s = LF and LF.state
    if not (lv and s and s.f == f) then return orig(st, f, vp, view, ...) end
    local saved = {}
    for _, k in ipairs(M.KEYS) do saved[k] = lv[k]; lv[k] = nil end
    local ok, err = pcall(orig, st, f, vp, view, ...)
    for _, k in ipairs(M.KEYS) do lv[k] = saved[k] end
    if not ok then error(err, 0) end
    local okD, eD = pcall(M.draw, LL, st, f, vp, s, lv)
    if not okD then M.lastError = tostring(eD) end
  end
end
return M
