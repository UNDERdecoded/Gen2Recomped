-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON COLOSSEUM (story r99, -- r99): THE FIELD CAMERA FROM THE ROOM'S CAMERA ROWS AND NATIVES 127 / 147-150.
-- No game data here.
--
-- FROM CODE (start.dol USA, FORMATS "Story r99: the field camera"):
--   * the room REL's 0x18-byte rows (RoomRel "boxes", the cache's field.marks: x, y, z, A, B, C) are the room's
--     CAMERA ROWS: the room load 0x80117164 keeps their count / table at r13 - 0x5AB8 / - 0x5AB4.
--   * every field frame 0x801171C8 (from the floor frame 0x80113A0C): one row -> its A / B / C; more -> 0x80117514
--     weighs every row by 0.001 / d^2 (d^2 = PSVECSquareDistance of the row's x, y, z to the camera's target = Wes's
--     position, camera +0x1C; d^2 <= 1 takes that row as it is), then new = 0.25 old + 0.75 target each frame (the
--     first frame: the target). Then 0x80176868 (B -> camera +0x40), 0x801767E0 (A -> +0x44), 0x80176758 (C -> +0x14).
--   * the camera (struct [r13 - 0x7BE0], Dolphin states w93a / w93cloud / w93cave / w95t1f / w93t2f): the target
--     +0x1C = Wes, the look offset +0x28 = (0, 14, 0), the eye +0x04 = Wes + (A sin C, B, A cos C) - B is the eye's
--     height over Wes's feet (not over the look point) - and the fov +0x48 = 30 (0x80179BEC's default; 3 .. 120).
--   * natives 147 (B), 148 (A), 149 (C), 150 (fov) set one value (and the floor's record at [r13 - 0x5678], 0x28-byte
--     rows by floor id: +0x18 B, +0x1C A, +0x20 C, +0x24 fov); native 127 (B, A, C) = the floor's own default camera
--     (record +0x08..+0x10). A room without camera rows keeps those (M2_cave_1F_1 B 85 A 100; D4_tower_2F B 98.85
--     A 81.9), a room with rows is steered by them every frame.
-- PORT: the player's own turns / zoom (stick, keys, wheel, touch) stay as an offset over the game's camera (as XD's
-- Xd34Cam). COLOSSEUM+ rooms (rec.plusRoom) and XD rooms are left alone. M.ON = false gives the old free camera.

local M = { ON = true }
M.LOOK_HEIGHT = 14 -- camera +0x28: (0, 14, 0)
M.FOV = 30 -- 0x80179BEC: camera +0x48
M.HZ = 60
M.OLD, M.NEW = 0.25, 0.75 -- 0x801172A0: sda2 -0x66CC / -0x66C8
M.W = 0.001 -- 0x80117514: sda2 -0x66C0
M.stats = { rooms = 0, frames = 0, natives = {} }

local CamGround = require("src.colosseum.field.CamGround") -- coordfix camground

local function num(v) return type(v) == "number" and v or nil end

-- (pure) is this a camera row? (a level distance and a height above 1, a yaw within a turn)
function M.camRow(c)
  return type(c) == "table" and #c >= 6 and type(c[4]) == "number" and c[4] > 1 and type(c[5]) == "number" and c[5] > 1
    and type(c[6]) == "number" and math.abs(c[6]) <= 7
end

