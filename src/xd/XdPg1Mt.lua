-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-1 (-- xdpost1): MT. BATTLE'S 100-WIN RUN - the natives the run's rest rooms and
-- BATTLUS (D2_crater_colo talk_400_batorasu / win_100) call. Installed by Xd28Post. XDPOST1=0 turns it off.
-- FROM CODE (start.dol; class 43 table 0x8040BE60, entry = n - 16):
--   * 43.55 (0x801C23DC -> 0x801C8530): for party slots 0..5, the member's fields 0x6E / 0x6F (0x80142E7C)
--     into game values 0x908 + 2k / 0x909 + 2k (2312 .. 2323) - the rest room's preprocess snapshot.
--   * 43.56 (0x801C23E4 -> 0x801C835C): 1 when the party differs from that snapshot (every saved non-zero
--     pair must match a distinct member, in any order, and every member must be matched), else 0. The rest
--     room's postprocess sets flag 801 on 1 = the run is no longer "without changing your POKeMON once".
--     FITTED: fields 0x6E / 0x6F are not decoded; the port uses the member's personality (pid) halves.
--   * 43.60 (0x801C25B4 -> 0x801C8650): every valid party member through 0x802922FC (the 100-win RIBBON);
--     returns the count. The port keeps it as m.ribbons.mtBattle = true (the ribbon screen is not ported).
--   * 43.52 (0x801C23A8 -> 0x801560EC / 0x8015651C): win_100 reads (43.52() == 0) or (43.34() < 6) before
--     the prize menu: 0 = the PC Storage System has room (the port: 8 boxes x 30, Xd20Chamber.toBox).
--   * 43.37 (id) (0x801C2084 -> 0x801C86D0): the gift POKeMON. Ids 7 .. 14 are cases of the jump table
--     0x8040C274; win_100 passes 12 / 13 / 14 (flags 1469 / 1470 / 1471, names 31305 .. 31307). The record:
--     level 5 (+0x0D, set before the switch), species +0x0E, moves +0x14 .. +0x1A:
--       12 CHIKORITA (0x98): ANCIENTPOWER, TACKLE, GROWL, FRENZY PLANT
--       13 CYNDAQUIL (0x9B): REVERSAL, TACKLE, LEER, BLAST BURN
--       14 TOTODILE  (0x9E): CRUNCH, SCRATCH, LEER, HYDRO CANNON
--     0x80152AE0 places it: the party slot (>= 0), -1 = sent to the PC (31308), else a failure (-2: no
--     species). Ids 1 .. 11 (other gifts: 1 .. 6 go through tables 0x8015279C .. 0x8015224C) are NOT ported.
--     The ball / OT / met fields of the record are not read (the port: POKe BALL, the player's ids at load).

local M = {}
M.ON = os.getenv("XDPOST1") ~= "0"
M.SNAP_FIRST = 0x908 -- 2312
M.FLAG_CHANGED = 801
M.GIFTS = {
  [12] = { sp = 152, lv = 5, moves = { 246, 33, 45, 338 } },
  [13] = { sp = 155, lv = 5, moves = { 179, 33, 43, 307 } },
  [14] = { sp = 158, lv = 5, moves = { 242, 10, 43, 308 } },
}
M.stats = { snaps = 0, compares = 0, changed = 0, ribbons = 0, gifts = 0 }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n and n.top and n.top(k)) end
local function log(s, msg) if s and s.log then pcall(s.log, s, "xdpost1 " .. msg) end end

-- a member's identity pair (FITTED stand-in for fields 0x6E / 0x6F: the personality's halves)
function M.idPair(m)
  if type(m) ~= "table" or not m.species or m.species == 0 then return 0, 0 end
  local pid = tonumber(m.pid) or ((m.species or 0) * 65536 + (m.otId or 0))
  local hi, lo = math.floor(pid / 65536) % 65536, pid % 65536
  if hi == 0 and lo == 0 then lo = 1 end
  return hi, lo
end

function M.snapshot(st)
  st.vals = st.vals or {}
  local party = st.party or {}
  for k = 0, 5 do
    local hi, lo = M.idPair(party[k + 1])
    st.vals[M.SNAP_FIRST + 2 * k], st.vals[M.SNAP_FIRST + 2 * k + 1] = hi, lo
  end
  st.dirty = true
  M.stats.snaps = M.stats.snaps + 1
