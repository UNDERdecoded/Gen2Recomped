-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128: ELM'S "HOW DOES IT EVOLVE?" CALL (Polished Crystal).
--
-- ElmEvolutionScript asks, then `callasm ElmPhone_GetFirstMonEvolutionData /
-- scalltable ElmPhoneScript_EvolutionMethodsTable`.  The callasm had no port,
-- so hScriptVar was whatever the call left there and the table picked a
-- stale line ("evolves when it reaches level <nothing>").  This is the
-- routine, over the tables src/import/Gen2Parity128.lua reads (elm128):
--
--   EvolutionPhone_GetFirstNonEggPartyMon   the first non-egg party mon;
--       GetPokemonName -> wStringBuffer3 (the species, not the nickname)
--   GetEvolutionData                        egg -> `egg`; a (species, form)
--       in MultipleEvolutions -> its own answer (Eevee, Gloom, ...); else
--       the first row of the mon's EvosAttacks record (the form's own record
--       for a variant, VariantSpeciesAndFormTable): none -> 0, else its
--       method, with the row's first parameter in wStringBuffer4 (the level,
--       the happiness time of day) and, by method, a name copied over it
--       (item / landmark / move / species) and the trade item or holding
--       time of day in wStringBuffer5 for the script's own `readmem`.
--
-- hScriptVar is the answer; ElmPhoneEvoText_Level prints {NUM:wStringBuffer4}.
-- Nothing here holds cartridge data.
local M = {}

local function tables(game)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  return t and t.elm128 or nil
end

local function speciesNumber(id)
  return tonumber(tostring(id or ""):match("(%d+)$"))
end

-- the form byte GetEvolutionData sees: the extended-species bit (a full
-- species number past 255) and the form, plain = 1
function M.formByte(mon)
  local n = speciesNumber(mon and mon.species) or 0
  local f = tonumber(mon and mon.form) or 1
  if f < 1 then f = 1 end
  return (n >= 256 and 0x20 or 0) + (f % 0x20)
end

-- CompareSpeciesForm: same byte, or same extended bit and a row form of 0
local function sameForm(row, b)
  local a = row % 0x80
  if a == b then return true end
  local x = 0
  for bit = 0, 6 do
    local p = 2 ^ bit
    if (math.floor(a / p) % 2) ~= (math.floor(b / p) % 2) then x = x + p end
  end
  return x < 0x20 and a % 0x20 == 0
end

-- GetEvolutionData for `mon`: answer, first parameter, second parameter
function M.evolutionData(T, mon)
  if type(T) ~= "table" or type(mon) ~= "table" then return 0 end
  if mon.isEgg then return T.egg or 0 end
  local n = speciesNumber(mon.species)
  if not n then return 0 end
  local c = n % 256
  local b = M.formByte(mon) % ((T.mask or 0x3F) + 1)
  for _, row in ipairs(T.multiple or {}) do
    if row[1] == c and row[2] == b then return row[3] or 0 end
  end
  local index = n - 1
  for k, row in ipairs(T.variants or {}) do
    if row[1] == c and row[2] and sameForm(row[2], b) then
      index = (T.variantBase or 0) + k - 1
      break
    end
  end
  local first = T.first and T.first[index + 1]
  if not first or (first[1] or 0) == 0 then return 0 end
  return first[1], first[2], first[3]
end

local function itemName(data, index)
  local id = string.format("ITEM_%03d", index or 0)
  local def = data.items and data.items[id]
  if def then return def.name end
  for _, it in pairs(data.items or {}) do
    if tonumber(it.index) == index then return it.name end
  end
  return nil
end

local function moveName(data, index)
  local order = data.constants and data.constants.moveOrder
  local id = order and order[index]
  local def = id and data.moves and data.moves[id]
  return def and def.name or nil
end

local function landmarkName(data, index)
  local town = data.field and data.field.townMap
  local e = town and town.landmarks and (town.landmarks[index] or town.landmarks[tostring(index)])
  return e and type(e.name) == "string" and (e.name:gsub("[\n\f\v]", " ")) or nil
end

local function monName(data, species, form)
  local n = (species or 0) + ((form or 0) % 0x40 >= 0x20 and 256 or 0)
  local order = data.constants and data.constants.speciesOrder
  local id = (order and order[n]) or string.format("SPECIES_%03d", n)
  local def = data.pokemon and data.pokemon[id]
  return def and def.name or nil
end

-- callasm ElmPhone_GetFirstMonEvolutionData
function M.run(ctx)
  local game = ctx.game
  local data = game and game.data
  local T = tables(game)
  if not (data and T) then return end
  local mon
  for _, m in ipairs(ctx.save and ctx.save.party or game.save and game.save.party or {}) do
    if not m.isEgg then mon = m break end
  end
  local save = ctx.save or game.save
  game.stringBuffers = game.stringBuffers or {}
  if mon then
    local def = data.pokemon and data.pokemon[mon.species]
    game.stringBuffers[3] = def and def.name or game.stringBuffers[3]
  end
  local answer, p1, p2 = M.evolutionData(T, mon)
  ctx.g2Var = answer or 0
  ctx.lastCheck = (answer or 0) ~= 0
  if not answer or answer == 0 or not p1 then return end
  save.g2Wram = save.g2Wram or {}
  if T.buf4 then save.g2Wram[T.buf4] = p1 end
  ctx.g2RamValues = ctx.g2RamValues or {}
  ctx.g2RamValues.wStringBuffer4 = p1
  local kind = T.kinds and T.kinds[answer]
  local name
  if kind == "trade_item" then
    if T.buf5 then save.g2Wram[T.buf5] = p1 end
    name = itemName(data, p1)
  elseif kind == "item_name_and_time" then
    if T.buf5 then save.g2Wram[T.buf5] = p2 end
    name = itemName(data, p1)
  elseif kind == "item_name" then
    name = itemName(data, p1)
  elseif kind == "landmark_name" then
    name = landmarkName(data, p1)
  elseif kind == "move_name" then
    name = moveName(data, p1)
  elseif kind == "mon_name" then
    name = monName(data, p1, p2)
  end
  if kind then
    -- CopyName2 over wStringBuffer4: the number is gone, the name is there
    ctx.g2RamValues.wStringBuffer4 = nil
    game.stringBuffers[4] = name or ""
  end
end

function M.install(H)
  local Commands = require("src.script.Commands")
  Commands.g2_elm_evolution_data128 = M.run
  if H and H.ASM then
    H.ASM.ElmPhone_GetFirstMonEvolutionData = H.ASM.ElmPhone_GetFirstMonEvolutionData
      or { "g2_elm_evolution_data128" }
  end
end

return M
