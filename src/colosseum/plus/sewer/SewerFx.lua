-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SEWER round 1 (user 2026-12-22: "some areas have floating water that you have to drain ... rework it"):
-- THE WATERWORKS' MOVING WATER. A + room's `sewer.falls` list pours water from a culvert / pipe mouth into a basin while
-- that basin's water level (puzzle/GymMech14 `tide`) is one the falls feed, and stops when the valve drains it:
--
--   sewer = { falls = { {
--     x, z, top,          -- the lip the water leaves (world units; `top` = its height)
--     w,                  -- the sheet's width (across)
--     f = deg,            -- the way the water pours out (0 = toward +z, 90 = toward +x, 180 = -z, 270 = -x)
--     tide = "<id>",      -- the basin it falls into (its surface is the sheet's foot; no tide = falls to `foot`)
--     on = { levels },    -- the tide's level indices it flows at (default: every level above the lowest)
--     foot = y?,          -- the foot when no tide / the basin is empty (default 0)
--     reach = u?,         -- how far out the sheet arcs before it drops (default 2.5)
--   } } }
--
-- The sheet is the disc's flowing stream water (plus/water/DiscWater "river": Agate's stream material and its own .cman
-- tracks, by reference - nothing stored), a curved ribbon from the lip to the surface; a churned white ring (original,
-- vertex coloured) where it lands. The sheet follows the surface as the level moves (a mesh per whole unit of drop,
-- cached for the room load) and thins out / starts again over ~0.6 s when the valve changes. Ticked from
-- sewer/PhenacDry.tick's caller (PlusField, the "-- sewer1" line) through M.tick. Pure: `flows`, `sheetVerts`.

