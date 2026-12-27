-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-2 (-- xdcut2): THE HEAD LOOKS (natives 35.42 / 35.43 / 35.45 / 35.83) through the
-- Colosseum field's head turn (field/Look51). Installed from XdCut1.install (outermost of the field natives).
-- Env XDLOOK2=0 = before (the four natives return 0, as unmodelled).
-- FROM CODE (start.dol, USA):
--   * 35.42 = case 0x801C44D4 -> 0x8029CF78 (character): = 0x8029CFA0 (character, 0, 0x64) = look at the PLAYER.
--   * 35.43 (char) = case 0x801C44E4 -> 0x8029CFA0 (character, char's two words): look at a CHARACTER: +0xC4 = 1,
--     +0xF8 / +0xFC = the target, +0x104 / +0x100 (yaw / pitch turn rates) = pi (r2-0x45E8) = AT ONCE.
--   * 35.45 (speed) = case 0x801C4590 -> 0x8029C808: look AHEAD (+0xC4 = 0, aim 0): speed > 0 -> +0x104 =
--     speed x pi/40 (r2-0x4558) per frame, +0x100 = half of it (r2-0x460C = 0.5); speed <= 0 -> pi = at once.
--   * 35.83 (yaw, pitch, speed) = case 0x801C4614 -> 0x8029C8AC: look along (yaw, pitch) degrees (x pi/180,
--     r2-0x4578) from the character, clamped by 0x80297BAC = the character ROW's limits; mode 3.
--   * The head: 0x80297BAC reads the character row (common_rel, 0x34 bytes): +0x01 = the HEAD JOINT (signed byte,
--     0x80296FA0; < 0 = no head look), +0x14 / +0x18 / +0x1C / +0x20 = the limits in degrees (0x80296F80 / F60 /
--     F40 / F20, x pi/180). THE XD CACHE (v34) DOES NOT KEEP THEM (XdImport._characters keeps file / flags /
--     radius / walk / run only): V36 CANDIDATE = index char records' `head` (+0x01) and `look` (+0x14..+0x20).
--     This module reads crow.head / crow.look when a cache has them.
-- FITTED (until the V36 data): with no row data, the head joint is GUESSED from the model's skeleton (M.FIT; the
-- highest joint's chain, up to the lowest ancestor still in the top 20% of the model's height) and the limits are
-- Look51's usual row (-75, 75, -30, 50). XDLOOK2FIT=0 = no guess (no head turn without row data).
-- RECONSTRUCTED: the pitch rate is not halved (Look51 eases yaw and pitch at one rate); 35.83's yaw sign (+ =
-- the character's right, Look51's model frame); a frame = 1/60 s.
-- No game data here.

