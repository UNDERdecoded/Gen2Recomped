-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (round 34, -- xd34s): THE FIELD CAMERA FROM THE ROOM'S CAMERA ROWS. No game data here.
--
-- FROM CODE (start.dol, FORMATS "Round 34 (XD-STORY)"): the room REL's prolog stores its 0x34-byte camera rows
-- (the floor row's +0x14 record) where 0x801236FC / 0x8012374C copy them to [r13 - 0x4D18] (count [r13 - 0x4D1C]);
-- every field frame 0x801237C4 turns them into four numbers and hands them to the field camera (0x801242B8 ->
-- 0x80196CE8 / C60 / BD8 / B28: camera +0x40, +0x44, +0x14, +0x48). A row:
--   +0x00 u8 shape (0 circle, else a turned box) | +0x04 x, y, z | +0x10 A | +0x14 B | +0x18 C | +0x1C r |
--   +0x20 the box's depth / r | +0x24 the box's turn | +0x28 the ease | +0x2C the seconds | +0x30 fov (deg, 3..120)
-- The camera (0x80475580, Dolphin d7a): the eye = the look point + (A sin C, B, A cos C), the look point = the
-- player + (0, 14, 0) (0x8019A3D0's default offset), fov = the vertical angle. So A = the level distance, B = the
-- height over the look point, C = the yaw (the port's camYaw), pitch = atan(B / A).
-- The four numbers:
--   * one row: that row.
--   * every row r > 0.001 and seconds >= 0 (0x80124364 -> 0x8012403C): ZONES. The row whose zone holds the player
--     (circle: |row - player| <= r; box: the offset turned by -turn, |x| < r and |z| < r * depth) stays until the
--     player is in it no longer, then the next row (table order) whose zone holds him; a change eases over its
--     seconds (ease < -1e-5: linear from the start values; < 0.2: t^2 toward the target from the current values each
--     frame; else 0.5 (1 - cos(pi t))^ease in / out from the start values). None holds him: no change.
--   * else (0x80123E8C): the rows' A / B / C / fov weighted by 0.001 / d^2 (d = the level distance to the row's
--     x / z; a row within 1 unit is taken as it is), then the camera moves half way there each frame.
-- Checked against Dolphin's RAM (d7a, D7_out): the player at (448.4, 1.8) -> A 150.34, B 50, C 1.577 by the rule;
-- RAM 150.338 / 49.99 / 1.577, the eye (598.72, 64, 0.83).
-- The cache (29) keeps x, y, z, A, B, C of each row (field.marks); field.cams (all 13 words) comes with the next
-- import (XdImport.fieldRecord, -- xd34s). With marks only: no shape / zones, fov 30 (0x8019A3D0's default).
-- PORT: the player's own turns / zoom (stick, Q / E, wheel, touch) stay as an offset over the rule's camera.

local M = { ON = true }
M.LOOK_HEIGHT = 14 -- 0x8019A3D0: the camera's look offset (0, 14, 0)
M.FOV = 30 -- 0x8019A3D0: the camera's default fov
M.HZ = 60
M.stats = { rooms = 0, frames = 0, mode = "" }

-- (pure) the rows of a field record: full rows (cams) or the cache's six numbers (marks)
function M.rows(field)
  local out = {}
  if not field then return out end
  if type(field.cams) == "table" and #field.cams > 0 then
    for _, c in ipairs(field.cams) do
      out[#out + 1] = { shape = c[1] or 0, x = c[2], y = c[3], z = c[4], A = c[5], B = c[6], C = c[7], r = c[8] or 0,
        depth = c[9] or 1, turn = c[10] or 0, ease = c[11] or 0, secs = c[12] or -1, fov = c[13] or M.FOV }
    end
  elseif type(field.marks) == "table" then
    for _, c in ipairs(field.marks) do
      out[#out + 1] = { shape = 0, x = c[1], y = c[2], z = c[3], A = c[4], B = c[5], C = c[6], r = 0, depth = 1,
        turn = 0, ease = 0, secs = -1, fov = M.FOV }
    end
  end
  return out
end

-- (pure) 0x80124364: "one" / "zones" / "blend" / nil
function M.mode(rows)
  if #rows == 0 then return nil end
  if #rows == 1 then return "one" end
  for _, r in ipairs(rows) do
    if not (r.r > 0.001) or r.secs < 0 then return "blend" end
  end
  return "zones"
end

-- (pure) 0x80123E8C: the weighted target { A, B, C, fov }
function M.blend(rows, px, pz)
  local w, a, b, c, f = 0, 0, 0, 0, 0
  for _, r in ipairs(rows) do
    local dx, dz = r.x - px, r.z - pz
    local d2 = dx * dx + dz * dz
    if d2 <= 1 then return { r.A, r.B, r.C, r.fov } end
    local k = 0.001 / d2
    w, a, b, c, f = w + k, a + r.A * k, b + r.B * k, c + r.C * k, f + r.fov * k
  end
  if w == 0 then return nil end
  return { a / w, b / w, c / w, f / w }
end

-- (pure) 0x8012403C's zone test
function M.inZone(r, px, pz)
  local vx, vz = r.x - px, r.z - pz
  if (r.shape or 0) ~= 0 then
    local a = -(r.turn or 0)
    local ca, sa = math.cos(a), math.sin(a)
    local x, z = vx * ca + vz * sa, -vx * sa + vz * ca
    return math.abs(x) < r.r and math.abs(z) < r.r * (r.depth or 1)
  end
  return math.sqrt(vx * vx + vz * vz) <= r.r
end

-- (pure) the ease of a zone change at t in [0, 1] (the "else" branch: 0.5 (1 - cos) ^ k, mirrored)
function M.ease(t, k)
  local u, flip = t * 2, false
  if u > 1 then flip, u = true, 2 - u end
  local v = (1 - math.cos(math.pi / 2 * u)) ^ k
  if flip then v = 2 - v end
  return 0.5 * v
end

local function lerp4(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k } end
local function vals(r) return { r.A, r.B, r.C, r.fov } end

-- (pure) a new camera state for a room's rows (0x801236FC: row 0, not yet placed)
function M.newState(rows)
  local st = { rows = rows, mode = M.mode(rows), cur = 1, placed = false }
  if rows[1] then st.v = vals(rows[1]); st.start = vals(rows[1]) end
  return st
end

-- (pure) one field update of dt seconds with the player at (px, pz): st.v = { A, B, C, fov }
function M.tick(st, px, pz, dt)
  local rows = st.rows
  if not st.mode then return nil end
  if st.mode == "one" then st.v = vals(rows[1]); st.placed = true; return st.v end
  if st.mode == "blend" then
    local t = M.blend(rows, px, pz)
    if not t then return st.v end
    if not st.placed then st.v, st.placed = t, true
    else st.v = lerp4(st.v, t, 1 - 0.5 ^ (dt * M.HZ)) end
    return st.v
  end
  -- zones
  if not M.inZone(rows[st.cur], px, pz) then
    for i, r in ipairs(rows) do
      if i ~= st.cur and M.inZone(r, px, pz) then
        st.cur = i
        st.start = { st.v[1], st.v[2], st.v[3], st.v[4] }
        st.tr = { t = 0, d = r.secs, ease = r.ease }
        break
      end
    end
  end
  local target = vals(rows[st.cur])
  local tr = st.tr
  if st.placed and tr and tr.d > 0 then
    tr.t = tr.t + dt
    if tr.t >= tr.d then st.v, st.tr = target, nil
    else
      local u = tr.t / tr.d
      if tr.ease < -1e-5 then st.v = lerp4(st.start, target, u)
      elseif tr.ease < 0.2 then st.v = lerp4(st.v, target, u * u)
      else st.v = lerp4(st.start, target, M.ease(u, tr.ease)) end
    end
  else
    st.v, st.start, st.tr, st.placed = target, target, nil, true
  end
  return st.v
end

-- (pure) { A, B, C, fov } -> the port's yaw, pitch, distance
function M.toPort(v)
  local A, B = v[1], v[2]
  return v[3], math.atan2(B, A), math.sqrt(A * A + B * B), math.max(3, math.min(120, v[4]))
end

local function clampP(p) return math.max(0.12, math.min(1.35, p)) end -- Field.update's own clamps
local function clampD(d) return math.max(25, math.min(600, d)) end

-- the field hook: the room's camera each frame (after the scripts' step, before Field's follow)
function M.step(s, dt)
  local f = s and s.f
  if not (M.ON and f and f.player) then return end
  local st = s.cam34
  if not st then
    local rows = M.rows(s.rec and s.rec.field)
    st = M.newState(rows)
    st.oy, st.op, st.od = 0, 0, 1
    s.cam34 = st
    M.stats.rooms = M.stats.rooms + 1
    M.stats.mode = tostring(st.mode) .. " " .. #rows
  end
  if not st.mode then f.camHeight, f.camFov = nil, nil; return end
  -- the player's own turn / zoom since the last frame (Field.update's clamps are not his)
  if st.set then
    local y, p, d = f.camYaw or st.set[1], f.camPitch or st.set[2], f.camDist or st.set[3]
    st.oy = st.oy + (y - st.set[1])
    st.op = require("src.colosseum.field.CamGround").offset(st.op, p, clampP(st.set[2]), st.base) -- coordfix camground
    if clampD(st.set[3]) > 0 then st.od = st.od * (d / clampD(st.set[3])) end
  end
  local v = M.tick(st, f.player.x, f.player.z, dt or 0)
  if not v then return end
  local yaw, pitch, dist, fov = M.toPort(v)
  st.base = pitch
  f.camYaw, f.camPitch, f.camDist = yaw + st.oy, st.op == 0 and pitch or clampP(pitch + st.op), dist * st.od -- coordfix camground
  f.camHeight, f.camFov = M.LOOK_HEIGHT, fov
  if not st.set then f.camDistEff = f.camDist end -- the room's first frame: no zoom-in from the last room's camera
  st.set = { f.camYaw, f.camPitch, f.camDist }
  st.rec = f.rec; f._camSet = st -- coordfix camground
  M.stats.frames = M.stats.frames + 1
  M.stats.last = { yaw = yaw, pitch = pitch, dist = dist, fov = fov, A = v[1], B = v[2], C = v[3], cur = st.cur }
end

function M.install(XS)
  if XS._xd34cam then return end
  XS._xd34cam = true
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    pcall(M.step, s, dt)
    return r
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    s.cam34 = nil
    if s.f then s.f.camHeight, s.f.camFov = nil, nil end
    return oLoad(s, rec, ...)
  end
end

return M
