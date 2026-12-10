-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 ROAMERS, ROUND 119: what the cartridge does to them that the port
-- did not.  The rules are field.gen2RomTables.jumpRoam / roamLoad
-- (src/import/Gen2RomTables119.lua); without them (another generation, an
-- older cache) nothing here does anything.
--
--   JumpRoamMons on CONTINUE  every roamer still out is thrown onto a random
--                RoamMaps row -- one of the first `count` rows (JumpRoamMon's
--                `and m` / `cp n` retry), never the map the player stands on
--                -- and _BackUpMapIndices makes the player's map the one they
--                "came from".  Gold, Silver and Crystal far-call it from
--                Continue; Polished Crystal and Prism likewise.  The port only
--                ever hopped them along RoamMaps' neighbours on a map change,
--                so a save continued on Route 42 found its beasts exactly
--                where it left them.
--   LoadEnemyMon's roaming arm
--     DVs        rolled once, on the first meeting (the stored HP still 0),
--                and kept: every later meeting is the same Pokemon.  The port
--                rolled new DVs each time, so a beast's stats changed between
--                meetings.
--     HP         only the stored HP's LOW byte goes back into the battle, over
--                the freshly computed maximum's high byte.  Gold / Silver /
--                Crystal store one byte, and their level 40 beasts stay under
--                256 HP, so it is invisible there; Prism stores two bytes and
--                reloads one, so a roamer with 256 HP or more comes back with
--                a different total.  Kept within 1..max here (the cartridge
--                can overshoot the maximum or reach 0).
local M = {}

local function tables(game, name)
  local ok, v = pcall(function() return require("src.import.Gen2RomTables").get(game, name) end)
  return ok and v or nil
end

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2() or false
end

local function rand(n) return love.math.random(0, n - 1) end

-- JumpRoamMon: a RoamMaps row, not the player's map
function M.pick(roam, count, playerMap, rng)
  rng = rng or rand
  local order = roam and roam.order
  if type(order) ~= "table" or #order == 0 then return nil end
  local n = math.min(count or #order, #order)
  -- the masked roll is redrawn while it is past the table (`cp n / jr nc`);
  -- drawing straight from 0..n-1 is the same distribution
  for _ = 1, 64 do
    local dest = order[rng(n) + 1]
    if dest ~= playerMap then return dest end
  end
  return nil
end

-- Continue: JumpRoamMons, before the map is set up
function M.onContinue(game, save)
  if not (isGen2() and type(save) == "table" and save.g2RoamReleased) then return false end
  local j = tables(game, "jumpRoam")
  if not (j and j.continue) then return false end
  local roam = tables(game, "roam")
  if type(save.g2Roam) ~= "table" or not roam then return false end
  local here = save.player and save.player.map
  local moved = false
  -- slot order, as the cartridge walks wRoamMon1..3
  local names = {}
  for name, info in pairs(save.g2Roam) do
    if type(info) == "table" and info.active ~= false and info.mapId then names[#names + 1] = name end
  end
  table.sort(names, function(a, b)
    return (tonumber(save.g2Roam[a].slot) or 9) < (tonumber(save.g2Roam[b].slot) or 9)
  end)
  for _, name in ipairs(names) do
    local info = save.g2Roam[name]
    local dest = M.pick(roam, j.count, here)
    if dest then
      info.mapId = dest
      local ok, lm = pcall(function()
        local def = game and game.data and game.data.maps and game.data.maps[dest]
        return def and tonumber(def.landmark) or nil
      end)
      if ok and lm then info.landmark = lm end
      moved = true
    end
  end
  -- _BackUpMapIndices: the player's map is the one just left
  if here then save.g2RoamLastMap = here end
  -- (round 120) the same backup as UpdateRoamMons' (src/world/Gen2Roam120.lua)
  if here then require("src.world.Gen2Roam120").backup(save, here) end
  return moved
end

-- FLY: MapSetupScript_Fly runs JumpRoamMons (and not UpdateRoamMons) on the
-- cartridges whose setup script has the command (field.gen2RomTables
-- .jumpRoam.setups.fly); true when it handled the arrival
function M.onFly(game, save, mapId, opts)
  if not (opts and opts.via == "fly") then return false end
  if not (isGen2() and type(save) == "table" and save.g2RoamReleased) then return false end
  local j = tables(game, "jumpRoam")
  if not (j and j.setups and j.setups.fly) then return false end
  local roam = tables(game, "roam")
  if not (roam and type(save.g2Roam) == "table") then return false end
  for _, info in pairs(save.g2Roam) do
    if type(info) == "table" and info.active ~= false and info.mapId then
      local dest = M.pick(roam, j.count, mapId)
      if dest then
        info.mapId = dest
        local def = game and game.data and game.data.maps and game.data.maps[dest]
        if def and tonumber(def.landmark) then info.landmark = tonumber(def.landmark) end
      end
    end
  end
  save.g2RoamLastMap = mapId
  return true
end

-- the roamer's save entry for a battle
local function entryFor(game, opts)
  local name = opts and opts.roamer
  local save = game and game.save
  if not (name and save) then return nil end
  local ok, R = pcall(require, "src.world.RoamMons")
  return ok and R.entry(save, name) or nil
end

-- has the slot been met (LoadEnemyMon's `and a` / `or [hl]`)
local function initialized(rule, hp)
  hp = math.floor(tonumber(hp) or 0)
  if rule.width == 1 then return hp % 256 ~= 0 end
  return hp % 65536 ~= 0
end

-- before the battler is built: the kept DVs, or the first meeting's kept
function M.beforeBattler(battle, game, wild, opts)
  if not (isGen2() and wild and type(wild.dvs) == "table") then return end
  local rule = tables(game, "roamLoad") or tables(game, "roamLoad121") -- (121: Polished)
  if not (rule and rule.dvs) then return end
  local info = entryFor(game, opts)
  if not info then return end
  if initialized(rule, info.hp) and type(info.dvs) == "table" then
    local def = require("src.pokemon.Gen4Forms").definition(game.data, wild)
    if def then
      local d = {}
      for k, v in pairs(info.dvs) do d[k] = v end
      wild.dvs = d
      wild.stats = require("src.pokemon.Stats").calc(def, wild.level or 1, wild.dvs, wild.statExp, nil, wild.pcNature)
      wild.hp = wild.stats.hp
    end
  else
    local d = {}
    for k, v in pairs(wild.dvs) do d[k] = v end
    info.dvs = d
  end
end

-- after the battler is built: the HP the slot gives back
function M.loadHP(battle, game, opts)
  if not isGen2() then return false end
  local rule = tables(game, "roamLoad") or tables(game, "roamLoad121") -- (121: Polished)
  if not (rule and rule.lowByte) then return false end
  local mon = battle and battle.enemy and battle.enemy.mon
  local kept = math.floor(tonumber(opts and opts.roamerHP) or 0)
  if not (mon and mon.stats and initialized(rule, kept)) then return false end
  local max = math.floor(tonumber(mon.stats.hp) or 0)
  local hp = max - max % 256 + kept % 256
  mon.hp = math.max(1, math.min(hp, max))
  return true
end

return M
