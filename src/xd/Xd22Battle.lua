-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): THE BATTLE STATS OF BOTH SIDES AS THE DISC BUILDS THEM
-- (installed by Xd6Field `-- xd20`).
--   * A DECK POKeMON (DPKM, 0x20 bytes) is read by start.dol's accessors 0x8028BC44 (+0x00
--     species), 0x8028BC2C (+0x02 level), 0x8028BBFC (+0x04 item), 0x8028BB9C (i) (+0x08 + i,
--     the six IVs), 0x8028BB6C (i) (+0x0E + i, the six EVs), 0x8028BB38 (i) (+0x14 + 2i, the
--     moves), 0x8028BB04 ((+0x1E >> 3) & 0x1F, the nature), 0x8028BAE8 ((+0x1E >> 1) & 3),
--     0x8028BACC (+0x1E & 1, the ability slot), 0x8028BAB0 (+0x1F bit 7: a random PID / IVs).
--     The trainer POKeMON builder (0x801FBC80 ..) copies the six IVs / EVs into the new
--     POKeMON (0x80141D14 per stat) unless +0x1F bit 7 is set (then random IVs, EVs 0).
--     On the USA disc EVERY Story deck row has IVs 0 / EVs 0 (one row has the random flag) and
--     819 of 823 have a neutral nature (0 / 6 / 12 / 18 / 24): the port's foes were built
--     with IV 15 (BattleRules.stats) - stronger than the disc's by about 7 points a stat at
--     level 30, which is what made the player's side "look weak".
--   * THE PLAYER'S MEMBERS entered XD battles with IV 15 / EV 0 / no nature too (XdBattle
--     .playerParty: BattleRules.stats); Colosseum's Battle20 / Stats47 member stats only hook
--     BattleApp.new, which an XD battle does not call. Now a member enters with its own IVs /
--     EVs / nature (the record's, Xd20Menu.ensure gives them once) and HP stays the stored
--     maximum (Stats47's rule); Stats47's level-up then recomputes from the same record.
--   * The damage formula itself (BattleRules.damage) is the Gen 3 one the disc runs (level,
--     power, attack / defence with stages, STAB 1.5, type chart, 85..100 roll); Dark is a
--     special type (SP. ATK / SP. DEF), as in Gen 3: a lv 27 EEVEE's BITE does about 18..22 to a
--     lv 22 KADABRA (SP. DEF base 95) - two BITEs do not KO it on the disc either.
-- GAP: the deck rows' nature byte (+0x1E) is not in the v22 cache (DPKM raw keeps +0x04..+0x13):
-- foes battle with no nature modifier (exact for the neutral rows, 4 Story rows differ).
-- No game data here.

local M = { stats = { foes = 0, members = 0 } }

M.IV_RANDOM = 0x80 -- DPKM +0x1F bit 7 (0x8028BAB0)

local function hexByte(raw, k) return tonumber(raw:sub(2 * k + 1, 2 * k + 2), 16) end

-- (pure) a DPKM row's raw (+0x04 .. +0x13 as hex, the import's `raw`) -> ivs, evs (HP, ATK, DEF, SPA, SPD, SPE)
function M.rowIvs(raw)
  if type(raw) ~= "string" or #raw < 32 then return nil end
  local iv, ev = {}, {}
  for k = 0, 5 do
    iv[k + 1] = math.min(31, hexByte(raw, 4 + k) or 0)
    ev[k + 1] = hexByte(raw, 10 + k) or 0
  end
  return iv, ev
end

-- (pure) a full DPKM row (0x20 bytes) -> { ivs, evs, nature, randomIvs } (the accessors above)
function M.row(s, o)
  o = o or 0
  if type(s) ~= "string" or #s < o + 0x20 then return nil end
  local b = function(k) return s:byte(o + k + 1) end
  local r = { ivs = {}, evs = {}, nature = math.floor(b(0x1E) / 8) % 32, gender = math.floor(b(0x1E) / 2) % 4,
    ability = b(0x1E) % 2, randomIvs = b(0x1F) >= M.IV_RANDOM }
  for k = 0, 5 do r.ivs[k + 1] = b(8 + k); r.evs[k + 1] = b(0x0E + k) end
  if r.nature > 24 then r.nature = nil end
  return r
end

-- (pure) the six stats of a battler (Gen 3 with IVs / EVs / nature); keepHp = the stored maximum
function M.statsFor(base, level, nature, ivs, evs, keepHp)
  local st = require("src.colosseum.battle.Battle20").statsFor(base, level, nature, ivs, evs)
  if keepHp then st.hp = keepHp end
  return st
end

-- the deck rows a trainer's party was built from (XdBattle.trainer's own walk, same order)
function M.trainerRows(d, deckNo, idx)
  local XB = require("src.xd.XdBattle")
  local doc = d and d.xd
  local name = doc and doc.deckIds and doc.deckIds[deckNo]
  local deck = name and doc.decks and doc.decks[name]
  local t = deck and deck.trainers and deck.trainers[idx]
  if not t then return {} end
  local rows = {}
  for k6, p in ipairs(t.mons or {}) do
    local m = deck.mons[p]
    local sh = XB.isShadowSlot(t, k6 - 1) and XB.shadowOf(d, deckNo, p) or nil
    if sh and sh.row.mon and deck.mons[sh.row.mon] then m = deck.mons[sh.row.mon] end
    if m then rows[#rows + 1] = m end
  end
  return rows
end

-- a built battle: the foes' IVs / EVs from their rows, the members' from their records
function M.apply(b, f)
  if not (b and b.b and b.b.sides) then return end
  local list = {}
  for _, m in ipairs(b.b.sides[2].party or {}) do list[#list + 1] = m end
  for _, m in ipairs(b.b.sides[1].party or {}) do if not (m.src and m.src.member) then list[#list + 1] = m end end -- a sim battle's deck team
  for _, m in ipairs(list) do
    local src = m.src or {}
    if src.gender ~= nil and m.gender == nil then m.gender = src.gender or nil end -- xd20 (r28 menus): the deck row's gender (Xd24Story) for the HP box / summary
    local iv, ev = src.ivs22, src.evs22
    if iv and src.base then
      m.ivs, m.evs, m.nature = iv, ev, src.nature
      m.stats = M.statsFor(src.base, m.level, src.nature, iv, ev)
      m.max, m.hp = m.stats.hp, m.stats.hp
      if m.disp then m.disp = m.hp end
      M.stats.foes = M.stats.foes + 1
    end
  end
  local okE, X20 = pcall(require, "src.xd.Xd20Menu")
  for _, m in ipairs(b.b.sides[1].party or {}) do
    local mem = m.src and m.src.member
    local base = m.src and m.src.base
    if mem and base then
      if okE and X20.ensure and not mem.ivs then pcall(X20.ensure, f, mem, nil, f and f.rec and f.rec.archive) end
      if mem.ivs then
        m.ivs, m.evs, m.nature = mem.ivs, mem.evs, mem.nature
        if m.gender == nil and mem.gender ~= nil then m.gender = mem.gender or nil end -- xd20 (r29 menus): the member's gender (Xd20Menu.ensure) on the HP box
        m.stats = M.statsFor(base, m.level, mem.nature, mem.ivs, mem.evs, m.max)
        M.stats.members = M.stats.members + 1
      end
    end
  end
  return true
end

function M.install()
  if M._done then return end
  M._done = true
  local XB = require("src.xd.XdBattle")
  local oT = XB.trainer
  XB.trainer = function(d, deckNo, idx)
    local out = oT(d, deckNo, idx)
    if out and out.party then
      local okR, rows = pcall(M.trainerRows, d, deckNo, idx)
      for i, src in ipairs(out.party) do
        local r = okR and rows[i]
        if r and r.raw then src.ivs22, src.evs22 = M.rowIvs(r.raw) end
      end
    end
    return out
  end
  local oNew = XB.new
  XB.new = function(f, id, opts)
    local b, err = oNew(f, id, opts)
    if b then
      local f0, m0 = M.stats.foes, M.stats.members
      local ok, e = pcall(M.apply, b, f)
      if not ok then print("xd22 battle stats: " .. tostring(e)) end
      local sc = f and f.scripts
      if ok and sc and sc.log then
        local t = {}
        for k = 1, 2 do for _, m in ipairs(b.b.sides[k].party or {}) do t[#t + 1] = ("%s lv%s %s/%s/%s/%s/%s/%s"):format(tostring(m.name), tostring(m.level), tostring(m.max), tostring(m.stats and m.stats.atk), tostring(m.stats and m.stats.def), tostring(m.stats and m.stats.spa), tostring(m.stats and m.stats.spd), tostring(m.stats and m.stats.spe)) end end
        pcall(sc.log, sc, ("xd22 battle %s stats: foes %d members %d | %s"):format(tostring(id), M.stats.foes - f0, M.stats.members - m0, table.concat(t, "; ")))
      end
    end
    return b, err
  end
end

return M
