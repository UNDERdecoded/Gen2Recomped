-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S FORMS, read off the cartridge at import (round 112).
--
-- The hack keys every per-form table by an index GetSpeciesAndFormIndexFromHL
-- (00:$32B2) computes from the (species, form byte) pair:
--
--   * a species whose pair is not listed answers `species - 1`;
--   * a listed pair answers `NUM_SPECIES + position` (`ld de, NUM_SPECIES /
--     add hl, de` in .final), position counted from the table it was asked
--     to search.
--
-- Two tables are searched.  VariantSpeciesAndFormTable lists the forms with
-- their own base data, learnset/evolutions and palette (GetBaseData,
-- GetEvosAttacksPointer, _GetMonPalettePointer all go through
-- GetSpeciesAndFormIndex).  CosmeticSpeciesAndFormTable lists the forms that
-- only change the pictures, and it has no terminator of its own: it runs on
-- into the variant table, so a variant's PICTURE index is NUM_SPECIES + the
-- number of cosmetic rows + its variant position (GetPicSize, _PrepareFrontpic
-- go through GetCosmeticSpeciesAndFormIndex).  Both tables, the pointer tables
-- and every number below are read from the player's ROM.
--
-- Each species record gets `forms[form]`:
--   cosmetic form   { form, cosmetic = true, spriteFront, spriteBack }
--   variant form    { form, variant = true, spriteFront, spriteBack, baseStats,
--                     types, type1, type2, catchRate, baseExp, growthRate,
--                     genderRatio, eggCycles, eggGroups, tmhm, learnset,
--                     level1Moves, evolutions, palette, shinyPalette }
-- and a species RandomWildSpeciesForms names gets `wildForm` (the rule
-- GenerateWildForm applies to a wild mon whose form byte is still 0).
-- Unown keeps its letter records exactly as before.  Only ever reached for
-- version 'polishedcrystal'.
local M = {}

local PIC_ENTRY = 7         -- _PrepareFrontpic: hl = index * 7 (bank, front, back, ...)
local BACK_TILES = 6

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function wordAt(x, bank, address)
  local lo, hi = byteAt(x, bank, address), byteAt(x, bank, address + 1)
  if not (lo and hi) then return nil end
  return lo + hi * 256
end

local function codeIs(x, bank, address, want)
  for i, w in ipairs(want) do
    local b = byteAt(x, bank, address + i - 1)
    if b == nil or (w ~= false and b ~= w) then return false end
  end
  return true
end

function M.active(x)
  return x and x.version == "polishedcrystal" and x.rom
    and x:symbol("VariantSpeciesAndFormTable")
    and x:symbol("CosmeticSpeciesAndFormTable")
    and require("src.import.Gen2PolishedBattle").formByte(x) ~= nil
end

-- NUM_SPECIES as GetSpeciesAndFormIndexFromHL.final adds it
-- (`add hl, de / srl h / rr l / ld de, n`)
function M.firstIndex(x)
  local s = x:symbol("GetSpeciesAndFormIndexFromHL.final")
  if s and codeIs(x, s.bank, s.address, { 0x19, 0xCB, 0x3C, 0xCB, 0x1D, 0x11 }) then
    return wordAt(x, s.bank, s.address + 6)
  end
  return nil
end

