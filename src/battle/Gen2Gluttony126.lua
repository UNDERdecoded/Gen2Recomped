-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 126: GLUTTONY.
--
-- Every pinch berry in Polished waits in QuarterPinchOrGluttony: it loads a
-- quarter of the holder's max HP (GetQuarterMaxHP), asks GetTrueUserAbility,
-- and when that is Gluttony calls GetHalfMaxHP instead before CompareHP -- so
-- a Gluttony holder eats its Figy / stat / Lansat berry at half HP rather
-- than at a quarter.  The ability's index, the fraction it normally waits
-- for and the one Gluttony swaps in are field.gen2RomTables.gluttony126
-- (src/import/Gen2Parity126.lua); the holder's ability comes from
-- Gen2PolishedAbilityHooks.abilityId (the personality byte and the species'
-- ability row, as GetAbility reads them).
--
-- HoldItems asks `divisor(battler, d)` wherever it holds a pinch divisor;
-- the answer is d itself off Polished, on a cache from before round 126, for
-- a divisor that is not the pinch one, or for any other ability.  Nothing
-- here holds cartridge data.
local M = {}

local function tables(data)
  if not data then
    local G = package.loaded["src.core.Game"]
    data = (type(G) == "table" and G.data) or package.loaded["src.core.Data"]
  end
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t.gluttony126 or nil
end
M.tables = tables

-- true when this battler's ability is the ROM's Gluttony
function M.has(battler, data)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "polishedcrystal") then return false end
  local G = tables(data)
  local mon = type(battler) == "table" and battler.mon
  if not (G and mon) then return false end
  if battler._pcAbilityOff then return false end
  local okH, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
  if not okH then return false end
  local okA, id = pcall(H.abilityId, data, mon)
  return okA and id ~= nil and tonumber(id) == tonumber(G.ability) or false
end

-- the divisor HoldItems compares `hp * d > max` against
function M.divisor(battler, d, data)
  local G = tables(data)
  if not (G and tonumber(d) and tonumber(d) == tonumber(G.pinch)) then return d end
  if M.has(battler, data) then return tonumber(G.divisor) or d end
  return d
end

return M