-- (pure) the room's camera rows from a cache field record (marks = { x, y, z, A, B, C }). The cache's marks are EVERY
-- 0x18-row table of the REL one after another (RoomRel `boxes`): the camera table comes first; the TV table (zeros as
-- floats: the houses, M4_out's last 6, S1_shop_1F) or other rows after it (S1_out's 5, M2_enter_1F_2) are not camera
-- rows. So: the leading run of camera rows only (M1_out 14 = Dolphin K13's 14, M3_out 11 = w93a's 11, S1_out 2).
function M.rows(field)
  local out = {}
  if type(field) ~= "table" or type(field.marks) ~= "table" then return out end
  for _, c in ipairs(field.marks) do
    if not M.camRow(c) then break end
    out[#out + 1] = { x = c[1], y = c[2], z = c[3], A = c[4], B = c[5], C = c[6] }
  end
  return out
end

-- (pure) 0x80117514: the weighted { A, B, C } at the target point, or nil (no weight)
function M.blend(rows, px, py, pz)
  if #rows == 1 then local r = rows[1]; return { r.A, r.B, r.C } end
  local w, a, b, c = 0, 0, 0, 0
  for _, r in ipairs(rows) do
    local dx, dy, dz = r.x - px, r.y - py, r.z - pz
    local d2 = dx * dx + dy * dy + dz * dz
    if not (d2 > 1) then return { r.A, r.B, r.C } end
    local k = M.W / d2
    w, a, b, c = w + k, a + r.A * k, b + r.B * k, c + r.C * k
  end
  if w == 0 then return nil end
  return { a / w, b / w, c / w }
end

-- (pure) 0x801171C8's smoothing over dt seconds (0.25 old + 0.75 target per 1/60 s)
function M.smooth(cur, target, dt)
  if not cur then return { target[1], target[2], target[3] } end
  local k = 1 - M.OLD ^ math.max(0, (dt or 0) * M.HZ)
  return { cur[1] + (target[1] - cur[1]) * k, cur[2] + (target[2] - cur[2]) * k, cur[3] + (target[3] - cur[3]) * k }
end

-- (pure) the game's A, B, C, fov -> the port's yaw, pitch, distance (look point = feet + LOOK_HEIGHT), fov
function M.toPort(A, B, C, fov)
  local h = B - M.LOOK_HEIGHT
  return C, math.atan2(h, A), math.sqrt(A * A + h * h), math.max(3, math.min(120, fov or M.FOV))
end

-- r100: THE ROOM MODEL'S OWN CAMERA. The floor load (0x801134E4 -> 0x80179404) takes the room DAT's scene_data camera
-- set (registered as file id | 0x1800) and 0x80179748 turns its eye - interest (d) and CObj fov into the floor's first
-- camera: B = max(0, d.y), A = d.z (A < 10: A 30 and B 0; A > 500: 500), C = atan2(d.x, d.z), fov clamped 3 .. 120;
-- floor record state 0 -> 1 (a floor visited before keeps its record's values: not kept by the port). D4_tower_1F_1
-- B 67.06 A 55.57 fov 45, D4_tower_2F B 98.85 A 81.90 fov 30 (= Dolphin w95t1f / w93t2f), M3_out B 140 A 117.44.
-- (pure) eye, at (3 floats each), fov -> { B, A, C, fov }
function M.fromCObj(eye, at, fov)
  if type(eye) ~= "table" or type(at) ~= "table" then return nil end
  local dx, dy, dz = eye[1] - at[1], eye[2] - at[2], eye[3] - at[3]
  local B, A = math.max(0, dy), dz
  if A < 10 then A, B = 30, 0 elseif A > 500 then A = 500 end
  local f = tonumber(fov) or M.FOV
  return { B = B, A = A, C = math.atan2(dx, dz), fov = math.max(3, math.min(120, f)) }
end
-- import (ColosseumImport:_model, room DATs): the scene_data camera set's CObj -> rec.cam100 (nil: none)
function M.importRoom(dat)
  local okE, cam = pcall(function() return require("src.colosseum.EventCamera").decode(dat) end)
  if not (okE and cam) then return nil end
  local c = M.fromCObj(cam.eye, cam.at, cam.fov)
  if not c then return nil end
  local function q(v) return math.floor(v * 1000 + 0.5) / 1000 end
  return { q(c.B), q(c.A), q(c.C), q(c.fov) }
end

-- the natives (installed by FieldScripts:natives)
function M.install(scripts, t)
  local function rec(k, v)
    M.stats.natives[k] = (M.stats.natives[k] or 0) + 1
    local f = scripts.f
    local room = f and f.rec and f.rec.archive
    local c = scripts.cam99
    if not c or c.room ~= room then c = { room = room }; scripts.cam99 = c end
    c[k] = v
    c.gen = (c.gen or 0) + 1
  end
  local old127 = t[127]
  t[127] = function(vm, th, a, recv)
    local B, A, C = num(a[2]), num(a[3]), num(a[4])
    if B and A and C then rec("B", B); rec("A", A); rec("C", C) end
    if old127 then return old127(vm, th, a, recv) end
    return 0
  end
  t[147] = function(_, _, a) local v = num(a[2]); if v then rec("B", v) end; return 0 end
  t[148] = function(_, _, a) local v = num(a[2]); if v then rec("A", v) end; return 0 end
  t[149] = function(_, _, a) local v = num(a[2]); if v then rec("C", v) end; return 0 end
  t[150] = function(_, _, a) local v = num(a[2]); if v then rec("fov", math.max(3, math.min(120, v))) end; return 0 end
  local okH, Hd = pcall(function() return require("src.colosseum.ScriptNatives").HANDLED end)
  if okH and type(Hd) == "table" then for _, n in ipairs({ 127, 147, 148, 149, 150 }) do Hd[n] = true end end
end

local function clampP(p) return math.max(0.12, math.min(1.35, p)) end -- Field.update's own clamps
local function clampD(d) return math.max(25, math.min(600, d)) end

-- the field hook (Field.update, before the camera follow): the game's camera this frame
function M.step(f, dt)
  if not (f and f.player) then return end
  if not M.ON then -- switched off: the port's old free camera back once
    if f.cam99 then
      local FC = require("src.colosseum.field.Field").FIRST_CAMERA
      f.camYaw, f.camPitch, f.camDist, f.camHeight, f.camFov, f.cam99 = FC.yaw, FC.pitch, FC.dist, nil, nil, nil
    end
    return
  end
  local rec = f.rec
  if not rec or rec.plusRoom or rec.xd then
    if f.cam99 then f.camHeight, f.camFov, f.cam99 = nil, nil, nil end
    return
  end
  local st = f.cam99
  if not st or st.rec ~= rec then
    st = { rec = rec, rows = M.rows(rec.field), oy = 0, op = 0, od = 1 }
    f.cam99 = st
    M.stats.rooms = M.stats.rooms + 1
  end
  local sc = f.scripts and f.scripts.cam99
  if sc and sc.room ~= rec.archive then sc = nil end
  local v
  local rc = type(rec.cam100) == "table" and #rec.cam100 >= 4 and rec.cam100 or nil -- r100: the room DAT's camera { B, A, C, fov }
  if #st.rows > 0 then
    local p = f.player
    local tgt = M.blend(st.rows, p.x, p.y, p.z)
    if tgt then st.v = M.smooth(st.v, tgt, dt) end
    v = st.v
  elseif sc and sc.A and sc.B then
    v = { sc.A, sc.B, sc.C or 0 }
  elseif rc then
    v = { rc[2], rc[1], rc[3] } -- r100
  end
  local roomFov = rc and rc[4] or nil -- r100: the floor's fov from its own camera (native 150 still wins)
  if not v then
    if st.set then f.camHeight, f.camFov = nil, nil; st.set = nil end
    return
  end
  -- the player's own turn / zoom since the last frame
  if st.set then
    local y, pp, d = f.camYaw or st.set[1], f.camPitch or st.set[2], f.camDist or st.set[3]
    st.oy = st.oy + (y - st.set[1])
    st.op = CamGround.offset(st.op, pp, clampP(st.set[2]), st.base) -- coordfix camground
    if clampD(st.set[3]) > 0 then st.od = st.od * (d / clampD(st.set[3])) end
  end
  local yaw, pitch, dist, fov = M.toPort(v[1], v[2], v[3], (sc and sc.fov) or roomFov)
  st.base = pitch
  f.camYaw, f.camPitch, f.camDist = yaw + st.oy, st.op == 0 and pitch or clampP(pitch + st.op), dist * st.od -- coordfix camground: the limits hold for the sum
  f.camHeight, f.camFov = M.LOOK_HEIGHT, fov
  if not st.set then
    f.camDistEff = f.camDist -- the room's first frame: no zoom from the last room's camera
    if f.camTarget then f.camTarget[1], f.camTarget[2], f.camTarget[3] = f.player.x, f.player.y + M.LOOK_HEIGHT, f.player.z end
  end
  st.set = { f.camYaw, f.camPitch, f.camDist }
  f._camSet = st -- coordfix camground
  M.stats.frames = M.stats.frames + 1
  M.stats.last = { A = v[1], B = v[2], C = v[3], fov = fov, rows = #st.rows, room = rec.archive }
end

return M
