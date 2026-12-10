-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S EV-LOWERING BERRIES, ROUND 124: LowerEVBerry as the ROM
-- runs it, on field.gen2RomTables.evBerry124 (src/import/Gen2Parity124.lua).
--
--   UseItem_SelectMon      an egg refuses (CantUseOnEggMessage)
--   happiness + 1 | EV     both zero (happiness 255, EV 0) -> "won't have
--                          any effect"; anything else goes ahead
--   EV - n, not below 0    n off the ROM (`sub n`), the stat its item param
--                          names (Gen2PolishedStats.lowerEV), stats redone
--   ChangeHappiness        the LOWEREVBERRY reason's own row, on the bands the
--                          ROM reads (Gen2Happiness122) -- not the hand-typed
--                          {10, 5, 2} on 100 / 200 bands the port had
--   the text               the label the routine prints, from data.text, with
--                          the nickname and GetStatString's name spliced in
--
-- The port's old path (PolishedBerries -> ItemEffects' Gen 3 EV branch) also
-- lowered `mon.evs`, a field Polished mons do not keep (their EVs ride in
-- `statExp`), and rebuilt the stats with Hoenn's formula.  Nothing here holds
-- cartridge data.
local M = {}

local function tables(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local e = type(t) == "table" and t.evBerry124
  if type(e) ~= "table" or type(e.items) ~= "table" then return nil end
  return e
end
M.tables = tables

local function indexOf(def, id)
  local n = def and tonumber(def.index)
  if n then return n end
  if type(id) == "string" then return tonumber(id:match("^ITEM_(%d+)$")) end
  return tonumber(id)
end

-- is this item one the ROM sends to LowerEVBerry?
function M.isBerry(data, def, id)
  if require("src.core.GameVersion").get() ~= "polishedcrystal" then return false end
  local E = tables(data)
  if not E then return false end
  local n = indexOf(def, id)
  for _, v in ipairs(E.items) do
    if tonumber(v) == n then return true end
  end
  return false
end

local function monName(data, mon)
  local def = data.pokemon and data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or tostring(mon.species)
end

local function romText(data, label, buf1, buf2, fallback)
  local raw = label and data.text and data.text[label]
  if type(raw) ~= "string" then return fallback end
  local s = raw:gsub("{RAM:wStringBuffer1}", function() return buf1 or "" end)
  s = s:gsub("{RAM:wStringBuffer2}", function() return buf2 or "" end)
  return s
end

-- answers like ItemEffects.use, or nil for "not one of mine"
function M.use(data, save, id, def, target)
  if not M.isBerry(data, def, id) then return nil end
  local E = tables(data)
  local Strings = require("src.core.Strings")
  local none = romText(data, E.noEffectText, nil, nil, nil) or Strings("It won't have\nany effect.")
  if not target then return "failed", { none } end
  if require("src.pokemon.Party").isEgg(target) then
    return "failed", { romText(data, E.eggText, nil, nil, nil) or none }
  end
  local PS = require("src.pokemon.Gen2PolishedStats")
  local param = def and def.heldParam
  if not PS.lowerEV(data, target, param, tonumber(E.amount) or 0) then
    return "failed", { none }
  end
  local H = require("src.pokemon.Gen2Happiness122")
  if H.change(target, "LOWEREVBERRY") == nil then
    require("src.pokemon.Gen2Friendship").change(target, "LOWEREVBERRY")
  end
  pcall(function() require("src.core.Sound").play(data, "Full_Heal") end)
  local labels = (PS.tables(data) or {}).statNames or {}
  local c = (tonumber(param) or 0) + 1
  local stat = labels[c] or tostring(PS.KEYS[c] or "?"):upper()
  local name = monName(data, target)
  return "consumed", { romText(data, E.text, name, stat, nil)
    or Strings("%s became\nmore friendly.", name) }
end

return M
