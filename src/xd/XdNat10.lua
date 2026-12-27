-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-10 (-- xdnat10): the next missing field natives by use (6 calls each in the census):
-- 59.20, 0.139, 47.17, 42.42, 58.21. Installed from XdCut1.install after XdNat8. Env XDNAT10=0 = before.
-- FROM CODE (start.dol USA). Arguments: slot k = n.top(k) (the receiver, when the class has one, is pushed last).
--   * 59.20 (id) = class 59 table 0x8040B9E4 entry 4 -> 0x801B88DC: the Shadow record of id (0x8014BDA4; none -> 0
--     at once, the class's prologue 0x801B87D8) and its raw 3-bit STATE (0x8014B2F4, byte +0 bits 5-7) returned as is
--     (59.16 / 59.17 compare the same value with 4 / >= 3). M2_uranai_1F talk_131_beedy (the fortune teller: state
--     == 4 / 3 / 1 of records 73 / 80), D5_factory_hat talk_300_kirari. PORT: Xd23Story.shadowState (the port's own
--     record states: 0, 2 missed (XdPost2), 3 snagged, 4 purified).
--   * 0.139 (pattern, id1, id2, ...) = class 0 table 0x8040BBD8 (fn - 0x81) entry 10 -> 0x801BD60C -> 0x801BCC40: the
--     STRING pattern (slot 1) is walked char by char; char k names slot k + 1: '0' = that game value must be 0, '1' =
--     it must be non-zero (both through 0x801A02F0 = 0.132's "value != 0"); 1 when every char holds, 0 when one fails,
--     -1 for any other char. S3_labo_B1up talk_138_takara (the six treasure values 1781..1786 against "000000",
--     "00000", .. "0"). PORT: XdState.flag (0.132's own reader).
--   * 47.17 (sound, a, volume) = class 47 table 0x8040BA58 entry 1 -> 0x801B96C0 -> 0x80183720 = 0x80183768 with
--     r6 = 0: THE CURRENT SONG slot (r13 - 0x4950, 47.19's): the song playing there is stopped (0x801838D0, fade 0x32)
--     and `sound` played (0x80185180 (sound, a, volume, 0)); 47.16 is the same call with r6 = 1 (the second slot
--     r13 - 0x494C unless the row's byte +2 bit 0x10). The result byte is returned. 6 calls: D2_crater_colo
--     talk_400_batorasu, D2_magma_1/2/3 battleevent (sound 1375), D4_out_2 preprocess / anywaysave_restart (1453).
--     PORT: XdMusic.play (a stream = the room's song, s.song kept like 47.16's); other kinds through Xd19Audio.play.
--     The game restarts the song even when it is the same one - the port keeps it running (XdMusic.play's rule).
--   * 42.42 (k) = class 42 table 0x8040BB10 entry 26 -> 0x801BBD94: the pending battle record 0x804A1710 (0x801F0D90;
--     cleared first by 0x801F146C when its +0x18 byte is 1, as 42.26) gets +0x14 = k (0x801F12A4). The battle setup
--     0x8020CA28 reads it (0x801F12B4) and, when non-zero, hands it to the battle object's +0x18 (0x801F159C,
--     0x8020CC5C). 6 calls: M2_enter_1F / D4_tower_1F_1 colosiamu_battle_control - 149 / 150 / 156 by the knockout
--     round (0, 1, 2), right after 42.23 (the field). PORT: kept as s.battle42 for the next battle (its reader in the
--     battle not traced: logged, no battle change).
--   * 58.21 () = class 58 table 0x8040BA00 entry 5 -> 0x801B8CF8: the receiver must be a class-58 object (type 0x3A,
--     made by 58.16) - its sequence handle (+4) is WAITED while 0x801D0230 says it runs (+0x14 set, +0x17 clear): the
--     loop yields a frame (0x801034E8) each time. The sequences are 58.17's (id, type ...) wzx sequences (start
--     0x801D06E8, stop 58.22 = 0x801D04BC; FORMATS "TYPE 4" sequences). 6 calls: M6_crab_1F talk_153_baba1, M6_out
--     bgbridge_move, D6_fort_2F_1 fall_cool. PORT: the field does not play 58.17's sequences yet (logged), so nothing
--     runs and the wait ends at once; when a port module marks one running (s.seq58[obj] = { running = fn }) the
--     thread waits on it.
-- No game data here.

local M = { ON = os.getenv("XDNAT10") ~= "0" }
M.stats = { n5920 = 0, n0139 = 0, n4717 = 0, n4242 = 0, n5821 = 0, wait5821 = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argV(n, k) return n and n.top and n.top(k) or nil end
local function argN(n, k)
  local v = argV(n, k)
  return v and type(v.v) == "number" and v.v or 0
end

-- ---- pure ---------------------------------------------------------------------------------------------
-- 0.139: the pattern against the values (get(id) -> number); 1 all hold, 0 one fails, -1 a bad char
function M.pattern(pat, ids, get)
  if type(pat) ~= "string" then return -1 end
  local ok = 1
  for i = 1, #pat do
    local c = pat:sub(i, i)
    local v = num(get(ids[i]))
    if c == "0" then if v ~= 0 then ok = 0 end
    elseif c == "1" then if v == 0 then ok = 0 end
    else return -1 end
  end
  return ok
end

-- ---- natives ------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  for _, c in ipairs({ 0, 42, 47, 58, 59 }) do nat[c] = nat[c] or {} end
  nat[59][20] = function(_, _, n)
    M.stats.n5920 = M.stats.n5920 + 1
    local okX, X23 = pcall(require, "src.xd.Xd23Story")
    local id = math.floor(argN(n, 1)) % 65536
    return okX and X23.shadowState and X23.shadowState(s.state, id) or 0
  end
  nat[0][139] = function(_, _, n)
    M.stats.n0139 = M.stats.n0139 + 1
    local p = argV(n, 1)
    local pat = p and type(p.v) == "string" and p.v or nil
    local ids = {}
    for i = 1, pat and #pat or 0 do ids[i] = math.floor(argN(n, i + 1)) end
    local St = require("src.xd.XdState")
    local r = M.pattern(pat, ids, function(id) return St.flag(s.state, id) end)
    if s.log then s:log(("xdnat10: 0.139 %q -> %d"):format(tostring(pat), r)) end
    return r
  end
  nat[47][17] = function(_, _, n)
    M.stats.n4717 = M.stats.n4717 + 1
    local id = math.floor(argN(n, 1)) % 65536
    local cache = s.f and s.f.cache
    if not cache or id == 0 then return 0 end
    local okM, played = pcall(require("src.xd.XdMusic").play, cache, id, argN(n, 3))
    if okM and played then s.song = id; return 1 end
    local okA, r = pcall(require("src.xd.Xd19Audio").play, cache, id)
    if s.log then s:log(("xdnat10: 47.17 sound %d (not a song: %s)"):format(id, okA and r and "played" or "logged")) end
    return (okA and r) and 1 or 0
  end
  nat[42][42] = function(_, _, n)
    M.stats.n4242 = M.stats.n4242 + 1
    s.battle42 = math.floor(argN(n, 1))
    if s.log then s:log(("xdnat10: 42.42 pending battle +0x14 = %d (battle +0x18; reader not traced)"):format(s.battle42)) end
    return 0
  end
  nat[58][21] = function(_, th, n)
    M.stats.n5821 = M.stats.n5821 + 1
    local obj = n and n.recv and n.recv.v
    local q = obj ~= nil and s.seq58 and s.seq58[obj]
    if type(q) == "table" and type(q.running) == "function" then
      local okR, run = pcall(q.running)
      if okR and run then M.stats.wait5821 = M.stats.wait5821 + 1; return VM.BLOCK end
    end
    return 0
  end
end

function M.install(XS)
  if XS._xdnat10 then return end
  XS._xdnat10 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat10: 59.20 %d | 0.139 %d | 47.17 %d | 42.42 %d | 58.21 %d wait %d"):format(t.n5920, t.n0139, t.n4717, t.n4242, t.n5821, t.wait5821)
end

return M
