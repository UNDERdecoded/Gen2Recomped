-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 152: THE START MENU PRISM'S OWN BUILDER MAKES.
--
-- Round 151 gave Gold / Silver / Crystal / Polished their START rows from
-- StartMenu.Items; Prism has no such label -- its builder writes slot ids
-- (Pokedex, Pokemon, Pack, Map, <PLAYER>, Save, Options, Exit, and the
-- TreasureBag that stands in for the Pack while wStatusFlags bit 1 is set)
-- under tests of a handful of flag bits.  The import ran that builder for
-- every combination (field.gen2RomTables.startMenuPrism152,
-- src/import/Gen2Parity152.lua); this picks the combination the save is in:
--   an engine-flag bit   the flag of its EngineFlags row (Gen2Flags.scriptFlag)
--   wLinkMode            0 (no link session on the overworld)
--   the other byte       the party count (nonzero = a party)
-- and lays the app's rows out in that order with the cartridge's strings.
-- Map opens the Town Map (StartMenu_Map -> _TownMap); the app's own rows
-- follow the cartridge's, Exit last.  The TreasureBag has no app screen
-- and is listed only when the cartridge would show it.
-- Nothing in this file holds cartridge data.
local M = {}

function M.rules(game)
  local d = game and game.data
  local f = d and d.field
  local t = f and f.gen2RomTables
  local R = t and t.startMenuPrism152
  if type(R) ~= "table" or R.error or type(R.lists) ~= "table" or type(R.vars) ~= "table" then return nil end
  return R
end

local function flagOn(game, row)
  local okN, name = pcall(require("src.script.Gen2Flags").scriptFlag, row)
  local f = game.save and game.save.flags
  return okN and name and f and f[name] and true or false
end

function M.mask(game, R)
  local mask = 0
  for k, v in ipairs(R.vars) do
    local on = false
    if v.engineRow then on = flagOn(game, v.engineRow)
    elseif v.ram == "wLinkMode" then on = false
    elseif v.bit == "nz" then on = #(game.save.party or {}) > 0 end
    if on then mask = mask + 2 ^ (k - 1) end
  end
  return mask
end

function M.slots(game, R)
  local s = R.lists[M.mask(game, R)] or R.lists[tostring(M.mask(game, R))]
  if type(s) ~= "string" then return nil end
  local out = {}
  for n in s:gmatch("%d+") do out[#out + 1] = tonumber(n) end
  return out
end

-- Prism's slot numbers are its builder's ids: 0 dex, 1 mon, 2 pack, 3 map,
-- 4 status, 5 save, 6 option, 7 exit, 8 treasure bag (the .Items order)
function M.rows(game, items)
  local R = M.rules(game)
  if not (R and type(items) == "table") then return items end
  local slots = M.slots(game, R)
  if not slots then return items end
  local Strings = require("src.core.Strings")
  local name = game.save and game.save.player and game.save.player.name
  local slotOf = { [Strings("POKéDEX")] = 0, [Strings("POKéMON")] = 1, [Strings("ITEM")] = 2,
    [Strings("SAVE")] = 5, [Strings("OPTION")] = 6 }
  local bySlot, extra = {}, {}
  for _, it in ipairs(items) do
    local s = slotOf[it.label]
    if s == nil and name and it.label == name then s = 4 end
    if s ~= nil and not bySlot[s] then bySlot[s] = it else extra[#extra + 1] = it end
  end
  local function label(s)
    local l = R.labels[s] or R.labels[tostring(s)]
    if type(l) == "string" and l ~= "" and not l:find("[<{]") then return l end
    return nil
  end
  local out, exit = {}, nil
  for _, s in ipairs(slots) do
    local it = bySlot[s]
    if s == 3 and not it then
      it = { onSelect = function()
        require("src.ui.Screens").push(game, "TownMap", { onCancel = function() require("src.ui.Screens").push(game, "StartMenu") end })
      end }
    elseif s == 7 and not it then
      it = { onSelect = function() end } -- StartMenu_Exit: the menu closes
    end
    if it then
      it.romSlot152 = s
      if s ~= 4 then it.label = label(s) or it.label end
      if s == 7 then exit = it else out[#out + 1] = it end
    end
  end
  for _, it in ipairs(extra) do out[#out + 1] = it end
  if exit then out[#out + 1] = exit end
  return out
end

return M
