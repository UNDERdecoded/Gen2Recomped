-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S ROD (FishFunction 03:$4ffa, Fish 24:$6101).  The tables
-- are field.polished.wild113.fish (src/import/Gen2PolishedWild.lua):
--   * the group comes from FishMonMaps by map (GetFishingGroup), not from
--     the map header; a map with no row has nothing to fish
--   * a group carries TWO chances: Random < bite hooks a Pokemon, bite <=
--     Random < item hooks the rod's FishItems item (the Super Rod only one
--     time in RandomRange(n)), anything else is no bite
--   * a rod row is `chance, species, form, level`; species 0 is
--     Fish.TimeEncounter's day / night species, with the row's form and level
local M = {}

local ROD_INDEX = { old = 0, good = 1, super = 2 }

function M.tables(data)
  local f = data and data.field and data.field.polished
  local w = f and f.wild113
  return w and w.fish or nil
end

-- the cartridge's wTimeOfDay index: the period's bit in field.timeOfDay
-- (MORN $01, DAY $02, NITE $04, EVE $08 -> 0..3)
local function todIndex(data, tod)
  for _, p in ipairs((data.field and data.field.timeOfDay) or {}) do
    if type(p) == "table" and p.name == tod and tonumber(p.bit) then
      local bit, i = tonumber(p.bit), 0
      while bit > 1 do bit = math.floor(bit / 2) i = i + 1 end
      return i
    end
  end
  return (tod == "NITE" or tod == "NIGHT") and 2 or 0
end

local function timeSpecies(data, fish, tod)
  local t = fish.time
  if not t then return nil end
  local idx = todIndex(data, tod) % ((t.mask or 3) + 1)
  return string.format("SPECIES_%03d", idx < t.below and t.early or t.late)
end

-- one Fish call; answers { species, level, form } / { item } / nil
local function cast(data, fish, group, rod, tod, rng)
  local g = fish.groups and fish.groups[group]
  if not g then return nil end
  local r = rng(0, 255)
  if r < (g.bite or 0) then
    local rows = g.rods and g.rods[rod]
    local roll = rng(0, 255)
    for _, row in ipairs(rows or {}) do
      if roll <= row.chance then
        local species = row.species or timeSpecies(data, fish, tod)
        if not species then return nil end
        return { species = species, level = row.level, form = row.form }
      end
    end
    return nil
  end
  if r >= (g.item or 0) then return nil end
  local index = ROD_INDEX[rod] or 0
  if fish.itemRodFrom and index >= fish.itemRodFrom and fish.itemRange
     and rng(0, fish.itemRange - 1) ~= 0 then
    return nil
  end
  local item = fish.items and fish.items[rod]
  if not item or item == 0 then return nil end
  return { item = string.format("ITEM_%03d", item) }
end

-- the lead's ability id, when the port knows Polished abilities (it does not
-- yet: nil, so no second cast)
function M.leadAbility(data, save) return nil end

-- answers enc, handled (OverworldController.gen2FishingRoll's contract)
function M.roll(data, rodKey, mapDef, tod, save, rng)
  local fish = M.tables(data)
  if not fish then return nil, false end
  rng = rng or love.math.random
  local group = fish.maps and mapDef and fish.maps[mapDef.label]
  if not group then return nil, true end
  -- FishFunction.goodtofish: Suction Cups / Sticky Hold (the ROM's two ids)
  -- fish once more when the first cast hooks no Pokemon
  local ability = M.leadAbility(data, save)
  if ability and fish.secondCast then
    for _, id in ipairs(fish.secondCast) do
      if id == ability then
        local enc = cast(data, fish, group, rodKey, tod, rng)
        if enc and enc.species then return enc, true end
        break
      end
    end
  end
  return cast(data, fish, group, rodKey, tod, rng), true
end

return M
