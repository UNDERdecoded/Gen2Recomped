-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BATTLE RULES, read off the cartridge at import (round 111).
--
-- Everything below is located by the ROM's own symbols and, where it is an
-- instruction's operand, checked byte for byte against the code that uses it;
-- a routine that is not laid out the expected way contributes nothing and the
-- runtime keeps Crystal's behaviour.  Only ever reached for version
-- 'polishedcrystal' (Gen2PolishedObjects.extenders / RomExtractorGen2 guards).
--
--   matchupNeutral   _CheckTypeMatchup's `ld a, n / ld [wTypeMatchup], a`:
--                    the hack's TypeMatchups rows are in units of that n
--                    (SE twice it, NVE half), not Crystal's tenths
--   formByte         the trainer / party form byte: extended species bit and
--                    form mask (GetSpeciesAndFormIndexFromHL)
--   ramClasses       TrainerGroups rows whose `dba` points into WRAM: the
--                    party a routine builds there (PickPsychicInverParty
--                    fills wInverGroup from a shuffled pool)
--   battle111        field.polished.battle111: the inverse battle (battle
--                    type, InverseTypeMatchups, wInverseBattleScore and the
--                    score steps BattleCommand_supereffectivetext applies)
--                    and Hidden Power's type rule (GetHiddenPowerType)
local M = {}

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function wordAt(x, bank, address)
  local lo, hi = byteAt(x, bank, address), byteAt(x, bank, address + 1)
  if not (lo and hi) then return nil end
  return lo + hi * 256
end

-- true when the bytes at sym+offset are exactly `want` (nil entries = any)
local function codeIs(x, sym, offset, want)
  if not sym then return false end
  for i, w in ipairs(want) do
    local b = byteAt(x, sym.bank, sym.address + offset + i - 1)
    if b == nil or (w ~= false and b ~= w) then return false end
  end
  return true
end

local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

local function decodeName(x, bytes)
  local Rx = require("src.import.RomExtractorGen2")
  local decode = Rx.NAME_DECODER
  if decode then
    local ok, s = pcall(decode, bytes)
    if ok and type(s) == "string" and s ~= "" then return s end
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes)
  return ok and type(s) == "string" and s or nil
end

-- ---------------------------------------------------------------------------
-- TYPE MATCHUP UNITS.  _CheckTypeMatchup seeds wTypeMatchup with the neutral
-- value (`ld a, $10 / ld [wTypeMatchup], a`), doubles it for a row of twice
-- that and halves it for half; the rows are written in the same unit.  Crystal
-- seeds 10 ("x10") and its rows say 20 / 5 / 0, which is what the port reads.
-- ---------------------------------------------------------------------------
function M.matchupNeutral(x)
  if x._pcMatchupNeutral ~= nil then return x._pcMatchupNeutral or nil end
  x._pcMatchupNeutral = false
  local s, w = x:symbol("_CheckTypeMatchup"), x:symbol("wTypeMatchup")
  if not (s and w) then return nil end
  for i = 0, 0x60 do
    if codeIs(x, s, i, { 0x3E, false, 0xEA, lo(w.address), hi(w.address) }) then
      local n = byteAt(x, s.bank, s.address + i + 1)
      if n and n >= 2 and n % 2 == 0 then x._pcMatchupNeutral = n end
      break
    end
  end
  return x._pcMatchupNeutral or nil
end

-- a TypeMatchups-shaped table (attacker, defender, multiplier; $fe splits the
-- Foresight rows; $ff ends it) at `sym`, multipliers rescaled to tenths
function M.matchups(x, sym, neutral)
  if not (sym and neutral) then return nil end
  local out, address = {}, sym.address
  for _ = 1, 256 do
    local first = byteAt(x, sym.bank, address)
    if first == nil then return nil end
    if first == 0xFF then return #out > 0 and out or nil end
    if first == 0xFE then
      address = address + 1
    else
      local a, d, m = first, byteAt(x, sym.bank, address + 1), byteAt(x, sym.bank, address + 2)
      local attacker, defender = x:gen2TypeName(a), x:gen2TypeName(d or -1)
      if attacker and defender and m then
        out[#out + 1] = { attacker = attacker, defender = defender,
                          multiplier = math.floor(m * 10 / neutral) }
      end
      address = address + 3
    end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- THE FORM BYTE.  GetSpeciesAndFormIndexFromHL masks it with `and $3f`: bit 5
