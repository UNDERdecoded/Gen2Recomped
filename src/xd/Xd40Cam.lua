-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD's CODE-BUILT BATTLE SHOT (-- xd40b7, XD BATTLE-FX round 7): the camera a move's ATTACK / DAMAGE sequence
-- gets when its head holds no camera animation (1,219 of XD's 1,394 sequences: FLAMETHROWER, PSYCHIC, HYPER BEAM,
-- THUNDERBOLT ... both halves). FROM CODE (start.dol, read in a Dolphin RAM image; Colosseum's 0x801D30BC family,
-- rewritten in XD with its own numbers):
--   * 0x801A6EA8 the shot: far = handler +0x55 and not head flag 0x80; a head WITH a camera plays it (the port's
--     Xd17Battle.seqCam); else the MODE: a POKeMON (+0x56): flag 0x200000 -> 3, 0x200 -> 4, 0x400000 -> 4 / 5 by the
--     battler's z; a trainer: its POKeMON count 2 -> 1 / 2 (0x200000), 1 -> 6 / 7 (0x400000), then the same three
--     flags, and every time doubled (x2); the distance bits 0x400 / 0x800 / 0x1000 -> 0x80 / 0x100 / 0x200;
--   * 0x801A53D8 the shot record: the yaw pair by mode & 7 (jump table 0x8040B528), the distance pair and height
--     cap by the distance bits, x the size class's factor, the box (extent x 0.57735 x factor, height), clamps;
--   * 0x801A51D0 the kind (head flags 1 / 8 / 0x10 / 0x20 / 0x40: Colosseum's rule, BattleCam36.shotKind);
--   * 0x801A37DC / 0x801A4224 the moves (0 a dolly - 70 % inward, 1 a truck at world yaw 0, 2 a pan, 3 held, 4 a
--     fixed wide shot, 5 a size-scaled 45-degree shot); kinds 0 / 2 / 3 / 5 place the eye at 1.25 x the distance;
--     the length = the battler's motion row's LAST timing (seconds) x the mode's 1 / 2;
--   * 0x801A4790 the zoom: the field of view framing the box (2 atan(k x size / dist), k = 0.6 / 1.8, 15..85
--     degrees), a profile by the distance bits (kinds 0 / 4 / 5) or a timeline (kinds 1 / 2 / 3: 0x801A57F8 picks a
--     row of 0x8040B548 (8) / 0x8040B6E8 (13, the damage motions 8 / 9), 0x34-byte rows: weight + 2 segments),
--     segment lengths 0x801A4DFC (0.2 / 0.333 / 0.75 s or the span, by chances).
-- The numbers come from the player's disc at import (M.constants -> colosseum_cam36.lua `xd40`); without them the
-- port's own shots stay. RECONSTRUCTED: the interest follows the effect joint at once (the game attaches it,
-- 0x8019801C); the world turn for kind 1 (XD's world is the port's by RotY(+90)); the box (see M.jointBox);
-- the zoom clock starts at the shot; MEASURED: "far" (+0x55) is the player's side; the trainer's POKeMON count; the 0x13A species check of the kind and the
-- tweens' ease (0x801979DC) are not applied.

