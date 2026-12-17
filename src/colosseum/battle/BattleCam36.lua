-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE CAMERA (round 36), ported from start.dol:
--
--   * the camera module (state 0x80452EC8): type 7 is an orbit - a BASE
--     point (+0x1C), a TARGET offset (+0x28), the eye at base + RotY(yaw) *
--     (0, height, distance) (0x80177A64's type-7 case: +0x40 height, +0x44
--     distance, +0x14 yaw), four tweens (base 0x4C, target 0x4D, eye 0x4E,
--     rotation 0x4F: 0x80177574 / 0x80177670 / 0x801773F4); while the eye
--     tweens, height / distance / yaw follow it (0x80177EF8). Type 8 plays a
--     camera animation at half rate (0x80176C78: 0x800D18FC(0.5)) placed by an
--     offset position / rotation / scale (0x801786F4: eye and interest x
--     scale, RotX * RotY * RotZ, the mirror bits, + position);
--   * the shot of a sequence (0x801D30BC): a sequence head with a camera
--     animation plays it at the acting POKeMON (its position, turn, the size
--     class's scale 0x801DABAC); else a PROCEDURAL shot: a mode mask from the
--     sequence flags, the shot record (0x801D4FB8: distances / angles /
--     heights by the model's box and size class), the shot kind (0x801D4DA0:
--     the flags' candidates, never the same kind twice running), the move
--     (0x801D349C: kind 0 0x801D3F7C a dolly in / out, 1 a truck sideways, 2
--     a pan between two yaws, 3 a held shot, 4 a fixed wide one, 5 a size-
--     scaled one), the field of view (0x801D44C4: the angle that frames the
--     box, a profile per zoom bit, kinds 1-3 a two-segment zoom timeline from
--     the tables 0x80371F60 / 0x803721C0 picked by 0x801D2B4C, durations
--     0x801D49D8);
--   * every frame (0x801D2D28): the target offset tweens to the effect joint
--     (0.2 s), the zoom timeline advances; a shot without a sequence ends when
--     its tweens end;
--   * the idle camera (0x801C2D80): with no shot, every 200 ticks (half the
--     time skipped) a shot without a sequence at a random battler (trainers and
--     POKeMON, never the same one twice running).
--
-- The constants come from the player's disc (Cam36Import: r2's floats, the
-- timeline tables); the motion rows' timings and joints from the .pkx files.
-- RECONSTRUCTED: the model box (the game grows it from the drawn vertices
-- every frame: here the model's bind-pose box); which side is "negative"
-- (handler +0x76 = -1: here the foe's side); the trainers' POKeMON count for
-- the mode (the 4-entry table 0x80456DE8); seq +0x2C / +0x2E special cases
-- and the 0x13A model check are not applied; which event starts which
-- sequence (attack / damage: the move table's kinds 1 / 2; send-out: the
-- ball's "_open" sequence; faint: a shot without a sequence).

local M = {}
M.TICK = 60            -- 0x800D37CC: ticks a second
M.ANIM_RATE = 0.5      -- 0x80176C78 -> 0x800D18FC
M.IDLE_TICKS = 200     -- 0x801C2D80
M.FOLLOW_TIME = nil    -- 0x801D2D28: r2 - 0x54C0 (from the disc)
M.stats = { shots = 0, anims = 0, idle = 0, kinds = {}, last = nil }

local rnd = (love and love.math and love.math.random) or math.random
function M.setRandom(f) rnd = f end
local function randInt(n) return math.floor(rnd() * n) % math.max(1, n) end

local function lerp(a, b, t) return a + (b - a) * t end
local function v3(x, y, z) return { x or 0, y or 0, z or 0 } end
local function vlerp(a, b, t) return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) } end
local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end
M.has = has

-- ---- data -------------------------------------------------------------------------------------
function M.data(f)
  if not f then return nil end
  if f._cam36 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Cam36Import").PATH)
    f._cam36 = ok and type(v) == "table" and v.K and v or false
  end
  return f._cam36 or nil
end

-- ---- the camera module ------------------------------------------------------------------------
local Cam = {}
Cam.__index = Cam
M.Cam = Cam

function M.newCam(K)
  return setmetatable({ K = K or {}, type = 7, eye = v3(), base = v3(), off = v3(), rot = v3(), h = 10, d = 50, fov = 30,
    tw = {}, moving = false }, Cam)
end

function Cam:setDist(v) self.d = v end      -- 0x801767E0 (+0x44)
function Cam:setHeight(v) self.h = v end    -- 0x80176868 (+0x40)
function Cam:setYaw(v) self.rot[2] = v end  -- 0x80176758 (+0x14)
function Cam:setFov(v)                      -- 0x801766A8: clamped (r2 - 0x5F78 .. - 0x5F74)
  local lo, hi = self.K[-0x5F78] or 3, self.K[-0x5F74] or 120
  self.fov = math.max(lo, math.min(hi, v))
end
-- the tweens (seconds)
function Cam:tween(name, to, dur)
  self.moving = true
  self.tw[name] = { from = { self[name][1], self[name][2], self[name][3] }, to = { to[1], to[2], to[3] }, dur = math.max(1e-6, dur), t = 0 }
end
function Cam:anyMove() return self.tw.base ~= nil or self.tw.eye ~= nil or self.tw.rot ~= nil end -- 0x80176F98

-- the orbit's eye from height / distance / yaw (type 7's final case, 0x80178558)
function Cam:place()
  local y = self.rot[2]
  local c, s = math.cos(y), math.sin(y)
  local vx, vy, vz = 0 * c + self.d * s, self.h, -0 * s + self.d * c
  self.eye = { self.base[1] + vx, self.base[2] + vy, self.base[3] + vz }
  self.at = { self.base[1] + self.off[1], self.base[2] + self.off[2], self.base[3] + self.off[3] }
  self.rot[1] = -math.atan2(self.h, self.d)
end

-- one update (0x80177A64); dt in seconds; follow() = the followed battler's position (or nil)
function Cam:update(dt, follow)
  if self.type == 8 then return self:updateAnim(dt) end
  if self.moving then
    for _, name in ipairs({ "base", "off", "eye", "rot" }) do
      local t = self.tw[name]
      if t then
        t.t = t.t + dt
        if t.t >= t.dur then self[name] = { t.to[1], t.to[2], t.to[3] }; self.tw[name] = nil
        else self[name] = vlerp(t.from, t.to, t.t / t.dur) end
      end
    end
    -- type 7 while moving (0x80177EF8): height / distance (/ yaw) from the eye
    local dx, dy, dz = self.eye[1] - self.base[1], self.eye[2] - self.base[2], self.eye[3] - self.base[3]
    self.h = dy
    self.d = math.sqrt(dx * dx + dz * dz)
    if not self.tw.rot and self.tw.eye then self.rot[2] = math.atan2(dx, dz) end
    if not (self.tw.base or self.tw.off or self.tw.eye or self.tw.rot) then self.moving = false end
  elseif follow then
    -- type 7 not moving (0x80178104): the base follows the battler
    local p = follow()
    if p then self.base = { p[1], p[2], p[3] } end
  end
  self:place()
end

-- type 8: the camera animation at the offset (0x801786F4)
function Cam:playAnim(cam, pos, rot, scale, mirror)
  self.type = 8
  self.anim = { cam = cam, frame = 0, pos = pos or v3(), rot = rot or v3(), scale = scale or { 1, 1, 1 }, mirror = mirror or 0 }
  self.tw, self.moving = {}, false
  self:updateAnim(0)
end

local function rotXYZ(v, r)
  -- M = RotX(rx) * RotY(ry) * RotZ(rz); v' = M v
  local x, y, z = v[1], v[2], v[3]
  local cz, sz = math.cos(r[3]), math.sin(r[3])
  x, y = x * cz - y * sz, x * sz + y * cz
  local cy, sy = math.cos(r[2]), math.sin(r[2])
  x, z = x * cy + z * sy, -x * sy + z * cy
  local cx, sx = math.cos(r[1]), math.sin(r[1])
  y, z = y * cx - z * sx, y * sx + z * cx
  return { x, y, z }
end
M.rotXYZ = rotXYZ

function Cam:updateAnim(dt)
  local a = self.anim
  if not (a and a.cam) then return end
  local EC = require("src.colosseum.EventCamera")
  a.frame = math.min(a.cam.frames or 0, a.frame + dt * M.TICK * M.ANIM_RATE)
  local ex, ey, ez, ax, ay, az, fov = EC.at(a.cam, a.frame)
  local function xf(x, y, z)
    local v = rotXYZ({ x * a.scale[1], y * a.scale[2], z * a.scale[3] }, a.rot)
    if has(a.mirror, 1) then v[1] = -v[1] end
    if has(a.mirror, 2) then v[2] = -v[2] end
    if has(a.mirror, 4) then v[3] = -v[3] end
    return { v[1] + a.pos[1], v[2] + a.pos[2], v[3] + a.pos[3] }
  end
  self.eye, self.at = xf(ex, ey, ez), xf(ax, ay, az)
  self.fov = fov or self.fov
  -- the module keeps eye / base / target in step (0x80178920 ..)
  self.off = { self.at[1] - self.base[1], self.at[2] - self.base[2], self.at[3] - self.base[3] }
  local dx, dz = self.eye[1] - self.base[1], self.eye[3] - self.base[3]
  self.h, self.d = self.eye[2] - self.base[2], math.sqrt(dx * dx + dz * dz)
  a.done = a.frame >= (a.cam.frames or 0)
end

-- ---- the shot record (0x801D4FB8) ------------------------------------------------------------------
-- h = { size = size class -2..3, box = { min = {x,y,z}, max = {x,y,z} }, turn = yaw (radians) }
function M.shotRecord(K, h, mode)
  local S = { turn = h.turn or 0 }
  local cls = h.size or 0
  local f31, f2
  if cls == -2 or cls == -1 then f31, f2 = K[-0x5418], K[-0x5460]
  elseif cls == 1 then f31, f2 = K[-0x5414], K[-0x545C]
  elseif cls == 2 then f31, f2 = K[-0x5410], K[-0x5458]
  elseif cls == 3 then f31, f2 = K[-0x540C], K[-0x5454]
  else f31, f2 = K[-0x5408], K[-0x54AC] end
  -- the angle pair by mode bits 1 / 2 / 4 / 8 / 0x10
  if has(mode, 1) then S.a0, S.a1 = K[-0x54A4], K[-0x5404]
  elseif has(mode, 2) then S.a0, S.a1 = K[-0x5400], K[-0x53FC]
  elseif has(mode, 4) then
    if cls > 0 then S.a0, S.a1 = K[-0x5400], K[-0x53FC] else S.a0, S.a1 = K[-0x53FC], K[-0x53F8] end
  elseif has(mode, 8) then
    if cls > 0 then S.a0, S.a1 = K[-0x53FC], K[-0x53F8] else S.a0, S.a1 = K[-0x53F8], K[-0x53F4] end
  elseif has(mode, 0x10) then S.a0, S.a1 = K[-0x53F4], K[-0x53F0]
  else
    if cls > 0 then S.a0, S.a1 = K[-0x5400], K[-0x53F8] else S.a0, S.a1 = K[-0x5400], K[-0x53EC] end
  end
  -- the distance pair and the height limits by the zoom bits 0x20 / 0x40 / 0x80
  local f30, f29
  if has(mode, 0x20) then S.d0, S.d1, f30, f29 = K[-0x54A0], K[-0x53E0], K[-0x53E8], K[-0x53E4]
  elseif has(mode, 0x40) then S.d0, S.d1, f30, f29 = K[-0x53E0], K[-0x5450], K[-0x53E8], K[-0x53DC]
  elseif has(mode, 0x80) then S.d0, S.d1, f30, f29 = K[-0x5450], K[-0x53D8], K[-0x53E8], K[-0x5494]
  else f29 = K[-0x5494]; S.d0, S.d1, f30 = f29, K[-0x53D8], K[-0x53E8] end
  S.d0, S.d1 = S.d0 * f2, S.d1 * f2
  -- the model's size: the box's extent (0x800E008C: its length) and height
  local bmin, bmax = h.box and h.box.min or { -5, 0, -5 }, h.box and h.box.max or { 5, 10, 5 }
  local ex, ey, ez = bmax[1] - bmin[1], bmax[2] - bmin[2], bmax[3] - bmin[3]
  S.s4 = K[-0x53D4] * math.sqrt(ex * ex + ey * ey + ez * ez)
  S.s8 = ey
  S.h0, S.h1 = bmin[2], bmax[2]
  if S.h0 < f30 then
    S.h0 = f30
    if S.h1 < f30 then S.h1 = K[-0x540C] * f30 end
  end
  if S.h1 > f29 then
    S.h1 = f29
    if S.h0 > f29 then S.h0 = K[-0x53D0] * f29 end
  end
  S.s4, S.s8 = S.s4 * f31, S.s8 * f31
  if S.d0 < K[-0x5494] then S.d0 = K[-0x5494] end
  if S.d1 < K[-0x53CC] then S.d1 = K[-0x53CC] end
  if S.d0 > K[-0x53C8] then S.d0 = K[-0x53C8] end
  if S.d1 > K[-0x53D8] then S.d1 = K[-0x53D8] end
  return S
end

-- ---- the shot kind (0x801D4DA0); M.lastKind = r13 - 0x7B48 ------------------------------------------
function M.shotKind(flags)
  if flags and has(flags, 1) then return 5 end
  local c = {}
  if flags then
    if has(flags, 0x08) then c[#c + 1] = 3 end
    if has(flags, 0x10) then c[#c + 1] = 0 end
    if has(flags, 0x20) then c[#c + 1] = 1 end
    if has(flags, 0x40) then c[#c + 1] = 2 end
  end
  if #c == 0 then c = { 3, 0, 1, 2 } end
  if #c == 1 then M.lastKind = c[1]; return c[1] end
  -- equal chances, never the kind of the shot before (the loop re-rolls)
  for _ = 1, 64 do
    local k = c[math.min(#c, math.floor(rnd() * #c) + 1)]
    if k ~= M.lastKind then M.lastKind = k; return k end
  end
  M.lastKind = c[1]
  return c[1]
end

-- the motion row's frame count the moves use (runtime +0x04 + 4 x count, else the word after)
local function rowWord(row, off)
  if not row then return 0 end
  if off == 0 then return row.c or 0 end
  if off == 4 then return (row.p or 0) + 1 end
  if off == 8 then return row.w8 or 0 end
  local i = (off - 0x0C) / 4
  return row.t and row.t[i] or 0
end
M.rowWord = rowWord
function M.shotFrames(row, shift)
  local c = row and row.c or 0
  local v = rowWord(row, 4 + 4 * c)
  if v == 0 then v = rowWord(row, 8 + 4 * c) end
  return v * 2 ^ (shift or 0)
end

-- ---- the moves (0x801D349C) -----------------------------------------------------------------------
-- far: r31 (handler +0x76 < 0); returns the frames used
function M.move(cam, K, S, kind, frames, far)
  local secs = frames / M.TICK
  local function sideYaw(a0, a1)
    if far then return (S.turn - a0) - (a1 - a0) * rnd() end
    return (S.turn + a0) + (a1 - a0) * rnd()
  end
  if kind == 0 then
    -- 0x801D3F7C: a dolly in (75 %) or out along the shot's line
    local inward = rnd() <= K[-0x543C]
    local p0, p1 = K[-0x54A8], K[-0x5440]
    if inward then p0, p1 = K[-0x5438], K[-0x5434] end
    local r, delay = rnd(), 0
    if r < p0 then delay = 0
    elseif r < p1 then
      local n = randInt(frames); if n < math.floor(frames / 2) then n = math.floor(frames / 2) end
      frames = n
    else
      delay = randInt(frames); if delay > math.floor(frames / 2) then delay = math.floor(frames / 2) end
    end
    local a, b = lerp(S.d0, S.d1, rnd()), lerp(S.d0, S.d1, rnd())
    local d0, d1
    if inward then d0, d1 = math.max(a, b), math.min(a, b) else d0, d1 = math.min(a, b), math.max(a, b) end
    local h = lerp(S.h0, S.h1, rnd())
    cam:setDist(d0); cam:setHeight(h); cam:setYaw(sideYaw(S.a0, S.a1))
    cam:update(0)
    local e, b0 = cam.eye, cam.base
    local v = { e[1] - b0[1], 0, e[3] - b0[3] }
    local k = d1 / math.max(1e-6, d0)
    cam:tween("eye", { b0[1] + v[1] * k, b0[2] + h, b0[3] + v[3] * k }, (frames - delay) / M.TICK)
    S.r0, S.r1, S.r2 = math.sqrt(d0 * d0 + h * h), math.sqrt(((d0 + d1) / 2) ^ 2 + h * h), math.sqrt(d1 * d1 + h * h)
  elseif kind == 1 then
    -- a truck sideways at yaw 0 (world)
    local f29 = K[-0x549C] * rnd() + K[-0x54A0]
    local f30 = K[-0x5498] * rnd() + K[-0x54AC]
    local f31 = K[-0x5490] * rnd() + K[-0x5494]
    cam:setDist(f31); cam:setHeight(f30); cam:setYaw(K[-0x54A4])
    cam:update(0)
    local e = { cam.eye[1], cam.eye[2], cam.eye[3] }
    e[1] = e[1] + (far and K[-0x549C] or -K[-0x549C])
    cam.eye = { e[1], e[2], e[3] }
    e[1] = e[1] + (far and f29 or -f29)
    cam:tween("eye", e, secs)
    S.r0 = math.sqrt(f29 * f29 + f30 * f30)
    S.r2 = math.sqrt(f31 * f31 + f29 * f29 + f30 * f30)
    S.r1 = K[-0x54A8] * (S.r0 + S.r2)
  elseif kind == 2 then
    -- a pan between two yaws
    local d = lerp(S.d0, S.d1, rnd())
    local h = lerp(S.h0, S.h1, rnd())
    local y0, y1 = sideYaw(S.a0, S.a1), sideYaw(S.a0, S.a1)
    if y0 > y1 then y0, y1 = y1, y0 end
    cam:setDist(d); cam:setHeight(h); cam:setYaw(y0)
    cam:update(0)
    cam:tween("rot", { 0, y1, 0 }, secs)
    local r = math.sqrt(d * d + h * h); S.r0, S.r1, S.r2 = r, r, r
  elseif kind == 3 then
    -- a held shot
    local d = lerp(S.d0, S.d1, rnd())
    local h = lerp(S.h0, S.h1, rnd())
    cam:setDist(d); cam:setHeight(h); cam:setYaw(sideYaw(S.a0, S.a1))
    cam:update(0)
    cam:tween("eye", cam.eye, secs)
    local r = math.sqrt(d * d + h * h); S.r0, S.r1, S.r2 = r, r, r
  elseif kind == 4 then
    -- a fixed wide shot off the turn
    local y = far and (S.turn - K[-0x5470]) or (K[-0x5470] + S.turn)
    cam:setDist(K[-0x546C]); cam:setHeight(K[-0x54A0]); cam:setYaw(y)
    cam:update(0)
    cam:tween("eye", cam.eye, secs)
    local r = math.sqrt(K[-0x546C] ^ 2 + K[-0x54A0] ^ 2); S.r0, S.r1, S.r2 = r, r, r
  elseif kind == 5 then
    -- a size-scaled shot at 45 degrees
    local cls, f1 = S.size or 0, K[-0x54AC]
    if cls == -2 or cls == -1 then f1 = K[-0x5460] elseif cls == 1 then f1 = K[-0x545C] elseif cls == 2 then f1 = K[-0x5458] elseif cls == 3 then f1 = K[-0x5454] end
    local d = K[-0x5450] * f1
    local h = lerp(S.h0, S.h1, rnd())
    local y = far and (S.turn - K[-0x544C]) or (K[-0x544C] + S.turn)
    cam:setDist(d); cam:setHeight(h); cam:setYaw(y)
    cam:update(0)
    cam:tween("eye", cam.eye, secs)
    local r = math.sqrt(d * d + h * h); S.r0, S.r1, S.r2 = r, r, r
  end
  return frames
end

-- ---- the zoom (0x801D44C4) ------------------------------------------------------------------------
local function fovPair(K, S, dist)
  local f29 = K[-0x5440] * S.s4
  if S.s8 > f29 then f29 = S.s8 end
  local a = K[-0x5430] * (K[-0x542C] * math.atan2(K[-0x54A8] * f29, dist))
  local b = K[-0x5430] * (K[-0x542C] * math.atan2(f29, dist))
  local lo, hi = K[-0x5428], K[-0x5424]
  a, b = math.max(lo, math.min(hi, a)), math.max(lo, math.min(hi, b))
  return a, b
end
local function profile(K, bits)
  local lo, hi, any = K[-0x54A4], K[-0x54AC], false
  if bits % 2 == 1 then lo, hi, any = K[-0x54A4], K[-0x54C0], true end
  local two = false
  if has(bits, 2) then if not any then lo = K[-0x5420] end; hi = K[-0x541C]; two = true end
  if has(bits, 4) then if not two then lo = K[-0x5440] end; hi = K[-0x54AC] end -- (only bit 2 keeps lo: as the code has it)
  return lo, hi
end
M.profile = profile

-- 0x801D49D8: a zoom's length by its type bits (1: 12, 2: 20, 4: 45, 8: the span), chances c
function M.zoomLength(ty, c, span)
  local function cap(v) return (span < v) and span or v end
  local r
  if ty == 1 then return cap(12) elseif ty == 2 then return cap(20) elseif ty == 4 then return cap(45) elseif ty == 8 then return span end
  local opts = {}
  if has(ty, 1) then opts[#opts + 1] = { 12, 1 } end
  if has(ty, 2) then opts[#opts + 1] = { 20, 2 } end
  if has(ty, 4) then opts[#opts + 1] = { 45, 3 } end
  if has(ty, 8) then opts[#opts + 1] = { span, 0 } end
  if ty == 15 then opts = { { 12, 1 }, { 12, 2 }, { 20, 3 }, { span, 0 } } end -- as the code has it
  r = rnd() -- one draw, compared with each chance in turn
  for i = 1, #opts - 1 do
    if r < (c[opts[i][2]] or 0) then return cap(opts[i][1]) end
  end
  local last = opts[#opts]
  return last and (last[2] == 0 and span or cap(last[1])) or span
end

function M.pickTimeline(D, damage, mode)
  local T = D.timelines and D.timelines[damage and "B" or "A"]
  if not T or #T == 0 then return nil end
  local fixed = damage and { [0x20] = 10, [0x40] = 11, [0x80] = 12 } or { [0x20] = 5, [0x40] = 6, [0x80] = 7 }
  for _, b in ipairs({ 0x20, 0x40, 0x80 }) do if has(mode, b) and T[fixed[b]] then return T[fixed[b]] end end
  local r, acc = rnd(), D.K[-0x54C8] or 0
  for _, row in ipairs(T) do
    acc = acc + (row.weight or 0)
    if r < acc then return row end
  end
  return T[randInt(#T) + 1]
end

-- returns the zoom schedule: { { fov0, fov1, f0, f1 } x 2 }, the counter's start
function M.zoom(D, S, kind, mode, row, motion, shift)
  local K = D.K
  local a, b = fovPair(K, S, S.r0 or 50)
  local sh = 2 ^ (shift or 0)
  local t0 = rowWord(row, 0x0C) * sh
  if kind == 0 or kind == 4 or kind == 5 then
    local bits = has(mode, 0x20) and 1 or (has(mode, 0x80) and 4 or 2)
    local lo, hi = profile(K, bits)
    local fov = a + (b - a) * lerp(lo, hi, rnd())
    return { { fov, fov, t0, t0 }, { fov, fov, t0, t0 } }, t0, fov
  end
  local tl = M.pickTimeline(D, motion == 8 or motion == 9, mode)
  local s1 = tl and tl.seg[1] or { first = 2 }
  local lo, hi = profile(K, s1.first or 2)
  local fov = a + (b - a) * lerp(lo, hi, rnd())
  local sched = { { fov, fov, t0, t0 }, { fov, fov, t0, t0 } }
  if (row and row.c or 0) > 2 and tl then
    local prev, p0 = fov, t0
    for k = 1, 2 do
      local p1 = rowWord(row, 0x0C + 4 * k) * sh
      local sg = tl.seg[k]
      if p0 == p1 then
        sched[k] = { prev, prev, p0, p0 }
      elseif sg and (sg.type == 3 or sg.type == 4) then
        local dur = M.zoomLength(sg.dur, sg.c or {}, (p1 - p0) / sh) * sh
        local a2, b2 = fovPair(K, S, S.r1 or S.r0 or 50)
        local lo2, hi2 = profile(K, sg.profile or 2)
        local nf = a2 + (b2 - a2) * lerp(lo2, hi2, rnd())
        if sg.anchor == 2 then sched[k] = { prev, nf, p1 - dur, p1 } else sched[k] = { prev, nf, p0, p0 + dur } end
        prev = nf
      else
        sched[k] = { prev, prev, p0, p1 }
      end
      p0 = p1
    end
  end
  return sched, t0, fov
end

-- the zoom at a counter (0x801D2D28's loop)
function M.zoomAt(sched, n)
  local fov
  for _, s in ipairs(sched) do
    if n <= s[3] then return s[1] end
    if n <= s[4] then return lerp(s[1], s[2], (n - s[3]) / math.max(1e-6, s[4] - s[3])) end
    fov = s[2]
  end
  return fov
end

-- ---- a shot (0x801D30BC) --------------------------------------------------------------------------
-- h = { pos = {x,y,z}, turn, size, box, mon = true for a POKeMON (+0x75), far = +0x76 < 0, count (a
--       trainer's POKeMON), row = the current motion row, motion = its index, jointPos = function(j) }
-- seq = nil or { flags, j17, cam }
function M.shot(D, cam, h, seq)
  local K = D.K
  M.stats.shots = M.stats.shots + 1
  local far = h.far and (seq == nil or not has(seq.flags, 0x80)) or false
  local shift = h.mon and 0 or 1
  local active = { h = h, seq = seq }
  if seq and seq.cam then
    -- the camera-animation branch
    local pos, rot = { h.pos[1], h.pos[2], h.pos[3] }, { 0, h.turn or 0, 0 }
    local cls = h.size or 0
    local sc = ({ [-2] = K[-0x5318], [-1] = K[-0x5314], [1] = K[-0x5310], [2] = K[-0x530C], [3] = K[-0x5308] })[cls] or K[-0x5304] or 1
    local scale = { sc, sc, sc }
    if has(seq.flags, 4) then
      pos, rot = v3(), v3()
      if h.far and not has(seq.flags, 0x2000000) then rot[2] = K[-0x54B0] end
      scale = { 1, 1, 1 }
    elseif has(seq.flags, 0x4000) and h.box then
      for i = 1, 3 do pos[i] = pos[i] + (h.box.min[i] + h.box.max[i]) * K[-0x54A8] end
    end
    cam:playAnim(seq.cam, pos, rot, scale, far and 4 or 0)
    M.stats.anims = M.stats.anims + 1
    active.anim = true
    M.stats.last = { kind = "anim", far = far }
    return active
  end
  -- the procedural branch: the mode mask
  local mode = 0
  if seq then
    local fl = seq.flags or 0
    if has(fl, 0x200000) then mode = mode + 2
    elseif has(fl, 0x200) then mode = mode + 4
    elseif has(fl, 0x400000) then mode = mode + (((h.slotZ or h.pos[3]) < K[-0x54A4]) and 4 or 8) end -- fx r6: h.slotZ = the game's z (battle/fx/Shot6)
    if has(fl, 0x400) then mode = mode + 0x20 elseif has(fl, 0x800) then mode = mode + 0x40 elseif has(fl, 0x1000) then mode = mode + 0x80 end
  else
    mode = 4
  end
  if not h.mon then
    local n = h.count or 0
    if n == 1 then mode = mode - mode % 0x20 + 0x10 elseif n > 1 then mode = mode - mode % 0x20 + 1 end
  end
  cam.type, cam.anim = 7, nil
  cam.tw, cam.moving = {}, false
  -- follow the battler: the base at its position, the target at its effect joint (0x8017865C)
  cam.base = { h.pos[1], h.pos[2], h.pos[3] }
  local j = seq and h.row and h.row.j and h.row.j[seq.j17 or 2] or (h.row and h.row.j and h.row.j[2]) or -1
  active.joint = j
  local jp = j and j >= 0 and h.jointPos and h.jointPos(j)
  if jp then cam.off = { jp[1] - h.pos[1], jp[2] - h.pos[2], jp[3] - h.pos[3] } end
  local S = M.shotRecord(K, h, mode)
  S.size = h.size
  local kind = M.shotKind(seq and seq.flags or nil)
  local frames = M.shotFrames(h.row, shift)
  frames = M.move(cam, K, S, kind, frames, far)
  local sched, n0, fov = M.zoom(D, S, kind, mode, h.row, h.motion, shift)
  cam:setFov(fov)
  active.sched, active.n = sched, n0
  active.kind, active.mode, active.frames = kind, mode, frames
  M.stats.kinds[kind] = (M.stats.kinds[kind] or 0) + 1
  M.stats.last = { kind = kind, mode = mode, frames = frames, far = far, fov = fov, S = S, size = h.size, box = h.box, joint = j }
  return active
end

-- every frame (0x801D2D28): the target follows the joint, the zoom advances; true = the shot ended
function M.frame(D, cam, active, dt)
  if not active then return true end
  if active.anim then return cam.anim and cam.anim.done and not active.seq end
  local h = active.h
  local jp = active.joint and active.joint >= 0 and h.jointPos and h.jointPos(active.joint)
  if jp and h.posNow then
    local p = h.posNow()
    cam:tween("off", { jp[1] - p[1], jp[2] - p[2], jp[3] - p[3] }, D.K[-0x54C0] or 0.2)
  end
  active.n = (active.n or 0) + dt * M.TICK
  local fov = active.sched and M.zoomAt(active.sched, active.n)
  if fov then cam:setFov(fov) end
  if not active.seq and not cam:anyMove() then return true end
  return false
end

return M
