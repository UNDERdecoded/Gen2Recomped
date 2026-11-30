-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S WILD LEVELS, HEADBUTT / ROCK SMASH AND FISHING TABLES,
-- read off the player's ROM (field.polished.wild113).  Only ever runs for
-- version 'polishedcrystal' (Gen2PolishedObjects.extenders and the
-- RomExtractorGen2 guard around M.patchField).
--
--   levels   AdjustLevelForBadges (0C:$46cf) and SetBadgeBaseLevel's
--            BadgeBaseLevels row: a level byte of `min` and up is an offset
--            (byte - `offset`) from the base the badge count picks, clamped
--            -- 8-bit arithmetic -- into [floor, ceil].  Every wild grass /
--            water slot, tree / rock row, grotto and trainer level goes
--            through it; a post-game slot of $B0 is "badge base - 2", not
--            level 176.
--   water    _ChooseWildEncounter's surf bump: `call Random / cp n / jr c`
--            four times, +1 level per threshold passed (on water only)
--   trees    TreeMons sets: rows are `db chance, species, form, level`
--            (four bytes, the form byte as GetSpeciesAndFormIndex reads it);
--            Crystal's three-byte reading shifted every row by one
--   fish     FishGroups rows are `db bite, item; dw old, good, super` (eight
--            bytes) and a rod row `db chance, species, form, level`; species
--            0 is Fish.TimeEncounter's day/night pick; FishMonMaps maps a map
--            to its group (GetFishingGroup), FishItems the hooked item per rod
local M = {}

local function bytes(x, bank, address, n)
  local ok, list = pcall(function() return x.rom:bytes(bank, address, n) end)
  return ok and list or nil
end

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function match(list, at, pattern)
  for i, want in ipairs(pattern) do
    if want ~= false and list[at + i - 1] ~= want then return false end
  end
  return true
end

-- AdjustLevelForBadges:
--   cp MIN / ret c / sub OFFSET / ld b, a / ld a, [wBadgeBaseLevel] / add b
--   cp FLOOR / jr c, .underflow / cp CAP / ret c / cp WRAP / ld a, CEIL / ret c
--   .underflow: ld a, FLOOR / ret
local function levels(x)
  local s = x:symbol("AdjustLevelForBadges")
  local base = x:symbol("BadgeBaseLevels")
  if not (s and base and base.bank == s.bank) then return nil end
  local b = bytes(x, s.bank, s.address, 25)
  if not b then return nil end
  if not match(b, 1, { 0xFE, false, 0xD8, 0xD6, false, 0x47, 0xFA, false, false, 0x80,
                       0xFE, false, 0x38, false, 0xFE, false, 0xD8, 0xFE, false, 0x3E, false, 0xD8,
                       0x3E, false, 0xC9 }) then
    return nil
  end
  local n = s.address - base.address
  if n < 2 or n > 64 then return nil end
  local row = bytes(x, base.bank, base.address, n)
  -- SetBadgeBaseLevel: `ld hl, wBadges / ld b, N / call CountSetBits` -- N
  -- badge bytes, so 8 * N + 1 rows; anything past that is not the table
  local set = x:symbol("SetBadgeBaseLevel")
  local sb = set and bytes(x, set.bank, set.address, 5)
  if sb and sb[4] == 0x06 then
    local rows = sb[5] * 8 + 1
    if rows <= #row then
      local cut = {}
      for i = 1, rows do cut[i] = row[i] end
      row = cut
    end
  end
  return { min = b[2], offset = b[5], floorCmp = b[12], cap = b[16], wrap = b[19],
           ceil = b[21], floor = b[24], base = row }
end

