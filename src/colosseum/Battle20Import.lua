-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW RULES' AND THE TRAINERS' EXTRA DATA AT IMPORT (round 20,
-- cacheVersion 19). No love.* here. Read from the player's disc (FORMATS.md
-- "Shadow rules, trainer POKeMON stats"):
--   * TRAINER POKeMON rows (common_rel r13 - 0x790C, 0x50 bytes): +0x12 u16
--     the held item, +0x1C six u8 IVs (HP, Atk, Def, SpA, SpD, Spe; 0xFF on the
--     Shadow / template rows = drawn at run time), +0x22 six u16 EVs
--   * THE SHADOW TABLE (r13 - 0x78B4): +0x00 u8 the catch rate (start.dol's
--     ball code 0x80213FD4 reads it for a Shadow target, the species' rate
--     otherwise), +0x08 u16 the HEART GAUGE in points (0x8011EF08 copies it to
--     the save's Shadow record; 0x8011FCA4 sets a new Shadow POKeMON's counter
--     to points x 100)
--   * THE HEART TABLES (common_rel): r13 - 0x79B4 six signed bytes = the
--     gauge change per action (0 sent into a battle, 1 256 steps in the party,
--     2 called out of Hyper Mode, 3 256 steps in the Day Care, 4 an item, 5 a
--     share of the gauge); r13 - 0x79BC the nature rows (0x28 bytes, Gen 3
--     order): +0x00..0x04 an index per action 0..4 into r13 - 0x79C4's pairs
--     (u8 numerator, u8 denominator); +0x0B..0x12 the Hyper Mode outcomes'
--     chances (percent, 0x8022A6C8 in that order); +0x18..0x1E the chance of
--     entering Hyper Mode per heart level 0..6 (0x8011F6D8)
--   * THE SHADOW MOVES: move rows 356 (SHADOW RUSH) and 357 (the "????" a
--     locked move shows as): the ids are start.dol's (0x8011F260 shows slot 0
--     as 356 and the others as 357 by heart level)
-- Written: colosseum_battle20.lua = { mons = { [row] = { iv, ev, item } },
--   heart = { [shadow id] = { points, rate } }, actions = { 6 deltas },
--   natures = { [0..24] = { pick = {5}, hyper = {8}, enter = {7} } },
--   pairs = { [0..7] = { num, den } }, moves = { [356] = row, [357] = row }, counts }

local B = {}

B.PATH = "data/generated/colosseum_battle20.lua"
local R13 = 0x80480820
B.SLOT = { mons = R13 - 0x790C, shadow = R13 - 0x78B4, actions = R13 - 0x79B4, natures = R13 - 0x79BC, pairs = R13 - 0x79C4 }
B.ROW = { mons = 0x50, shadow = 0x38, actions = 1, natures = 0x28, pairs = 2 }
B.SHADOW_RUSH, B.HIDDEN_MOVE = 356, 357
B.MON = { ITEM = 0x12, IV = 0x1C, EV = 0x22 }
B.NATURE = { PICK = 0x00, HYPER = 0x0B, HYPER_N = 8, ENTER = 0x18, ENTER_N = 7 }

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function s8(v) return v >= 128 and v - 256 or v end

