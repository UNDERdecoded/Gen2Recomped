-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-15 (-- xdnat15): the next field natives by use - 39.19, 43.50, 33.37, 38.61, 43.20, 35.100,
-- 33.60, 47.33, 48.19. Installed from XdCut1.install after XdNat11. Env XDNAT15=0 = before (all missing -> the VM's 0).
-- FROM CODE (start.dol USA). Arguments: slot k = n.top(k) (slot 1 = the last value pushed); the receiver = n.recv.
--   * 39.19 (name, a, b, c, d) = class 39 (0x801BBF40, a compare chain) case 0x13 -> 0x80129F7C (name, a, b, c, d): the
--     current room script's function NAMED `name` (0x8023AACC) started as a new thread (0x8012A370) whose locals 1..4 are
--     a..d; nothing returned. D6_fort_2F_1 fall_box x4 -> "fall_cool" (a = the set object, b = 1, c = the box 1..4),
--     esaba_C first_mirrabo. (39.16 = the same by function id, 0x8012A280.)
--   * 43.20 (id, a, b, c, d) = case 0x801C19F8 -> 0x8014F384: the five words kept in the player record (0x804479F0
--     +0x3B4..+0x3C4). The player's free-roam check (0x80150DC8: no window, control on, camera mode not 6, the +0x3A8
--     countdown 0) clears +0x3B4 and starts function `id` with a..d (0x8012A280) - the next time the player has control,
--     which is in the NEXT room when a warp follows: D4_tower_1F_1 link_d4_out_2 -> 0x0100000D = D4_out_2's function 13
--     carpet_move_2 (a = 9 / 10 = its "actionNum"), the common script's elevator / carpet_move; D6_dome_2F ev_last_fight
--     (0, ...) clears it. Ids 0x0100xxxx = the room script's function xxxx; 0x0596xxxx = the common script (common24,
--     not run by the port: logged).
--   * 43.50 () = case 0x801C2384 -> 0x8014F010 -> 0x8014EDF4 (0, 3.0): the hero's stick EASED TO REST. The stick override
--     (+0x3AE on, +0x3AF..+0x3B2 the two sticks' x / y, 0x8014E7D4; its reader 0x8014E7F8 falls back to the live pad,
--     0x80104154 / 0x801040F8, the d-pad = +-0x38) is taken from the current input, then every frame scaled by k
--     (k = 1.0 (r2 - 0x6200), then k -= 3.0 x the frame time, the loop runs while k >= 0.0 (r2 - 0x6204)) - a blocking
--     loop of 1/3 s; then the override is cleared. Arg 0 = the hero only (1 also re-places the follow chain). Called
--     right before 43.18 in walk-in triggers (M1_gym_1F / B1, M1_water_colo_field): the hero coasts to a stop.
--   * 33.37 (k, vec eye, t) = case 0x801BF270: 0x801980C4 (k) then the eye tween 0x80197BC4 (k, v.x, v.y, v.z, t) -
--     33.36's vector form (the bookshelf looks in M1_houseA_1F / M2_building_3F / 4F).
--   * 33.60 (k, fovy, t, ease) = case 0x801C0368: 33.59's FOVY tween 0x80197B80 (k, fovy, t) + the ease 0x8019798C (the
--     scalar tween +0x50's 0x8019AF00: +0x10 = k, flags 6 / 7 / 8 = 1 - the same ramp as 33.54 / 56's 0x8019AB90).
--   * 38.61 () = case 0x801C17B4 -> 0x80125974 -> 0x80125A48: the TV movie record [r13 - 0x4CE0] stopped (the THP player
--     0x801E3A04) and freed, [r13 - 0x4CE8 / - 0x4CE4] = 0 - the end of a 38.50 / 38.34 TV movie (S3_labo_1F sandal_tv /
--     watch_monitor_tv, D5_factory_hat battle_gaderi).
--   * 35.100 (run) = case 0x801C5770 -> 0x802A3944: 35.56's route walk (0x802A388C: state 8, +0x76 = 0, +0x54 = 2 walk /
--     3 run) with +0x7C = 1: the walker 0x8029A1A8 then counts a waypoint reached by the frame's step (no slow-in at each
--     point). M1_out ev_fake_seigi_appear (x4), M5_apart_2F request_parts.
--   * 47.33 (mode, song, c, volume) = case 0x801BA0B4: a task (0x80125E00 (0x80, 0, 1, 0x801B8474)) with the four
--     values: mode 0 -> 0x80183170 (song, c, volume) plays it; mode 1 -> 0x80183334: the current song faded out
--     (0x8018326C (0x32, 1)), the new one played, the old one queued back (0x80183210 (old, 500, 1)). Talk events'
--     jingles (song 974: M1_out powalen, esaba_A, M3_houseB, M3_out kinomi_chart).
--   * 48.19 (?, strength, frames, ?) = class 48 (a compare chain, 0x801B9330) case 19 = 0x801B93B0: only when option 9
--     (VIBRATION, 0x80157D74 (0, 9)) is on, a task (callback 0x801B9520) re-arms the pad's rumble (0x80103FBC (1, ...):
--     +0x70 = strength x 15, +0x74 = frames) every frame for `frames` frames. D5_factory_top (the factory stops / shakes).
-- RECONSTRUCTED: 43.50's eased stick drives the port's field input (Field:readMove's magnitude) at the script rate
-- (30 Hz, k -= 3 / 30 a step); 48.19 = one love.joystick pulse of 2 x frames / 60 s (the re-armed countdown) at
-- ColoRumble.level(strength); 47.33 mode 1's "queued back" = the old song started again once the jingle has stopped.
-- NOT DONE (listed for the next round): 40.41 (0x80038A40, only in pda_menu's hero_main - the port's P*DA is XdPda, the
-- pda_menu script is never run), 59.18 (only in Script_test), 42.37 (the pending battle record 0x804A1710 +0x12 - its
-- readers 0x801F0D9C / 0x8020CA1C not read yet).
-- No game data here.

local M = { ON = os.getenv("XDNAT15") ~= "0" }
M.EASE_RATE = 3.0     -- 0x8014F010's f1 (r2 - 0x61F0)
M.HZ = 30
M.ROOM = 0x0100       -- XS.ROOM_SCRIPT
M.COMMON = 0x0596     -- common24's function ids
M.stats = { n3919 = 0, started3919 = 0, n4320 = 0, fired4320 = 0, n4350 = 0, n3337 = 0, n3360 = 0, n3861 = 0,
  n35100 = 0, n4733 = 0, n4819 = 0, rumbles = 0, resumed = 0, missing = 0 }

local function V() return require("src.xd.XdScriptVM") end
local function T() return require("src.xd.XdScriptCode").T end
local function top(n, k) return n and n.top and n.top(k) or nil end
local function num(n, k)
  local v = top(n, k)
  return v and type(v.v) == "number" and v.v or 0
end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdnat15: " .. line) end end

-- ---- pure -------------------------------------------------------------------------------------------------
-- 0x8014EDF4's loop at the script rate: the factors applied to the stick, one per step (k = 1, 1 - r / hz, ... >= 0)
function M.easeSteps(rate, hz)
  rate, hz = rate or M.EASE_RATE, hz or M.HZ
  local out, k, c = {}, 1.0, 1.0
  local guard = 0
  while k >= 0 and guard < 1000 do
    c = c * k
    out[#out + 1] = c
    k = k - rate / hz
    guard = guard + 1
  end
  return out
end

-- (pure) a 43.20 / 39.16 function id -> ("room" | "common" | nil, index)
function M.idKind(id)
  id = math.floor(tonumber(id) or 0)
  if id == 0 then return nil, 0 end
  local g, ix = math.floor(id / 65536), id % 65536
  if g == M.ROOM then return "room", ix end
  if g == M.COMMON then return "common", ix end
  return "other", ix
end

-- (pure) the thread's start values: locals 1..4 = a..d (the VM's local k = the k-th value below the return slot)
function M.threadArgs(a, b, c, d) return { d, c, b, a } end

-- ---- helpers ----------------------------------------------------------------------------------------------
local function copyV(v)
  if type(v) ~= "table" then return V().V(T().INT, tonumber(v) or 0) end
  local o = { t = v.t, v = v.v }
  if type(v.v) == "table" then o.v = { v.v[1], v.v[2], v.v[3] } end
  return o
end

-- start a room function (by script index) with a..d as a talk-like thread
local function startRoomFn(s, ix, args, tag)
  local f = s.sc and s.sc.funcs and s.sc.funcs[ix + 1]
  if not (f and s.vm) then return false end
  local th = s.vm:spawn(f.at, args)
  if th then th.tag = tag end
  return th ~= nil, f.name, th
end

-- ---- natives ----------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  for _, c in ipairs({ 33, 35, 38, 39, 43, 47, 48 }) do nat[c] = nat[c] or {} end

  -- 39.19: a room function by name as a new thread
  nat[39][19] = function(_, _, n)
    M.stats.n3919 = M.stats.n3919 + 1
    local nm = top(n, 1)
    local name = nm and nm.v
    if type(name) ~= "string" or not s.vm then return 0 end
    local th = s.vm:spawn(name, M.threadArgs(copyV(top(n, 2)), copyV(top(n, 3)), copyV(top(n, 4)), copyV(top(n, 5))))
    if th then th.tag = "39.19"; M.stats.started3919 = M.stats.started3919 + 1 end
    log(s, ("39.19 %s (%s, %s, %s, %s) -> %s"):format(name, tostring(num(n, 2)), tostring(num(n, 3)), tostring(num(n, 4)),
      tostring(num(n, 5)), th and "started" or "no such function"))
    return 0
  end

  -- 43.20: the function to start the next time the player has control (kept across a warp)
  nat[43][20] = function(_, _, n)
    M.stats.n4320 = M.stats.n4320 + 1
    local id = math.floor(num(n, 1))
    if id == 0 then M.pend = nil; log(s, "43.20 cleared"); return 0 end
    M.pend = { id = id, args = M.threadArgs(copyV(top(n, 2)), copyV(top(n, 3)), copyV(top(n, 4)), copyV(top(n, 5))),
      from = s.rec and s.rec.archive, frame = s.frame, s = s } -- one record, as the player record's: a warp makes a new field / host
    log(s, ("43.20 pending 0x%08X (%s, %s, %s, %s)"):format(id, tostring(num(n, 2)), tostring(num(n, 3)), tostring(num(n, 4)), tostring(num(n, 5))))
    return 0
  end

  -- 43.50: the hero's stick eased to rest (blocking, 1/3 s)
  nat[43][50] = function(_, th, n)
    return s:wait(th, "ease4350", function(w)
      M.stats.n4350 = M.stats.n4350 + 1
      local f = s.f
      w.steps, w.i = M.easeSteps(), 0
      if f and type(f.readMove) == "function" then
        local okR, ix, iy, mag, walk = pcall(f.readMove, f)
        if okR and type(mag) == "number" and mag > 0 then
          w.f, w.had = f, rawget(f, "readMove")
          w.ix, w.iy, w.mag, w.walk = ix, iy, mag, walk
          w.k = 1
          rawset(f, "readMove", function() return w.ix, w.iy, w.mag * (w.k or 0), w.walk end)
        end
      end
      log(s, ("43.50 ease (%d steps, stick %.2f)"):format(#w.steps, w.mag or 0))
    end, function(w)
      w.i = w.i + 1
      w.k = w.steps[w.i]
      if w.k then return false end
      if w.f then rawset(w.f, "readMove", w.had) end
      return true
    end)
  end

  -- 33.37: 33.36 with the eye as a vector
  local cam = nat[33]
  cam[37] = function(a, b, n)
    M.stats.n3337 = M.stats.n3337 + 1
    local v = top(n, 2)
    local o36 = cam[36]
    if not (o36 and v and type(v.v) == "table") then return 0 end
    local F = T().FLOAT
    local slots = { top(n, 1), V().V(F, v.v[1] or 0), V().V(F, v.v[2] or 0), V().V(F, v.v[3] or 0), top(n, 3) }
    return o36(a, b, { top = function(k) return slots[k] end, recv = n.recv })
  end

  -- 33.60: 33.59's FOVY tween with the ease
  cam[60] = function(_, _, n)
    M.stats.n3360 = M.stats.n3360 + 1
    local X6 = require("src.xd.XdCut6")
    local c = X6.camOf(s)
    X6.fovMove(c, num(n, 2), num(n, 3), s.lens6 or (s.f and s.f.camFov))
    local k = num(n, 4)
    if c and c.tf6 and k > 0 then c.tf6.k = k end
    return 0
  end

  -- 38.61: the TV movie stopped
  nat[38][61] = function()
    M.stats.n3861 = M.stats.n3861 + 1
    local okM, Mv = pcall(require, "src.xd.Xd22Movie")
    if okM and Mv and Mv.stop then Mv.stop(s, "movie22"); Mv.stop(s, "tv22") end
    return 0
  end

  -- 35.100: 35.56's route walk, waypoints passed without the slow-in
  local ch = nat[35]
  ch[100] = function(a, b, n)
    M.stats.n35100 = M.stats.n35100 + 1
    local act = s.actorOf and n and s:actorOf(n.recv)
    local o56 = ch[56] -- looked up at the call (the modules' install order)
    local r = o56 and o56(a, b, n) or 0
    if act then act.route7c = true end
    return r
  end

  -- 47.33: a song / jingle (mode 1: the old song back afterwards)
  nat[47][33] = function(_, _, n)
    M.stats.n4733 = M.stats.n4733 + 1
    local mode, song, vol = num(n, 1), math.floor(num(n, 2)), num(n, 4)
    local prev = s.song
    local okM, played = pcall(require("src.xd.XdMusic").play, s.f and s.f.cache, song, vol)
    if okM and played then
      if mode ~= 0 and prev and prev ~= song then s.resume4733 = { song = prev, t = 0 } end
      s.song = song
    end
    log(s, ("47.33 mode %d song %d vol %d -> %s"):format(mode, song, vol, (okM and played) and "played" or "not a song"))
    return 0
  end

  -- 48.19: the pad's rumble (option VIBRATION on)
  nat[48][19] = function(_, _, n)
    M.stats.n4819 = M.stats.n4819 + 1
    local okR, R = pcall(require, "src.colosseum.ColoRumble")
    if not (okR and R) then return 0 end
    if R.vibrationOn and not R.vibrationOn() then return 0 end
    local lv = R.level and R.level(num(n, 2)) or 0
    local secs = 2 * math.max(0, num(n, 3)) / 60
    if lv > 0 and secs > 0 then
      local js = love and love.joystick and love.joystick.getJoysticks and love.joystick.getJoysticks() or {}
      for _, j in ipairs(js) do
        local okS, sup = pcall(j.isVibrationSupported, j)
        if okS and sup then pcall(j.setVibration, j, lv, lv, secs); M.stats.rumbles = M.stats.rumbles + 1 end
      end
    end
    log(s, ("48.19 rumble %.2f for %.2f s"):format(lv, secs))
    return 0
  end
end

-- ---- the frame hook: 43.20's pending start, 47.33's song back ----------------------------------------------
function M.frame(s, dt)
  local p = M.pend
  if p and s.vm and not (s.cut and s.cut.locked) and not (s.talk and not s.talk.done) then
    local ev = s.f and s.f.events
    if not (ev and (ev.phase or ev.box or ev.choiceBox)) and (p.s ~= s or (s.frame or 0) > (p.frame or 0)) and s.mainTh then
      M.pend = nil
      local kind, ix = M.idKind(p.id)
      if kind == "room" then
        local ok, name, th = startRoomFn(s, ix, p.args, "43.20")
        if ok then s.talk = th; M.stats.fired4320 = M.stats.fired4320 + 1 end
        log(s, ("43.20 fired: %s function %d %s (set in %s)"):format(tostring(s.rec and s.rec.archive), ix, tostring(name), tostring(p.from)))
      else
        M.stats.missing = M.stats.missing + 1
        log(s, ("43.20 fired: 0x%08X (%s script: not run by the port)"):format(p.id, tostring(kind)))
      end
    end
  end
  local r = s.resume4733
  if r then
    r.t = r.t + (dt or 0)
    local okM, Mu = pcall(require, "src.xd.XdMusic")
    if okM and Mu and r.t > 0.5 and Mu.status and Mu.status() == "none" then
      s.resume4733 = nil
      local okP, played = pcall(Mu.play, s.f and s.f.cache, r.song)
      if okP and played then s.song = r.song; M.stats.resumed = M.stats.resumed + 1 end
    end
  end
end

function M.install(XS)
  if XS._xdnat15 then return end
  XS._xdnat15 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oU = XS.update
  XS.update = function(s, dt, ...)
    local r = oU(s, dt, ...)
    if M.ON then pcall(M.frame, s, dt) end
    return r
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat15: 39.19 %d/%d | 43.20 %d fired %d | 43.50 %d | 33.37 %d | 33.60 %d | 38.61 %d | 35.100 %d | 47.33 %d back %d | 48.19 %d pads %d"):format(
    t.n3919, t.started3919, t.n4320, t.fired4320, t.n4350, t.n3337, t.n3360, t.n3861, t.n35100, t.n4733, t.resumed, t.n4819, t.rumbles)
end

return M
