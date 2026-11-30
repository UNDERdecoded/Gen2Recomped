-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GOLD / SILVER / CRYSTAL, ROUND 120: TryEnemyFlee.  The rules are
-- field.gen2RomTables.flee120 (src/import/Gen2Battle120.lua); Prism's own
-- TryEnemyFlee stays in src/battle/Gen2Prism119.lua.
--
-- Battle_EnemyFirst and Battle_PlayerFirst both call it right before the
-- wild Pokemon's own action (so also after a ball, a switch or an item: the
-- player's turn is then "player first, no move"), never in a link battle:
--
--     stay   the player's Mean Look holds it (wPlayerSubStatus5 CANT_RUN),
--            the player's Wrap / Bind holds it (wEnemyWrapCount), it is
--            asleep or frozen
--     flee   its species is on AlwaysFleeMons (Raikou and Entei; Gold and
--            Silver add Suicune)
--     roll   one BattleRandom byte: under `often.below` (50%) and on
--            OftenFleeMons, or under `sometimes.below` (10%) and on
--            SometimesFleeMons
--
-- The port had the roaming beasts leave at the END of the turn (after they
-- had already attacked) and no species list at all, so Abra never ran.
local M = {}

local function rules(battle)
  local data = battle and battle.data
  local f = data and data.field
  local t = f and f.gen2RomTables
  local r = t and t.flee120
  return (r and r.always) and r or nil
end
M.rules = rules

local function speciesNumber(s)
  if type(s) == "number" then return s end
  return tonumber(tostring(s or ""):match("(%d+)$"))
end
local function has(list, v)
  for _, x in ipairs(list or {}) do if x == v then return true end end
  return false
end

-- BattleState.newWild: the ROM decides, the end-of-turn roamer flee does not
function M.begin(battle)
  if rules(battle) then battle.g2FleeRom = true return true end
  return false
end

function M.wantsToFlee(battle, rng)
  local F = rules(battle)
  if not F then return false end
  if battle.kind ~= "wild" or battle.result or battle.linkBattle then return false end
  local enemy = battle.enemy
  local mon = enemy and enemy.mon
  if not (mon and (tonumber(mon.hp) or 0) > 0) then return false end
  if enemy.trapped then return false end
  local p = battle.player
  if p and (tonumber(p.trappingTurns) or 0) > 0 then return false end
  if mon.status == "SLP" or mon.status == "FRZ" then return false end
  local sp = speciesNumber(mon.species)
  if has(F.always, sp) then return true end
  rng = rng or battle.rng or love.math.random
  local r = rng(0, 255)
  if r >= F.often.below then return false end
  if has(F.often.species, sp) then return true end
  if r >= F.sometimes.below then return false end
  return has(F.sometimes.species, sp)
end

-- executeAction, before the wild Pokemon acts; true when it ran
function M.beforeEnemyAction(battle)
  if not rules(battle) then return false end
  if not M.wantsToFlee(battle) then return false end
  battle.g2FleeNow = true
  battle:roamerFlees()
  battle.g2FleeNow = nil
  return battle.result ~= nil
end

return M
