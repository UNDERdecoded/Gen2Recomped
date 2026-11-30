-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- What an EDITOR-MADE Pokemon has to carry to be one the cartridge could have
-- made, for the DV generations (Red / Blue / Yellow, Gold / Silver / Crystal).
-- Shared by the desktop save editor (tools/save-editor/Ops + MonOps) and the
-- lower-screen companion (src/ui/SaveCompanion), which used to build these
-- three different ways.
--
--   * the species record must be complete before Pokemon.new runs: it reads
--     baseStats, learnset and level1Moves unconditionally, and a mod loaded at
--     api 1 can leave a partial record in Data.pokemon -- the editor's ADD
--     took the first catalog id on trust, so one such record first in sort
--     order made every "+ Add mon" an uncaught error (Ops.speciesUsable was
--     only ever asked by the species picker)
--   * owner: the save's trainer id and name (BattleState.stampOT), the id
--     rolled once when the save has none -- an OT id of nil exports as 0 and
--     makes the mon a traded one on the cartridge
--   * a new species means the new species' learnset at its level, its own
--     catch-rate byte (box_struct +7; Yellow's Pikachu / Kadabra rates are
--     what Gen 2 reads as their held item) and no stale imported type bytes
--
-- Species index vs dex number, the $50 name terminator, the party/box struct
-- sizes and the checksums are the .sav codec's (src/save_convert/GenSave.lua):
-- it maps species ids through the ROM's own index crosswalk and writes names
-- through the ROM's charmap, so nothing here hard-codes a table.

local Pokemon = require("src.pokemon.Pokemon")

local M = {}

local BASE_STAT_KEYS = { "hp", "attack", "defense", "speed", "special" }

-- True when Pokemon.new / Stats.calc / movesAtLevel can build this species.
function M.usable(data, id)
  local def = id and data and data.pokemon and data.pokemon[id]
  if type(def) ~= "table" or type(def.baseStats) ~= "table" then return false end
  -- Gen 3+ records are resolved through Gen4Forms / the gen's own personal
  -- data and are not this module's business: the structural test is the DV
  -- generations' (Stats.calc reads these five, movesAtLevel ipairs both lists)
  local GV = require("src.core.GameVersion")
  if GV.generation(GV.get()) > 2 then return true end
  for _, key in ipairs(BASE_STAT_KEYS) do
    if type(def.baseStats[key]) ~= "number" then return false end
  end
  if type(def.learnset) ~= "table" or type(def.level1Moves) ~= "table" then
    return false
  end
  return true
end

-- First id in `list` that M.usable accepts, or nil.
function M.firstUsable(data, list)
  for _, id in ipairs(list or {}) do
    if M.usable(data, id) then return id end
  end
  return nil
end

function M.stampOwner(save, mon)
  if type(save) ~= "table" or type(mon) ~= "table" then return mon end
  save.player = save.player or {}
  local GV = require("src.core.GameVersion")
  if save.player.id == nil and GV.generation(GV.get()) <= 2 then
    save.player.id = (love and love.math and love.math.random
                      and love.math.random(0, 65535)) or math.random(0, 65535)
  end
  mon.ot = mon.ot or save.player.name or save.playerName
  mon.otId = mon.otId or save.player.id
  return mon
end

-- Learnset moves at the mon's level, full PP (Pokemon.new's own rule).
function M.learnsetMoves(data, mon)
  local def = require("src.pokemon.Gen4Forms").definition(data, mon)
    or data.pokemon[mon.species]
  if not (def and type(def.learnset) == "table") then return end
  local moves = {}
  for _, id in ipairs(Pokemon.movesAtLevel(def, mon.level or 1)) do
    local mdef = data.moves and data.moves[id]
    moves[#moves + 1] = { id = id, pp = mdef and mdef.pp or 0 }
  end
  mon.moves = moves
end

-- The parts of a mon that belong to its species, rebuilt for a new one.
function M.respecies(data, mon, wasFull)
  local def = data.pokemon[mon.species]
  if not def then return end
  M.learnsetMoves(data, mon)
  if def.catchRate ~= nil then mon.catchRate = def.catchRate end
  mon.typeBytes = nil
  if wasFull and mon.stats and mon.stats.hp then mon.hp = mon.stats.hp end
end

-- Build a level-`level` mon of `species` owned by the save's player, through
-- the same Pokemon.new every gift uses.  Never raises: answers nil + why.
function M.create(data, save, species, level)
  if not M.usable(data, species) then
    return nil, ("%s has no usable species record"):format(tostring(species))
  end
  local ok, mon = pcall(Pokemon.new, data, species, level or 5)
  if not ok or type(mon) ~= "table" then return nil, tostring(mon) end
  M.stampOwner(save, mon)
  return mon
end

return M