end

function M.changed(st)
  local vals, party = st.vals or {}, st.party or {}
  local used = {}
  for k = 0, 5 do
    local hi, lo = vals[M.SNAP_FIRST + 2 * k] or 0, vals[M.SNAP_FIRST + 2 * k + 1] or 0
    if hi ~= 0 or lo ~= 0 then
      local hit
      for i = 1, 6 do
        if not used[i] then local h2, l2 = M.idPair(party[i]); if h2 == hi and l2 == lo and (h2 ~= 0 or l2 ~= 0) then hit = i; break end end
      end
      if not hit then return 1 end
      used[hit] = true
    end
  end
  for i = 1, 6 do local h2, l2 = M.idPair(party[i]); if (h2 ~= 0 or l2 ~= 0) and not used[i] then return 1 end end
  return 0
end

function M.ribbons(st)
  local c = 0
  for _, m in ipairs(st.party or {}) do
    if type(m) == "table" and m.species and m.species ~= 0 then m.ribbons = m.ribbons or {}; m.ribbons.mtBattle = true; c = c + 1 end
  end
  st.dirty = true
  return c
end

local function boxFree(st)
  for b = 1, 8 do
    local bx = st.boxes and st.boxes[b]
    for i = 1, 30 do if not (bx and bx.mons and bx.mons[i]) then return true end end
  end
  return false
end
M.boxFree = boxFree

-- the gift member (d = XdBattle.data(f) or nil: then no name / stats / exp)
function M.member(id, d)
  local g = M.GIFTS[id]
  if not g then return nil end
  local m = { species = g.sp, level = g.lv, moves = {}, ball = 4, metLevel = g.lv, heart = 0 }
  for i, mv in ipairs(g.moves) do m.moves[i] = mv end
  local sp = d and d.party and d.party.species and d.party.species[g.sp]
  if sp then
    local nm = d.common and d.common[sp.n]
    if type(nm) == "string" then m.name = nm:gsub("%c", "") end
    local okR, R = pcall(require, "src.colosseum.battle.BattleRules")
    local st = okR and sp.b and R.stats(sp.b, g.lv, nil)
    if st and st.hp then m.max, m.hp = st.hp, st.hp end
  end
  local xs = d and d.xd and d.xd.species and d.xd.species[g.sp]
  local okS, S = pcall(require, "src.xd.Xd11Summary")
  if okS and xs and xs.g then m.exp = S.expAt(xs.g, g.lv) end
  return m
end

-- 43.37: the slot (0-based) in the party, -1 = the PC, -2 = no gift
function M.give(st, id, d)
  local m = M.member(id, d)
  if not m then return -2 end
  st.party = st.party or {}
  local r
  if #st.party < 6 then st.party[#st.party + 1] = m; r = #st.party - 1
  else
    local okC, C = pcall(require, "src.xd.Xd20Chamber")
    if okC and C.toBox(st, m) then r = -1 else return -2 end
  end
  st.dirty = true
  M.stats.gifts = M.stats.gifts + 1
  return r
end

function M.natives(s, nat)
  nat[43] = nat[43] or {}
  local function St() return s.state or {} end
  nat[43][55] = function() M.snapshot(St()); log(s, "43.55: party snapshot"); return 0 end
  nat[43][56] = function()
    local r = M.changed(St())
    M.stats.compares = M.stats.compares + 1
    if r == 1 then M.stats.changed = M.stats.changed + 1 end
    log(s, "43.56: party changed " .. r)
    return r
  end
  nat[43][60] = function() local c = M.ribbons(St()); M.stats.ribbons = M.stats.ribbons + c; log(s, "43.60: ribbons " .. c); return c end
  nat[43][52] = function() return boxFree(St()) and 0 or 1 end
  nat[43][37] = function(_, _, n)
    local id = A(n, 1)
    local d
    if s.f then local okX, XB = pcall(require, "src.xd.XdBattle"); if okX then local okD, dd = pcall(XB.data, s.f); if okD then d = dd end end end
    local r = M.give(St(), id, d)
    log(s, ("43.37: gift %d -> %d"):format(id, r))
    return r
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then pcall(M.natives, s, nat) end
    return nat
  end
end

return M