local M = { ON = os.getenv("XDLOOK2") ~= "0", FIT = os.getenv("XDLOOK2FIT") ~= "0" }
M.RATE_K = math.pi / 40      -- FROM CODE: r2-0x4558, radians per frame per speed unit
M.FPS = 60                   -- RECONSTRUCTED: the field's frame
M.AT_ONCE = 1e6              -- radians a second: "pi per frame" (the whole turn in one frame)
M.TOP = 0.8                  -- FITTED: the head guess's height share
M.FAR = 1000                 -- 35.83's aim point distance (a direction)
M.stats = { player = 0, char = 0, ahead = 0, dir = 0, data = 0, fitted = 0, noHead = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end

-- radians a second for a script speed (0x8029C808): <= 0 -> at once
function M.rate(speed)
  if not speed or speed <= 0 then return M.AT_ONCE end
  return speed * M.RATE_K * M.FPS
end

-- the head of a skeleton, guessed (FITTED): { j = 0-based joint, lim, fitted = true } or false
function M.fitHead(sk)
  if not (sk and sk.world and sk.joints and (sk.n or 0) > 1) then return nil end
  local top, ty, ymin = nil, -math.huge, math.huge
  for k = 1, sk.n do
    local w = sk.world[k]
    if w then
      if w[8] > ty then top, ty = k, w[8] end
      if w[8] < ymin then ymin = w[8] end
    end
  end
  local h = ty - ymin
  if not top or h <= 1e-3 then return false end
  local j = top
  local q = sk.joints[j] and sk.joints[j].parent or 0
  while q and q >= 1 and sk.world[q] and sk.world[q][8] >= ymin + M.TOP * h do
    j = q
    q = sk.joints[q] and sk.joints[q].parent or 0
  end
  if j == 1 then return false end
  return { j = j - 1, lim = nil, fitted = true }
end

-- the head row for an actor: the row's data (V36 cache), else the guess
function M.headFor(a, Look)
  local crow = type(a.crow) == "table" and a.crow or nil
  if crow and type(crow.head) == "number" then
    if crow.head < 0 then return nil end
    M.stats.data = M.stats.data + 1
    return { j = crow.head, lim = crow.look or Look.DEF_LIM }
  end
  if not M.FIT then return nil end
  local mesh = a.m and a.m.mesh
  local sk = mesh and mesh.skin and mesh.skin.skeleton
  if not sk then return nil end
  if sk.head2 == nil then
    local h = M.fitHead(sk)
    if h == nil then return nil end -- no pose yet: try again next draw
    if h then h.lim = Look.DEF_LIM; M.stats.fitted = M.stats.fitted + 1 end
    sk.head2 = h
  end
  return sk.head2 or nil
end

-- 35.83's aim: a far point along (yaw, pitch) from the character's facing, refreshed every draw
function M.dirPoint(a, yaw, pitch)
  local lx, lz = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
  local r = math.rad(num(a.facing))
  local c, s = math.cos(r), math.sin(r)
  -- Look51's targetLocal: local = (c dx - s dz, dy, s dx + c dz) -> world d = (c lx + s lz, -s lx + c lz)
  local dx, dz = c * lx + s * lz, -s * lx + c * lz
  return { x = num(a.x) + dx * M.FAR, y = num(a.y) + (a.height or 17) * 0.9 + math.tan(math.rad(pitch)) * M.FAR, z = num(a.z) + dz * M.FAR }
end

local function setLook(Look, a, mode, target, rate)
  Look.set(a, mode, target)
  local L = a.look51
  L.rate2 = rate
  L.dir2 = nil
  return L
end

-- the Look51 hooks (once): XD heads, per-look rates, 35.83's moving aim point
function M.hook(Look)
  if Look._xdcut2 then return end
  Look._xdcut2 = true
  local oHead = Look.headOf
  Look.headOf = function(a)
    local L = a and a.look51
    if L and L.xd2 then
      if L.dir2 then L.pt = M.dirPoint(a, L.dir2[1], L.dir2[2]) end
      local h = M.headFor(a, Look)
      if not h then M.stats.noHead = M.stats.noHead + 1 end
      return h
    end
    return oHead(a)
  end
  local oApply = Look.apply
  Look.apply = function(sk, P)
    local L = P and P.L
    if not (L and L.rate2) then return oApply(sk, P) end
    local r0 = Look.RATE
    Look.RATE = L.rate2
    local ok, e = pcall(oApply, sk, P)
    Look.RATE = r0
    if not ok then error(e, 0) end
  end
end

function M.natives(s, nat)
  if not M.ON then return end
  local Look = require("src.colosseum.field.Look51")
  if not Look.ENABLED then return end
  Look.install(s.f)
  M.hook(Look)
  nat[35] = nat[35] or {}
  local ch = nat[35]
  local function who(n) return s.actorOf and s:actorOf(n.recv) end
  ch[42] = function(_, _, n)
    local a = who(n)
    if a and s.f and s.f.player and a ~= s.f.player then
      setLook(Look, a, 1, s.f.player, M.AT_ONCE).xd2 = true
      M.stats.player = M.stats.player + 1
    end
    return 0
  end
  ch[43] = function(_, _, n)
    local a, b = who(n), s.actorOf and s:actorOf(n.top(1))
    if a and b and a ~= b then
      setLook(Look, a, 1, b, M.AT_ONCE).xd2 = true
      M.stats.char = M.stats.char + 1
    end
    return 0
  end
  ch[45] = function(_, _, n)
    local a = who(n)
    if a then
      setLook(Look, a, 0, nil, M.rate(argN(n, 1))).xd2 = true
      M.stats.ahead = M.stats.ahead + 1
    end
    return 0
  end
  ch[83] = function(_, _, n)
    local a = who(n)
    if a then
      local yaw, pitch = argN(n, 1), argN(n, 2)
      local L = setLook(Look, a, 2, M.dirPoint(a, yaw, pitch), M.rate(argN(n, 3)))
      L.xd2, L.dir2 = true, { yaw, pitch }
      M.stats.dir = M.stats.dir + 1
    end
    return 0
  end
end

function M.install(XS)
  if XS._xdcut2 then return end
  XS._xdcut2 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut2 look: player %d char %d ahead %d dir %d heads data %d fitted %d none %d"):format(t.player, t.char, t.ahead, t.dir, t.data, t.fitted, t.noHead)
end

return M
