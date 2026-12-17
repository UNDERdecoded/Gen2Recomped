-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TRAINER AI'S ITEM JUDGEMENT FROM CODE (round 26). Round 25 sorted the
-- trainer's items with RECONSTRUCTED Gen 3 number lists (and its X-item list
-- was six numbers off: 69..73 are not the X items). start.dol, read here:
--   * 0x802126C4 sorts an item into kinds 1..7 through the item's EFFECT row
--     (Items26Import: 1 = number 0x13, 2 = an HP amount, 3 = a status cure,
--     4 = effect +0x00 bit 0x20, 5 = a stat boost, 6 = effect +0x03 bit 0x80,
--     7 = none: skipped).
--   * 0x802502EC, for each item left in the trainer's bag that the battle
--     allows and that would do something (0x801440F0 > 0), adds the item
--     judgement's points (0x80239984 indexes 0x2E..0x33 = the six item
--     conditions in their disc order, labels 0xF239..0xF23E):
--       kind 1 / 2: HP is low (0x8023753C) and not a Shadow POKeMON -> 0x2E
--       kind 3 / 1: profile byte +0x05 is 1 and the POKeMON has a status
--                   (0x80237310 -> 0x80122DDC) and not Shadow           -> 0x2F
--       kind 5:     the sum of the seven stat stages (fields 0xE6..0xEC,
--                   0x8020156C) is below profile byte +0x0F (0x80235714) -> 0x30
--       kind 4:     profile byte +0x14 is 1 and a per-species byte reads 2
--                   (0x80236C80)                                         -> 0x31
--       kind 6:     a local that the function never sets to 1           -> 0x32 never
--       0x33:       only inside a test that its own guard rules out      -> never
--     then 0x802397B8 takes the highest total (floor -200) when one is > 0,
--     a random one among equal highest.
-- RECONSTRUCTED: the stage encoding (0..12, 6 = none), "has a status" for
-- 0x80122DDC, kind 4's per-species byte (taken as never 2), and the "would do
-- something" test (HP below max / a cured status / a stage below +6).

local R = require("src.colosseum.battle.BattleRules")
local A24 = require("src.colosseum.battle.Battle24AI")
local M = {}
M.COND = { [0x2E] = 0xF239, [0x2F] = 0xF23A, [0x30] = 0xF23B, [0x31] = 0xF23C, [0x32] = 0xF23D, [0x33] = 0xF23E }
M.PROFILE = { STATUS_GATE = 0x05, STAGE_SUM = 0x0F, CRIT_GATE = 0x14 }
M.CURE_BITS = { slp = 0x20, psn = 0x10, tox = 0x10, brn = 0x08, frz = 0x04, par = 0x02 }
M.STAGES = { "atk", "def", "spa", "spd", "spe", "acc", "eva" }
M.stats = { judged = 0, picked = 0, ties = 0, used = 0 }

local function band(a, b) local r, bit = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + bit end; a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2 end; return r end

function M.doc(b)
  if b._items26 == nil then
    local I = require("src.colosseum.field.Items26")
    local d = I.doc or (I.cache and I.load(I.cache))
    b._items26 = d and d.ai or false
  end
  return b._items26 or nil
end

local function points(doc, label)
  for _, c in pairs(doc.conditions or {}) do if c.judge == 0xF238 and c.label == label then return c.pts or 0 end end
  return 0
end

local function hpLow(prof, m)
  local th = prof and prof.b and prof.b[0x0D] or 0
  return 100 * m.hp / math.max(1, m.max) < th
end

