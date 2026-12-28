-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-10 (-- xdcut10): the scene-used natives the v40 census still listed as MISSING - 35.44,
-- 35.18, 35.64, 35.77, 35.113, 45.29, 0.159, 49.19 (+ 45.25 logged). Installed from XdCut1.install after XdCut11.
-- Env XDCUT10=0 = before (the natives unhandled -> 0).
-- FROM CODE (start.dol USA; class 35 table 0x8040C0D8, class 45 0x8040BAA0, class 0 0x8040BBD8 (fn - 0x81), class 49
-- = the compare chain 0x801B91B0; argument slot k = n.top(k), the value pushed last = 1):
--   * 35.44 (x, y, z) = case 0x801C4508: three ARG_INTs (a float is truncated, fctiwz) -> 0x8029CEB8 (group, id, x, y,
--     z) = 35.67's LOOK AT A POINT AT ONCE (+0xC8..+0xD0 the point, +0xC4 = 2, +0x100 / +0x104 = pi). M5_out preprocess
--     (195, 5, 20), D6_out_dome wazuru_talk (-4, 30, 0), M6_out ev_bigboss_on_board (170, 10, 43). PORT: XdNat8's 35.67.
--   * 35.18 (clip, frame, loop) = case 0x801C3FE0 -> 0x8029D7B0 -> 0x8029DAD4 directly: 35.17's clip start WITHOUT
--     0x8029D950's "same clip still playing" check (always restarts). opening_event play_scene16 (80, 0, 0) on 143 /
--     144. PORT: 35.17's handler with the actor's same-clip test defeated.
--   * 35.64 (a, b, n) = case 0x801C4950 -> 0x8029D828: a, b >= 0 and n >= 1 (else 0); the model blends clip a
--     (0x802A3CB8 -> 0x800F2774; a missing clip b -> clip a alone, 0x802A3D44) into clip b: weight +0x218 from 0
--     (+0x128) by 1/n a frame (+0x12C), clip a held at its end - 1.5 and clip b from frame 0 (0x800F32D0), loop off
--     (0x802A3C50 (0)), +0x48 = b; answers 1. D1_labo_B1 lovelina_battle (3, 79, 5), M1_water_colo_field test_tv
--     (3, 60, 30). PORT: clip b played once from frame 0 through 35.17 (the port has no two-clip blend: the n-frame
--     cross-fade is not drawn - RECONSTRUCTED). xdcut12: XdCut14 now draws the cross-fade (a.blend12, XDCUT12BLEND=0 = off).
--   * 35.77 () = case 0x801C5530 -> 0x8029BB4C: 0x8029D950 (the character's idle clip +0x164, frame 0, loop 1 - kept
--     when already playing) and +0x13D = 1. D6_fort_1F raburina_exit. PORT: the actor's idle role (FieldActor setRole,
--     the table row's / 35.89 set's idle slot) unless already idle; +0x13D not modelled.
--   * 35.113 () = case 0x801C59D0: the character's +0x54 = 0 = the route mode off (XdCut3: 2 = ease in and stop,
--     3 = looped patrol). D6_dome_2F ev_last_fight x4. PORT: the actor's route and XdCut3 loop dropped.
--   * 45.29 (id, clip, frame, rate, loop) = case 0x801BAA9C -> 0x801C94D0: a character id -> 0x8029D7B0 (= 35.18);
--     else the room object's clip (0x800F399C), frame, RATE = the float argument (0x800F33D0; 45.19 uses 0.5), the
--     same on its material animation, loop, started (0x800F3384). M5_labo_1F snactch_machine_put / S3_labo_B1low
--     mecha_event02 (rate 0.2), S3_out mecha_event03 (rate 0.391). PORT: XdNat5.play + a.rate29 = rate / 0.5 (read by
--     PropAnim.step; nil elsewhere).
--   * 0.159 () = case 0x801BDEE8 -> 0x802AE888: byte 0x804E6BA8 + 0x59 as a float = the game's frames a second (60;
--     Xd49Idle reads the same byte). S3_labo_1F talk_follower compares it with 50.
--   * 49.19 (k) = class 49 compare chain 0x801B9258 -> 0x8005F278 -> 0x8005F298: a fade, k kept at r13 - 0x553C, the
--     floor 0x393 asked (0x80125BC4) with mail k looked up (0x801CFCB8 -> 0x801A03A4 (mail, 1)), the floor change
--     (0x80125D58), a fade back. D3_ship_B1_3 exit_usohachi_1 / _3 (k = 7). PORT (RECONSTRUCTED: floor 0x393 read as
--     the P*DA's mail screen): the P*DA opened on mail k without adding it (49.20 without 49.16), the thread waits.
--   * 45.25 (id, on) = case 0x801BA844 -> 0x801C90D8 -> 0x8012C2DC (model of 0x80105AEC (room, id), on): each of the
--     model's effect slots (+0x0C, 0x3C bytes, count +3) with a live effect (+0x38) is ended (on = 1 also stops its
--     sound, 0x80189820). M5_out agent_battle. PORT: logged only (the port's room sets carry no attached effects).
-- NOT DONE: 0.158 (id) = case 0x801BDE20: (room handle, id) added to the list at [r13 - 0x4460] + 0x18 (0x8023EBCC /
-- 0x8023EC0C) -> a CHARACTER value (type 0x23) naming a 45.16 spawned model - needs 45.16 (temporary model spawn),
-- not in the port. 40.75 (floor 0x38C after a fade) and the class-40 talk natives stay listed.
-- No game data here.

local M = { ON = os.getenv("XDCUT10") ~= "0" }
M.SET_RATE = 0.5         -- CODE: 45.19's rate (r2 - 0x562C)
M.FPS = 60               -- CODE: [0x804E6BA8 + 0x59]
M.stats = { look44 = 0, clip18 = 0, blend64 = 0, idle77 = 0, route113 = 0, clip29 = 0, fps159 = 0, mail19 = 0, fx25 = 0, miss = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function trunc(x) x = num(x); return x >= 0 and math.floor(x) or -math.floor(-x) end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut10: " .. line) end end

-- ---- pure ---------------------------------------------------------------------------------------------------
-- 35.44's point: three ints (ARG_INT truncates a float)
function M.point(x, y, z) return { x = trunc(x), y = trunc(y), z = trunc(z) } end

-- 35.64's guard (0x8029D828): a, b >= 0, n >= 1
function M.blendOk(a, b, n) return num(a) >= 0 and num(b) >= 0 and num(n) >= 1 end

-- 45.29's rate as a multiple of PropAnim's 0.5 a tick
function M.rateK(rate)
  rate = num(rate)
  if rate <= 0 then return 0 end
  return rate / M.SET_RATE
end

-- an n.top-shaped view (receiver kept)
function M.args(recv, list) return { recv = recv, top = function(k) return list[k] end } end

-- ---- natives -------------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  for _, c in ipairs({ 0, 35, 45, 49 }) do nat[c] = nat[c] or {} end
  local c0, ch, c45, c49 = nat[0], nat[35], nat[45], nat[49]
  local function actor(n) if s.actorOf then return (s:actorOf(n.recv)) end end
  local function call17(vm, th, n)
    local o17 = ch[17] -- looked up now (later installers may wrap it)
    if type(o17) ~= "function" then return 0 end
    return o17(vm, th, n)
  end

  -- 35.44: look at a point at once
  ch[44] = function(_, _, n)
    local a = actor(n)
    local okL, Look = pcall(require, "src.colosseum.field.Look51")
    local X2 = package.loaded["src.xd.XdCut2"]
    if not (a and okL and Look and Look.ENABLED and X2 and X2.ON) then M.stats.miss = M.stats.miss + 1; return 0 end
    Look.set(a, 2, M.point(argN(n, 1), argN(n, 2), argN(n, 3)))
    local L = a.look51
    if L then L.rate2, L.dir2, L.xd2 = X2.AT_ONCE, nil, true end
    M.stats.look44 = M.stats.look44 + 1
    return 0
  end

  -- 35.18: 35.17 that always restarts
  ch[18] = function(vm, th, n)
    local a = actor(n)
    if a then a.oneShot, a.oneShotDone = true, true end -- Xd8Field.sameClip -> false
    M.stats.clip18 = M.stats.clip18 + 1
    call17(vm, th, n)
    return 0
  end

  -- 35.64: clip a into clip b over n frames (the port plays b once)
  ch[64] = function(vm, th, n)
    local ca, cb, fr = trunc(argN(n, 1)), trunc(argN(n, 2)), trunc(argN(n, 3))
    if not M.blendOk(ca, cb, fr) then return 0 end
    local a = actor(n)
    if not a then M.stats.miss = M.stats.miss + 1; return 0 end
    a.oneShot, a.oneShotDone = true, true
    call17(vm, th, M.args(n.recv, { VM.V(T.INT, cb), VM.V(T.INT, 0), VM.V(T.INT, 0) }))
    M.stats.blend64 = M.stats.blend64 + 1
    log(s, ("35.64 clip %d -> %d over %d frames on %s"):format(ca, cb, fr, tostring(a.row or "player")))
    return 1
  end

  -- 35.77: back to the idle clip (looping), kept when already idle
  ch[77] = function(_, _, n)
    local a = actor(n)
    if not a then M.stats.miss = M.stats.miss + 1; return 0 end
    a.oneShot, a.oneShotDone = nil, nil
    if a.role ~= "idle" and a.setRole then a:setRole("idle") end
    M.stats.idle77 = M.stats.idle77 + 1
    return 0
  end

  -- 35.113: the route mode off
  ch[113] = function(_, _, n)
    local a = actor(n)
    if not a then M.stats.miss = M.stats.miss + 1; return 0 end
    a.loop56, a.path, a.pathIx = nil, nil, nil
    M.stats.route113 = M.stats.route113 + 1
    return 0
  end

  -- 45.29: 45.19 with the script's rate
  local o29 = c45[29]
  c45[29] = function(vm, th, n)
    local id = argN(n, 1)
    local X8 = package.loaded["src.xd.XdCut8"] or require("src.xd.XdCut8")
    if not (X8 and X8.setOf(id)) then return type(o29) == "function" and o29(vm, th, n) or 0 end
    local a = X8.setActor(s.f, id)
    local X5 = require("src.xd.XdNat5")
    if a and X5.play(a, trunc(argN(n, 2)), argN(n, 3), argN(n, 5) ~= 0) then
      a.rate29 = M.rateK(argN(n, 4))
      M.stats.clip29 = M.stats.clip29 + 1
      log(s, ("45.29 set %s clip %d frame %g rate %g loop %d"):format(tostring(X8.setOf(id)), trunc(argN(n, 2)), argN(n, 3), argN(n, 4), trunc(argN(n, 5))))
    else M.stats.miss = M.stats.miss + 1 end
    return 0
  end

  -- 45.25: the room object's effects ended (logged)
  c45[25] = function(_, _, n)
    M.stats.fx25 = M.stats.fx25 + 1
    log(s, ("45.25 object 0x%08X effects off (sound %d) - no attached effects in the port"):format(trunc(argN(n, 1)) % 0x100000000, trunc(argN(n, 2))))
    return 0
  end

  -- 0.159: frames a second
  c0[159] = function()
    M.stats.fps159 = M.stats.fps159 + 1
    return VM.V(T.FLOAT, M.FPS)
  end

  -- 49.19: the P*DA on mail k (not added)
  c49[19] = function(_, th, n)
    local k = trunc(argN(n, 1))
    M.stats.mail19 = M.stats.mail19 + 1
    local okX, X6 = pcall(require, "src.xd.Xd6Field")
    if not okX then X6 = nil end
    if not (s.wait and X6 and X6.openPda) then return 0 end
    log(s, ("49.19 mail %d"):format(k))
    return s:wait(th, "menu", function(w)
      if not X6.openPda(s, { mail = k, onClose = function() w.closed = true end }) then w.closed = true end
    end, function(w) return w.closed end)
  end
end

function M.install(XS)
  if XS._xdcut10 then return end
  XS._xdcut10 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut10: 35.44 %d 35.18 %d 35.64 %d 35.77 %d 35.113 %d 45.29 %d 45.25 %d 0.159 %d 49.19 %d miss %d"):format(
    t.look44, t.clip18, t.blend64, t.idle77, t.route113, t.clip29, t.fx25, t.fps159, t.mail19, t.miss)
end

return M
