-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMARY'S DATA AT IMPORT (round 15, cacheVersion 14). No love.* here.
--
-- Read from the disc (FORMATS.md "The species table", "Types, abilities,
-- natures"):
--   * the species table (common_rel, ColosseumParty.findSpecies: 0x11C-byte
--     rows, the name id column at +0x18 of the row): +0x00 u8 the growth
--     rate (0 medium fast, 1 erratic, 2 fluctuating, 3 medium slow, 4 fast,
--     5 slow), +0x07 u8 base experience, +0x30 / +0x31 u8 the two types,
--     +0x32 / +0x33 u8 the two abilities (checked on five species)
--   * the type table (start.dol 0x8035B500: 0x2C-byte rows by type; +0x04
--     u32 the type's name id)
--   * the ability table (start.dol 0x8035F5E4: 0x0C-byte rows by ability;
--     +0x00 u32 the name id, +0x04 u32 the description id)
--   * the nature table (common_rel behind the DOL global 0x80478E64, 0x28-
--     byte rows by nature; +0x14 u32 the name id)
-- Written: colosseum_summary.lua = { species = { [i] = { g, x, t = {t1, t2},
-- a = {a1, a2} } }, types = { [t] = id }, abilities = { [a] = id },
-- abilityDesc = { [a] = id }, natures = { [n] = id } } (ids into the common text).

local MusyX = require("src.colosseum.MusyX")

local I = {}

I.PATH = "data/generated/colosseum_summary.lua"
I.TYPE_TABLE, I.TYPE_ROW, I.TYPE_NAME, I.TYPES = 0x8035B500, 0x2C, 0x04, 18
I.ABILITY_TABLE, I.ABILITY_ROW, I.ABILITIES = 0x8035F5E4, 0x0C, 78
I.NATURE_SLOT, I.NATURE_ROW, I.NATURE_NAME, I.NATURES = 0x80478E64, 0x28, 0x14, 25
I.NAME_AT = 0x18 -- the species row's name column

local u32 = MusyX.u32
local byte = string.byte

local function nameOk(v) return v and v > 0 and v < 0x10000 end

-- pure parts (tests feed invented bytes)
function I.speciesExtras(rel, first, stride, count)
  local out, n = {}, 0
  for idx = 1, count do
    local row = first + (idx - 1) * stride - I.NAME_AT
    if row < 0 or row + 0x34 > #rel then break end
    local g, x = byte(rel, row + 1), byte(rel, row + 8)
    local t1, t2, a1, a2 = byte(rel, row + 0x31, row + 0x34)
    if t1 and t1 < 18 and t2 < 18 then
      out[idx] = { g = g, x = x, t = { t1, t2 }, a = { a1, a2 } }
      n = n + 1
    end
  end
  return out, n
end

function I.dolTable(dol, secs, addr, row, at, count)
  local UL = require("src.colosseum.UiLayout")
  local out = {}
  for k = 0, count - 1 do
    local o = UL.offsetOf(secs, addr + k * row + at)
    local v = o and u32(dol, o)
    if nameOk(v) then out[k] = v end
  end
  return out
end

function I.build(dol, rel)
  local doc = { version = 1, species = {}, types = {}, abilities = {}, natures = {}, counts = {} }
  if type(rel) == "string" then
    local P = require("src.colosseum.ColosseumParty")
    local _, info = P.findSpecies(rel)
    if info then
      local sp, n = I.speciesExtras(rel, info.first, info.stride, P.MAX_SPECIES or info.run)
      doc.species, doc.counts.species = sp, n
    end
    local Rel = require("src.colosseum.RelModule")
    local m = Rel.parse(rel)
    local off = m and Rel.prologTables(m)[I.NATURE_SLOT]
    if off then
      for k = 0, I.NATURES - 1 do
        local v = u32(m.raw, off + k * I.NATURE_ROW + I.NATURE_NAME)
        if nameOk(v) then doc.natures[k] = v end
      end
    end
  end
  if type(dol) == "string" then
    local UL = require("src.colosseum.UiLayout")
    local secs = UL.sections(dol)
    doc.types = I.dolTable(dol, secs, I.TYPE_TABLE, I.TYPE_ROW, I.TYPE_NAME, I.TYPES)
    doc.abilities = I.dolTable(dol, secs, I.ABILITY_TABLE, I.ABILITY_ROW, 0, I.ABILITIES)
    doc.abilityDesc = I.dolTable(dol, secs, I.ABILITY_TABLE, I.ABILITY_ROW, 4, I.ABILITIES)
  end
  return doc
end

function I.write(imp, dol, rel)
  local doc = I.build(dol, rel)
  imp:_write(I.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.summarySpecies = doc.counts.species or 0 end
  return doc
end

-- ---- run-time helpers (pure) ---------------------------------------------------------
-- Gen 3 experience for a level by growth rate (the game's rules)
function I.expFor(g, n)
  if n <= 1 then return 0 end
  local n3 = n * n * n
  if g == 0 then return n3
  elseif g == 1 then -- erratic
    if n <= 50 then return math.floor(n3 * (100 - n) / 50)
    elseif n <= 68 then return math.floor(n3 * (150 - n) / 100)
    elseif n <= 98 then return math.floor(n3 * math.floor((1911 - 10 * n) / 3) / 500)
    else return math.floor(n3 * (160 - n) / 100) end
  elseif g == 2 then -- fluctuating
    if n <= 15 then return math.floor(n3 * (math.floor((n + 1) / 3) + 24) / 50)
    elseif n <= 36 then return math.floor(n3 * (n + 14) / 50)
    else return math.floor(n3 * (math.floor(n / 2) + 32) / 50) end
  elseif g == 3 then return math.floor(6 * n3 / 5 - 15 * n * n + 100 * n - 140)
  elseif g == 4 then return math.floor(4 * n3 / 5)
  elseif g == 5 then return math.floor(5 * n3 / 4) end
  return n3
end

return I
