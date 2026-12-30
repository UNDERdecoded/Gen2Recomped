-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-4 (-- xdpost4): a trainer whose Shadow POKeMON is already gone - FROM start.dol. No game data here.
-- Installed by Xd28Post after XdPost2. Env XDPOST4=0: all of it off (the port as before).
-- FROM CODE (start.dol USA; class 42 table 0x8040BB10, entry = fn - 16; the pending battle record 0x804A1710 = 0x801F0D90,
-- cleared first by 0x801F146C when its +0x18 byte is 1 - the record of a battle already fought). Arguments: slot k = n.top(k).
--   * 42.30 (a, b, c) = 0x801BBA00: record +0x0A = a, +0x0B = b, +0x0C = c (bytes). 42.27 / 42.28 / 42.29 return them.
--     (+0x0A mode 1 / 2 with +0x0B = the slot: that slot becomes Shadow row +0x0C - 0x801FAB44; no room script calls 42.30.)
--   * 42.33 (mode, trainer) = 0x801BBB30: +0x0D = mode (byte), +0x0E = trainer (the low BYTE of the argument, stored as a
--     u16 - 0x801F1344). 42.31 returns +0x0D, 42.32 and 42.34 both return +0x0E (42.34's case calls 0x801F1354 too).
--   * 42.35 (k) = 0x801BBBFC: +0x10 = k. (No getter: the case 42.34 reads +0x0E.)
--   THE BATTLE SETUP (0x801FAC88 builds the foe's party, 0x801FAA5C one slot): a slot whose Shadow record (0x8014BDA4 of
--   the slot's Shadow id) has state >= 2 (missed, snagged, purified; 0x8014B2F4):
--     - +0x10 == 1 -> the slot is left out (returns 1 = go on);
--     - else +0x0D == 1 -> +0x0E == 0: left out; else the slot is Story trainer +0x0E's POKeMON in the SAME slot
--       (0x801FFC80 (trainer, slot)), with the Shadow id of that trainer's slot 0 (0x8028BD24 (trainer, 0));
--     - else the slot as it is.
--     +0x0D == 2 and ANY slot of the trainer with state >= 2 (0x801FACD0 loop) -> the whole party is Story trainer +0x0E's.
--   One room script uses it: D6_dome_2F ev_last_fight, 42.33 (1, 65737 -> trainer 201) before 42.16 (402): GREEVIL's six
--   Shadow POKeMON (Story trainer 200 D6_999_d_02) - one already snagged (a lost try, the post-game rematch) is replaced by
--   trainer 201 (D6_999_03)'s POKeMON in that slot (lv 50, not Shadow). The port fielded the snagged POKeMON again as a
--   Shadow POKeMON (a second snag of the same row).
-- PORT: the record is per session (M.rec); 42.16 / 42.17 take it for that battle id (0x801F107C clears the record after the
-- battle) and XdBattle.new applies it to a Story-deck (deck 1) foe. FITTED: the replacement's Shadow id (trainer +0x0E's
-- slot 0) is used only when that slot is a Shadow slot by its mask - trainer 201 has none, so its POKeMON come plain.
-- The Cipher Lab rows 3-7 / 14 (flags 0) re-fielded at M1_25x (314-319) / D1_10x_d_05 (404-409) have no 42.33 / 42.35:
-- the setup keeps their slot as it is (0x801FAB44 path).

local M = { ON = os.getenv("XDPOST4") ~= "0" }
M.stats = { set30 = 0, set33 = 0, set35 = 0, taken = 0, applied = 0, replaced = 0, dropped = 0, whole = 0 }

local function top(n, k) return n and n.top and n.top(k) or nil end
local function num(n, k) local v = top(n, k); return v and type(v.v) == "number" and math.floor(v.v) or 0 end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdpost4 " .. line) end end

function M.clear() M.rec = { a = 0, b = 0, c = 0, d = 0, e = 0, skip = 0 } end
M.clear()

-- (pure) 0x801FAC88 / 0x801FAA5C on one trainer. slots = { { sid = Shadow id or nil }, ... } (the trainer's slots in order),
-- stateOf(sid) -> 0..4, rec = { d, e, skip }. Returns { whole = trainer } or a plan per slot: "keep" / "drop" / { alt = slot }.
function M.plan(slots, stateOf, rec)
  local gone = {}
  local any = false
  for k, sl in ipairs(slots) do
    if sl.sid and sl.sid ~= 0 and (stateOf(sl.sid) or 0) >= 2 then gone[k] = true; any = true end
  end
  if (rec.d or 0) == 2 and any then return { whole = rec.e or 0 } end
  local out = {}
  for k = 1, #slots do
    if not gone[k] then out[k] = "keep"
    elseif (rec.skip or 0) == 1 then out[k] = "drop"
    elseif (rec.d or 0) == 1 then out[k] = ((rec.e or 0) == 0) and "drop" or { alt = k }
    else out[k] = "keep" end
  end
  return out
end

-- the trainer row's slots with their Shadow ids (XdBattle's mask rule)
local function slotsOf(XB, t)
  local sl = {}
  for k, p in ipairs(t and t.mons or {}) do sl[k] = { sid = XB.isShadowSlot(t, k - 1) and p or nil, p = p } end
  return sl
end

-- the foe party with the record applied (deck 1 only); out = XdBattle.trainer's result for (d, 1, idx); oT = the plain builder
function M.apply(d, idx, out, rec, stateOf, oT)
  local XB = require("src.xd.XdBattle")
  local BA = require("src.colosseum.battle.BattleApp")
  local deck = d and d.xd and d.xd.decks and d.xd.decks.Story
  local t = deck and deck.trainers and deck.trainers[idx]
  if not (t and out and out.party) then return out end
  local slots = slotsOf(XB, t)
  if #out.party ~= #slots then return out end -- a slot the builder skipped (no DPKM row): slots and members no longer line up
  local p = M.plan(slots, stateOf, rec)
  if p.whole then
    local w = oT(d, 1, p.whole)
    if w and w.party then out.party = w.party; M.stats.whole = M.stats.whole + 1 end
    return out
  end
  local alt = deck.trainers[rec.e or 0]
  local party = {}
  for k, how in ipairs(p) do
    if how == "keep" then party[#party + 1] = out.party[k]
    elseif how == "drop" then M.stats.dropped = M.stats.dropped + 1
    else
      local ap = alt and alt.mons and alt.mons[how.alt]
      local m = ap and deck.mons[ap]
      if m then
        local mv = {}
        for _, x in ipairs(m.moves or {}) do if x and x > 0 then mv[#mv + 1] = x end end
        local sh0 = XB.isShadowSlot(alt, 0) and XB.shadowOf(d, 1, alt.mons[1]) or nil -- FITTED: the alt trainer's slot-0 Shadow id
        if sh0 then
          party[#party + 1] = BA.src(d, m.sp, sh0.row.lv or m.lv or 5, mv, { shadowId = sh0.id, shadow = true, heart = sh0.row.gauge })
        else
          party[#party + 1] = BA.src(d, m.sp, m.lv or 5, mv)
        end
        M.stats.replaced = M.stats.replaced + 1
      else
        M.stats.dropped = M.stats.dropped + 1 -- 0x801FFC80 found no POKeMON in that slot: nothing fielded
      end
    end
  end
  out.party = party
  return out
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if not M.ON then return nat end
    nat[42] = nat[42] or {}
    local c = nat[42]
    c[27] = function() return M.rec.a end
    c[28] = function() return M.rec.b end
    c[29] = function() return M.rec.c end
    c[30] = function(_, _, n)
      M.rec.a, M.rec.b, M.rec.c = num(n, 1) % 256, num(n, 2) % 256, num(n, 3) % 256
      M.stats.set30 = M.stats.set30 + 1
      log(s, ("42.30 record +0x0A/B/C = %d %d %d"):format(M.rec.a, M.rec.b, M.rec.c))
      return 0
    end
    c[31] = function() return M.rec.d end
    c[32] = function() return M.rec.e end
    c[33] = function(_, _, n)
      M.rec.d, M.rec.e = num(n, 1) % 256, num(n, 2) % 256
      M.stats.set33 = M.stats.set33 + 1
      log(s, ("42.33 record mode %d trainer %d"):format(M.rec.d, M.rec.e))
      return 0
    end
    c[34] = function() return M.rec.e end
    c[35] = function(_, _, n)
      M.rec.skip = num(n, 1) % 256
      M.stats.set35 = M.stats.set35 + 1
      log(s, ("42.35 record skip %d"):format(M.rec.skip))
      return 0
    end
    for _, fn in ipairs({ 16, 17 }) do
      local o = c[fn]
      if o then
        c[fn] = function(vm, th, n, ...)
          local r = M.rec
          if (r.d or 0) ~= 0 or (r.skip or 0) ~= 0 then
            M.pend = { id = num(n, 1), d = r.d, e = r.e, skip = r.skip }
            M.stats.taken = M.stats.taken + 1
            log(s, ("42.%d battle %d takes the record (mode %d trainer %d skip %d)"):format(fn, M.pend.id, r.d, r.e, r.skip))
          end
          M.clear() -- 0x801F107C: the runner clears the record after its battle (0x801F1088 marks it done)
          return o(vm, th, n, ...)
        end
      end
    end
    return nat
  end
  local XB = require("src.xd.XdBattle")
  local oNew = XB.new
  XB.new = function(f, id, opts)
    local pend = M.pend
    if not (M.ON and pend and pend.id == id) or (opts and opts.wild) then return oNew(f, id, opts) end
    M.pend = nil
    local st = f and f.scripts and f.scripts.state
    local P2 = require("src.xd.XdPost2")
    local stateOf = function(sid) return P2.state(st, sid) end
    local oT = XB.trainer
    XB.trainer = function(dd, dn, ix)
      local out = oT(dd, dn, ix)
      if dn == 1 then out = M.apply(dd, ix, out, pend, stateOf, oT); M.stats.applied = M.stats.applied + 1 end
      return out
    end
    local ok, b, why = pcall(oNew, f, id, opts)
    XB.trainer = oT
    if f and f.scripts then log(f.scripts, ("battle %d: record applied (replaced %d, dropped %d, whole %d)"):format(id, M.stats.replaced, M.stats.dropped, M.stats.whole)) end
    if not ok then error(b, 0) end
    return b, why
  end
end

return M