local M = {}
M.ON = true
M.CHECK = { { 0x801A581C, 0xC042A5C0 }, { 0x801A5830, 0x3863B548 }, { 0x801A586C, 0x3863B6E8 }, { 0x801A5470, 0xC002A4F8 }, { 0x801A4844, 0xC022A530 } }
M.K_RANGE = { -0x5B60, -0x5A3C }
M.TIMELINES = { A = { 0x8040B548, 8 }, B = { 0x8040B6E8, 13 } }
M.TIMELINE_ROW, M.SEG = 0x34, 0x18
M.TICKS = 120 -- the cache's motion-row timings: seconds x 120 (Xd17Import.motionRows)
M.stats = { shots = 0, kinds = {}, ended = 0, missing = 0, last = nil }
-- xd40b11: THE COLOUR KEYS' CLOCK on XD's move sequences (attack / special / damage; the snag steps keep theirs), MEASURED by
-- eye on Dolphin bfx2 frames/mvA (the sim battle's EARTHQUAKE): wzx_jisin_damage's stage colour holds 58/128 for "100" and
-- fades back over "60" (Xd17Seq.colours: the float x 60); Dolphin's stage is dark from the damage shot's start (f128) to
-- ~f152 and back to full by ~f170 (~25 + ~15 ticks), the port held it ~160 ticks (c1: still dark 70 ticks in). Four key
-- frames a tick (as the motion rows' quarter-frame words, Xd17Battle.WORD_TICKS). nil = one a tick (before)
M.COLRATE11 = 4
if require("src.xd.Xd17Battle").RATE17 then M.COLRATE11 = 2 end -- xd40b17: mvA's dumped frames are 2 ticks (Xd17Battle.RATE17): "100" held ~24 dumped frames = ~48 ticks, "60" faded ~18 = ~36 ticks -> 2 key frames a tick. MEASURED (re-read of xd40b11's numbers)
do local e = os.getenv and os.getenv("XD40COLRATE"); if e then M.COLRATE11 = tonumber(e) end end -- kit A/B only

local rnd = (love and love.math and love.math.random) or math.random
function M.setRandom(f) rnd = f end
local function lerp(a, b, t) return a + (b - a) * t end
local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end
M.has = has

-- ---- import side (pure over start.dol) ------------------------------------------------------------------
local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e, m = math.floor(v / 0x800000) % 256, v % 0x800000
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
local function q(v) return v and math.floor(v * 100000 + 0.5) / 100000 end
M.f32 = f32

-- dol -> { K = {[r2 offset] = float}, A = rows, B = rows } (nil, why when the code is not XD's USA build's)
function M.constants(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil, "no dol" end
  local UL = require("src.colosseum.UiLayout")
  local PI = require("src.colosseum.PkxImport")
  local secs = UL.sections(dol)
  for _, c in ipairs(M.CHECK) do
    local o = UL.offsetOf(secs, c[1])
    if not (o and u32(dol, o) == c[2]) then return nil, ("the camera code differs at 0x%08X"):format(c[1]) end
  end
  local r2 = PI.findR2(dol, secs)
  if not r2 then return nil, "no r2" end
  local K = {}
  for off = M.K_RANGE[1], M.K_RANGE[2], 4 do
    local o = UL.offsetOf(secs, r2 + off)
    if o then K[off] = q(f32(dol, o)) end
  end
  local out = { K = K }
  for name, t in pairs(M.TIMELINES) do
    local rows = {}
    for i = 0, t[2] - 1 do
      local o = UL.offsetOf(secs, t[1] + i * M.TIMELINE_ROW)
      if o then rows[#rows + 1] = M.timelineRow(dol, o) end
    end
    out[name] = rows
  end
  return out
end

-- one 0x34-byte row: f32 weight, 2 x { f32 c[4], u8 type, u8 dur, u8 first, u8 profile, u8 anchor, pad }
function M.timelineRow(s, o)
  local r = { weight = q(f32(s, o)), seg = {} }
  for k = 0, 1 do
    local b = o + 4 + k * M.SEG
    r.seg[k + 1] = { c = { q(f32(s, b)), q(f32(s, b + 4)), q(f32(s, b + 8)), q(f32(s, b + 0x0C)) },
      type = s:byte(b + 0x11), dur = s:byte(b + 0x12), first = s:byte(b + 0x13), profile = s:byte(b + 0x14), anchor = s:byte(b + 0x15) }
  end
  return r
end

-- ---- the shot (pure: K / timelines + a handler h) --------------------------------------------------------
-- h = { pos = {x,y,z}, turn, size (class -2..3), box = {min,max}, mon = bool, far = bool, count, gameZ, row, motion }
function M.mode(h, flags)
  local fl = flags or 0
  local mode = 0
  if not h.mon then
    local n = h.count or 0
    if n == 2 then mode = has(fl, 0x200000) and 1 or 2 elseif n == 1 then mode = has(fl, 0x400000) and 7 or 6 end
  end
  if has(fl, 0x200000) then mode = 3
  elseif has(fl, 0x200) then mode = 4
  elseif has(fl, 0x400000) then mode = ((h.gameZ or 0) < 0) and 4 or 5 end
  if has(fl, 0x400) then mode = mode + 0x80 elseif has(fl, 0x800) then mode = mode + 0x100 elseif has(fl, 0x1000) then mode = mode + 0x200 end
  return mode, h.mon and 1 or 2
end

local function sizeFactors(K, cls)
  if cls == -2 or cls == -1 then return cls == -2 and K[-0x5AB0] or K[-0x5AAC], K[-0x5B08]
  elseif cls == 1 then return K[-0x5B1C], K[-0x5B04]
  elseif cls == 2 then return K[-0x5AA8], K[-0x5B00]
  elseif cls == 3 then return K[-0x5AAC], K[-0x5AFC] end
  return K[-0x5AA4], K[-0x5B50]
end
M.sizeFactors = sizeFactors

-- 0x801A53D8
function M.record(K, h, mode)
  local S = { turn = h.turn or 0, size = h.size or 0 }
  local cls = h.size or 0
  local f31, f0 = sizeFactors(K, cls)
  local m7 = mode % 8
  local pairs7 = {
    [1] = { K[-0x5B40], K[-0x5AA0] }, [2] = { K[-0x5A9C], K[-0x5AA0] }, [3] = { K[-0x5A98], K[-0x5A94] },
    [4] = cls > 0 and { K[-0x5A90], K[-0x5A8C] } or { K[-0x5A88], K[-0x5A84] },
    [5] = cls > 0 and { K[-0x5A80], K[-0x5A7C] } or { K[-0x5A84], K[-0x5A78] },
    [6] = { K[-0x5A74], K[-0x5A70] }, [7] = { K[-0x5A74], K[-0x5A6C] },
    [0] = cls > 0 and { K[-0x5A98], K[-0x5A84] } or { K[-0x5A98], K[-0x5A68] },
  }
  S.a0, S.a1 = pairs7[m7][1], pairs7[m7][2]
  local f30, f29
  if has(mode, 0x80) then S.d0, S.d1, f30, f29 = K[-0x5B58], K[-0x5A5C], K[-0x5A64], K[-0x5A60]
  elseif has(mode, 0x100) then S.d0, S.d1, f30, f29 = K[-0x5A5C], K[-0x5AF8], K[-0x5A64], K[-0x5A58]
  elseif has(mode, 0x200) then S.d0, S.d1, f30, f29 = K[-0x5AF8], K[-0x5A54], K[-0x5A64], K[-0x5B48]
  else S.d0, S.d1, f30, f29 = K[-0x5B48], K[-0x5A54], K[-0x5A64], K[-0x5B48] end
  S.d0, S.d1 = S.d0 * f0, S.d1 * f0
  local bmin, bmax = h.box and h.box.min or { -5, 0, -5 }, h.box and h.box.max or { 5, 10, 5 }
  local ex, ey, ez = math.abs(bmax[1] - bmin[1]), math.abs(bmax[2] - bmin[2]), math.abs(bmax[3] - bmin[3])
  S.s4 = K[-0x5A50] * math.sqrt(ex * ex + ey * ey + ez * ez)
  S.s8 = ey
  S.h0, S.h1 = bmin[2], bmax[2]
  if S.h0 < f30 then
    S.h0 = f30
    if S.h1 < f30 then S.h1 = K[-0x5AAC] * f30 end
  end
  if S.h1 > f29 then
    S.h1 = f29
    if S.h0 > f29 then S.h0 = K[-0x5A4C] * f29 end
  end
  S.s4, S.s8 = S.s4 * f31, S.s8 * f31
  if S.d0 < K[-0x5B48] then S.d0 = K[-0x5B48] end
  if S.d1 < K[-0x5A48] then S.d1 = K[-0x5A48] end
  if S.d0 > K[-0x5A44] then S.d0 = K[-0x5A44] end
  if S.d1 > K[-0x5A54] then S.d1 = K[-0x5A54] end
  return S
end

-- the motion row's last timing in seconds (row + 8 + 4 x count) x the mode's scale
function M.length(row, scale)
  local c = row and row.c or 0
  local t = (c >= 1 and row.t and row.t[c - 1]) or 0
  local sec = t / M.TICKS
  if sec <= 0 then sec = 1 end -- RECONSTRUCTED: a row with no timings
  return sec * (scale or 1)
end

local function hyp(a, b) return math.sqrt(a * a + b * b) end

-- 0x801A37DC (+ 0x801A4224): cam = a BattleCam36 orbit; worldYaw = the port's turn of XD's world (radians)
function M.move(cam, K, S, kind, secs, scale1, far, worldYaw)
  local function sideYaw()
    if far then return (S.turn - S.a0) - (S.a1 - S.a0) * rnd() end
    return (S.turn + S.a0) + (S.a1 - S.a0) * rnd()
  end
  local NEAR = K[-0x5B1C] -- 1.25: the eye's distance factor of kinds 0 / 2 / 3 / 5
  if kind == 0 then
    local p0, p1, inward = K[-0x5B20], K[-0x5AE8], false
    if rnd() <= K[-0x5AE4] then p0, p1, inward = K[-0x5AE0], K[-0x5ADC], true end
    local r, dur, delay = rnd(), secs, 0
    if r < p0 then dur, delay = secs, 0
    elseif r < p1 then dur = secs * rnd(); if dur < K[-0x5B20] * secs then dur = K[-0x5B20] * secs end
    else delay = secs * rnd(); if delay > K[-0x5B20] * secs then delay = K[-0x5B20] * secs end; dur = secs end
    local a, b = lerp(S.d0, S.d1, rnd()), lerp(S.d0, S.d1, rnd())
    local d0, d1
    if inward then d0, d1 = math.max(a, b), math.min(a, b) else d0, d1 = math.min(a, b), math.max(a, b) end
    local h = lerp(S.h0, S.h1, rnd())
    cam:setDist(NEAR * d0); cam:setHeight(h); cam:setYaw(sideYaw())
    cam:update(0)
    local e, b0 = cam.eye, cam.base
    local k = d1 / math.max(1e-6, d0)
    cam:tween("eye", { b0[1] + (e[1] - b0[1]) * k, b0[2] + h, b0[3] + (e[3] - b0[3]) * k }, math.max(1e-3, dur - delay))
    S.r0, S.r1, S.r2 = hyp(d0, h), hyp((d0 + d1) / 2, h), hyp(d1, h)
  elseif kind == 1 then
    local f29 = K[-0x5B54] * rnd() + K[-0x5B58]
    local f30 = K[-0x5B4C] * rnd() + K[-0x5B50]
    local f31 = K[-0x5B44] * rnd() + K[-0x5B48]
    cam:setDist(f31); cam:setHeight(f30); cam:setYaw(K[-0x5B40] + (worldYaw or 0))
    cam:update(0)
    -- the game's world x: the port's -z under RotY(+90) (RECONSTRUCTED for the turned world)
    local ax, az = math.cos(worldYaw or 0), -math.sin(worldYaw or 0)
    local sg = far and 1 or -1
    local e = { cam.eye[1] + ax * sg * K[-0x5B54], cam.eye[2], cam.eye[3] + az * sg * K[-0x5B54] }
    cam.eye = { e[1], e[2], e[3] }
    cam:tween("eye", { e[1] + ax * sg * f29, e[2], e[3] + az * sg * f29 }, secs)
    S.r0 = hyp(f29, f30)
    S.r2 = math.sqrt(f31 * f31 + f29 * f29 + f30 * f30)
    S.r1 = K[-0x5B20] * (S.r0 + S.r2)
  elseif kind == 2 then
    local d = lerp(S.d0, S.d1, rnd())
    local h = lerp(S.h0, S.h1, rnd())
    local y0, y1 = sideYaw(), sideYaw()
    if y0 > y1 then y0, y1 = y1, y0 end
    cam:setDist(NEAR * d); cam:setHeight(h); cam:setYaw(y0)
    cam:update(0)
    cam:tween("rot", { 0, y1, 0 }, secs)
    local r = hyp(d, h); S.r0, S.r1, S.r2 = r, r, r
  elseif kind == 3 then
    local d = lerp(S.d0, S.d1, rnd())
    local h = lerp(S.h0, S.h1, rnd())
    cam:setDist(NEAR * d); cam:setHeight(h); cam:setYaw(sideYaw())
    cam:update(0)
    cam:tween("eye", cam.eye, secs)
    local r = hyp(d, h); S.r0, S.r1, S.r2 = r, r, r
  elseif kind == 4 then
    local y = far and (S.turn - K[-0x5B18]) or (K[-0x5B18] + S.turn)
    cam:setDist(K[-0x5B14]); cam:setHeight(K[-0x5B58]); cam:setYaw(y)
    cam:update(0)
    cam:tween("eye", cam.eye, secs / math.max(1e-6, scale1 or 1)) -- kind 4 alone takes the row's length unscaled
    local r = hyp(K[-0x5B14], K[-0x5B58]); S.r0, S.r1, S.r2 = r, r, r
  else -- 5
    local _, f1 = sizeFactors(K, S.size or 0)
    local d = K[-0x5AF8] * f1
    local h = lerp(S.h0, S.h1, rnd())
    local y = far and (S.turn - K[-0x5AF4]) or (K[-0x5AF4] + S.turn)
    cam:setDist(NEAR * d); cam:setHeight(h); cam:setYaw(y)
    cam:update(0)
    cam:tween("eye", cam.eye, secs)
    local r = hyp(d, h); S.r0, S.r1, S.r2 = r, r, r
  end
end

-- the view angle pair (degrees) framing the box from `dist` (0x801A4790's head)
function M.fovPair(K, S, dist)
  local f = K[-0x5AE8] * S.s4
  if S.s8 > f then f = S.s8 end
  local deg = K[-0x5AD4] * K[-0x5AD0]
  local a = deg * math.atan2(K[-0x5AD8] * f, dist)
  local b = deg * math.atan2(K[-0x5B00] * f, dist)
  local lo, hi = K[-0x5ACC], K[-0x5AC8]
  return math.max(lo, math.min(hi, a)), math.max(lo, math.min(hi, b))
end

-- a profile byte -> the (lo, hi) share of the pair
function M.profile(K, bits)
  local lo, hi, one, two = K[-0x5B40], K[-0x5B50], false, false
  if bits % 2 == 1 then lo, hi, one = K[-0x5B40], K[-0x5AC4], true end
  if has(bits, 2) then if not one then lo = K[-0x5AC0] end; hi = K[-0x5AD8]; two = true end
  if has(bits, 4) then if not two then lo = K[-0x5AE8] end; hi = K[-0x5B50] end
  return lo, hi
end

-- 0x801A4DFC: a segment's zoom length (seconds) by its type, chances c[1..3] (one draw), the span
function M.zoomLength(K, ty, c, span)
  local L1, L2, L4 = K[-0x5AC4], K[-0x5ABC], K[-0x5AE8]
  local function cap(v) return math.min(v, span) end
  c = c or {}
  local c0, c1, c2 = c[1] or 0, c[2] or 0, c[3] or 0
  if ty == 1 then return cap(L1) elseif ty == 2 then return cap(L2) elseif ty == 4 then return cap(L4) elseif ty == 8 then return span end
  local r = rnd()
  local steps = ({
    [3] = { { c0, L1 }, { nil, L2 } }, [5] = { { c0, L1 }, { nil, L4 } }, [9] = { { c0, L1 }, { nil, false } },
    [6] = { { c1, L2 }, { nil, L4 } }, [10] = { { c1, L2 }, { nil, false } }, [12] = { { c2, L4 }, { nil, false } },
    [7] = { { c0, L1 }, { c1, L2 }, { nil, L4 } }, [11] = { { c0, L1 }, { c1, L2 }, { nil, false } },
    [13] = { { c0, L1 }, { c2, L4 }, { nil, false } }, [14] = { { c1, L1 }, { c2, L2 }, { nil, false } },
    [15] = { { c0, L1 }, { c1, L1 }, { c2, L2 }, { nil, false } },
  })[ty]
  if not steps then return span end
  for _, s in ipairs(steps) do
    if s[1] == nil or r < s[1] then return s[2] == false and span or cap(s[2]) end
  end
  return span
end

-- 0x801A57F8
function M.pickTimeline(D, damage, mode)
  local T = D and D[damage and "B" or "A"]
  if not T or #T == 0 then return nil end
  local fixed = damage and { [0x80] = 10, [0x100] = 11, [0x200] = 12 } or { [0x80] = 5, [0x100] = 6, [0x200] = 7 }
  for _, b in ipairs({ 0x80, 0x100, 0x200 }) do if has(mode, b) and T[fixed[b]] then return T[fixed[b]] end end
  local r, acc = rnd(), D.K[-0x5A40] or 0
  for _, row in ipairs(T) do
    acc = acc + (row.weight or 0)
    if r < acc then return row end
  end
  return T[math.floor(rnd() * #T) % #T + 1]
end

-- 0x801A4790: the zoom schedule { {fov0, fov1, t0, t1} x 2 } (seconds since the shot) and the first fov
function M.zoom(D, S, kind, mode, row, motion, scale)
  local K = D.K
  local a, b = M.fovPair(K, S, S.r0 or 50)
  local ts = function(k) return ((row and row.t and row.t[k]) or 0) / M.TICKS * (scale or 1) end
  local t0 = ts(0)
  if kind == 0 or kind == 4 or kind == 5 then
    local bits = has(mode, 0x80) and 1 or (has(mode, 0x200) and 4 or 2)
    local lo, hi = M.profile(K, bits)
    local fov = a + (b - a) * lerp(lo, hi, rnd())
    return { { fov, fov, t0, t0 }, { fov, fov, t0, t0 } }, fov
  end
  local tl = M.pickTimeline(D, motion == 8 or motion == 9, mode)
  local s1 = tl and tl.seg[1] or { first = 2 }
  local lo, hi = M.profile(K, s1.first or 2)
  local fov = a + (b - a) * lerp(lo, hi, rnd())
  local sched = { { fov, fov, t0, t0 }, { fov, fov, t0, t0 } }
  if (row and row.c or 0) > 2 and tl then
    local prev, p0 = fov, t0
    for k = 1, 2 do
      local p1 = ts(k)
      local sg = tl.seg[k]
      if p0 == p1 then sched[k] = { prev, prev, p0, p0 }
      elseif sg and (sg.type == 3 or sg.type == 4) then
        local dur = M.zoomLength(K, sg.dur or 8, sg.c, (p1 - p0) / (scale or 1)) * (scale or 1)
        local a2, b2 = M.fovPair(K, S, (k == 1 and S.r1 or S.r2) or S.r0 or 50)
        local lo2, hi2 = M.profile(K, sg.profile or 2)
        local nf = a2 + (b2 - a2) * lerp(lo2, hi2, rnd())
        if sg.anchor == 2 then sched[k] = { prev, nf, p1 - dur, p1 } else sched[k] = { prev, nf, p0, p0 + dur } end
        prev = nf
      else sched[k] = { prev, prev, p0, p1 } end
      p0 = p1
    end
  end
  return sched, fov
end

function M.zoomAt(sched, n)
  local fov
  for _, s in ipairs(sched or {}) do
    if n <= s[3] then return s[1] end
    if n <= s[4] then return lerp(s[1], s[2], (n - s[3]) / math.max(1e-6, s[4] - s[3])) end
    fov = s[2]
  end
  return fov
end

-- a whole shot on a camera module: returns the active shot { sched, n, kind, mode, secs }
function M.shot(D, cam, h, flags, worldYaw)
  local K = D.K
  local far = h.far and not has(flags or 0, 0x80) or false
  local mode, scale = M.mode(h, flags)
  cam.type, cam.anim = 7, nil
  cam.tw, cam.moving = {}, false
  cam.base = { h.pos[1], h.pos[2], h.pos[3] }
  cam.off = h.joint and { h.joint[1] - h.pos[1], h.joint[2] - h.pos[2], h.joint[3] - h.pos[3] } or { 0, (h.box and h.box.max[2] or 10) * 0.5, 0 }
  local S = M.record(K, h, mode)
  local kind = (M.WAIL70 and h.species == 0x13A) and 4 or require("src.colosseum.battle.BattleCam36").shotKind(flags) -- xdcatch7: FROM CODE 0x801A51F4 - species 0x13A (WAILORD) always gets kind 4 (the fixed wide shot), before the flag roll (no rnd, lastKind untouched)
  if kind == 4 and h.species == 0x13A then M.stats.wail70 = (M.stats.wail70 or 0) + 1 end -- xdcatch7
  local secs = M.length(h.row, scale)
  M.move(cam, K, S, kind, secs, scale, far, worldYaw)
  local sched, fov = M.zoom(D, S, kind, mode, h.row, h.motion, scale)
  cam:setFov(fov)
  M.stats.shots = M.stats.shots + 1
  M.stats.kinds[kind] = (M.stats.kinds[kind] or 0) + 1
  M.stats.last = { kind = kind, mode = mode, secs = secs, far = far, fov = fov, d0 = S.d0, d1 = S.d1, a0 = S.a0, a1 = S.a1, size = h.size,
    s4 = S.s4, s8 = S.s8, h0 = S.h0, h1 = S.h1, r0 = S.r0, box = h.box and { h.box.min, h.box.max } or nil }
  return { sched = sched, n = 0, kind = kind, mode = mode, secs = secs, S = S }
end

-- ---- the battle side ------------------------------------------------------------------------------------
function M.data(f)
  local ok, doc = pcall(function() return require("src.xd.Xd17Battle").camDoc(f) end)
  local x = ok and doc and doc.xd40
  return (type(x) == "table" and x.K) and x or nil
end

local function sideOf(self, mon)
  for k = 1, 2 do for _, m in ipairs(self.b.sides[k].active) do if m == mon then return k end end end
  return mon and mon.side or 1
end

-- THE BOX: the game reads the model's own per-animation-frame bound box (handler +0x94 -> model +0x3C, flag 8: a
-- list by animation of 0x18-byte min / max rows by frame; 0x801A14E8). MEASURED in Dolphin's RAM (sim battle mv0):
-- SALAMENCE's (idle) -12.8, 0, -24.7 .. 12.0, 16.0, 15.6 - about half the port's bind-pose vertex box (-10.9, -6.6,
-- -36.6 .. 22.3, 29.6, 29.6), which framed every shot ~2x too wide. Those boxes are not in the cache: the port takes
-- the box of the posed skeleton's joints at the actor's frame (RECONSTRUCTED stand-in; M.JOINT_BOX = false: the bind box)
M.WAIL70 = os.getenv("XDCATCH7_WAIL") ~= "0" -- xdcatch7: the WAILORD kind-4 rule in M.shot (=0 off)
M.JOINT_BOX = true
function M.jointBox(a)
  if not M.JOINT_BOX then return nil end
  local sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not (sk and sk.n and sk.n > 1) then return nil end
  local ok = pcall(sk.pose, sk, a.clip, a.frame or 0)
  if not ok then return nil end
  local mn, mx = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
  for j = 1, sk.n do
    local w = sk.world[j]
    if w then
      local p = { w[4], w[8], w[12] }
      for i = 1, 3 do if p[i] < mn[i] then mn[i] = p[i] end; if p[i] > mx[i] then mx[i] = p[i] end end
    end
  end
  if mn[1] == math.huge then return nil end
  if mn[2] > 0 then mn[2] = 0 end -- the game's boxes stand on the ground (min y ~0)
  return { min = mn, max = mx }
end

-- xdcatch6: THE GAME'S BOX (FROM CODE 0x801A14E8 flag 8 + FROM DATA the DAT's "bound_box" root: src/xd/XdBoxImport):
-- the battler's animation (a.clipIx = the DAT animation, 1-based) at its frame. Only when the cache has
-- data/generated/xd_box66 (a V34 candidate: kit caches only); nil -> the joint-box stand-in. XDCATCH6_BOX=0: off.
M.ANIM_BOX = os.getenv("XDCATCH6_BOX") ~= "0"
function M.animBox(self, a)
  if not (M.ANIM_BOX and a and a.archive and a.clipIx and self and self.f and self.f.cache) then return nil end
  local XB = require("src.xd.XdBoxImport")
  local doc = XB.load(self.f.cache, a.archive)
  local b = doc and XB.box(doc, a.clipIx, a.frame or 0)
  if b then M.stats.animBox = (M.stats.animBox or 0) + 1 end
  return b
end

-- the handler for an actor (the shot's battler)
function M.handler(self, a, side, motionName)
  local CB = require("src.colosseum.battle.Cam36Battle")
  local h = CB.handler(self, a, side, motionName)
  if not h then return nil end
  local BA = require("src.colosseum.battle.BattleApp")
  h.motion = BA.MOTION[motionName or a.motion or "idle"] or 0
  -- the motion rows from XD's own cam doc (BattleCam36.data needs Colosseum's K, which XD's doc has not)
  local doc = require("src.xd.Xd17Battle").camDoc(self.f)
  local rows = doc and doc.pkx and doc.pkx[a.archive]
  if rows then h.row = rows[h.motion] or rows[0] end
  h.gameZ = a.x or 0 -- XD's z is the port's x (RotY(+90): Xd39Krane's mapping)
  do local jb = M.animBox(self, a) or M.jointBox(a); if jb then h.bindBox, h.box = h.box, jb end end -- xdcatch6: the game's own box first (XdBoxImport, V34 candidate)
  -- MEASURED (Dolphin RAM, sim battle mv0: the four battle handlers, vtable 0x80410090): +0x55 = 1 on the PLAYER's
  -- SALAMENCE and trainer, 0 on the foe's - XD's "far" side is the player's (Colosseum's port: the foe's)
  h.far = side == 1
  return h
end

-- start a shot for a live sequence s (no camera animation in its head) at its actor
function M.start(self, s, motionName)
  local D = M.data(self.f)
  if not (M.ON and D and s and s.a) then return nil end
  local doc = require("src.xd.Xd17Battle").camDoc(self.f)
  local head = doc and doc.seqs and doc.seqs[s.id]
  if not head or head.cam then return nil end
  local a = s.a
  local mon
  for m, act in pairs(self.actors or {}) do if act == a then mon = m end end
  local side = mon and sideOf(self, mon) or 1
  if not mon then for k, t in ipairs(self.trainers or {}) do if t == a then side = k end end end -- xd40b22: a trainer's shot (the foe's THROW) takes its own side (+0x55)
  local h = M.handler(self, a, side, motionName)
  if not h then return nil end
  h.species = mon and mon.species -- xdcatch7: 0x801A51D0 reads the POKeMON's species (+4) for the WAILORD rule
  local j = h.row and h.row.j and h.row.j[head.j17 or 2]
  local okJ, jp = pcall(function() return j and j >= 0 and h.jointPos(j) or nil end)
  h.joint = okJ and jp or nil
  local CamM = require("src.colosseum.battle.BattleCam36")
  self.xd40cam = self.xd40cam or CamM.newCam(D.K)
  local yawOk, wy = pcall(function() local B = require("src.xd.Xd40Bfx"); return (B.STAGE_YAW or 0) end)
  -- FROM CODE 0x801D0860..0x801D088C (XD's head load): a head of mode <= 3 gets every kind bit (0x78), mode <= 5 loses
  -- 0x8000..0x100000 - Colosseum's 0x801DC5F0 rule (Cam36Import.keepFlags); the cache keeps the flags as stored
  local flags = require("src.colosseum.Cam36Import").keepFlags(head.flags or 0, head.mode or 99)
  local act = M.shot(D, self.xd40cam, h, flags, yawOk and wy or 0)
  act.s, act.h, act.joint, act.t0 = s, h, j, self.t
  act.hold23 = (motionName == "special") or nil -- xd40b23 (M.HOLD23)
  self.xd40shot = act
  return act
end

-- xd40b16: THE SEND-OUT'S OUT SHOT. FROM CODE: 0x801A6EA8 has one caller, the sequence start 0x801D0F98 (via
-- 0x801D06E8 (seq, shot)), which runs it when its byte argument is set (0x801D11BC); 0x801A6EA8 itself gates only on
-- the head's first record being a battler (+0x24 -> +8 == 1) - no head-flag test - so a sequence with no camera of
-- its own (wzx_<ball>_out, head flags 0x286A: kinds 3 / 1 / 2 by 0x08 / 0x20 / 0x40, distance bit 0x800) gets the
-- code-built shot like a move's. RECONSTRUCTED: that the send-out (0x80208C18) starts OUT with the argument set (46 of
-- the 56 battle callers of 0x801D06E8 pass 1; the call site is not pinned). MEASURED: Dolphin b224g 586..626 holds a
-- still low side view through OUT (= kind 3, held); the port ran the high "appear" pull-back. Env XD16OUT=0 = before.
M.OUT16 = not (os.getenv and os.getenv("XD16OUT") == "0")
function M.startOut(self, a)
  if not (M.ON and M.OUT16 and self and self.xd17 and a) then return nil end
  local list = self.fx1seqs or {}
  for i = #list, 1, -1 do
    local s = list[i]
    if s and s.a == a and tostring(s.def and s.def.name or ""):find("^wzx_%a+_out$") then
      -- the shot's random rolls (kind, distance, yaw) must not move the shared random stream: with them, the "?!" spot
      -- later rolled differently and the Shadow aura's wisps nearly vanished (A/B: kit bfx12 b16d vs b16e / b16f)
      local lm = love and love.math
      local st = lm and lm.getRandomState and lm.getRandomState()
      local act = M.start(self, s, "idle")
      if st then lm.setRandomState(st) end
      if act then M.stats.outs16 = (M.stats.outs16 or 0) + 1 end
      return act
    end
  end
  return nil
end

-- xd40b23: THE SELF MOVE'S SHOT HOLDS. MEASURED: Dolphin auS (sim battle, SWORDS DANCE): the attacker's kind-3 shot
-- (wzx_turuginomai_special, held side shot) stays from "used SWORDS DANCE!" (D36) through the sequence's end to the cut
-- at D172 (wzx_redup_status's own shot under "ATTACK sharply rose!"); the port's shot ended with its sequence and Xd17's
-- idle close camera tweened in for ~20 frames between them (run s23b m1_126..144). RECONSTRUCTED: which shots hold -
-- those started at the "special" motion (XD's kind-3 sequence: SELF / SCREEN / TWO-TURN charge), until the next shot or
-- the command phase. XD23HOLD=0: before.
M.HOLD23 = not (os.getenv and os.getenv("XD23HOLD") == "0") -- xd40b23
-- xd40b23: THE FIRST TURN'S "used" SHOT. MEASURED: port run s23a m1_000..030 (sim battle 14, the move chosen at the first
-- command): the intro's wzx_trainer_enter_d (still live, its wait not ended) kept driving the camera through Xd17's
-- seqCam - a drop from above INTO METAGROSS under "SALAMENCE used SWORDS DANCE!" until the move's own shot. Dolphin auS
-- D1..D31: the command menu's idle shot, then a straight cut to the move's shot at "used". RECONSTRUCTED rule: a camera
-- sequence started before the last command phase began does not drive the camera from then on (the menu included;
-- only seqCam's choice - the sequence itself plays on). XD23CMD=0: before.
M.CMD23 = not (os.getenv and os.getenv("XD23CMD") == "0") -- xd40b23
-- xdbd1: THE ONE-FRAME CANYON VIEW when the command menu opens (FLICKER-3 x2 f4161; kit xd/bd1 r2 f2426 / f3276, two
-- wild battles: eye (4, 16, -555 / -731) fov 55 for ONE frame between the wild intro's kime shot and the first idle
-- shot). MEASURED (bd1.tsv per frame): the phase turns "command" INSIDE BattleApp.update; the command start (cmdT23)
-- was stamped only at the NEXT update's start, so for that frame's draw the stage fly-over wzx_colo_intro_<arena>
-- (world-placed, frame ~94 / 300, hidden behind the kime shot the whole intro) passed the CMD23 filter and drove the
-- view: the fly-over far out over the canyon. Xd49Idle.active said no for the same reason (no idle shot picked that
-- frame). Now the command phase's start counts from the frame the phase turned (the update it turned in), so the stale
-- camera is filtered at once and the idle shot is picked the same frame. XDBD1_CMD=0: as before.
M.CMDNOW_BD1 = not (os.getenv and os.getenv("XDBD1_CMD") == "0") -- xdbd1
function M.cmdStart(self) -- xdbd1: the command phase's start time (nil outside the CMD23 rule's reach)
  if not self then return nil end
  if M.CMDNOW_BD1 and self.phase == "command" and self.phase23 ~= "command" then return self.t end -- turned this update (cmdT23 is stamped at the next one)
  return self.cmdT23
end
-- xd40b23: THE MESSAGE WINDOW DURING A MOVE. MEASURED (Dolphin auS, by eye on kit bfx12's box
-- crops tmp/r23/sd_box*.jpg, tw_box.jpg): "SALAMENCE used SWORDS DANCE!" up D36..D110, gone at D113 (the swords from
-- ~D84, i.e. the window stays ~27 dumped frames = ~54 ticks into the effect); "used THUNDER WAVE!" up D1269..D1352,
-- empty at D1355, gone at D1358 (the ring from ~D1340); the next line ("is paralyzed!" / "ATTACK sharply rose!") opens a
-- new window. The port kept the "used" window up through the whole animation (THUNDER WAVE to ~t237). RECONSTRUCTED
-- rule: the line showing when the attacker's attack / special motion starts (its sequence) closes MSG_TICKS23 ticks
-- later (once fully typed), until the next line. XD23MSG=0: before.
M.MSG23 = not (os.getenv and os.getenv("XD23MSG") == "0") -- xd40b23
M.MSG_TICKS23 = 84 -- xd40b24: MEASURED from the SEQUENCE's start (the screen darkens: auS D69 / D1314) to the window gone (D110-113 / D1355-1358) = 41-44 dumped frames; xd40b23's 60 was counted from the swords / ring
-- xd40b24: THE "used" LINE. MEASURED (Dolphin auS, kit audit1 frames/auS, input movie mov/auS.txt = A, A, then 2400
-- frames with NO input - the hold is the game's own): SWORDS DANCE: move menu D24 -> D26 the line "SALAMENCE used SWORDS
-- DANCE!" is up WHOLE (not typed) and the camera has CUT to the move's held side shot; the sequence starts (the screen
-- darkens, swords) at D69-70. THUNDER WAVE: menu D1267 -> D1269 line whole + cut; darkening at D1314-1316. So the line
-- holds 43-47 dumped frames = 86-94 ticks before the attacker's sequence, and the shot is up from the line. The port
-- (kit runs) started the sequence 30 ticks after the line because the HARNESS pressed A every 20 frames (tour37 l.287:
-- BattleApp's m.skip); by itself it typed the line (~32 ticks) + BA.HOLD 66 = ~98 ticks, with Xd17's idle pull-back
-- (a high wide view) until the sequence's shot. RECONSTRUCTED rule (two samples, not traced in start.dol): a "used" line
-- whose next event is its attacker's attack / special motion shows whole and holds USED_TICKS24; the move's code-built
-- shot starts with the line (the same shot, adopted by the sequence when it starts - no second roll). A still skips
-- (BattleApp's m.skip, unchanged). XD24USED=0 / XD24PRE=0: before.
M.USED24 = not (os.getenv and os.getenv("XD24USED") == "0") -- xd40b24
M.PRE24 = not (os.getenv and os.getenv("XD24PRE") == "0") -- xd40b24
M.USED_TICKS24 = 90 -- xd40b24: MEASURED 86-94 (above)
-- xd40b24 (pure on app): the attacker's attack / special motion that follows a "used" line e (nil = none: page breaks,
-- a failed move, another line first)
function M.usedMotion24(app, e)
  local vars = e and e.vars
  local mv = vars and type(vars[0x28]) == "table" and vars[0x28].move
  local mon = vars and vars[0x0F]
  if not (e and e.t == "msg" and mv and mon) then return nil end
  for _, q in ipairs(app and app.queue or {}) do
    if q.t == "msg" then return nil end
    if q.t == "motion" and q.mon == mon then
      if q.motion == "attack" or q.motion == "special" then return q.motion, mon, mv end
      return nil
    end
  end
  return nil
end
-- xd40b24: at the "used" line: whole + held, and the move's shot now
function M.usedLine24(self, e)
  local mot, mon, mv = M.usedMotion24(self, e)
  if not mot then return nil end
  if M.USED24 then e.used24 = true; if self.msg then self.msg.full = true end; M.stats.used24 = (M.stats.used24 or 0) + 1 end
  if not (M.PRE24 and M.ON) then return nil end
  local fx = require("src.colosseum.battle.fx.MoveFx1").forMove(self, mv)
  local a = self.actors and self.actors[mon]
  if not (fx and fx.attack and a) then return nil end
  local act = M.start(self, { id = fx.attack, a = a, t0 = self.t, pre24 = true }, mot)
  if act then act.pre24 = true; M.stats.pre24 = (M.stats.pre24 or 0) + 1 end
  return act
end
function M.msgHidden23(app) -- xd40b23 (pure on app): XdBattleHud's line test
  if not (M.MSG23 and app and app.msg and app.msgHide23 == app.msg) then return false end
  if ((app.t or 0) - (app.msgHideT23 or app.t or 0)) * 60 < M.MSG_TICKS23 then return false end
  local m = app.msg
  if m.full then return true end
  local n = (m.t or 0) * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50)
  return n >= #(m.text or "")
end
-- every frame: the interest on the effect joint, the zoom clock, the end
function M.update(self, dt)
  local act = self.xd40shot
  if not act then return end
  local cam = self.xd40cam
  act.n = (act.n or 0) + dt
  if act.joint and act.joint >= 0 and act.h and act.h.jointPos then
    local ok, jp = pcall(act.h.jointPos, act.joint)
    local p = act.h.posNow and act.h.posNow()
    if ok and jp and p then cam.base = { p[1], p[2], p[3] }; cam.off = { jp[1] - p[1], jp[2] - p[2], jp[3] - p[3] } end
  end
  local fov = M.zoomAt(act.sched, act.n)
  if fov then cam:setFov(fov) end
  cam:update(dt)
  -- the shot lasts while its sequence lives (and at least its length)
  local live = false
  for _, q2 in ipairs(self.fx1seqs or {}) do if q2 == act.s then live = true end end
  if act.pre24 and act.n < M.USED_TICKS24 / 60 + 0.5 then live = true end -- xd40b24: the "used" line's shot waits for its sequence
  if (not live and act.n > (act.secs or 1) and not (M.HOLD23 and act.hold23)) or self.phase == "command" then self.xd40shot = nil; M.stats.ended = M.stats.ended + 1 end -- xd40b23: a held shot waits for the next shot / the command phase
end

-- the view for Xd17Battle.target: eye, at, fov, cut (nil when no shot is on or a camera animation is newer)
function M.view(self)
  local act = self.xd40shot
  if not (M.ON and act and self.xd40cam and self.xd40cam.eye and self.xd40cam.at) then return nil end
  local X17 = require("src.xd.Xd17Battle")
  local cam, _, s = X17.seqCam(self)
  if cam and s and (s.t0 or 0) >= (act.t0 or 0) then return nil end
  local c = self.xd40cam
  return { c.eye[1], c.eye[2], c.eye[3] }, { c.at[1], c.at[2], c.at[3] }, c.fov, true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  local oOn = MF.onEvent
  MF.onEvent = function(self, e, ...)
    local n0 = self and self.fx1seqs and #self.fx1seqs or 0
    local r = oOn(self, e, ...)
    if M.MSG23 and self and self.xd17 and e and e.t == "motion" and (e.motion == "attack" or e.motion == "special") then self.msgHide23, self.msgHideT23 = self.msg, self.t end -- xd40b23: the "used" line's window closes with the move's animation
    if self and self.xd17 and e and e.t == "msg" and (M.USED24 or M.PRE24) then local okU, errU = pcall(M.usedLine24, self, e); if not okU then M.lastError = tostring(errU) end end -- xd40b24
    if M.ON and self and self.xd17 and e and e.t == "motion" and (e.motion == "attack" or e.motion == "special" or e.motion == "damage") then
      local list = self.fx1seqs or {}
      for i = n0 + 1, #list do local q = list[i]; if q and M.COLRATE11 and not tostring(q.def and q.def.name or ""):find("^wzx_snatch_") then q.colRate11 = M.COLRATE11 end end -- xd40b11
      local pre = self.xd40shot -- xd40b24: the "used" line's shot is adopted by its sequence (no second roll, no cut)
      if pre and pre.pre24 then
        pre.pre24 = nil
        for i = #list, n0 + 1, -1 do local q = list[i]; if q and pre.s and q.id == pre.s.id and q.a == pre.s.a then pre.s, pre.adopt24, n0 = q, true, #list; M.stats.adopt24 = (M.stats.adopt24 or 0) + 1; break end end
      end
      for i = #list, n0 + 1, -1 do
        local ok, act = pcall(M.start, self, list[i], e.motion)
        if ok and act then break end
        if not ok then M.lastError = tostring(act) end
      end
    end
    return r
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oUpd = BA.update
  BA.update = function(self, dt, ...)
    if M.CMD23 and self and self.xd17 then if self.phase == "command" and self.phase23 ~= "command" then self.cmdT23 = self.t end; self.phase23 = self.phase end -- xd40b23: the command phase's start
    local res = oUpd(self, dt, ...)
    if self.xd17 and self.xd40shot then local ok, err = pcall(M.update, self, math.min(dt or 0, 1 / 20)); if not ok then M.lastError = tostring(err); self.xd40shot = nil end end
    return res
  end
  local oDone24 = BA.eventDone -- xd40b24: the "used" line holds USED_TICKS24 (whole from the start; A still skips)
  BA.eventDone = function(self, e, dt, ...)
    if M.USED24 and self and self.xd17 and e and e.used24 and e.t == "msg" and not e.done and self.msg then
      local m = self.msg
      m.t, m.full = (m.t or 0) + (dt or 0), true
      return ((self.t or 0) - (e.t0 or self.t or 0)) * 60 >= M.USED_TICKS24 or m.skip == true
    end
    return oDone24(self, e, dt, ...)
  end
  local X17 = require("src.xd.Xd17Battle")
  if not X17._cmd23 then -- xd40b23: a camera sequence from before the command phase no longer drives the turn's camera
    X17._cmd23 = true
    local oSeqCam = X17.seqCam
    X17.seqCam = function(self, ...)
      local cam, frame, s = oSeqCam(self, ...)
      local c23 = M.cmdStart(self) -- xdbd1 (was self.cmdT23)
      if cam and M.CMD23 and s and self and c23 and (s.t0 or 0) < c23 then
        M.stats.staleCam23 = (M.stats.staleCam23 or 0) + 1
        return nil
      end
      return cam, frame, s
    end
  end
  local oTarget = X17.target
  X17.target = function(self, ...)
    local ok, e, a, fov, cut = pcall(M.view, self)
    if ok and e then return e, a, fov, cut end
    return oTarget(self, ...)
  end
end

return M