-- would the item do something to m (0x801440F0 > 0; RECONSTRUCTED from the effect row's parts)
function M.useful(x, m)
  if x.rev == 1 then return not R.alive(m) end
  if not R.alive(m) then return false end
  if (x.hp or 0) > 0 and m.hp < m.max then return true end
  local cure = x.cure or 0
  if cure > 0 then
    local bit = m.status and M.CURE_BITS[m.status]
    if bit and band(cure, bit) > 0 then return true end
    if m.confused and band(cure, 1) > 0 then return true end
  end
  local st = x.st or {}
  for k, n in pairs(st) do if n > 0 and ((m.stages or {})[k] or 0) < 6 then return true end end
  if x.k == 4 and not m.focus26 then return true end
  if x.k == 6 and not (m.side and m._mist26) then return true end
  return false
end

function M.score(b, m, x, doc, prof)
  local s = 0
  local function add(idx) local v = s + points(doc, M.COND[idx]); s = math.max(-A24.CLAMP, math.min(A24.CLAMP, v)) end
  local pb = prof and prof.b or {}
  if (x.k == 1 or x.k == 2) and hpLow(prof, m) and not m.shadowId then add(0x2E) end
  if (x.k == 3 or x.k == 1) and pb[M.PROFILE.STATUS_GATE] == 1 and (m.status or m.confused) and not m.shadowId then add(0x2F) end
  if x.k == 5 then
    local sum = 0
    for _, k in ipairs(M.STAGES) do sum = sum + 6 + ((m.stages or {})[k] or 0) end
    if sum < (pb[M.PROFILE.STAGE_SUM] or 0) then add(0x30) end
  end
  return s
end

-- the bag slot to use on m, or nil (replaces Battle25AI.pickItem)
function M.pickItem(b, m, doc, prof, bag)
  local ai = M.doc(b)
  if not ai then return nil end
  local best, ties = -200, {}
  for k, id in ipairs(bag) do
    local x = id and ai[id]
    if x and M.useful(x, m) then
      M.stats.judged = M.stats.judged + 1
      local s = M.score(b, m, x, doc, prof)
      if s > best then best, ties = s, { k } elseif s == best then ties[#ties + 1] = k end
    end
  end
  if best <= 0 or #ties == 0 then return nil end
  if #ties > 1 then M.stats.ties = M.stats.ties + 1 end
  M.stats.picked = M.stats.picked + 1
  return ties[#ties > 1 and (b.rand(#ties) + 1) or 1]
end

-- the item's effect on m from its effect row (replaces Battle25AI.apply's item lists)
function M.useItem(b, m, id, ev)
  local x = (M.doc(b) or {})[id]
  if not x then return false end
  if (x.hp or 0) > 0 and (R.alive(m) or x.rev == 1) then
    local from = m.hp
    local v = x.hp == 255 and m.max or (x.hp == 254 and math.floor(m.max / 2)) or x.hp
    m.hp = math.min(m.max, m.hp + v)
    if m.hp ~= from then ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp }; ev[#ev + 1] = { t = "msg", id = 30070, vars = { [0x10] = m } } end
  end
  local cure = x.cure or 0
  if cure > 0 then
    local bit = m.status and M.CURE_BITS[m.status]
    if bit and band(cure, bit) > 0 then m.status = nil; m.sleep = nil; ev[#ev + 1] = { t = "status", mon = m } end
    if m.confused and band(cure, 1) > 0 then m.confused = nil end
  end
  for k, n in pairs(x.st or {}) do
    if n > 0 and m.stages then m.stages[k] = math.min(6, (m.stages[k] or 0) + n); ev[#ev + 1] = { t = "stat", mon = m, stat = k, n = n } end
  end
  if x.k == 4 then m.focus26 = true end
  M.stats.used = M.stats.used + 1
  return true
end

function M.install(BA)
  local A25 = require("src.colosseum.battle.Battle25AI")
  if A25._ai26 then return end
  A25._ai26 = true
  local oPick, oApply = A25.pickItem, A25.apply
  A25.pickItem = function(b, m, doc, prof, bag, ...)
    if M.doc(b) then return M.pickItem(b, m, doc, prof, bag) end
    return oPick(b, m, doc, prof, bag, ...)
  end
  A25.apply = function(b, m, c, ev)
    if c and c.kind == "item" and M.doc(b) and M.doc(b)[c.item] then
      -- the "used" line and the bag as round 25, the effect from the item's effect row
      local side = b.sides[m.side]
      local keep = { A25.HP_ITEMS, A25.CURE, A25.X_ITEMS }
      A25.HP_ITEMS, A25.CURE, A25.X_ITEMS = {}, {}, {}
      local ok, err = pcall(oApply, b, m, c, ev)
      A25.HP_ITEMS, A25.CURE, A25.X_ITEMS = keep[1], keep[2], keep[3]
      if not ok then error(err) end
      M.useItem(b, m, c.item, ev)
      return
    end
    return oApply(b, m, c, ev)
  end
end

return M