-- falls3 (CPLUS-FALLS-3, continuing the user's "a pool at the top of every waterfall that blends seamlessly"): a fall
-- with `mouth = { sill = y, depth = u, out = u? }` pours out of its culvert's PIPE MOUTH: the water rides over the sill
-- (`sill` = its top, + MOUTH_LIFT) from inside the dark bore (`depth` = lip -> the bore's face; `out` = the sill's front
-- past x / z along f) and turns over the lip into the sheet - ONE mesh (the tongue's rows end in the sheet's first row,
-- the flow coordinate running on), the tongue dimmer back in the bore (the additive water scales with the vertex colour),
-- the sheet leaving the lip flatter; a broken white band of foam on the brink. FALLS3OFF=1 = the round-1 sheet exactly.
local M = {}
M.OFF = false
M.MOUTH = os.getenv("FALLS3OFF") ~= "1" -- falls3
M.MOUTH_LIFT = 0.5 -- falls3: the water's depth over the sill
M.FADE = 0.6
M.stats = { rooms = 0, falls = 0, meshes = 0, flowing = 0, errors = 0 }
M.state = nil
local sqrt, max, min, abs, floor, sin, cos, rad = math.sqrt, math.max, math.min, math.abs, math.floor, math.sin, math.cos, math.rad

-- ---- pure ---------------------------------------------------------------------------------------------------------
-- does a fall flow at tide level index `level` (levels = the tide's list)?
function M.flows(fall, level, nLevels)
  if not fall.tide then return true end
  if fall.on then
    for _, l in ipairs(fall.on) do if l == level then return true end end
    return false
  end
  return (level or 1) > 1
end

-- falls3: a fall's pipe mouth (nil: none / FALLS3OFF): the lip (x, z), the water's height there, the tongue's length
-- back into the bore (`back`, its last 0.6 u hidden inside the bore's box) and the bore's face (`face`, u behind the lip)
function M.mouthOf(fall)
  local m = M.MOUTH and type(fall) == "table" and type(fall.mouth) == "table" and fall.mouth or nil
  if not (m and tonumber(m.sill)) then return nil end
  local a = rad(fall.f or 0)
  local out = tonumber(m.out) or 0
  local face = tonumber(m.depth) or 1.4
  return { x = fall.x + sin(a) * out, z = fall.z + cos(a) * out, top = m.sill + M.MOUTH_LIFT, face = face, back = face + 0.6 }
end
-- falls3: the gush's surface over the sill at d (u, <= 0) from the lip: fuller in the pipe (+0.9 at the bore's face, a
-- sloped face the camera sees instead of an edge-on sheet), easing down to the lip's height (a smooth turn into the sheet)
M.GUSH = 0.9
function M.tongueY(mo, d)
  local q = min(1, max(0, -d / mo.face))
  return mo.top + M.GUSH * q * q * (3 - 2 * q)
end

-- the sheet as 12-number vertices: from the lip (x, top, z) out along f, curving down to `foot`; uv = (across, down)/tile
function M.sheetVerts(fall, foot, tile)
  tile = tile or 40
  local v = {}
  local w = (fall.w or 8) / 2
  local a = rad(fall.f or 0)
  local ox, oz = sin(a), cos(a)       -- out of the wall
  local ax, az = cos(a), -sin(a)      -- across
  local mo = M.mouthOf(fall) -- falls3
  local lx, lz = mo and mo.x or fall.x, mo and mo.z or fall.z -- falls3: the lip at the sill's front
  local top = mo and mo.top or fall.top -- falls3: the water over the sill
  local drop = max(0.5, top - foot)
  local reach = fall.reach or 2.5
  local N = 6
  local c = { 255, 255, 255, 255 }
  local function P(t, s)
    -- a falling arc: out `reach` x sqrt-ish, down along t
    local out = reach * (1 - (1 - t) ^ 2)
    local y = top - drop * (mo and t ^ 1.35 or t) -- falls3: the gush leaves the mouth flatter, then drops
    return lx + ox * out + ax * s, y, lz + oz * out + az * s, s / tile, (top - y) / tile
  end
  local function put(x, y, z, u, w2)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = u, w2
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4]
    v[i + 10], v[i + 11], v[i + 12] = ox, 0, oz
  end
  if mo then -- falls3: the tongue over the sill, from inside the bore (dim) to the lip (its last row = the sheet's first)
    local rows = { { -mo.back, 70 }, { -mo.face, 150 }, { -mo.face * 0.6, 200 }, { -mo.face * 0.3, 235 }, { 0, 255 } }
    local function T(d, s) return lx + ox * d + ax * s, M.tongueY(mo, d), lz + oz * d + az * s, s / tile, d / tile end
    local white = c
    for k = 1, #rows - 1 do
      local d0, k0, d1, k1 = rows[k][1], rows[k][2], rows[k + 1][1], rows[k + 1][2]
      local c0, c1 = { k0, k0, k0, k0 }, { k1, k1, k1, k1 }
      local x00, y00, z00, u00, v00 = T(d0, -w); local x01, y01, z01, u01, v01 = T(d0, w)
      local x10, y10, z10, u10, v10 = T(d1, -w); local x11, y11, z11, u11, v11 = T(d1, w)
      c = c0; put(x00, y00, z00, u00, v00); put(x01, y01, z01, u01, v01); c = c1; put(x11, y11, z11, u11, v11)
      c = c0; put(x00, y00, z00, u00, v00); c = c1; put(x11, y11, z11, u11, v11); put(x10, y10, z10, u10, v10)
    end
    c = white
  end
  for k = 0, N - 1 do
    local t0, t1 = k / N, (k + 1) / N
    local x00, y00, z00, u00, v00 = P(t0, -w)
    local x01, y01, z01, u01, v01 = P(t0, w)
    local x10, y10, z10, u10, v10 = P(t1, -w)
    local x11, y11, z11, u11, v11 = P(t1, w)
    put(x00, y00, z00, u00, v00); put(x01, y01, z01, u01, v01); put(x11, y11, z11, u11, v11)
    put(x00, y00, z00, u00, v00); put(x11, y11, z11, u11, v11); put(x10, y10, z10, u10, v10)
  end
  if not mo then return v end
  -- falls3: the pale body under the additive water (the gush reads against the dark bore / the wall): the same triangles,
  -- blue-white, its alpha the water's fade x (70 at the lip .. 150 at the foot) - as road/RoadFalls' sheet body
  local body = {}
  for i = 1, #v, 12 do
    local k = v[i + 5] / 255
    local q = max(0, min(1, (top - v[i + 1]) / drop))
    for j = 0, 11 do body[i + j] = v[i + j] end
    body[i + 5], body[i + 6], body[i + 7], body[i + 8] = 200, 226, 236, floor(k * (70 + 80 * q))
  end
  return v, body
end

-- the churned water where the sheet lands: a ragged white ring (vertex alpha), y = 0 (the actor carries the height)
function M.foamVerts(fall)
  local v = {}
  local a = rad(fall.f or 0)
  local mo = M.mouthOf(fall) -- falls3: under the pipe mouth's lip
  local cx, cz = (mo and mo.x or fall.x) + sin(a) * (fall.reach or 2.5), (mo and mo.z or fall.z) + cos(a) * (fall.reach or 2.5)
  local r0, r1 = (fall.w or 8) * 0.35, (fall.w or 8) * 0.95
  local n = 16
  local function put(x, y, z, al)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = 0, 0
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = 235, 245, 250, al
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  for k = 0, n - 1 do
    local b0, b1 = k / n * 2 * math.pi, (k + 1) / n * 2 * math.pi
    local j0 = 1 + 0.25 * sin(k * 2.7)
    local j1 = 1 + 0.25 * sin((k + 1) * 2.7)
    put(cx, 0.35, cz, 200); put(cx + cos(b0) * r1 * j0, 0.35, cz + sin(b0) * r1 * j0, 0); put(cx + cos(b1) * r1 * j1, 0.35, cz + sin(b1) * r1 * j1, 0)
    put(cx, 0.35, cz, 200); put(cx + cos(b0) * r0, 0.36, cz + sin(b0) * r0, 160); put(cx + cos(b1) * r0, 0.36, cz + sin(b1) * r0, 160)
  end
  return v
end

-- falls3: the broken white band where the water turns over the pipe mouth's lip (world verts, vertex alpha; nil: no
-- mouth): from 0.9 u back on the tongue over the brink to the sheet's first ~12 %, lifted / pushed out 0.08 u off the water
function M.lipFoamVerts(fall, foot)
  local mo = M.mouthOf(fall)
  if not mo then return nil end
  local v = {}
  local w = (fall.w or 8) / 2
  local a = rad(fall.f or 0)
  local ox, oz = sin(a), cos(a)
  local ax, az = cos(a), -sin(a)
  local reach = fall.reach or 2.5
  local drop = max(0.5, mo.top - (foot or fall.foot or 0))
  local t1 = 0.12
  local out1 = reach * (1 - (1 - t1) ^ 2) + 0.08
  local y1 = mo.top - drop * t1 ^ 1.35
  local n = 10
  local function put(x, y, z, al)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = 0, 0
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = 236, 244, 248, al
    v[i + 10], v[i + 11], v[i + 12] = ox, 0.6, oz
  end
  local function al(j) local q = sin(j * 12.9898 + (fall.x or 0) * 0.37) * 43758.5453; q = q - floor(q); return floor(90 + 130 * q) end
  for j = 0, n - 1 do
    local s0, s1 = -w + 2 * w * j / n, -w + 2 * w * (j + 1) / n
    local A0, A1 = al(j), al(j + 1)
    local function B(s, d, y) return mo.x + ox * d + ax * s, y, mo.z + oz * d + az * s end
    local yb = M.tongueY(mo, -0.9) + 0.06 -- (on the gush's surface)
    local bx0, by0, bz0 = B(s0, -0.9, yb); local bx1, by1, bz1 = B(s1, -0.9, yb)
    local lx0, ly0, lz0 = B(s0, 0, mo.top + 0.06); local lx1, ly1, lz1 = B(s1, 0, mo.top + 0.06)
    local fx0, fy0, fz0 = B(s0, out1, y1); local fx1, fy1, fz1 = B(s1, out1, y1)
    put(bx0, by0, bz0, 0); put(bx1, by1, bz1, 0); put(lx1, ly1, lz1, A1)
    put(bx0, by0, bz0, 0); put(lx1, ly1, lz1, A1); put(lx0, ly0, lz0, A0)
    put(lx0, ly0, lz0, A0); put(lx1, ly1, lz1, A1); put(fx1, fy1, fz1, 0)
    put(lx0, ly0, lz0, A0); put(fx1, fy1, fz1, 0); put(fx0, fy0, fz0, 0)
  end
  return v
end

-- ---- field --------------------------------------------------------------------------------------------------------
local function model(key, mesh, verts)
  local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
  for i = 1, #verts, 12 do
    for k = 1, 3 do local x = verts[i + k - 1]; if x < lo[k] then lo[k] = x end; if x > hi[k] then hi[k] = x end end
  end
  return { rec = { file = "plus_sewer:" .. key, name = "plus_sewer:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi,
    lights = require("src.colosseum.plus.hm.HmModels").LIGHTS }, mesh = mesh, clips = {}, speeds = {}, tris = #verts / 36 }
end
local function actor(f, m)
  if not (m and m.mesh) then return nil end
  local a = require("src.colosseum.field.FieldActor").new(m, nil, 0, 0, 0, 0)
  a.radius = -((f.player and f.player.radius) or 4)
  a.sewer1 = true
  a.noShadow = true
  return a
end
local function listed(f, a)
  if not a then return end
  for _, x in ipairs(f.npcs or {}) do if x == a then return end end
  f.npcs[#f.npcs + 1] = a
end

local function sheetModel(st, f, i, fall, foot)
  local key = i .. "@" .. floor(foot + 0.5)
  local m = st.meshes[key]
  if m == nil then
    local verts, body = M.sheetVerts(fall, floor(foot + 0.5))
    local cm = require("src.colosseum.plus.water.DiscWater").build(f, body and { { verts = body, translucent = true }, { verts = verts, water = "river" } } or { { verts = verts, water = "river" } }) -- falls3: + the pale body (pipe mouths)
    m = cm and model("fall" .. key, cm, verts) or false
    st.meshes[key] = m
    if m then M.stats.meshes = M.stats.meshes + 1 end
  end
  return m or nil
end

local function tideOf(id)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  local t = st and st.g14 and st.g14.tides and st.g14.tides[id]
  return t
end

function M.tick(P, f, dt)
  if M.OFF or not (f and f.rec) then return end
  local def = f.rec.plusRoom
  local list = def and def.sewer and def.sewer.falls
  if not list or #list == 0 then M.state = nil; return end
  local st = M.state
  if not st or st.room ~= f.room or st.rec ~= f.rec then
    st = { room = f.room, rec = f.rec, meshes = {}, falls = {} }
    for i, fall in ipairs(list) do
      local foam = require("src.colosseum.plus.hm.HmModels").mesh
      local fv = M.foamVerts(fall)
      local B = { v = fv, n = #fv }
      local cm = foam(B, true)
      st.falls[i] = { def = fall, a = 0, foam = cm and actor(f, model("foam" .. i, cm, fv)) or nil }
    end
    M.state = st
    M.stats.rooms = M.stats.rooms + 1
    M.stats.falls = #list
  end
  local flowing = 0
  for i, e in ipairs(st.falls) do
    local fall = e.def
    local t = fall.tide and tideOf(fall.tide)
    local h = t and t.h or (fall.foot or 0)
    local want = (t == nil and not fall.tide) or (t and M.flows(fall, t.level, #(t.def and t.def.levels or {})))
    -- (a level change in progress: the inflow runs while the basin fills, stops while it drains)
    if t and t.to then want = M.flows(fall, t.level) and t.to >= h end
    e.a = want and min(1, e.a + dt / M.FADE) or max(0, e.a - dt / M.FADE)
    local foot = max(fall.foot or 0, h)
    local m = e.a > 0 and sheetModel(st, f, i, fall, foot) or nil
    if m and not e.sheet then e.sheet = actor(f, m) end
    if e.sheet then
      e.sheet.hidden = not m or e.a <= 0.01
      if m then
        e.sheet.m = m
        for _, q in ipairs(m.mesh.parts or {}) do
          q._d0 = q._d0 or { q.diffuse[1], q.diffuse[2], q.diffuse[3], q.diffuse[4] }
          local d = q._d0
          q.diffuse = { d[1] * e.a, d[2] * e.a, d[3] * e.a, d[4] * e.a }
        end
        listed(f, e.sheet)
      end
    end
    if M.MOUTH and fall.mouth then -- falls3: the lip's foam band (one mesh per foot, as the sheet's)
      local key = i .. "@" .. floor(foot + 0.5)
      st.lips = st.lips or {}
      local lm = st.lips[key]
      if lm == nil then
        local lv = M.lipFoamVerts(fall, floor(foot + 0.5))
        local cm = lv and require("src.colosseum.plus.hm.HmModels").mesh({ v = lv, n = #lv }, true)
        lm = cm and model("lip" .. key, cm, lv) or false
        st.lips[key] = lm
      end
      if lm and not e.lip then e.lip = actor(f, lm) end
      if e.lip then
        e.lip.hidden = not lm or e.a <= 0.01
        if lm then
          e.lip.m = lm
          local wob = 0.8 + 0.2 * sin((love and love.timer and love.timer.getTime() or 0) * 5.3 + i * 1.7)
          for _, q in ipairs(lm.mesh.parts or {}) do q.diffuse = { 1, 1, 1, e.a * wob } end
          if not e.lip.hidden then listed(f, e.lip) end
        end
      end
    end
    if e.foam then
      e.foam.hidden = e.a <= 0.01 or (t ~= nil and h < 0.6)
      e.foam.y = foot
      local wob = 0.75 + 0.25 * sin((love and love.timer and love.timer.getTime() or 0) * 7 + i)
      for _, q in ipairs(e.foam.m.mesh.parts or {}) do q.diffuse = { 1, 1, 1, e.a * wob } end
      if not e.foam.hidden then listed(f, e.foam) end
    end
    if e.a > 0 then flowing = flowing + 1 end
  end
  M.stats.flowing = flowing
end

return M
