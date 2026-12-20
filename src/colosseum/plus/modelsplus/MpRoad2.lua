-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 2: the ROAD's and the PROLOGUE's coded pieces rebuilt (plus/road/RoadGate, RoadEntrances,
-- RoadEvents; plus/prologue/P1Backdrop). Same places, sizes, colliders and colours as the originals (RoadGate.box's
-- 12-number vertex, lit by the field's lights); built in road units by plus/modelsplus/MpKit's RAW mode and turned into
-- the world by the road's frame (MpKit.toF12):
--   gate      ROAD-END GATE: banded stone pillars on stepped plinths with cornice caps, round flag poles with finials and
--             waving pennants, a timber beam on iron brackets, the framed sign board with its plate and bolts, lamps
--   mouth     ROADSIDE CAVE MOUTH: lumpy rock cheeks and a hood (no boxes), a square-set timber portal with braces and
--             a cap sill, two more timber sets receding into the dark, sleepers on the floor
--   barricade ROAD BARRICADE: A-frame sawhorses with striped boards and amber lamps, banded traffic cones on base plates
--   well      HIDEOUT STAIRWELL: panelled concrete shaft walls, steps with steel nosings, a hand rail on posts, a lamp
-- Installed by MpInstall2 (wraps RoadGate.gate, RoadEntrances.build, RoadEvents.build, P1Backdrop.buildWell);
-- MpKit.OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl
local c8, sh = K.c8, K.sh
M.stats = { gates = 0, mouths = 0, barricades = 0, wells = 0 }

local IRON = c8({ 62, 60, 62 })
local IRON_L = c8({ 128, 126, 124 })

-- a lumpy rock (a jittered ellipsoid with a flat foot): centre (x, z), foot y0, radii rx / ry / rz, seeded
function M.rock(v, x, y0, z, rx, ry, rz, c, seed, lat, lon)
  lat, lon = lat or 5, K.seg(lon or 10)
  local P = {}
  for i = 0, lat do
    P[i] = {}
    local th = i / lat * pi * 0.62 -- stop above the equator's underside: a foot, not a ball
    for j = 0, lon do
      local ph = j / lon * 2 * pi
      local jj = j % lon
      local jit = 1 + 0.16 * (K.hash(i, jj, seed) - 0.5) * 2 * (i > 0 and 1 or 0)
      local sx, sy, sz = sin(th) * sin(ph), cos(th), sin(th) * cos(ph)
      local cm = cos(pi * 0.62)
      P[i][j] = { x + sx * rx * jit, y0 + ry * (sy - cm) / (1 - cm) * (0.94 + 0.06 * jit), z + sz * rz * jit, sx / rx, sy / ry, sz / rz }
    end
  end
  -- the foot ring sits at y0 (the last ring)
  for j = 0, lon do P[lat][j][2] = y0 end
  for i = 0, lat - 1 do
    for j = 0, lon - 1 do
      local function V(p) return K.vc(p[1], p[2], p[3], p[4], p[5], p[6], sh(c, 0.92 + 0.16 * K.hash(i, j, seed + 3))) end
      K.quad(v, V(P[i][j]), V(P[i + 1][j]), V(P[i + 1][j + 1]), V(P[i][j + 1]))
    end
  end
  return v
end

-- ---- the road-end gate (road units: x across, z along; built about the gate's centre then placed) ---------------------------
function M.gateVerts(v, half, accent, P)
  P = P or {}
  local stone, dark, beam = c8(P.stone or { 214, 190, 152 }), c8(P.stoneDark or { 168, 140, 108 }), c8(P.beam or { 120, 92, 70 })
  local teal, white, darkc = c8(P.teal or { 64, 132, 138 }), c8(P.white or { 232, 226, 212 }), c8(P.dark or { 70, 62, 58 })
  local acc = c8(accent or { 200, 160, 80 })
  K.begin(-6, { seed = 41, grime = 0.1, aoH = 30, aoK = 0.3 })
  for _, s in ipairs({ -1, 1 }) do
    local px = s * half
    -- stepped plinth
    bbox(v, px - 20, -6, -20, px + 20, 1, 20, dark, 1.4)
    bbox(v, px - 17, 1, -17, px + 17, 4, 17, sh(dark, 1.06), 1.1)
    -- the pillar in courses (alternate courses proud), quoin shading
    local nc = 9
    for i = 0, nc - 1 do
      local y0, y1 = 4 + i * 74 / nc, 4 + (i + 1) * 74 / nc
      local o = (i % 2 == 0) and 0.6 or 0
      bbox(v, px - 14 - o, y0 + 0.2, -14 - o, px + 14 + o, y1 - 0.2, 14 + o, sh(stone, 0.92 + 0.14 * K.hash(i, s, 4)), 1.2)
    end
    -- the cap: a necking band, a cornice, the top slab
    bbox(v, px - 15, 74, -15, px + 15, 78, 15, sh(dark, 1.04), 0.8)
    bbox(v, px - 17.5, 78, -17.5, px + 17.5, 81.5, 17.5, dark, 1.2)
    bbox(v, px - 16, 81.5, -16, px + 16, 84, 16, sh(dark, 0.95), 1.0)
    -- the flag pole (a tapered tube, a ball finial) and its pennant waving out across the road
    tube(v, { { px, 84, 0 }, { px, 101.5, 0 } }, { 1.3, 0.8 }, 8, darkc, { caps = true })
    lathe(v, px, 0, { { 0.01, 101.2 }, { 1.3, 102.1 }, { 1.1, 103.3 }, { 0.01, 103.9 } }, 8, c8({ 200, 170, 90 }))
    local ps = {}
    for k = 0, 6 do
      local t = k / 6
      ps[#ps + 1] = { px - s * (1 + t * 13), 100.5 - t * 4.5, sin(t * pi * 1.6) * 1.6 }
    end
    for k = 1, #ps - 1 do
      local a, b = ps[k], ps[k + 1]
      local ha, hb = 4.5 * (1 - (k - 1) / 6), 4.5 * (1 - k / 6)
      K.face(v, { { a[1], a[2] - ha, a[3] }, { b[1], b[2] - hb, b[3] }, { b[1], b[2], b[3] }, { a[1], a[2], a[3] } }, { 0, 0, 1 }, acc)
      K.face(v, { { a[1], a[2], a[3] }, { b[1], b[2], b[3] }, { b[1], b[2] - hb, b[3] }, { a[1], a[2] - ha, a[3] } }, { 0, 0, -1 }, sh(acc, 0.8))
    end
    -- a lamp bracket on the road face of each pillar
    local fx = px - s * 14
    tube(v, { { fx, 62, -14.5 }, { fx - s * 3, 62, -14.5 }, { fx - s * 3, 66, -14.5 } }, 0.5, 5, IRON)
    lathe(v, fx - s * 3, -14.5, { { 1.6, 64.5 }, { 2.0, 66 }, { 2.0, 69 }, { 0.4, 70.6 } }, 8, c8({ 255, 226, 150 }), { cap0 = IRON })
  end
  -- the beam: a squared timber on iron brackets with bolt rows
  bbox(v, -half - 10, 66, -6, half + 10, 76, 6, beam, 1.0)
  for _, s in ipairs({ -1, 1 }) do
    bbox(v, s * (half - 14) - 4, 64, -6.6, s * (half - 14) + 4, 77, 6.6, IRON, 0.4)
    K.bolts(v, s * (half - 14) - 2, 71, 6.6, s * (half - 14) + 2, 71, 6.6, 2, "z", 0.7, IRON_L)
    K.bolts(v, s * (half - 14) - 2, 71, -6.6, s * (half - 14) + 2, 71, -6.6, 2, "-z", 0.7, IRON_L)
  end
  -- the sign board: a teal frame, the white plate, bolts, two hanger straps
  for _, sz in ipairs({ 1, -1 }) do
    bbox(v, -46, 50, -2.5, 46, 66, 2.5, teal, 0.8)
    bbox(v, -38, 54, sz * 2.2 - 0.8, 38, 62, sz * 2.2 + 0.8, white, 0.35)
    K.bolts(v, -43, 63.6, sz * 2.6, 43, 63.6, sz * 2.6, 2, sz > 0 and "z" or "-z", 0.8, IRON_L)
    K.bolts(v, -43, 52.4, sz * 2.6, 43, 52.4, sz * 2.6, 2, sz > 0 and "z" or "-z", 0.8, IRON_L)
  end
  return v
end

-- ---- the roadside cave mouth (local: u = toward the road (s x), z along) ----------------------------------------------------------
function M.mouthVerts(v, y0, ROCK, ROCK_D, WOOD, DARK)
  local rock, rockD, wood, dark = c8(ROCK), c8(ROCK_D), c8(WOOD), c8(DARK)
  K.begin(y0 - 4, { seed = 57, grime = 0.1, aoH = 40, aoK = 0.3 })
  -- the dark tunnel (its mouth faces the road at u = -20)
  bbox(v, -56, y0 - 2, -26, -20, y0 + 44, 26, dark, 0.3)
  -- rock cheeks and the hood: lumpy rocks layered where the boxes stood
  for _, s in ipairs({ -1, 1 }) do
    M.rock(v, -36, y0 - 4, s * 43, 21, 54, 16, rock, 61 + s, 5, 10)
    M.rock(v, -44, y0 - 4, s * 52, 18, 36, 14, rockD, 63 + s, 4, 9)
    M.rock(v, -16, y0 - 4, s * 46, 9, 13, 9, rockD, 65 + s, 3, 8)
  end
  M.rock(v, -42, y0 + 44, 0, 24, 28, 54, rock, 67, 5, 12)
  M.rock(v, -52, y0 + 66, -6, 20, 24, 40, rockD, 69, 4, 10)
  -- the portal: square-set posts, the lintel, a cap sill, knee braces
  for _, s in ipairs({ -1, 1 }) do
    bbox(v, -15, y0 - 1, s * 27 - 3, -9, y0 + 46, s * 27 + 3, wood, 0.7)
    tube(v, { { -12, y0 + 34, s * 24 }, { -12, y0 + 42.5, s * 15.5 } }, 1.3, 5, sh(wood, 0.9))
    K.bolt(v, -9, y0 + 43, s * 27, "x", 0.8, IRON_L)
  end
  bbox(v, -16, y0 + 42, -33, -8, y0 + 49, 33, wood, 0.8)
  bbox(v, -17, y0 + 49, -35, -7, y0 + 51, 35, sh(wood, 0.82), 0.5)
  -- two sets receding into the dark (dimmer)
  for i, u in ipairs({ -30, -44 }) do
    local k = 0.55 - i * 0.15
    for _, s in ipairs({ -1, 1 }) do bbox(v, u - 2.5, y0 - 1, s * 23 - 2.5, u + 2.5, y0 + 40, s * 23 + 2.5, sh(wood, k), 0.5) end
    bbox(v, u - 2.5, y0 + 37, -25, u + 2.5, y0 + 42, 25, sh(wood, k), 0.5)
  end
  -- sleepers on the floor running in
  for u = -50, -16, 8 do bbox(v, u - 2, y0 - 1, -14, u + 2, y0 + 0.6, 14, sh(wood, 0.6), 0.4) end
  return v
end

-- ---- the barricade (road units, about the event's centre x, z) ----------------------------------------------------------------------
function M.barricadeVerts(v, base)
  local red, white, dark = c8({ 196, 60, 48 }), c8({ 236, 232, 222 }), c8({ 60, 56, 54 })
  local cone = c8({ 230, 120, 40 })
  K.begin(base, { seed = 71, grime = 0.08, aoH = 12, aoK = 0.25 })
  for _, dz in ipairs({ -26, 26 }) do
    for _, sx in ipairs({ -60, 60 }) do
      -- an A-frame: two splayed legs, a cross brace, the saddle
      for _, lz in ipairs({ -1, 1 }) do tube(v, { { sx, base, dz + lz * 6 }, { sx, base + 16, dz + lz * 1.4 } }, 1.1, 6, dark) end
      tube(v, { { sx, base + 6, dz - 4.4 }, { sx, base + 6, dz + 4.4 } }, 0.6, 5, dark)
      bbox(v, sx - 3, base + 15.2, dz - 2.2, sx + 3, base + 16.4, dz + 2.2, IRON, 0.3)
    end
    -- the striped board: a white plank with leaning red stripes both faces, edge trims
    bbox(v, -66, base + 16, dz - 1.4, 66, base + 24, dz + 1.4, white, 0.5)
    K.hazard(v, -64, base + 16.8, 64, base + 23.2, dz + 1.45, 6, red, white)
    K.hazard(v, -64, base + 16.8, 64, base + 23.2, dz - 1.45, 6, red, white)
    -- an amber lamp at each end
    for _, sx in ipairs({ -60, 60 }) do
      bbox(v, sx - 1.6, base + 24, dz - 1.2, sx + 1.6, base + 26, dz + 1.2, dark, 0.3)
      lathe(v, sx, dz, { { 2.2, base + 26 }, { 2.4, base + 27.4 }, { 2.0, base + 29 }, { 0.01, base + 29.6 } }, 10, c8({ 255, 176, 40 }), { cap0 = dark })
    end
  end
  -- cones (with a base plate and a white band)
  for _, sx in ipairs({ -110, -90, 90, 110 }) do
    bbox(v, sx - 5, base, -5, sx + 5, base + 0.8, 5, c8({ 40, 38, 36 }), 0.3)
    lathe(v, sx, 0, { { 4.4, base + 0.8 }, { 3.4, base + 4.6 }, { 2.6, base + 7.2 }, { 1.4, base + 11.4 }, { 0.6, base + 12.4 }, { 0.01, base + 12.6 } }, 12, cone,
      { cols = { cone, white, cone, cone, cone } })
  end
  return v
end

-- ---- the hideout stairwell -------------------------------------------------------------------------------------------------------
function M.wellVerts(v, w)
  local x0, z0, x1, z1 = w.x0, w.z0, w.x1, w.z1
  local top, bot = w.top or 0, (w.top or 0) - (w.depth or 26)
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local WALL, FLOOR, STEP = c8({ 92, 96, 88 }), c8({ 112, 104, 92 }), c8({ 150, 136, 112 })
  local NOSE = c8({ 120, 118, 112 })
  K.begin(bot, { seed = 81, grime = 0.16, aoH = 10, aoK = 0.35 })
  bbox(v, x0, bot - 2, z0, x1, bot, z1, FLOOR, 0.2)
  -- the shaft walls in panels with seams + a skirting
  local function wall(ax0, az0, ax1, az1)
    bbox(v, ax0, bot, az0, ax1, top - 2, az1, WALL, 0.15)
    local alongX = abs(ax1 - ax0) > abs(az1 - az0)
    local L = alongX and (ax1 - ax0) or (az1 - az0)
    local n = max(1, floor(L / 14))
    for i = 1, n - 1 do
      local t = i / n
      if alongX then local x = ax0 + (ax1 - ax0) * t; bbox(v, x - 0.25, bot, az0 - 0.15, x + 0.25, top - 2, az1 + 0.15, sh(WALL, 0.78), 0.1)
      else local z = az0 + (az1 - az0) * t; bbox(v, ax0 - 0.15, bot, z - 0.25, ax1 + 0.15, top - 2, z + 0.25, sh(WALL, 0.78), 0.1) end
    end
    bbox(v, ax0 - (alongX and 0 or 0.3), bot, az0 - (alongX and 0.3 or 0), ax1 + (alongX and 0 or 0.3), bot + 1.6, az1 + (alongX and 0.3 or 0), sh(WALL, 0.7), 0.2)
  end
  wall(x0, z0, x1, z0 + 1); wall(x0, z1 - 1, x1, z1); wall(x0, z0, x0 + 1, z1); wall(x1 - 1, z0, x1, z1)
  local n = w.steps or 6
  local axis = w.axis or "x"
  local rail = {}
  for i = 1, n do
    local yTop = top - (top - bot) * i / (n + 1)
    if axis == "x" then
      local sx = x1 - (x1 - x0) * (i - 0.5) / (n + 1)
      local hw, hd = (x1 - x0) / (2 * (n + 1)), (z1 - z0) / 2 * 0.8
      bbox(v, sx - hw, bot, cz - hd, sx + hw, yTop, cz + hd, STEP, 0.3)
      bbox(v, sx - hw - 0.2, yTop - 0.6, cz - hd, sx - hw + 0.8, yTop + 0.15, cz + hd, NOSE, 0.15)
      rail[#rail + 1] = { sx, yTop + 9, cz + hd - 0.8 }
    else
      local sz = z1 - (z1 - z0) * (i - 0.5) / (n + 1)
      local hw, hd = (x1 - x0) / 2 * 0.8, (z1 - z0) / (2 * (n + 1))
      bbox(v, cx - hw, bot, sz - hd, cx + hw, yTop, sz + hd, STEP, 0.3)
      bbox(v, cx - hw, yTop - 0.6, sz - hd - 0.2, cx + hw, yTop + 0.15, sz - hd + 0.8, NOSE, 0.15)
      rail[#rail + 1] = { cx + hw - 0.8, yTop + 9, sz }
    end
  end
  if #rail >= 2 then
    tube(v, rail, 0.45, 6, NOSE)
    for i = 1, #rail, 2 do local p = rail[i]; tube(v, { { p[1], p[2] - 9, p[3] }, { p[1], p[2], p[3] } }, 0.35, 5, NOSE) end
  end
  -- a caged bulkhead lamp on the far wall
  local lx, lz = (axis == "x") and (x0 + 1.4) or cx, (axis == "x") and cz or (z0 + 1.4)
  bbox(v, lx - 1.6, top - 9, lz - 1.6, lx + 1.6, top - 6, lz + 1.6, c8({ 255, 230, 170 }), 0.4)
  return v
end

-- ---- builders the wrappers call ---------------------------------------------------------------------------------------------------
local function cmdlMesh(B)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  return ok and mesh or nil
end

function M.gate(G, B, fr, seg, z, accent)
  local x = seg.roadX(z)
  local yaw = math.atan2(seg.roadX(z + 20) - seg.roadX(z - 20), 40)
  local base = seg.base(z)
  K.LOW = K.lowGfx()
  local v = K.raw(function(vv) M.gateVerts(vv, 96, accent, G.PAL) end)
  K.note("road_gate", v, 0)
  K.place(v, yaw, x, base, z)
  K.toF12(B, v, fr)
  M.stats.gates = M.stats.gates + 1
end

function M.mouths(RE, st)
  local room = st and st.rec and st.rec.plusRoom
  local seg = st and st.seg
  if not (room and seg) or seg.sea or seg.seabed then return nil end
  local doors = RE.caveDoors(room, seg)
  if #doors == 0 then return nil end
  local fr = seg.frame
  local B = { v = {}, n = 0 }
  K.LOW = K.lowGfx()
  for _, m in ipairs(doors) do
    local s = m.side
    local y0 = seg.heightL(m.x, m.z) - 1
    local v = K.raw(function(vv) M.mouthVerts(vv, 0, RE.ROCK, RE.ROCK_DARK, RE.WOOD, RE.DARK) end)
    K.note("road_mouth", v, 0)
    -- local u (toward the road) -> road x = m.x + s * u: a mirror for s < 0 (u -> -x), then the place
    local seen = {}
    for _, q in ipairs(v) do
      if not seen[q] then
        seen[q] = true
        q[1] = m.x + s * q[1]; q[3] = m.z + q[3]; q[2] = q[2] + y0
        if q[10] then q[10] = s * q[10] end
      end
    end
    K.toF12(B, v, fr)
    if st.coll and st.coll.addCircle then
      for _, c in ipairs({ { -30, -42, 15 }, { -30, 42, 15 }, { -56, 0, 20 } }) do
        local wx, wz = fr:toWorld(m.x + s * c[1], m.z + c[2])
        st.coll:addCircle(wx, wz, c[3])
      end
    end
    RE.stats.mouths = RE.stats.mouths + 1
    M.stats.mouths = M.stats.mouths + 1
  end
  local mesh = cmdlMesh(B)
  if not mesh then return nil end
  return { mesh = mesh, which = "mouths", style = "cave", tris = B.n / 36 }
end

function M.barricade(RV, st, ev)
  local seg, fr = st.seg, st.frame
  local B = { v = {}, n = 0 }
  local z = ev.z
  local x = seg.roadX(z)
  local base = seg.base(z)
  K.LOW = K.lowGfx()
  local v = K.raw(function(vv) M.barricadeVerts(vv, 0) end)
  K.note("road_barricade", v, 0)
  K.place(v, 0, x, base, z)
  K.toF12(B, v, fr)
  local circles = {}
  for _, dz in ipairs({ -26, 26 }) do for _, cx in ipairs({ -45, -15, 15, 45 }) do circles[#circles + 1] = { fr:toWorld(x + cx, z + dz) } end end
  for _, sx in ipairs({ -110, -90, 90, 110 }) do circles[#circles + 1] = { fr:toWorld(x + sx, z) } end
  local mesh = cmdlMesh(B)
  local first = #st.coll.circles + 1
  for _, c in ipairs(circles) do st.coll:addCircle(c[1], c[2], 9) end
  RV.stats.builds = RV.stats.builds + 1
  M.stats.barricades = M.stats.barricades + 1
  return { mesh = mesh, first = first, last = #st.coll.circles }
end

function M.well(BD, w)
  local B = { v = {}, n = 0 }
  K.LOW = K.lowGfx()
  local v = K.raw(function(vv) M.wellVerts(vv, w) end)
  K.note("p1_well", v, 0)
  K.toF12(B, v)
  BD.stats.wells = (BD.stats.wells or 0) + 1
  M.stats.wells = M.stats.wells + 1
  return cmdlMesh(B), #B.v
end

-- ---- install: wrap the owners' functions (each falls back to its original with MpKit.OFF or on an error) ----------------------
M.orig = {}
local function wrap(mod, name, key, fn)
  if not mod or not mod[name] or M.orig[key] then return end
  local orig = mod[name]
  M.orig[key] = orig
  mod[name] = function(...)
    if K.OFF then return orig(...) end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
    M.lastError = key .. ": " .. tostring(a)
    return orig(...)
  end
end
function M.install()
  local okG, G = pcall(require, "src.colosseum.plus.road.RoadGate")
  if okG then wrap(G, "gate", "RoadGate.gate", function(B, fr, seg, z, accent) local n0 = B.n; local ok, e = pcall(M.gate, G, B, fr, seg, z, accent); if not ok then B.n = n0; for i = #B.v, n0 + 1, -1 do B.v[i] = nil end; error(e, 0) end end) end
  local okE, RE = pcall(require, "src.colosseum.plus.road.RoadEntrances")
  if okE then wrap(RE, "build", "RoadEntrances.build", function(st) if RE.OFF then return nil end; return M.mouths(RE, st) end) end
  local okV, RV = pcall(require, "src.colosseum.plus.road.RoadEvents")
  if okV then wrap(RV, "build", "RoadEvents.build", function(st, ev) return M.barricade(RV, st, ev) end) end
  local okB, BD = pcall(require, "src.colosseum.plus.prologue.P1Backdrop")
  if okB then wrap(BD, "buildWell", "P1Backdrop.buildWell", function(w) return M.well(BD, w) end) end
  return true
end
return M
