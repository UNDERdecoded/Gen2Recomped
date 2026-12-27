-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-16 (-- xdnat16): the next field natives by use - 42.37 / 42.36, 42.40, 35.72.
-- Installed from XdCut1.install after XdNat15. Env XDNAT16=0 = before (all missing -> the VM's 0).
-- FROM CODE (start.dol USA; class 42 table 0x8040BB10, entry = fn - 16; class 35 table 0x8040C0D8).
-- Arguments: slot k = n.top(k) (slot 1 = the last value pushed); the receiver = n.recv.
--   * 42.37 (k) = entry 21 -> 0x801BBC80: the pending battle record 0x804A1710 (0x801F0D90; cleared first by 0x801F146C
--     when its +0x18 byte is 1, as 42.26 / 42.42) gets byte +0x12 = k (0x801F12CC). The battle setup 0x8020C9B0 reads it
--     (0x8020CA1C -> 0x801F12DC) and writes the battle ROW itself (0x801F19CC: common_rel's row id x 0x3C, in RAM):
--     k = 1 -> row +0x04 = 1, k = 2 -> row +0x04 = 0 (0x801F15AC), other k -> the row as it is. Row +0x04 is the
--     whiteout byte (0x801F16B8, read by the battle runner 0x801F1090: lost + byte set -> 0x801F0D18 + the restart
--     spot). After the battle the runner clears the record (0x801F107C) and marks it done (+0x18 = 1, 0x801F1088), so
--     k applies to the NEXT 42.16 / 42.17 only; the row keeps the new byte (RAM) for later battles with that id.
--     5 calls, all k = 2 right before 42.16: D1_labo_B1 lovelina_battle / agein_lovelina_battle, D3_ship_deck
--     meet_gorigan (330), M1_gym_1F ev_toretore_fight (335) / toretore_trainer_enter (331 / 332) - the cache's rows
--     for these carry +0x04 = 1, so without 42.37 a loss whited out instead of running the scripts' own lose paths.
--     PORT: M.pend37 -> M.rowWo[id] at the next 42.16 / 42.17; Xd23Story.rowWhiteout reads M.rowWo first.
--   * 42.36 () = entry 20 -> 0x801BBC68: the record's +0x12 (0x801F12DC) returned (int).
--   * 42.40 () = entry 24 -> 0x801BBD74 -> 0x801F0D18: the whiteout's own payment without the floor change: the
--     party's highest level (0x8014D6E0 (0, 3, slot) -> 0x8014B704 +0x11, slots 0..5) x 16 (rlwinm 4, 0x0FF0) taken
--     from the money (0x8014C870: field 0x0C -= x) and every party member healed (0x801CF3A4 -> 0x8013F594). The
--     can-lose scripts call it on their lose path (M1_gym_1F ev_toretore_fight after 42.18 == 3, D1_labo_B1
--     lose_lovelina_battle, D3_ship_deck meet_gorigan, esaba_C first_mirrabo). PORT: Xd20Story.whiteoutLoss +
--     Xd23Story.healMember (HP, status, PP).
--   * 35.72 () = entry 56 -> 0x801C4B08 -> 0x80298550: the receiver's distance (float, 0x800B37D0 = the paired-single
--     vector distance) from the spot kept in its character record +0xB4..+0xBC to where its model is now
--     (0x80297700 -> 0x800F7BD4), then +0xB4 = now. D3_ship_B1_3 hero_main (story >= 730 and 0.5 <= 35.72(hero): the
--     hero moved), esaba_A/B/C usohachi_tukamae (first call = the reset).
-- RECONSTRUCTED: 35.72's first call per actor measures from the actor's own spot (0): the record's initial +0xB4 is
-- not traced (only 0x80298550 / 0x802985A8 store it). M.rowWo is per session (the RAM rows last until the disc
-- data is loaded again).
-- NOT DONE (listed): 40.41 (only pda_menu's hero_main - the port's P*DA is XdPda, that script is never run), 59.18
-- (only Script_test), 43.51 / 38.57 (the Purify Chamber: 0x8028D0BC = any of the 9 chamber rows (0x3D8 each) passing
-- 0x8028D7F4 - needs the chamber state).
-- No game data here.

local M = { ON = os.getenv("XDNAT16") ~= "0" }
M.rowWo = {}
M.stats = { n4237 = 0, n4236 = 0, applied = 0, n4240 = 0, paid = 0, n3572 = 0, wo = 0 }

local function top(n, k) return n and n.top and n.top(k) or nil end
local function num(n, k)
  local v = top(n, k)
  return v and type(v.v) == "number" and v.v or 0
end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdnat16: " .. line) end end

-- ---- pure -------------------------------------------------------------------------------------------------
-- 0x8020CC18's switch: the row's new +0x04 for k (nil = unchanged)
function M.rowByte(k)
  if k == 1 then return true elseif k == 2 then return false end
  return nil
end

-- 0x80298550: the distance from the kept spot to (x, y, z); returns d and the new spot
function M.moved(last, x, y, z)
  x, y, z = x or 0, y or 0, z or 0
  local now = { x, y, z }
  if not last then return 0, now end
  local dx, dy, dz = x - last[1], y - last[2], z - last[3]
  return math.sqrt(dx * dx + dy * dy + dz * dz), now
end

-- 0x801F0D18 on a party table: the money taken and the healed count; st.money changed
function M.pay4240(st)
  if type(st) ~= "table" then return 0, 0 end
  local loss = require("src.xd.Xd20Story").whiteoutLoss(st.party)
  st.money = math.max(0, (st.money or 0) - loss)
  local H = require("src.xd.Xd23Story")
  local c = 0
  for _, m in ipairs(st.party or {}) do if H.healMember(m) then c = c + 1 end end
  st.dirty = true
  return loss, c
end

-- ---- natives ----------------------------------------------------------------------------------------------
local function hookWhiteout()
  local okW, W23 = pcall(require, "src.xd.Xd23Story")
  if not (okW and W23) or W23._xdnat16wo then return end
  W23._xdnat16wo = true
  local o = W23.rowWhiteout
  W23.rowWhiteout = function(s, id)
    if M.ON and id ~= nil and M.rowWo[id] ~= nil then M.stats.wo = M.stats.wo + 1; return M.rowWo[id] end
    if o then return o(s, id) end
    return nil
  end
end

function M.natives(s, nat)
  if not M.ON then return end
  for _, c in ipairs({ 35, 42 }) do nat[c] = nat[c] or {} end
  hookWhiteout()

  nat[42][37] = function(_, _, n)
    M.stats.n4237 = M.stats.n4237 + 1
    M.pend37 = math.floor(num(n, 1)) % 256
    log(s, ("42.37 pending battle +0x12 = %d"):format(M.pend37))
    return 0
  end
  nat[42][36] = function()
    M.stats.n4236 = M.stats.n4236 + 1
    return M.pend37 or 0
  end
  for _, fn in ipairs({ 16, 17 }) do
    local o = nat[42][fn]
    if o then
      nat[42][fn] = function(vm, th, n, ...)
        if M.pend37 ~= nil then
          local id = math.floor(num(n, 1))
          local b = M.rowByte(M.pend37)
          if b ~= nil then M.rowWo[id] = b; M.stats.applied = M.stats.applied + 1 end
          log(s, ("42.%d battle %d: pending +0x12 = %d -> row +0x04 %s"):format(fn, id, M.pend37, b == nil and "kept" or (b and "1" or "0")))
          M.pend37 = nil -- 0x801F107C: the runner clears the record after the battle
        end
        return o(vm, th, n, ...)
      end
    end
  end
  nat[42][40] = function()
    M.stats.n4240 = M.stats.n4240 + 1
    local loss, c = M.pay4240(s.state)
    M.stats.paid = M.stats.paid + loss
    log(s, ("42.40 lost: $%d taken, %d healed"):format(loss, c))
    return 0
  end

  nat[35][72] = function(_, _, n)
    M.stats.n3572 = M.stats.n3572 + 1
    local a = s.actorOf and s:actorOf(n.recv)
    if not a then return require("src.xd.XdScriptVM").V(require("src.xd.XdScriptCode").T.FLOAT, 0) end
    local d, now = M.moved(a.spot3572, a.x, a.y, a.z)
    a.spot3572 = now
    return require("src.xd.XdScriptVM").V(require("src.xd.XdScriptCode").T.FLOAT, d)
  end
end

function M.install(XS)
  if XS._xdnat16 then return end
  XS._xdnat16 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat16: 42.37 %d applied %d wo %d | 42.36 %d | 42.40 %d paid %d | 35.72 %d"):format(
    t.n4237, t.applied, t.wo, t.n4236, t.n4240, t.paid, t.n3572)
end

return M
