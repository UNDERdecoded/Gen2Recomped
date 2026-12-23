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

local M = {}
M.OFF = false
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

-- the sheet as 12-number vertices: from the lip (x, top, z) out along f, curving down to `foot`; uv = (across, down)/tile
function M.sheetVerts(fall, foot, tile)
  tile = tile or 40
  local v = {}
  local w = (fall.w or 8) / 2
  local a = rad(fall.f or 0)
  local ox, oz = sin(a), cos(a)       -- out of the wall
  local ax, az = cos(a), -sin(a)      -- across
  local top = fall.top
  local drop = max(0.5, top - foot)
  local reach = fall.reach or 2.5
  local N = 6
  local c = { 255, 255, 255, 255 }
  local function P(t, s)
    -- a falling arc: out `reach` x sqrt-ish, down along t
    local out = reach * (1 - (1 - t) ^ 2)
    local y = top - drop * t
    return fall.x + ox * out + ax * s, y, fall.z + oz * out + az * s, s / tile, (top - y) / tile
  end
  local function put(x, y, z, u, w2)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = u, w2
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4]
    v[i + 10], v[i + 11], v[i + 12] = ox, 0, oz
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
  return v
end

-- the churned water where the sheet lands: a ragged white ring (vertex alpha), y = 0 (the actor carries the height)
function M.foamVerts(fall)
  local v = {}
  local a = rad(fall.f or 0)
  local cx, cz = fall.x + sin(a) * (fall.reach or 2.5), fall.z + cos(a) * (fall.reach or 2.5)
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
    local verts = M.sheetVerts(fall, floor(foot + 0.5))
    local cm = require("src.colosseum.plus.water.DiscWater").build(f, { { verts = verts, water = "river" } })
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
