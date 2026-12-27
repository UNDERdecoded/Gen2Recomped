-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-1 (-- xdnat1): CHARACTER NATIVES 35.94 / 35.95 (eye blink on / off), 35.103 (motion
-- playback rate) and 35.104 (walk / run stride). Installed from XdCut1.install. Env XDNAT1=0 = before (all four
-- return 0 and do nothing, as the port did).
-- FROM CODE (start.dol USA; class 35 table 0x8040C0D8; every case ends at 0x801C5A0C `li r3, 0`, so none of them
-- returns a value and no script can wait or loop on one):
--   * 35.94 (char) = case 0x801C5708 -> 0x80298290 -> char lookup 0x802982D8 -> 0x802A17FC: AUTO BLINK ON. Unless the
--     character's flag 0x10000 is set (0x80297604): +0x14C = 1, timer +0x148 = rand15 / 65536 (0 .. 0.5 s;
--     rand 0x8025CA08 = LCG >> 16 & 0x7FFF, r2-0x44B0 = 65536).
--     Per frame (0x80298974 -> 0x802A1870): +0x148 -= the frame's seconds (0x8000E910 = VIs / 60); at <= 0:
--     +0x148 = 2 + rand15 / 32768 (r2-0x44A0 = 2, r2-0x449C = 32768: 2 .. 3 s) and 0x802A193C = ONE BLINK: for the
--     character row's 4 eye parts (row +0x2F .. +0x32, signed bytes, row = 0x80297018(model id), stride 0x34)
--     0x802A19E4(model, part, 1, 0, 0.0) -> 0x800FC918 part + 0x800FFBE0(part, ANIM 1, no loop, frame 0): material
--     clip 1 played once from its first frame. (The same frame code also closes a talking mouth: +0x14D / +0x1AC,
--     parts +0x28 .. +0x2E, clip 2 - not this native.)
--   * 35.95 (char) = case 0x801C5718 -> 0x8029826C -> 0x802A17BC: AUTO BLINK OFF (+0x14C = 0; 0x800F41A0(model, 0)).
--   * 35.103 (char, rate) = case 0x801C57C0: model of the char handle (0x80105AEC) -> 0x800F33D0(model, rate):
--     rate >= 0 and finite -> the joint animation's frames a tick +0x7C (blend form +0x98) and, for a model with
--     material animation, +0xB4 (x 1.2 on PAL only). The field's default is 0.5 a tick (FieldActor.CLIP_RATE).
--     Scripts: 0.5 x20, 1 x10, 0.4 x4, 0.25 x3, 0.3, 0.12 - e.g. D3_out snatch_rob: 35.103(0.3) + 35.104(walk, 6.6)
--     before a 35.36 walk-to, then 35.103(0.5) after it: a slow sneak, so the rate survives the walk clip's switch.
--   * 35.104 (char, which, dist) = case 0x801C57E4 -> 0x80299634: which == 1 -> walk speed +0x20 = dist / +0x34
--     (the walk clip's frame count); else run speed +0x24 = dist / +0x3C (the run clip's). The same formula the room
--     placement uses for the row's own strides (0x8029B9A8, src/xd/XdWalk1): 35.104 replaces the row's STRIDE.
--     The walk-to mover (+0x54 = 1, 0x8029A5AC) reads +0x20 / +0x24 every frame, so the change applies at once.
--     Arguments: top(1) = dist (float, +8), top(2) = which (int, +0x10). Scripts: (2, 7) x12, (2, 16) x6, (1, 4) x3 ...
-- PORT:
--   * blink: the actor's material clip 1 through models/MatAnim's own blink path (MatAnimImport.peopleEyes marks
--     the 55 XD people models whose clip 1 is the eye swap). The game plays clip 1 on the row's 4 eye parts only;
--     the port's index has no eye-part bytes (NEXT CACHE candidate: XdFormats.charRow eyes, behind XDNAT1ROW), and
--     clip 1 of those models only swaps the eye picture, so the whole-model clip is the same picture.
--   * rate: FieldActor's per-actor `rate` (1 = the default 0.5 a tick) = v / 0.5. RECONSTRUCTED: the material
--     clock (+0xB4) is not scaled (models/MatAnim has one global rate).
--   * stride: XdWalk1.speedsOf sees the overridden stride (dist / (clip frames + 1)).
-- No game data here.

