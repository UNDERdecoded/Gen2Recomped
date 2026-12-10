-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 122: HAPPINESS, read off the player's ROM for
-- field.gen2RomTables.happiness122 (registered into Gen2RomTables' readers).
-- The port used to carry the HappinessChanges rows and the 100 / 200 bands
-- by hand, for every Gen 2 cartridge -- Polished Crystal's are not those.
--
--   ChangeHappiness   the bands (`cp n1 / ld e, 0 / jr c / inc e / cp n2`),
--                     whether the reason is one-based (`dec c`), the table
--                     (`ld hl, HappinessChanges`), how a delta reads as a
--                     loss (`cp 100` on the byte, or Prism's `bit 7, [hl]`),
--                     and what is added to a gain: Polished's
--                     GetExtraHappiness (a held item, a caught ball) or
--                     Prism's held-effect half again.
--   the reasons       each caller's `ld c, n` before its ChangeHappiness
--                     call (call / jp, the far-call forms, Polished's
--                     predef): level up (and at home), vitamin, X item, gym
--                     leader, TM / tutor, faint (and a much stronger foe,
--                     with the level margin of its `add a, n`), field poison,
--                     the bitter herbs, Polished's EV berries and step.
--   StepHappiness     every-other-cycle toggle (and Prism's held-effect
--                     bypass) or Polished's ChangeHappiness per mon.
--   the haircuts      each special's `ld hl, data` rows (chance, answer,
--                     reason), read on past the table end as the loop does,
--                     and whether it rolls Random or RandomPercentage.
--
-- Each reader checks the instruction shape it expects; a cartridge laid out
-- another way contributes nothing.  Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

-- SM83 instruction lengths (an engine fact, not cartridge data)
local LEN = {}
for _, o in ipairs({ 0x06, 0x0E, 0x16, 0x1E, 0x26, 0x2E, 0x36, 0x3E, 0xC6, 0xCE, 0xD6, 0xDE,
    0xE6, 0xEE, 0xF6, 0xFE, 0x18, 0x20, 0x28, 0x30, 0x38, 0xE0, 0xF0, 0xE8, 0xF8, 0xCB, 0x10 }) do
  LEN[o] = 2
end
for _, o in ipairs({ 0x01, 0x11, 0x21, 0x31, 0x08, 0xC2, 0xC3, 0xC4, 0xCA, 0xCC, 0xCD, 0xD2,
    0xD4, 0xDA, 0xDC, 0xEA, 0xFA }) do
  LEN[o] = 3
end
-- the hacks' inline calls: Polished's `rst $10` far call (dw, db) and `rst
-- $38` predef byte; Prism's `rst $08` far call (db, dw) and `rst $20` predef
local function oplen(x, op)
  local v = x.version
  if v == "polishedcrystal" and op == 0xD7 then return 4 end
  if v == "polishedcrystal" and op == 0xFF then return 2 end
  if v == "prism" and op == 0xCF then return 4 end
  if v == "prism" and op == 0xE7 then return 2 end
  return LEN[op] or 1
end

-- Polished's predef index for a routine: PredefPointers rows are (lo, bank, hi)
local function predefOf(x, target)
  local p = sym(x, "PredefPointers")
  if not (p and target) then return nil end
  for i = 0, 127 do
    local a = p.address + i * 3
    if byte(x, p.bank, a) == lo(target.address) and byte(x, p.bank, a + 1) == target.bank
       and byte(x, p.bank, a + 2) == hi(target.address) then
      return i
    end
  end
  return nil
end

-- is the instruction at (bank, pc) a call / jump to one of `targets`?
local function callsAt(x, bank, pc, targets)
  local op = byte(x, bank, pc)
  for _, t in ipairs(targets) do
    local near = t.address < 0x4000 or t.bank == bank
    if (op == 0xCD or op == 0xC3) and near and word(x, bank, pc + 1) == t.address then return true end
    if x.version == "prism" and op == 0xCF and (byte(x, bank, pc + 1) or 0) % 128 == t.bank
       and word(x, bank, pc + 2) == t.address then return true end
    if x.version == "polishedcrystal" and op == 0xD7 and word(x, bank, pc + 1) == t.address
       and byte(x, bank, pc + 3) == t.bank then return true end
    if x.version == "polishedcrystal" and op == 0xFF and t.predef
       and (byte(x, bank, pc + 1) or 0) % 128 == t.predef then return true end
    -- GSC far calls: `ld a, bank / ld hl, addr / rst $08` and callfar's
    -- `ld hl, addr / ld a, bank / rst $08`
    if op == 0x3E and byte(x, bank, pc + 1) == t.bank and byte(x, bank, pc + 2) == 0x21
       and word(x, bank, pc + 3) == t.address and byte(x, bank, pc + 5) == 0xCF then return true end
    if op == 0x21 and word(x, bank, pc + 1) == t.address and byte(x, bank, pc + 3) == 0x3E
       and byte(x, bank, pc + 4) == t.bank and byte(x, bank, pc + 5) == 0xCF then return true end
  end
  return false
end

-- walk from `label` to its first call into `targets`: the `ld c, n` values
-- met on the way (code order) and the `add a, n` ones
local function site(x, label, targets, span, pastRet)
  local s = sym(x, label)
  if not s then return nil end
  local pc, stop = s.address, s.address + (span or 0x60)
  local cs, adds = {}, {}
  while pc < stop do
    local op = byte(x, s.bank, pc)
    if op == nil then return nil end
    if callsAt(x, s.bank, pc, targets) then return cs, adds end
    if op == 0x0E then cs[#cs + 1] = byte(x, s.bank, pc + 1) end
    if op == 0xC6 then adds[#adds + 1] = byte(x, s.bank, pc + 1) end
    -- a plain `ret` ends the routine, unless its call sits in a local
    -- subroutine past one (the poison step's per-mon arm, the gym loop)
    if op == 0xC9 and not pastRet then return nil end
    pc = pc + oplen(x, op)
  end
  return nil
end

local function first(t) return t and t[1] or nil end
local function last(t) return t and t[#t] or nil end

-- port reason -> { { label, pick }, ... } (the first label the ROM has wins)
local SITES = {
  LEVELUP = { { "LevelUpHappinessMod", "penult" }, { "RareCandyEffect", "last" } },
  LEVELUPATHOME = { { "LevelUpHappinessMod", "last2" } },
  VITAMIN = { { "VitaminHappiness", "last" }, { "_VitaminItem", "last" }, { "VitaminEffect", "last" } },
  XITEM = { { "XItemHappiness", "last" }, { "XItemEffect", "last" } },
  GYMBATTLE = { { "InitEnemyTrainer", "last", 0x100, true }, { "InitEnemy", "last", 0x100, true } },
  LEARNMOVE = { { "TeachTMHM", "last", 0x100, true } },
  TUTOR = { { "CheckCanLearnMoveTutorMove", "last", 0x100 } },
  FAINT = { { "PlayerMonFaintHappinessMod", "penult" }, { "UpdateFaintedPlayerMon", "penult", 0x80 } },
  STRONGFOE = { { "PlayerMonFaintHappinessMod", "last2" }, { "UpdateFaintedPlayerMon", "last2", 0x80 } },
  POISONFAINT = { { "DoPoisonStep", "last", 0x100, true } },
  BITTERPOWDER = { { "HealPowderEffect", "last" }, { "HealPowder", "last" } },
  ENERGYPOWDER = { { "EnergypowderEffect", "first" }, { "EnergyPowder", "first" },
    { "HerbelMedicine_HealHP", "penult" } },
  ENERGYROOT = { { "EnergyRootEffect", "first" }, { "EnergyRoot", "first" },
    { "HerbelMedicine_HealHP", "last2" } },
  REVIVALHERB = { { "RevivalHerbEffect", "last" }, { "RevivalHerb", "last" } },
  LOWEREVBERRY = { { "LowerEVBerry", "last" } },
}

local function changeShape(x, ch)
  -- the bands: `ld a, [de] / cp n1 / ld e, 0 / jr c / inc e / cp n2 / jr c / inc e`
  local out
  for i = 0, 0x40 do
    local a = ch.address + i
    if byte(x, ch.bank, a) == 0xFE and byte(x, ch.bank, a + 2) == 0x1E and byte(x, ch.bank, a + 3) == 0x00
       and byte(x, ch.bank, a + 4) == 0x38 and byte(x, ch.bank, a + 6) == 0x1C
       and byte(x, ch.bank, a + 7) == 0xFE and byte(x, ch.bank, a + 9) == 0x38 then
      out = { bands = { byte(x, ch.bank, a + 1), byte(x, ch.bank, a + 8) }, at = a + 12 }
      break
    end
  end
  if not out then return nil end
  local p = out.at
  out.at = nil
  out.base = 0
  if byte(x, ch.bank, p) == 0x0D then out.base = 1 p = p + 1 end
  if not (byte(x, ch.bank, p) == 0x06 and byte(x, ch.bank, p + 1) == 0x00 and byte(x, ch.bank, p + 2) == 0x21) then
    return nil
  end
  out.table = word(x, ch.bank, p + 3)
  out.bank = ch.bank
  -- the loss test and what a gain gets on top
  for i = p + 5, p + 0x40 do
    local b = byte(x, ch.bank, i)
    if b == 0x7E and byte(x, ch.bank, i + 1) == 0xFE and not out.neg then
      out.neg = byte(x, ch.bank, i + 2)               -- `ld a, [hl] / cp n`
    elseif b == 0xCB and byte(x, ch.bank, i + 1) == 0x7E and not out.neg then
      out.neg = 0x80                                  -- `bit 7, [hl]`
    elseif b == 0xE1 and byte(x, ch.bank, i + 1) == 0x78 and byte(x, ch.bank, i + 2) == 0xFE
       and byte(x, ch.bank, i + 4) == 0x7E and byte(x, ch.bank, i + 5) == 0x20
       and byte(x, ch.bank, i + 7) == 0xCB and byte(x, ch.bank, i + 8) == 0x3F
       and byte(x, ch.bank, i + 9) == 0x86 then
      -- Prism: `pop hl / ld a, b / cp effect / ld a, [hl] / jr nz / srl a /
      -- add [hl]` -- the held effect's gain is half again
      out.boost = { effect = byte(x, ch.bank, i + 3) }
    end
  end
  if not out.neg then return nil end
  -- Polished: `call GetExtraHappiness` on the gain
  local ex = sym(x, "GetExtraHappiness")
  if ex then
    local called = false
    for i = p, p + 0x40 do
      if byte(x, ch.bank, i) == 0xCD and word(x, ch.bank, i + 1) == ex.address then called = true break end
    end
    if called then
      local e = {}
      -- `cp $ff / jr nc / ... ld a, [hl] / cp item / jr nz / inc b`
      for i = ex.address, ex.address + 0x30 do
        if byte(x, ex.bank, i) == 0x7E and byte(x, ex.bank, i + 1) == 0xFE and byte(x, ex.bank, i + 3) == 0x20
           and byte(x, ex.bank, i + 5) == 0x04 and not e.item then
          e.item = byte(x, ex.bank, i + 2)
        elseif byte(x, ex.bank, i) == 0x7E and byte(x, ex.bank, i + 1) == 0xE6 and byte(x, ex.bank, i + 3) == 0xFE
           and byte(x, ex.bank, i + 5) == 0x20 and byte(x, ex.bank, i + 7) == 0x04 then
          e.ballMask, e.ball = byte(x, ex.bank, i + 2), byte(x, ex.bank, i + 4)
        end
      end
      if e.item or e.ball then out.extra = e end
    end
  end
  return out
end

-- StepHappiness: GSC's `ld a, [hl] / inc a / and 1 / ld [hl], a / ret nz`,
-- Prism's `xor 1` toggle with a held effect let through on the odd calls,
-- Polished's ChangeHappiness for each mon
local function stepShape(x, targets)
  local s = sym(x, "StepHappiness")
  if not s then return nil end
  local b, a = s.bank, s.address
  if byte(x, b, a) == 0x21 and byte(x, b, a + 3) == 0x7E and byte(x, b, a + 4) == 0x3C
     and byte(x, b, a + 5) == 0xE6 and byte(x, b, a + 6) == 0x01 and byte(x, b, a + 8) == 0xC0 then
    return { mode = "toggle" }
  end
  if byte(x, b, a) == 0x21 and byte(x, b, a + 3) == 0x7E and byte(x, b, a + 4) == 0xEE
     and byte(x, b, a + 5) == 0x01 then
    local out = { mode = "toggle" }
    for i = a, a + 0x40 do
      if byte(x, b, i) == 0xE1 and byte(x, b, i + 1) == 0x78 and byte(x, b, i + 2) == 0xFE
         and byte(x, b, i + 4) == 0x20 then
        out.boostEffect = byte(x, b, i + 3)
        break
      end
    end
    return out
  end
  local cs = site(x, "StepHappiness", targets, 0x20)
  if cs and #cs > 0 then return { mode = "change", reason = cs[#cs] } end
  return nil
end

-- the haircut / grooming specials: `ld hl, data` then (here or after a `jr`)
-- the shared loop's roll
local HAIRCUTS = {
  older = { "OlderHaircutBrother", "Special_OlderHaircutBrother" },
  younger = { "YoungerHaircutBrother", "Special_YoungerHaircutBrother" },
  daisy = { "DaisysGrooming", "Special_DaisyMassage", "Special_DaisysGrooming" },
}
local function haircuts(x)
  local loop = sym(x, "HaircutOrGrooming") or sym(x, "MassageOrHaircut")
  if not loop then return nil end
  local rnd, pct = sym(x, "Random"), sym(x, "RandomPercentage")
  local roll
  for i = loop.address, loop.address + 0x40 do
    if byte(x, loop.bank, i) == 0xCD and byte(x, loop.bank, i + 3) == 0x96 then
      local t = word(x, loop.bank, i + 1)
      if rnd and t == rnd.address then roll = "byte"
      elseif pct and t == pct.address then roll = "percent" end
      break
    end
  end
  if not roll then return nil end
  local out = { roll = roll }
  for key, labels in pairs(HAIRCUTS) do
    for _, l in ipairs(labels) do
      local s = sym(x, l)
      if s and byte(x, s.bank, s.address) == 0x21 then
        local d = word(x, s.bank, s.address + 1)
        local bytes = {}
        -- the loop walks on past a table's end (the $FF row only stops a
        -- roll below 255), so the next bytes are read as it would
        for i = 0, 29 do
          local v = byte(x, s.bank, d + i)
          if v == nil then break end
          bytes[#bytes + 1] = v
        end
        if #bytes >= 3 then out[key] = bytes end
        break
      end
    end
  end
  return (out.older or out.younger or out.daisy) and out or nil
end

function M.read(x)
  local ch = sym(x, "ChangeHappiness")
  if not ch then return nil end
  local shape = changeShape(x, ch)
  if not shape then return nil end
  local targets = { { bank = ch.bank, address = ch.address, predef = predefOf(x, ch) } }
  -- a routine that only forwards to ChangeHappiness (Prism's bitter-message
  -- wrapper) counts as a call to it
  for _, w in ipairs({ "ChangeHappinessAndPrintLooksBitterMessage" }) do
    local s = sym(x, w)
    if s and callsAt(x, s.bank, s.address, targets) then targets[#targets + 1] = { bank = s.bank, address = s.address } end
  end
  local reasons, used = {}, {}
  local strongAdd
  for reason, cands in pairs(SITES) do
    for _, c in ipairs(cands) do
      local cs, adds = site(x, c[1], targets, c[3], c[4])
      if cs then
        local v
        -- penult / last2: the pair `ld c, a / jr cc / ld c, b` before the
        -- call (b only when the test passes); a lone value is not a pair
        if c[2] == "first" then v = first(cs)
        elseif c[2] == "penult" then v = #cs >= 2 and cs[#cs - 1] or nil
        elseif c[2] == "last2" then v = #cs >= 2 and cs[#cs] or nil
        else v = last(cs) end
        if v then
          reasons[reason] = v
          used[#used + 1] = v
          if reason == "STRONGFOE" and adds and #adds > 0 then strongAdd = adds[#adds] end
        end
        break
      end
    end
  end
  local step = stepShape(x, targets)
  if step and step.reason then used[#used + 1] = step.reason end
  local cuts = haircuts(x)
  if cuts then
    for _, key in ipairs({ "older", "younger", "daisy" }) do
      local b = cuts[key]
      if b then for i = 3, #b, 3 do used[#used + 1] = b[i] end end
    end
  end
  -- the rows those reasons reach (a reason is one-based when the routine
  -- has `dec c`)
  local rows = {}
  for _, c in ipairs(used) do
    local idx = (c - shape.base) % 256
    if not rows[idx] then
      local r = {}
      for k = 0, 2 do r[k + 1] = byte(x, shape.bank, shape.table + idx * 3 + k) end
      if r[1] and r[2] and r[3] then rows[idx] = r end
    end
  end
  return {
    bands = shape.bands, base = shape.base, neg = shape.neg,
    boost = shape.boost, extra = shape.extra,
    rows = rows, reasons = reasons, strongAdd = strongAdd,
    step = step, haircuts = cuts,
  }
end

function M.register(T)
  T.readers.happiness122 = M.read
end

return M