-- _ChooseWildEncounter: after `call CheckOnWater / pop bc / jr nz, .ok`,
-- `call Random` then `cp n / jr c, .ok / inc b` per threshold
local function water(x)
  local s = x:symbol("_ChooseWildEncounter.prob_bracket_loop")
  local ok = x:symbol("_ChooseWildEncounter.ok")
  if not (s and ok and ok.bank == s.bank and ok.address > s.address) then return nil end
  local n = ok.address - s.address
  if n > 96 then return nil end
  local b = bytes(x, s.bank, s.address, n)
  if not b then return nil end
  local out = {}
  for i = 1, n - 2 do
    if b[i] == 0xFE and b[i + 2] == 0x38 then out[#out + 1] = b[i + 1] end
  end
  return #out > 0 and out or nil
end

-- one `db chance, species, form, level` row
local function row4(x, bank, at)
  local r = bytes(x, bank, at, 4)
  if not r then return nil end
  local id, form = require("src.import.Gen2PolishedBattle").speciesForm(x, r[2], r[3])
  return { chance = r[1], species = string.format("SPECIES_%03d", id),
           form = (form and form ~= 0) and form or nil, level = r[4] }
end

-- a tree table: rows until a chance of $FF
local function treeTable(x, bank, at)
  local rows = {}
  for _ = 1, 16 do
    local chance = byteAt(x, bank, at)
    if chance == nil then return nil end
    if chance == 0xFF then return rows, at + 1 end
    local r = row4(x, bank, at)
    if not r then return nil end
    rows[#rows + 1] = r
    at = at + 4
  end
  return nil
end

-- GetTreeMons: `cp LIMIT / ret nc / add a / add LOW(TreeMons)` -- the sets
-- are 0..LIMIT-1 (row 0 points at the first set as well)
local function trees(x)
  local sel, tbl = x:symbol("GetTreeMons"), x:symbol("TreeMons")
  if not (sel and tbl) then return nil end
  local b = bytes(x, sel.bank, sel.address, 2)
  if not (b and b[1] == 0xFE) then return nil end
  local limit = b[2]
  if limit < 2 or limit > 32 then return nil end
  local rock = x:symbol("TreeMonSet_Rock")
  local sets = {}
  for set = 1, limit - 1 do
    local ptr = x.rom:word(tbl.bank, tbl.address + set * 2)
    local common, after = treeTable(x, tbl.bank, ptr)
    if not common then return nil end
    local rare = {}
    if not (rock and ptr == rock.address) then
      rare = treeTable(x, tbl.bank, after)
      if not rare then return nil end
    end
    sets[set] = { common = common, rare = rare }
  end
  return sets
end

-- a map table walked by GetTreeMonSet: `db group, map, value` until $FF
local function mapTable(x, name)
  local s = x:symbol(name)
  if not s then return nil end
  local index = x:gen2MapIndex()
  local out = {}
  for i = 0, 255 do
    local at = s.address + i * 3
    local group = byteAt(x, s.bank, at)
    if group == nil or group == 0xFF then break end
    local entry = index[group * 256 + (byteAt(x, s.bank, at + 1) or 0)]
    if entry and entry.label then out[entry.label] = byteAt(x, s.bank, at + 2) end
  end
  return next(out) and out or nil
end

local function fishRows(x, bank, at)
  local rows = {}
  for _ = 1, 16 do
    local r = row4(x, bank, at)
    if not r then return nil end
    if r.species == "SPECIES_000" then r.species, r.time = nil, true end
    rows[#rows + 1] = r
    at = at + 4
    if r.chance == 0xFF then return rows end
  end
  return rows
end

local function fishing(x)
  local groups = x:symbol("FishGroups")
  local fish = x:symbol("Fish")
  local items = x:symbol("FishItems")
  local te = x:symbol("Fish.TimeEncounter")
  if not (groups and fish and items and te) then return nil end
  -- Fish: `ld hl, FishGroups` then eight `add hl, de` -- the row width
  local fb = bytes(x, fish.bank, fish.address, 20)
  if not fb then return nil end
  local width = 0
  for i = 1, 20 do if fb[i] == 0x19 then width = width + 1 end end
  if width ~= 8 then return nil end
  -- the group rows run up to the first rod table
  local first = 0xFFFF
  for i = 0, 63 do
    local at = groups.address + i * 8
    if at >= first then break end
    for r = 0, 2 do
      local p = x.rom:word(groups.bank, at + 2 + r * 2)
      if p >= 0x4000 and p < 0x8000 and p < first then first = p end
    end
  end
  local count = math.floor((first - groups.address) / 8)
  if count < 1 or count > 64 then return nil end
  local out = { groups = {} }
  for i = 0, count - 1 do
    local at = groups.address + i * 8
    local g = { bite = byteAt(x, groups.bank, at), item = byteAt(x, groups.bank, at + 1), rods = {} }
    for r, rod in ipairs({ "old", "good", "super" }) do
      local p = x.rom:word(groups.bank, at + 2 + (r - 1) * 2)
      g.rods[rod] = fishRows(x, groups.bank, p)
    end
    out.groups[i] = g
  end
  -- Fish.TimeEncounter: `ld a, [wTimeOfDay] / and 3 / cp N / sbc a / and X /
  -- add Y` -- below N it is X + Y, else Y
  local tb = bytes(x, te.bank, te.address, 13)
  if tb and match(tb, 1, { 0xFA, false, false, 0xE6, false, 0xFE, false, 0x9F, 0xE6, false, 0xC6, false, 0xC9 }) then
    out.time = { mask = tb[5], below = tb[7], early = (tb[10] + tb[12]) % 256, late = tb[12] }
  end
  -- FishItems: one item a rod (Fish.not_super adds the rod index)
  local ib = bytes(x, items.bank, items.address, 3)
  if ib then out.items = { old = ib[1], good = ib[2], super = ib[3] } end
  -- Fish.Fish: the Super Rod's item roll is `ld a, N / call RandomRange /
  -- and a / jr nz, .no_bite`, from rod index R up
  local ff = x:symbol("Fish.Fish")
  local fb2 = ff and bytes(x, ff.bank, ff.address, 25)
  if fb2 and fb2[15] == 0xFE and fb2[19] == 0x3E then
    out.itemRodFrom, out.itemRange = fb2[16], fb2[20]
  end
  out.maps = mapTable(x, "FishMonMaps")
  -- FishFunction.goodtofish: `call GetLeadAbility / cp A / jr z / cp B /
  -- jr nz` -- the two abilities that get a second cast
  local gf = x:symbol("FishFunction.goodtofish")
  local gb = gf and bytes(x, gf.bank, gf.address, 16)
  if gb and gb[9] == 0xFE and gb[13] == 0xFE then out.secondCast = { gb[10], gb[14] } end
  return out
end

function M.extend(x)
  local out = {}
  out.levels = levels(x)
  out.water = water(x)
  local sets = trees(x)
  if sets then out.trees = sets end
  out.fish = fishing(x)
  return next(out) and out or nil
end

-- Called from RomExtractorGen2 (Polished only) once field.polished exists:
-- the headbutt / rock tables keep their maps but take the four-byte rows,
-- and the Crystal-shaped fish groups (which misread every row here) give
-- way to field.polished.wild113.fish.
function M.patchField(x, src)
  local w = src.polished and src.polished.wild113
  if not w then return end
  local t = src.gen2TreeMons
  if t and w.trees then
    t.sets = w.trees
    local rockSet
    local rock = x:symbol("TreeMonSet_Rock")
    local tbl = x:symbol("TreeMons")
    if rock and tbl then
      for set in pairs(w.trees) do
        if x.rom:word(tbl.bank, tbl.address + set * 2) == rock.address then rockSet = set end
      end
    end
    if rockSet then t.rock = w.trees[rockSet].common end
    w.trees = nil
  end
  if w.fish then
    src.fishGroups, src.timeFishGroups = nil, nil
  end
end

-- CheckHowToEvolve.happiness (06:$411c): `ld a, [wTempMonHappiness] / cp T /
-- jp c, .dont / call IsMonHoldingEverstone / jp z, .dont / ld a,
-- [wTempMonSpecies] / cp S / jr nz / ld a, [wTempMonForm] / and M / cp F /
-- jp z, .dont` -- the happiness threshold, and the one (species, form) that
-- never evolves by happiness (the spiky-eared Pichu)
function M.evolution(x)
  local s = x:symbol("CheckHowToEvolve.happiness")
  local b = s and bytes(x, s.bank, s.address, 31)
  if not (b and match(b, 1, { 0xFA, false, false, 0xFE, false, 0xDA, false, false, 0xCD, false, false,
                              0xCA, false, false, 0xFA, false, false, 0xFE, false, 0x20, false,
                              0xFA, false, false, 0xE6, false, 0xFE, false, 0xCA })) then
    return nil
  end
  local id, form = require("src.import.Gen2PolishedBattle").speciesForm(x, b[19], b[28])
  return { happiness = b[5],
           noHappinessEvo = { species = string.format("SPECIES_%03d", id), form = form } }
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "wild113", M.extend(x)
  end
  objects.extenders[#objects.extenders + 1] = function(x)
    return "evo113", M.evolution(x)
  end
end

return M