local M = { ON = os.getenv("XDNAT1") ~= "0" }
M.DEFAULT_RATE = 0.5            -- CODE: the field's 0.5 frames a tick
M.FIRST_MAX = 0.5               -- CODE: first wait rand15 / 65536 s
M.NEXT_MIN, M.NEXT_SPAN = 2, 1  -- CODE: later waits 2 + rand15 / 32768 s
M.WALK = 1                      -- CODE: 35.104's which == 1 = walk, anything else = run
M.stats = { blinkOn = 0, blinkOff = 0, blinks = 0, rate = 0, stride = 0, deferred = 0, miss = 0 }

local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end

M.random = function() return math.random() end -- stands in for rand15 / 32768 (0 .. 1)

-- ---- pure ---------------------------------------------------------------------------------------------
-- a fresh blink state (35.94)
function M.newBlink(rnd)
  return { on = true, t = (rnd or M.random)() * M.FIRST_MAX }
end

-- advance a blink state by dt seconds; true when a blink starts this step (0x802A1870)
function M.blinkStep(b, dt, rnd)
  if not (b and b.on) then return false end
  b.t = b.t - (dt or 0)
  if b.t > 0 then return false end
  b.t = M.NEXT_MIN + (rnd or M.random)() * M.NEXT_SPAN
  return true
end

-- 35.103's value -> FieldActor's rate factor; nil for a value the game ignores (negative / NaN / inf)
function M.rateOf(v)
  if type(v) ~= "number" or v ~= v or v < 0 or v == math.huge then return nil end
  return v / M.DEFAULT_RATE
end

-- 35.104: the stride override table after setting `which` to dist
function M.strideSet(ov, which, dist)
  ov = ov or {}
  if which == M.WALK then ov[1] = dist else ov[2] = dist end
  return ov
end

-- a row whose 4 eye parts are all -1 blinks nothing in the game (only known once the index carries row.eyes:
-- XdFormats.ROW_EYES, a NEXT CACHE candidate; without it every row may blink)
function M.noEyeParts(row)
  local e = type(row) == "table" and row.eyes
  if type(e) ~= "table" then return false end
  for i = 1, 4 do if type(e[i]) == "number" and e[i] >= 0 then return false end end
  return true
end