-- every (species, form byte) row from the cosmetic table's start to the
-- shared terminator; `variantAt` is the first variant row's position
function M.tables(x)
  if x._pcFormTables ~= nil then return x._pcFormTables or nil end
  x._pcFormTables = false
  local cos, var = x:symbol("CosmeticSpeciesAndFormTable"), x:symbol("VariantSpeciesAndFormTable")
  if not (cos and var) or cos.bank ~= var.bank or var.address < cos.address
     or (var.address - cos.address) % 2 ~= 0 then return nil end
  local rows, address = {}, cos.address
  for _ = 1, 512 do
    local species = byteAt(x, cos.bank, address)
    if species == nil then return nil end
    if species == 0 then break end
    local formByte = byteAt(x, cos.bank, address + 1)
    local id, form = require("src.import.Gen2PolishedBattle").speciesForm(x, species, formByte)
    rows[#rows + 1] = { species = id, form = form, position = #rows }
    address = address + 2
  end
  local first = M.firstIndex(x)
  if not first or #rows == 0 then return nil end
  x._pcFormTables = { rows = rows, variantAt = (var.address - cos.address) / 2, first = first }
  return x._pcFormTables
end

-- one LZ pic at bank:address -> a matted PNG under assets/generated
local function writePic(x, bank, address, side, relPath)
  if not (bank and address and side) then return nil end
  local pixels = x:gen2LzAt(bank, address)
  if type(pixels) ~= "table" or math.floor(#pixels / 16) < side * side then return nil end
  local reordered = {}
  for ty = 0, side - 1 do
    for tx = 0, side - 1 do
      local src = (tx * side + ty) * 16 + 1
      local dst = (ty * side + tx) * 16 + 1
      for b = 0, 15 do reordered[dst + b] = pixels[src + b] end
    end
  end
  local ImageWriter = require("src.import.ImageWriter")
  local ok = pcall(function()
    x:saveImage(ImageWriter.matteColor0(ImageWriter.decode2bpp(reordered, side * 8, side * 8)), relPath)
  end)
  return ok and ("assets/generated/" .. relPath) or nil
end

-- the front / back pic of picture index `index` (0-based) from PokemonPicPointers
local function pics(x, index, cleanName, form)
  local ptr = x:symbol("PokemonPicPointers")
  if not ptr then return nil end
  local at = ptr.address + index * PIC_ENTRY
  local bank = byteAt(x, ptr.bank, at)
  local front, back = wordAt(x, ptr.bank, at + 1), wordAt(x, ptr.bank, at + 3)
  local side = x:gen2MonPicSize(index + 1)
  local base = string.format("%s_f%d", cleanName, form)
  return writePic(x, bank, front, side, "battle/front/" .. base .. ".png"),
         writePic(x, bank, back, BACK_TILES, "battle/back/" .. base .. ".png")
end

-- a BaseData record at `index` (0-based), read with the import's own layout
local function baseRecord(x, index, machines)
  local baseSym = x:symbol("BaseData")
  if not baseSym then return nil end
  local ENTRY = x:layout("baseDataEntry", 32)
  local ok, e = pcall(function() return x.rom:bytes(baseSym.bank, baseSym.address + index * ENTRY, ENTRY) end)
  if not ok or type(e) ~= "table" or #e < ENTRY then return nil end
  local statsAt, typesAt = x:layout("baseStatsAt", 2), x:layout("baseTypesAt", 8)
  local rates = require("src.import.RomExtractorGen2").GEN2_GROWTH_RATES or {}
  local rec = {
    baseStats = { hp = e[statsAt], attack = e[statsAt + 1], defense = e[statsAt + 2],
                  speed = e[statsAt + 3], special = e[statsAt + 4], spatk = e[statsAt + 4],
                  spdef = e[statsAt + 5] },
    catchRate = e[x:layout("baseCatchAt", 10)], baseExp = e[x:layout("baseExpAt", 11)],
    growthRate = rates[e[x:layout("baseGrowthAt", 20)]],
  }
  local t1 = x:gen2TypeName(e[typesAt]) or "NORMAL"
  local t2 = x:gen2TypeName(e[typesAt + 1]) or t1
  rec.type1, rec.type2 = t1, t2
  rec.types = t2 ~= t1 and { t1, t2 } or { t1 }
  if x:layout("baseGenderPacked", 0) ~= 0 then
    local packed = e[x:layout("baseGenderAt", 13)] or 0
    local h = math.floor(packed / 16)
    rec.genderRatio = (h == 15 and 255) or (h == 0 and 0) or (h == 8 and 254) or (h * 32 - 1)
    rec.eggCycles = (packed % 16 + 1) * 5
  end
  local names = require("src.import.RomExtractorGen2").GEN2_EGG_GROUPS or {}
  local groups = e[x:layout("baseEggGroupsAt", 24)] or 0
  local g1, g2 = names[math.floor(groups / 16)], names[groups % 16]
  if g1 then rec.eggGroups = { g1 }; if g2 and g2 ~= g1 then rec.eggGroups[2] = g2 end end
  local tmhm, at, count = {}, x:layout("baseTmhmAt", 25), x:layout("baseTmhmBytes", 8)
  for byteIndex = 0, count - 1 do
    local value = e[at + byteIndex] or 0
    for bit = 0, 7 do
      if math.floor(value / 2 ^ bit) % 2 == 1 then
        local slot = machines[byteIndex * 8 + bit + 1]
        if slot then tmhm[#tmhm + 1] = slot.move end
      end
    end
  end
  rec.tmhm = tmhm
  return rec
end

-- ---------------------------------------------------------------------------
-- RandomWildSpeciesForms (0F:$66E7): `dp species / dw routine` rows ending in
-- a 0 species and the default routine.  The routines are read, not assumed:
--   ld a, n / (fall into | jr | call) RandomForm   -> BattleRandomRange(n) + 1
--   ... RandomForm / call CheckUnownLetter         -> Unown's unlocked letters
--   ld a, n / call BattleRandomRange / and a / ld a, m / ret z / dec a
--                                                  -> m one time in n, else m-1
-- A routine of any other shape is skipped (the mon keeps its plain form).
-- ---------------------------------------------------------------------------
function M.wildRules(x)
  local t, rr = x:symbol("RandomWildSpeciesForms"), x:symbol("BattleRandomRange")
  if not (t and rr) then return {} end
  local bank = t.bank
  local function rangeAt(a)       -- RandomForm: call BattleRandomRange / inc a / ret
    return codeIs(x, bank, a, { 0xCD, rr.address % 256, math.floor(rr.address / 256), 0x3C, 0xC9 })
  end
  local function decode(p)
    if byteAt(x, bank, p) ~= 0x3E then return nil end
    local n = byteAt(x, bank, p + 1)
    local op = byteAt(x, bank, p + 2)
    if rangeAt(p + 2) then return { kind = "range", count = n } end
    if op == 0x18 then
      local d = byteAt(x, bank, p + 3)
      local target = p + 4 + (d >= 128 and d - 256 or d)
      if rangeAt(target) then return { kind = "range", count = n } end
    elseif op == 0xCD then
      local target = wordAt(x, bank, p + 3)
      if target == rr.address and codeIs(x, bank, p + 5, { 0xA7, 0x3E, false, 0xC8, 0x3D, 0xC9 }) then
        return { kind = "oneIn", count = n, form = byteAt(x, bank, p + 7) }
      end
      if target and rangeAt(target) and byteAt(x, bank, p + 5) == 0xCD then
        return { kind = "unown", count = n }
      end
    end
    return nil
  end
  local out, address = {}, t.address
  for _ = 1, 64 do
    local species = byteAt(x, bank, address)
    if species == nil or species == 0 then break end
    local formByte = byteAt(x, bank, address + 1)
    local routine = wordAt(x, bank, address + 2)
    local id = require("src.import.Gen2PolishedBattle").speciesForm(x, species, formByte)
    local rule = routine and decode(routine)
    if rule then out[#out + 1] = { species = id, rule = rule } end
    address = address + 4
  end
  return out
end

-- adds `forms` / `wildForm` to the species records in `out` (extractPokemon)
function M.attach(x, out)
  if not M.active(x) then return end
  local T = M.tables(x)
  if not T then return end
  local order = x:constants().speciesOrder or {}
  local machines = x:gen2Machines()
  local variants = #T.rows - T.variantAt
  local learn = x:gen2Learnsets(T.first + variants)
  local nForms, nVariants = 0, 0
  for _, row in ipairs(T.rows) do
    local id = order[row.species]
    local def = id and out[id]
    local isVariant = row.position >= T.variantAt
    -- Unown's letter pics are the importer's own (unown_<letter>)
    if def and row.form > 0 and not (def.forms and def.forms[1] and def.forms[1].letter) then
      local clean = (def.name or id):lower():gsub("[^%a%d]", "")
      if clean == "" then clean = id:lower() end
      local front, back = pics(x, T.first + row.position, clean, row.form)
      local rec = { form = row.form, spriteFront = front or def.spriteFront, spriteBack = back or def.spriteBack }
      if isVariant then
        local index = T.first + row.position - T.variantAt
        local base = baseRecord(x, index, machines)
        if base then
          for k, v in pairs(base) do rec[k] = v end
          local l = learn[index + 1] or {}
          rec.learnset = l.learnset or {}
          rec.level1Moves = (l.level1Moves and #l.level1Moves > 0) and l.level1Moves or def.level1Moves
          rec.evolutions = l.evolutions or {}
          rec.genderRatio = rec.genderRatio or def.genderRatio
          rec.eggCycles = rec.eggCycles or def.eggCycles
          rec.growthRate = rec.growthRate or def.growthRate
          rec.palette = string.format("MON_%s_F%d", id, row.form)
          rec.shinyPalette = rec.palette .. "_SHINY"
          rec.paletteIndex = index + 1
          rec.variant = true
          nVariants = nVariants + 1
        end
      else
        rec.cosmetic = true
      end
      def.forms = def.forms or {}
      if not def.forms[row.form] then def.forms[row.form] = rec; nForms = nForms + 1 end
    end
  end
  for _, w in ipairs(M.wildRules(x)) do
    local id = order[w.species]
    if id and out[id] then out[id].wildForm = w.rule end
  end
  local Logger = require("src.core.Logger")
  Logger.info("Polished forms: %d form records (%d with their own base data)", nForms, nVariants)
end

-- THE FORMS' PARTY ICONS (round 113).  LoadOverworldMonIcon (23:$6260) runs
-- GetCosmeticSpeciesAndFormIndex and reads MiniIconPointers + index * 7
-- (`db bank / dw Mini, MiniMask, Icon` -- the seven `add hl, bc`), so a form
-- row's icon is the entry at its picture index.  `write(bank, address,
-- colors, relPath)` saves one (RomExtractorGen2:extractIcons' own writer);
-- a variant wears its own palette, a cosmetic form the species'.
function M.icons(x, bySpecies, monPalettes, rgb5, write)
  if not M.active(x) then return 0 end
  local T = M.tables(x)
  local ptr = x:symbol("MiniIconPointers")
  local load = x:symbol("LoadOverworldMonIcon")
  if not (T and ptr and load) then return 0 end
  -- `ld hl, MiniIconPointers` then seven `add hl, bc`
  local adds = 0
  for i = 0, 20 do if byteAt(x, load.bank, load.address + i) == 0x09 then adds = adds + 1 end end
  if adds ~= 7 then return 0 end
  local list = x:constants().speciesOrder or {}
  local pals = x:symbol("PokemonPalettes")
  local n = 0
  for _, row in ipairs(T.rows) do
    local id = list[row.species]
    local rec = id and bySpecies[id]
    if rec and row.form > 0 then
      local at = ptr.address + (T.first + row.position) * 7
      local bank, icon = byteAt(x, ptr.bank, at), wordAt(x, ptr.bank, at + 5)
      local colors = monPalettes[id]
      if row.position >= T.variantAt and pals then
        local base = pals.address + (T.first + row.position - T.variantAt + 1) * 8
        local w1, w2 = wordAt(x, pals.bank, base), wordAt(x, pals.bank, base + 2)
        if w1 and w2 then colors = { { 255, 255, 255 }, rgb5(w1), rgb5(w2), { 0, 0, 0 } } end
      end
      if bank and icon and colors then
        local rel = "icons/" .. id:lower() .. "_f" .. row.form .. ".png"
        if write(bank, icon, colors, rel) then
          rec.forms = rec.forms or {}
          rec.forms[row.form] = { image = "assets/generated/" .. rel }
          n = n + 1
        end
      end
    end
  end
  return n
end

-- the variant palettes (PokemonPalettes + (index + 1) * 8, as
-- _GetMonPalettePointer computes it) under the names attach() stamped
function M.palettes(x, palettes, order, rgb5)
  if not M.active(x) then return end
  local T = M.tables(x)
  local sym = x:symbol("PokemonPalettes")
  if not (T and sym) then return end
  local list = x:constants().speciesOrder or {}
  local white, black = { 255, 255, 255 }, { 0, 0, 0 }
  for _, row in ipairs(T.rows) do
    local id = list[row.species]
    if id and row.position >= T.variantAt and row.form > 0 then
      local index = T.first + row.position - T.variantAt
      local base = sym.address + (index + 1) * 8
      local name = string.format("MON_%s_F%d", id, row.form)
      local w = {}
      for i = 0, 3 do w[i] = wordAt(x, sym.bank, base + i * 2) end
      if w[0] and w[1] and w[2] and w[3] then
        palettes[name] = { white, rgb5(w[0]), rgb5(w[1]), black }
        palettes[name .. "_SHINY"] = { white, rgb5(w[2]), rgb5(w[3]), black }
        order[#order + 1] = name
        order[#order + 1] = name .. "_SHINY"
      end
    end
  end
end

return M