-- is the extended-species bit (species + 256) and the low five bits the form;
-- bit 7 is the gender bit the personality writer reads.  Read off the routine
-- so a build with other masks keeps the old reading.
-- ---------------------------------------------------------------------------
function M.formByte(x)
  if x._pcFormByte ~= nil then return x._pcFormByte or nil end
  x._pcFormByte = false
  local s = x:symbol("GetSpeciesAndFormIndexFromHL.helper")
  if s and codeIs(x, s, 0, { 0x0C, 0x28, false, 0x0D, 0x78, 0xE6, 0x3F }) then
    x._pcFormByte = { ext = 0x20, formMask = 0x1F, female = 0x80 }
  end
  return x._pcFormByte or nil
end

-- species / form of a (species byte, form byte) pair, the cartridge's way
function M.speciesForm(x, species, form)
  local f = M.formByte(x)
  if not f then return species, form end
  local id = species
  if math.floor(form / f.ext) % 2 == 1 then id = species + 256 end
  return id, form % (f.formMask + 1), math.floor(form / f.female) % 2 == 1
end

-- ---------------------------------------------------------------------------
-- ONE TRAINER MON RECORD, in ReadTrainerParty's stream order (see
-- RomExtractorGen2:gen2PolishedTrainerParties): level, species, form, then the
-- fields the type byte switches on.  Answers the slot and the next address.
-- ---------------------------------------------------------------------------
function M.monRecord(x, bank, at, kind, moveOrder)
  local level, species, form = byteAt(x, bank, at), byteAt(x, bank, at + 1), byteAt(x, bank, at + 2)
  if not (level and species and form) then return nil end
  at = at + 3
  local id, f, female = M.speciesForm(x, species, form)
  if id < 1 or level < 1 or level > 100 then return nil end
  local slot = { level = level, species = string.format("SPECIES_%03d", id),
                 form = f ~= 0 and f or nil, pcFemale = female or nil }
  local T = require("src.import.Gen2PolishedStatTables")
  local function bit(n) return math.floor(kind / 2 ^ n) % 2 == 1 end
  if bit(1) then
    local item = byteAt(x, bank, at) or 0
    at = at + 1
    if item > 0 then slot.item = string.format("ITEM_%03d", item) end
  end
  if bit(3) then slot.pcDvs = T.dvSpread(x, byteAt(x, bank, at) or 0) at = at + 1 end
  if bit(4) then slot.pcPersonality = byteAt(x, bank, at) at = at + 1 end
  if bit(5) then
    local nick = {}
    for _ = 1, 16 do
      local b = byteAt(x, bank, at)
      at = at + 1
      if b == nil or b == 0x53 then break end
      nick[#nick + 1] = b
    end
    if #nick > 0 then slot.nickname = decodeName(x, nick) end
  end
  if bit(2) then slot.pcEvs = T.evSpread(x, byteAt(x, bank, at) or 0) at = at + 1 end
  if bit(6) then
    local moves = {}
    for i = 0, 3 do
      local m = byteAt(x, bank, at + i) or 0
      if m > 0 then moves[#moves + 1] = (moveOrder or {})[m] or string.format("MOVE_%03d", m) end
    end
    at = at + 4
    if #moves > 0 then slot.moves = moves end
  end
  return slot, at
end

-- ---------------------------------------------------------------------------
-- PSYCHIC INVER'S PARTY.  PickPsychicInverParty (49:$4000):
--
--   ld hl, wInverIndexes / ld c, POOL / call ShuffleRange    indexes 0..POOL-1
--   ld hl, wInverGroup / ld de, PsychicInverGroup / ld b, HDR / call CopyBytes
--   ld c, PICK                                               then, c = PICK..1:
--     e = wInverIndexes[c];  de = e * 10 + .Pool;  copy STRIDE bytes
--
-- so the battle party is pool[idx[PICK]], pool[idx[PICK-1]], ... pool[idx[1]]
-- behind the group's own length / name / type header.  TrainerGroups' row for
-- the class is a `dba` to wInverGroup -- the hole gen2Trainers skips.
-- ---------------------------------------------------------------------------
local function inverPool(x, moveOrder)
  local s = x:symbol("PickPsychicInverParty")
  local idx, grp, hdr = x:symbol("wInverIndexes"), x:symbol("wInverGroup"), x:symbol("PsychicInverGroup")
  if not (s and idx and grp and hdr) then return nil end
  if not codeIs(x, s, 0, { 0x21, lo(idx.address), hi(idx.address), 0x0E, false, 0xCD }) then return nil end
  if not codeIs(x, s, 8, { 0x21, lo(grp.address), hi(grp.address), 0x11, lo(hdr.address), hi(hdr.address), 0x06, false, 0xCD }) then return nil end
  local pool, headerLen = byteAt(x, s.bank, s.address + 4), byteAt(x, s.bank, s.address + 15)
  if not codeIs(x, s, 0x13, { 0x0E }) then return nil end
  local pick = byteAt(x, s.bank, s.address + 0x14)
  -- e * 10: `ld h,d / ld l,e / add hl,hl x3 / add hl,de x2 / ld de, .Pool`
  local mul
  for i = 0x15, 0x30 do
    if codeIs(x, s, i, { 0x62, 0x6B, 0x29, 0x29, 0x29, 0x19, 0x19, 0x11 }) then mul = i break end
  end
  if not (mul and pool and pick and headerLen) then return nil end
  local base = wordAt(x, s.bank, s.address + mul + 8)
  if not codeIs(x, s, mul + 14, { 0x06 }) then return nil end
  local stride = byteAt(x, s.bank, s.address + mul + 15)
  if not (base and stride == 10 and pick >= 1 and pick <= 6 and pool >= pick and pool <= 16) then return nil end
  -- the header: length byte, name, $53, type byte
  local at, nameBytes = hdr.address + 1, {}
  while at < hdr.address + headerLen do
    local b = byteAt(x, hdr.bank, at)
    at = at + 1
    if b == nil then return nil end
    if b == 0x53 or b == 0x50 then break end
    nameBytes[#nameBytes + 1] = b
  end
  local kind = byteAt(x, hdr.bank, at)
  if not kind or at + 1 ~= hdr.address + headerLen then return nil end
  local slots = {}
  for i = 0, pool - 1 do
    local slot, nextAt = M.monRecord(x, s.bank, base + i * stride, kind, moveOrder)
    if not slot or nextAt ~= base + (i + 1) * stride then return nil end
    slots[#slots + 1] = slot
  end
  return { pool = slots, pick = pick, wram = grp.address,
           name = decodeName(x, nameBytes) or "" }
end

local function sanitize(text)
  local label = tostring(text or ""):upper():gsub("[^%u%d]+", "_")
  return (label:gsub("^_+", ""):gsub("_+$", ""))
end

-- called by gen2Trainers once the ROM groups are read: adds the classes whose
-- party a routine assembles in WRAM (only Psychic Inver on this build)
function M.ramClasses(x, byClass, byGroup, classNames)
  local tg = x:symbol("TrainerGroups")
  local moveOrder = (x:constants() or {}).moveOrder or {}
  local inver = inverPool(x, moveOrder)
  if not (tg and inver) then return end
  for i = 0, 255 do
    local at = tg.address + i * 3
    local p = wordAt(x, tg.bank, at + 1)
    if p == nil then return end
    if p == inver.wram then
      local group = i + 1
      if byGroup[group] then return end
      local className = classNames and classNames[group]
      local id = "OPP_" .. (sanitize(className) ~= "" and sanitize(className) or string.format("GROUP_%02d", group))
      -- a taken label gets the party's own name, as gen2Trainers does
      if byClass[id] then
        local alt = sanitize(inver.name)
        id = id .. "_" .. (alt ~= "" and alt or tostring(group))
      end
      if byClass[id] then id = id .. "_" .. tostring(group) end
      local first = {}
      for k = 1, inver.pick do first[k] = inver.pool[k] end
      byClass[id] = {
        id = id, index = group, name = className or id,
        source = "ROM:PickPsychicInverParty",
        baseMoney = x:gen2TrainerBaseMoney(group),
        -- parties[1] is the WRAM group; the special rebuilds it every time
        parties = { first },
        partyNames = { inver.name },
        ramParty = { pool = inver.pool, pick = inver.pick },
      }
      byGroup[group] = id
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- field.polished.battle111
-- ---------------------------------------------------------------------------
local function inverse(x)
  local s = x:symbol("_CheckTypeMatchup")
  local inv, normal, bt = x:symbol("InverseTypeMatchups"), x:symbol("TypeMatchups"), x:symbol("wBattleType")
  if not (s and inv and normal and bt) then return nil end
  -- ld hl, InverseTypeMatchups / ld a, [wBattleType] / cp n / jr z / ld hl, TypeMatchups
  local battleType
  for i = 0, 0x60 do
    if codeIs(x, s, i, { 0x21, lo(inv.address), hi(inv.address), 0xFA, lo(bt.address), hi(bt.address), 0xFE, false, 0x28, 0x03, 0x21, lo(normal.address), hi(normal.address) }) then
      battleType = byteAt(x, s.bank, s.address + i + 7)
      break
    end
  end
  local neutral = M.matchupNeutral(x)
  local rows = battleType and M.matchups(x, inv, neutral)
  if not rows then return nil end
  local out = { battleType = battleType, matchups = rows }
  -- BattleCommand_supereffectivetext.continue:
  --   ld a, [wTypeModifier] / cp NEUTRAL / ret z / push af / ld hl, wInverseBattleScore
  --   jr nc, .super_effective / dec [hl] / dec [hl] ...
  -- .super_effective: inc [hl] / bit 7, [hl] / jr z / dec [hl]
  local c, score = x:symbol("BattleCommand_supereffectivetext.continue"), x:symbol("wInverseBattleScore")
  local se = x:symbol("BattleCommand_supereffectivetext.super_effective")
  local tm = x:symbol("wTypeModifier")
  if c and score and se and tm
     and codeIs(x, c, 0, { 0xFA, lo(tm.address), hi(tm.address), 0xFE, neutral, 0xC8, 0xF5,
                           0x21, lo(score.address), hi(score.address), 0x30, false, 0x35, 0x35 })
     and codeIs(x, se, 0, { 0x34, 0xCB, 0x7E, 0x28, 0x01, 0x35 }) then
    out.score = { address = score.address, nve = -2, se = 1 }
  end
  return out
end

-- GetHiddenPowerType (3E:$4383): bit k of the index is the low bit of DV k in
-- wBattleMonDVs nibble order (HP, Atk, Def, Spe, SAt, SDf); `cp ALL / ld e,
-- SPECIAL / jr z` names the all-odd type, otherwise (index >> SHIFT) + 1.
local function hiddenPower(x)
  local s = x:symbol("GetHiddenPowerType")
  if not s then return nil end
  if not codeIs(x, s, 0, { 0xD5, 0x01, 0x03, 0x00, 0x11, 0x01, 0x00, 0x2A, 0xCB, 0x37, 0xE6, 0x11, 0xCB, 0x3F }) then return nil end
  for i = 0x10, 0x30 do
    if codeIs(x, s, i, { 0x78, 0xFE, false, 0x1E, false, 0x28, 0x06, 0xCB, 0x3F, 0xCB, 0x3F, 0x3C, 0x5F }) then
      local all, special = byteAt(x, s.bank, s.address + i + 2), byteAt(x, s.bank, s.address + i + 4)
      local typeName = x:gen2TypeName(special)
      if not typeName then return nil end
      local types = {}
      for n = 0, 15 do types[n] = x:gen2TypeName(n + 1) end
      return { allOdd = all, allOddType = typeName, types = types }
    end
  end
  return nil
end

-- BattleCommand_stab (round 112): the hack folds STAB and the weather into
-- the type matchup byte and multiplies the damage by it ONCE, then divides by
-- the neutral value -- not Crystal's per-row floor.  Read off the code:
--   .no_adaptability: ld b, a / srl b / add a, b / ld [wTypeMatchup], a
--   ...Multiply... ld a, n / ldh [hDivisor], a / ld b, 4 / farcall Divide
--   DoWeatherModifiers .boost (+half) / .reduce (srl) on wTypeMatchup
local function damage(x)
  local na, w = x:symbol("BattleCommand_stab.no_adaptability"), x:symbol("wTypeMatchup")
  local done = x:symbol("BattleCommand_stab.stab_done")
  local boost, reduce = x:symbol("DoWeatherModifiers.boost"), x:symbol("DoWeatherModifiers.reduce")
  if not (na and w and done and boost and reduce) then return nil end
  if not codeIs(x, na, 0, { 0x47, 0xCB, 0x38, 0x80, 0xEA, lo(w.address), hi(w.address) }) then return nil end
  if not codeIs(x, boost, 0, { 0xFA, lo(w.address), hi(w.address), 0x47, 0xCB, 0x38, 0x80, 0xEA, lo(w.address), hi(w.address) }) then return nil end
  if not codeIs(x, reduce, 0, { 0xFA, lo(w.address), hi(w.address), 0xCB, 0x3F, 0xEA, lo(w.address), hi(w.address) }) then return nil end
  for i = 0, 0x50 do
    if codeIs(x, done, i, { 0x3E, false, 0xE0, false, 0x06, 0x04, 0xD7 }) then
      local n = byteAt(x, done.bank, done.address + i + 1)
      if n == M.matchupNeutral(x) then return { neutral = n } end
      return nil
    end
  end
  return nil
end

function M.extend(x)
  local out = {}
  local ok, v = pcall(inverse, x)
  if ok and v then out.inverse = v end
  ok, v = pcall(hiddenPower, x)
  if ok and v then out.hiddenPower = v end
  ok, v = pcall(damage, x)
  if ok and v then out.damage112 = v end
  return next(out) and out or nil
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "battle111", M.extend(x)
  end
end

return M