-- ---- natives -------------------------------------------------------------------------------------------
local function actorOrDefer(s, n, id, fn, vm, th)
  if not (s and n and s.actorOf) then return nil end
  local a, kind = s:actorOf(n.recv)
  -- the room's PREPROCESS runs before the rows are placed (XdCut6 DEFER): queue and replay in afterLoad
  if not a and kind == "row" and s._setup6 then
    local vals = {}
    for k = 1, 3 do vals[k] = n.top and n.top(k) end
    s._defer6 = s._defer6 or {}
    s._defer6[#s._defer6 + 1] = { o = fn, vm = vm, th = th, n = { recv = n.recv, top = function(k) return vals[k] end }, id = id }
    M.stats.deferred = M.stats.deferred + 1
    return nil
  end
  if not a then M.stats.miss = M.stats.miss + 1 end
  return a
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[35] = nat[35] or {}
  local ch = nat[35]
  local f94, f95, f103, f104
  f94 = function(vm, th, n)
    local a = actorOrDefer(s, n, 94, f94, vm, th)
    if a and M.noEyeParts(a.crow) then a = nil; M.stats.noParts = (M.stats.noParts or 0) + 1 end
    if a then
      if not (a.blink94 and a.blink94.on) then a.blink94 = M.newBlink() end
      M.stats.blinkOn = M.stats.blinkOn + 1
    end
    return 0
  end
  f95 = function(vm, th, n)
    local a = actorOrDefer(s, n, 95, f95, vm, th)
    if a then
      a.blink94 = nil
      if a._maEye and a._maEye.mode ~= "follow" then a._maEye.mode = "follow"; a._maEye.counter = 0 end
      M.stats.blinkOff = M.stats.blinkOff + 1
    end
    return 0
  end
  f103 = function(vm, th, n)
    local a = actorOrDefer(s, n, 103, f103, vm, th)
    local r = M.rateOf(argN(n, 1))
    if a and r then a.rate = r; M.stats.rate = M.stats.rate + 1 end
    return 0
  end
  f104 = function(vm, th, n)
    local a = actorOrDefer(s, n, 104, f104, vm, th)
    local dist, which = argN(n, 1), argN(n, 2)
    if a and dist > 0 then
      a.stride104 = M.strideSet(a.stride104, which, dist)
      M.stats.stride = M.stats.stride + 1
    end
    return 0
  end
  ch[94], ch[95], ch[103], ch[104] = f94, f95, f103, f104
end

-- ---- the hooks -------------------------------------------------------------------------------------------
-- models/MatAnim.posed: an actor with 35.94 on blinks on the game's timer through MatAnim's own blink path
function M.wrapPosed(MA)
  if type(MA) ~= "table" or MA._xdnat1 or type(MA.posed) ~= "function" then return end
  MA._xdnat1 = true
  local oP = MA.posed
  MA.posed = function(cm, clip, frame, owner)
    local b = M.ON and owner and owner.blink94
    if not (b and b.on) then return oP(cm, clip, frame, owner) end
    local now = (MA.clock and MA.clock()) or 0
    local dt = b.last and math.max(0, math.min(0.5, now - b.last)) or 0
    b.last = now
    local st = owner._maEye
    if M.blinkStep(b, dt) and st then
      st.mode, st.bframe = "blink", 0
      M.stats.blinks = M.stats.blinks + 1
    end
    if st then st.counter = 0 end -- the battle chance rule never fires (blinkChance(<= 10 ticks) = 0)
    local pb = MA.PEOPLE_BLINK
    MA.PEOPLE_BLINK = true
    local ok, e = pcall(oP, cm, clip, frame, owner)
    MA.PEOPLE_BLINK = pb
    if not ok then error(e, 0) end
  end
end

-- src/xd/XdWalk1.speedsOf: an actor with a 35.104 stride walks / runs at dist / (clip frames + 1)
function M.wrapWalk(W)
  if type(W) ~= "table" or W._xdnat1 or type(W.speedsOf) ~= "function" then return end
  W._xdnat1 = true
  local oS = W.speedsOf
  W.speedsOf = function(a, ...)
    local ov = M.ON and a and a.stride104
    local row = ov and W.xdRowOf and W.xdRowOf(a)
    local st = row and row.stride
    if not (type(st) == "table") then return oS(a, ...) end
    -- rows are shared by every actor of that model: swap in the override for this call only
    row.stride = { ov[1] or st[1], ov[2] or st[2] }
    local res = { pcall(oS, a, ...) }
    row.stride = st
    if not res[1] then error(res[2], 0) end
    return unpack(res, 2)
  end
end

function M.install(XS)
  if XS._xdnat1 then return end
  XS._xdnat1 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  pcall(function() M.wrapPosed(require("src.colosseum.models.MatAnim")) end)
  pcall(function() M.wrapWalk(require("src.xd.XdWalk1")) end)
end

function M.hudLine()
  local t = M.stats
  return ("xdnat1: blink on %d off %d blinks %d | rate103 %d | stride104 %d | deferred %d miss %d"):format(
    t.blinkOn, t.blinkOff, t.blinks, t.rate, t.stride, t.deferred, t.miss)
end

return M
