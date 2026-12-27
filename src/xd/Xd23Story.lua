-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 23 (XD-STORY): the story's natives / fixes of round 23 (installed by Xd22Story). -- xd20 (r23 story)
--   * 43.57 (n) (class 43 table 0x8040BE60 -> 0x801C23FC -> 0x801CF404): THE REST. Every party POKeMON is healed
--     (0x801CF3A4: 0x8014E0E4 the member, 0x8013F594 its heal - HP, status, PP), the music ducked (0x801A7854 (3) /
--     0x801A770C), the rest jingle 0x3C8 played (0x80183334 (0x3C8, 0, 0x7F)), the music back (0x801A7854 (2)), and
--     n added to the player record's counter 3 (0x8014F734 (3, n): +0x650 of 0x804479F0). Callers: the beds / the
--     hotel (M2_hotel_1F, M5_apart_1F, M1_houseB_1F, M3_houseC_2F, D3_ship_bridge) after a fade, with n = 40.
--   * 59.16 (id) / 59.17 (id) (class 59 table 0x8040B9E4 -> 0x801B881C / 0x801B884C): the Shadow record of id
--     (0x8014BDA4; none -> 0) and its 3-bit state (byte +0 bits 5-7, 0x8014B2F4): 59.16 = state 4 (purified),
--     59.17 = state >= 3 (snagged; purified included). M1_out / M5_labo_* / D6_dome_* / D1_out ask them.
--   * 40.16 (message, a, b) (class 40 table 0x8040BF38 -> 0x801C2968 -> 0x80117310): the system window (kind 3) with
--     a message of start.dol's tables - the rest question (54209 on the S.S. LIBRA's bridge); 40.21 (0x801C2CEC ->
--     0x80065290 -> 0x80065180 (1, -1, -1, 0)): its YES / NO, the pick (0 = YES) - the scripts compare it with 0
--     and run 40.18 + 43.57 on YES. PORT: 40.16 shows the line then the YES / NO (the port's choice box); 40.21
--     returns that pick.
--   * 47.19 (k) (class 47 table 0x8040BA58 -> 0x801B982C -> 0x801834B4): the current song (r13 - 0x4950) stopped
--     (0x801834DC; k = 0 on every caller: at once). D3_out / D2_magma_* / D2_crater_colo before a sound 47.16.
--   * 35.81 (other, speed) (class 35 table 0x8040C0D8 -> 0x801C5550 -> 0x8029CE10): the character walks to another
--     character (its handle kept at +0xF8 / +0xFC, +0xC4 = 1 moving, +0x104 = speed x k: 1.5 = a run); 35.46 (wait)
--     (0x801C45A8 -> 0x8029C740): arrived = the target minus the place (+0xE0 - +0xD4, +0xE4 - +0xD8) inside a small
--     square; wait = 1 holds the thread until it is (0x801034E8 a frame at a time). D3_out (the grunts run to each
--     other), D1_labo_*, D5 ... PORT: a walk to the other's side (the two radii apart, as 35.38) + the walk wait.
--   * THE WHITEOUT AFTER A LOST 42.16 / 42.17 BATTLE: start.dol's battle runner (0x801EF55C -> 0x801F0D9C) restarts the
--     player at the restart spot BEFORE the script goes on when the restart spot is set (0x80152940), the battle row's
--     byte +0x04 is set (0x801F19CC: row = r13 - 0x749C + id x 0x3C; 0x801F16B8) and the player did not win
--     (0x801F2434 (0, result): 2 / 3 against the player's side, 0x801F24AC). The port whited out only at a trainer's
--     35.73 mode 6 line (Xd20Story), so a lost scene battle with no such line went on as won (S1_out: battle 336,
--     MIROR B., then `afterwin` -> story 770). The v23 cache keeps no row +0x04 (XdBattleImport reads +1 / +3 / +8 ..):
--     RECONSTRUCTED rule: a lost battle whites out unless the script reads the result (42.18) within its next 8
--     instructions (the can-lose scenes branch on it).
--   * THE DOOR PASS AFTER THE FLOOR'S OWN CHECKS: XD's floor loops test their trigger planes with 43.17 (the poll, after
--     the loop's own rectangle checks - S1_shop_1F hero_main: 781 <= story < 790 and 35.25 (-64.5, 26, -39.5, 29) ->
--     the hideout scene (49.20 mail, 42055, 40.60 the map, 42056, story 790) ... then 43.17), so a scene that starts in
--     a rectangle by a door holds the door. The port tests the doors in FieldEvents.afterMove BEFORE the scripts' update
--     of the same frame: Michael walking to S1_shop_1F's door at story 781 touched the door (a method-1 row with no
--     trigger triangle: the touch rule) and left for S1_out - the scene never ran and the story stopped at 781.
--     PORT (XD floors only): a warp the door pass starts is held until the scripts' update of the same frame has run;
--     a scene that locked the field there (it was not locked before) cancels it.
-- No game data here.

local M = { stats = { rests = 0, healed = 0 } }
M.REST_JINGLE = 0x3C8
M.REST_SONG_BACK = 3.5 -- s: the room song back after the jingle (RECONSTRUCTED: the duck's own timing not read)

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

-- (pure) a member healed as 0x8013F594 does (HP, status, PP)
function M.healMember(m)
  if type(m) ~= "table" then return false end
  if m.max then m.hp = m.max end
  m.status = nil
  m.pp, m.ppFor = nil, nil
  return true
end

-- (pure) the rest on a state: every party member healed, counter 3 += n; returns the healed count
function M.rest(st, n)
  if type(st) ~= "table" then return 0 end
  local c = 0
  for _, m in ipairs(st.party or {}) do if M.healMember(m) then c = c + 1 end end
  st.vals = st.vals or {}
  st.records23 = st.records23 or {}
  st.records23[3] = (st.records23[3] or 0) + (n or 0)
  st.dirty = true
  return c
end

-- (pure) a Shadow id's state as the port keeps it: 4 purified, 3 snagged, 0 otherwise (not snagged)
function M.shadowState(st, id)
  if type(st) ~= "table" or not id then return 0 end
  local best = 0
  local okM, X22 = pcall(require, "src.xd.Xd22Story")
  for _, m in ipairs(okM and X22.members(st) or st.party or {}) do
    if m.shadow == id then best = math.max(best, m.purified and 4 or 3) end
  end
  local r = st.snags and st.snags[id]
  if r then best = math.max(best, r.purified and 4 or ((r.snagged or r.purified) and 3 or 0)) end
  return best
end

-- (pure) the spot a walker stops at beside another: the two radii apart on the line between them; nil when there
function M.besideSpot(a, b)
  local dx, dz = b.x - a.x, b.z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  local keep = (a.radius or 4) + (b.radius or 4)
  if d <= keep then return nil end
  return { x = b.x - dx / d * keep, y = b.y, z = b.z - dz / d * keep }
end

-- (pure) does the code read the battle's result (42.18) within n words after pc?
function M.readsResult(code, pc, n)
  local C = require("src.xd.XdScriptCode")
  local at = pc + C.length(code and code[pc] or 0)
  for _ = 1, n or 8 do
    local w = code and code[at]
    if not w then return false end
    local op, sub, p = C.split(w)
    if op == C.OP.NATIVE then return sub == 42 and p == 18 end
    if op == C.OP.RETURN or op == C.OP.CALL or op == C.OP.JUMP then return false end
    at = at + C.length(w)
  end
  return false
end

function M.natives(s, nat)
  nat[42] = nat[42] or {}
  for _, fn in ipairs({ 16, 17 }) do
    local o = nat[42][fn]
    if o then
      nat[42][fn] = function(vm, th, n)
        local r = o(vm, th, n)
        local VM = require("src.xd.XdScriptVM")
        if r ~= VM.BLOCK and s.lastResult == 3 and s.lastBattle == A(n, 1) and th and not th.done then
          local code = vm and vm.sc and vm.sc.code
          local wo = M.rowWhiteout and M.rowWhiteout(s, s.lastBattle) -- xd20 (r24 story): the battle row's +0x04 (Xd24Story, cache 24); nil = round 23's guess
          if wo == true or (wo == nil and not M.readsResult(code, th.pc, 8)) then
            M.stats.whiteouts = (M.stats.whiteouts or 0) + 1
            if s.log then pcall(s.log, s, ("xd23: battle %s lost, the script does not read the result: the whiteout"):format(tostring(s.lastBattle))) end
            local ok, done = pcall(require("src.xd.Xd20Story").whiteout, s, th)
            if ok and done then return VM.BLOCK end
          end
        end
        return r
      end
    end
  end
  nat[35] = nat[35] or {}
  nat[35][81] = function(_, _, n)
    M.stats.n3581 = (M.stats.n3581 or 0) + 1
    local a, b = s:actorOf(n.recv), s:actorOf(n.top(1))
    if not (a and b) then return 0 end
    local p = M.besideSpot(a, b)
    if p then a.move = p; a.speedK = A(n, 2) > 1 and 2 or 1; a.stallT = 0 end
    return 0
  end
  nat[35][46] = function(_, th, n)
    M.stats.n3546 = (M.stats.n3546 or 0) + 1
    local a = s:actorOf(n.recv)
    if not a then return 1 end
    local busy = function() return a.move ~= nil or a.path ~= nil end
    if A(n, 1) == 0 then return busy() and 0 or 1 end
    local r = s:wait(th, "walk", nil, function() return not busy() end)
    if r == require("src.xd.XdScriptVM").BLOCK then return r end
    return 1
  end
  nat[40] = nat[40] or {}
  nat[40][16] = function(vm13, th, n) -- xdnat13: vm (was _)
    M.stats.n4016 = (M.stats.n4016 or 0) + 1
    local ask13 = true; pcall(function() ask13 = require("src.xd.XdNat13").choice4016(vm13, th) end) -- xdnat13: YES / NO only when the script's next native is 40.21
    local r = s:message(th, A(n, 1), nil, ask13) -- xdnat13: was true
    if r ~= require("src.xd.XdScriptVM").BLOCK then s.q23 = r end
    return r
  end
  nat[40][21] = function() M.stats.n4021 = (M.stats.n4021 or 0) + 1; local r = s.q23 or 0; s.q23 = nil; return r end
  nat[47] = nat[47] or {}
  nat[47][19] = function(_, _, n)
    M.stats.n4719 = (M.stats.n4719 or 0) + 1
    local k = A(n, 1)
    pcall(function() local Mu = require("src.xd.XdMusic"); if k > 0 and Mu.fadeOut then Mu.fadeOut(k / 60) else Mu.stop() end end)
    return 1
  end
  nat[59] = nat[59] or {}
  nat[59][16] = function(_, _, n) M.stats.n5916 = (M.stats.n5916 or 0) + 1; return M.shadowState(s.state, A(n, 1)) == 4 and 1 or 0 end
  nat[59][17] = function(_, _, n) M.stats.n5917 = (M.stats.n5917 or 0) + 1; return M.shadowState(s.state, A(n, 1)) >= 3 and 1 or 0 end
  nat[43] = nat[43] or {}
  nat[43][57] = function(_, _, n)
    local c = M.rest(s.state, A(n, 1))
    M.stats.rests = M.stats.rests + 1
    M.stats.healed = M.stats.healed + c
    local f = s.f
    local ok, played = pcall(function() return require("src.xd.XdMusic").play(f and f.cache, M.REST_JINGLE) end)
    if s.log then pcall(s.log, s, ("43.57 rest: %d member(s) healed, jingle 0x%X %s"):format(c, M.REST_JINGLE, ok and played and "played" or "(not a stream)")) end
    if ok and played and s.song then s.rest23 = { t = M.REST_SONG_BACK, song = s.song } end
    return 0
  end
end

-- the door pass's warps held for the same frame's scripts (XD floors)
function M.installDoorOrder(XS)
  local E = require("src.colosseum.field.FieldEvents")
  if E._xd23order then return end
  E._xd23order = true
  local oAfter, oWarp = E.afterMove, E.startWarp
  local function isXd(ev) return ev and ev.f and getmetatable(ev.f.scripts) == XS end
  E.afterMove = function(ev, ...)
    if not (M.DOOR_ORDER and isXd(ev)) then return oAfter(ev, ...) end
    local cut = ev.f.scripts.cut
    ev.order23 = { locked = cut and cut.locked or false }
    local ok, r = pcall(oAfter, ev, ...)
    ev.order23.done = true
    if not ok then ev.order23 = nil; error(r, 0) end
    return r
  end
  E.startWarp = function(ev, k, ...)
    local o = ev and ev.order23
    if o and not o.done and not o.k then o.k, o.args = k, { ... }; M.stats.held = (M.stats.held or 0) + 1; return end
    return oWarp(ev, k, ...)
  end
end
M.DOOR_ORDER = true
-- after the scripts' update: the held warp runs, or a scene that has just locked the field cancels it
function M.doorOrderAfter(s)
  local ev = s and s.f and s.f.events
  local o = ev and ev.order23
  if not o then return end
  ev.order23 = nil
  if not o.k then return end
  local cut = s.cut
  if cut and cut.locked and not o.locked then
    M.stats.cancelled = (M.stats.cancelled or 0) + 1
    if s.log then pcall(s.log, s, ("xd23: the door to %s held - a scene started on this floor (its loop checks before its 43.17 poll)"):format(tostring(o.k.to))) end
    return
  end
  if ev.phase then return end
  require("src.colosseum.field.FieldEvents").startWarp(ev, o.k, unpack(o.args or {}))
end

function M.install(XS)
  if M._done then return end
  M._done = true
  pcall(M.installDoorOrder, XS)
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt)
    local okU, ru = pcall(oUpd, s, dt)
    pcall(M.doorOrderAfter, s)
    if not okU then error(ru, 0) end
    local r = s.rest23
    if r then
      r.t = r.t - (dt or 0)
      if r.t <= 0 then s.rest23 = nil; pcall(function() require("src.xd.XdMusic").play(s.f.cache, r.song) end) end
    end
    return ru
  end
end

return M