function B.build(rel)
  local doc = { version = 1, mons = {}, heart = {}, actions = {}, natures = {}, pairs = {}, moves = {}, counts = {} }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  local s = m and m.raw
  local function rows(key)
    if not tabs then return nil end
    local off, cnt = Rel.table(m, tabs, B.SLOT[key])
    if not off or not cnt or cnt <= 0 or cnt > 20000 or off + cnt * B.ROW[key] > #s then return nil end
    return off, cnt
  end
  local mo, mn = rows("mons")
  if mo then
    local k = 0
    for i = 0, mn - 1 do
      local o = mo + i * B.ROW.mons
      local sp = u16(s, o + 0x0A)
      if sp and sp > 0 and sp ~= 0xFFFF then
        local iv, ev = {}, {}
        for j = 0, 5 do iv[j + 1] = byte(s, o + B.MON.IV + j + 1); ev[j + 1] = u16(s, o + B.MON.EV + j * 2) end
        local item = u16(s, o + B.MON.ITEM)
        doc.mons[i] = { iv = iv, ev = ev, item = item ~= 0 and item or nil }
        k = k + 1
      end
    end
    doc.counts.mons = k
  end
  local so, sn = rows("shadow")
  if so then
    local k = 0
    for i = 1, sn - 1 do
      local o = so + i * B.ROW.shadow
      local sp = u16(s, o + 2)
      if sp and sp > 0 then doc.heart[i] = { points = u16(s, o + 8), rate = byte(s, o + 1), species = sp, freeze = u16(s, o + 0x14) }; k = k + 1 end -- round 44: +0x14 the story flag that stops the walking steps (0x801EEC74)
    end
    doc.counts.heart = k
  end
  local ao, an = rows("actions")
  if ao then for i = 0, an - 1 do doc.actions[i] = s8(byte(s, ao + i + 1)) end; doc.counts.actions = an end
  local no, nn = rows("natures")
  if no then
    for i = 0, nn - 1 do
      local o = no + i * B.ROW.natures
      local r = { pick = {}, hyper = {}, enter = {} }
      for j = 0, 4 do r.pick[j] = byte(s, o + B.NATURE.PICK + j + 1) end
      for j = 1, B.NATURE.HYPER_N do r.hyper[j] = byte(s, o + B.NATURE.HYPER + j) end
      for j = 0, B.NATURE.ENTER_N - 1 do r.enter[j] = byte(s, o + B.NATURE.ENTER + j + 1) end
      doc.natures[i] = r
    end
    doc.counts.natures = nn
  end
  local po, pn = rows("pairs")
  if po then for i = 0, pn - 1 do doc.pairs[i] = { byte(s, po + i * 2 + 1), byte(s, po + i * 2 + 2) } end; doc.counts.pairs = pn end
  -- the two Shadow move rows, read where the move table puts them (ColosseumBattleData finds the table)
  local ok, _, info = pcall(require("src.colosseum.ColosseumBattleData").findMoves, rel)
  if ok and info then
    for _, id in ipairs({ B.SHADOW_RUSH, B.HIDDEN_MOVE }) do
      local o = info.first + (id - info.firstMove) * info.stride
      if o >= 0 and o + info.stride <= #rel then
        local p, pp, ty, tg, acc, ch, ct = byte(rel, o + 1, o + 7)
        doc.moves[id] = { pri = p >= 128 and p - 256 or p, pp = pp, type = ty, target = tg, acc = acc, chance = ch, contact = ct,
          power = byte(rel, o + 0x18), effect = byte(rel, o + 0x1C), name = ((byte(rel, o + 0x21) * 256 + byte(rel, o + 0x22)) * 256
          + byte(rel, o + 0x23)) * 256 + byte(rel, o + 0x24), shadow = true }
      end
    end
  end
  return doc
end

function B.write(imp)
  local doc = B.build(imp.commonRel)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.trainerStats20 = doc.counts.mons or 0
    imp.stats.heart20 = doc.counts.heart or 0
    imp.stats.natures20 = doc.counts.natures or 0
  end
  return doc
end

-- ---- run time (pure) -----------------------------------------------------------------------
-- the heart level 0..6 of a counter (points x 100) against its points (0x8011F77C):
-- 0 at 100 %, 1 at 80 %, 2 at 60 %, 3 at 40 %, 4 at 20 %, 5 above 0, 6 empty
function B.level(counter, points)
  local cur = math.max(0, (counter or 0) / 100)
  local p = 100 * cur / math.max(1, points or 1)
  if p >= 100 then return 0 elseif p >= 80 then return 1 elseif p >= 60 then return 2
  elseif p >= 40 then return 3 elseif p >= 20 then return 4 elseif p > 0 then return 5 end
  return 6
end

-- the counter after action a (0x8011F910): delta x the nature's pair, never below 0
function B.change(doc, counter, nature, action)
  local base = doc and doc.actions and doc.actions[action]
  if not base then return counter end
  local nat = doc.natures and doc.natures[nature or 0]
  local idx = nat and nat.pick[action]
  local pr = idx and doc.pairs and doc.pairs[idx]
  local d = base
  if pr and pr[2] and pr[2] > 0 then d = d * pr[1] / pr[2] end
  local cur = math.max(0, (counter or 0) / 100 + d)
  return math.floor(cur * 100)
end

-- the move a Shadow POKeMON shows in slot k (1-based; 0x8011F260): slot 1 SHADOW RUSH, slot 2 the
-- real move from heart level 2, slot 3 from 4, slot 4 from 5; nil = the real move
function B.shownMove(k, level)
  if k == 1 then return B.SHADOW_RUSH end
  local need = ({ nil, 2, 4, 5 })[k]
  if need and level < need then return B.HIDDEN_MOVE end
  return nil
end

return B
