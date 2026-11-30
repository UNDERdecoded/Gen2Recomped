-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 ROAMERS, ROUND 120: WHEN they move.  The port hopped the beasts on
-- every map change.  The cartridge moves them from exactly two places, read
-- off the ROM as field.gen2RomTables.roam120 (src/import/Gen2Battle120.lua):
--
--   the map setup script   MapSetupScript_Door / Connection / Fall / Train
--                          run UpdateRoamMons; _Teleport (and Crystal's,
--                          Polished's and Prism's _Fly) run JumpRoamMons;
--                          _Warp (a script's `warp`), _ReloadMap, _Submenu,
--                          _Continue (which far-calls JumpRoamMons itself --
--                          src/world/Gen2Roam119.lua) run neither.  Which
--                          setup an arrival is: walking through a door or a
--                          warp tile = Door, a map edge = Connection, the
--                          field moves = their scripts' `newloadmap` (Gold and
--                          Silver FLY with MAPSETUP_TELEPORT -- they have no
--                          Fly setup; Dig and the Escape Rope land as a Door)
--   BattleEnd_HandleRoamMons  after a roaming battle the beast escaped:
--                          UpdateRoamMons; after any other battle (trainers
--                          too) one BattleRandom in 16 (`and $0F / ret nz`)
--
-- and UpdateRoamMons itself, per beast: a Random byte; `and %11111 == 0`
-- (1 in 32 per roll) jumps it like JumpRoamMon, else `and %11` picks one of
-- its RoamMaps neighbours (re-rolled past the row's count), re-rolled again
-- when it is wRoamMons_LastMap; then _BackUpMapIndices: LastMap = CurMap,
-- CurMap = the player's map.  The port excluded the map you just LEFT and
-- gave up instead of re-rolling; the ROM's LastMap is the map before that.
--
-- Polished Crystal's slot also keeps the status the beast left with
-- (BattleEnd_HandleRoamMons `res 7` -- the toxic bit dropped), its
-- personality and its form (LoadEnemyWildmon copies DVs, personality and
-- form into the slot on the first meeting), so a beast is the same
-- individual -- shininess, nature, gender -- every time.
local M = {}

local function tables(game, name)
  local ok, v = pcall(function() return require("src.import.Gen2RomTables").get(game, name) end)
  return ok and v or nil
end
local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2() or false
end
function M.rules(game) return isGen2() and tables(game, "roam120") or nil end

local function rand(lo, hi) return love.math.random(lo, hi) end

local function landmarkOf(game, id)
  local def = game and game.data and game.data.maps and game.data.maps[id]
  return def and tonumber(def.landmark) or nil
end

local function ordered(save)
  local names = {}
  for name, info in pairs(type(save.g2Roam) == "table" and save.g2Roam or {}) do
    if type(info) == "table" and info.active ~= false and info.mapId then names[#names + 1] = name end
  end
  table.sort(names, function(a, b)
    local sa, sb = tonumber(save.g2Roam[a].slot) or 9, tonumber(save.g2Roam[b].slot) or 9
    if sa ~= sb then return sa < sb end
    return tostring(a) < tostring(b)
  end)
  return names
end

-- _BackUpMapIndices
function M.backup(save, here)
  if type(save) ~= "table" then return end
  save.g2RoamLast120 = save.g2RoamCur120
  save.g2RoamCur120 = here
  -- the older updater's field, kept pointing at the player's map
  save.g2RoamLastMap = here
end

-- one beast through UpdateRoamMons.Update
function M.step(roam, jump, cur, lastMap, playerMap, rng)
  rng = rng or rand
  local neighbours = roam and roam.maps and roam.maps[cur]
  if type(neighbours) ~= "table" or #neighbours == 0 then return cur end
  for _ = 1, 512 do
    local r = rng(0, 255)
    if r % 32 == 0 then
      local dest = require("src.world.Gen2Roam119").pick(roam, jump and jump.count, playerMap,
        function(n) return rng(0, n - 1) end)
      return dest or cur
    end
    local idx = r % 4
    if idx < #neighbours then
      local cand = neighbours[idx + 1]
      if cand ~= lastMap then return cand end
    end
  end
  return cur
end

function M.update(game, save, playerMap, rng)
  if not (type(save) == "table" and save.g2RoamReleased) then return false end
  local roam, jump = tables(game, "roam"), tables(game, "jumpRoam")
  if not roam then return false end
  for _, name in ipairs(ordered(save)) do
    local info = save.g2Roam[name]
    local dest = M.step(roam, jump, info.mapId, save.g2RoamLast120, playerMap, rng)
    if dest and dest ~= info.mapId then
      info.mapId = dest
      info.landmark = landmarkOf(game, dest) or info.landmark
    end
  end
  M.backup(save, playerMap)
  return true
end

function M.jump(game, save, playerMap, rng)
  if not (type(save) == "table" and save.g2RoamReleased) then return false end
  local roam, jump = tables(game, "roam"), tables(game, "jumpRoam")
  if not roam then return false end
  rng = rng or rand
  for _, name in ipairs(ordered(save)) do
    local info = save.g2Roam[name]
    local dest = require("src.world.Gen2Roam119").pick(roam, jump and jump.count, playerMap,
      function(n) return rng(0, n - 1) end)
    if dest then
      info.mapId = dest
      info.landmark = landmarkOf(game, dest) or info.landmark
    end
  end
  M.backup(save, playerMap)
  return true
end

-- which MapSetupScript an arrival ran
function M.setupFor(R, ow, opts)
  local via = opts and opts.via
  local moves = R.moves or {}
  if via == "fly" then return moves.fly end
  if via == "teleport" then return moves.teleport end
  if via == "dig" then return moves.dig end
  if via == "connection" or (opts and opts.seamless and via ~= "reload") then return "connection" end
  if via == "warp" then
    if ow and ow.g2ScriptWarp120 then return "warp" end
    return "door"
  end
  return nil
end

-- a script's `warp` / `warpfacing` is MAPSETUP_WARP: mark it for the arrival
local hooked = false
local function hookScriptWarp()
  if hooked then return end
  hooked = true
  local ok, Commands = pcall(require, "src.script.Commands")
  if not (ok and Commands) then return end
  pcall(require, "src.script.Gen2Commands")
  local raw = Commands.g2_warp
  if type(raw) ~= "function" then return end
  Commands.g2_warp = function(ctx, ...)
    local ow = ctx and ctx.overworld
    if ow then ow.g2ScriptWarp120 = true end
    return raw(ctx, ...)
  end
end
M.hookScriptWarp = hookScriptWarp

-- OverworldState:setMap: true when the arrival was handled here (the older
-- every-map-change updater then stays out of it)
function M.onArrive(game, save, mapId, opts, ow)
  hookScriptWarp()
  local R = M.rules(game)
  if not R then return false end
  local setup = M.setupFor(R, ow, opts)
  if ow then ow.g2ScriptWarp120 = nil end
  -- the landmarks the Pokegear map reads stay fresh either way
  pcall(function()
    require("src.script.Gen2Commands").g2_ensure_roam_landmarks({ save = save, game = game })
  end)
  local act = setup and R.setups and R.setups[setup]
  if act == "update" then M.update(game, save, mapId)
  elseif act == "jump" then M.jump(game, save, mapId) end
  return true
end

-- OverworldState:afterBattle: BattleEnd_HandleRoamMons
function M.afterBattle(game, battle, result, rng)
  local R = M.rules(game)
  local save = game and game.save
  if not (R and R.battle and type(save) == "table" and save.g2RoamReleased) then return false end
  rng = rng or (battle and battle.rng) or rand
  local here = game.overworld and game.overworld.map and game.overworld.map.id
  if battle and battle.roamer and battle.roamer ~= "gen3" and battle.roamer ~= "gen4" and battle.roamer ~= "gen5" then
    local enemy = battle.enemy
    local hp = enemy and enemy.mon and enemy.mon.hp or 0
    if result == "caught" or result == "win" or hp <= 0 then return true end
    -- Polished: the status beside the HP (the toxic bit dropped)
    if R.battle.status then
      local info = require("src.world.RoamMons").entry(save, battle.roamer)
      if info then info.status = enemy.mon.status end
    end
    M.update(game, save, here, rng)
    return true
  end
  if rng(0, 255) % ((R.battle.mask or 15) + 1) ~= 0 then return true end
  M.update(game, save, here, rng)
  return true
end

-- the parts of a Polished beast its slot keeps (before the battler is built)
local KEEP = { "pcPersonality", "pcNature", "pcAbility", "shiny", "gender", "form" }
function M.beforeBattler(game, wild, opts)
  local R = M.rules(game)
  if not (R and R.extra and wild and opts and opts.roamer) then return end
  local info = require("src.world.RoamMons").entry(game.save, opts.roamer)
  if not info then return end
  if type(info.extra120) == "table" then
    for _, k in ipairs(KEEP) do
      if info.extra120[k] ~= nil then wild[k] = info.extra120[k] end
    end
    -- LoadEnemyWildmon: the slot's status on every later meeting
    if R.battle and R.battle.status and info.status then opts.roamerStatus = info.status end
  else
    local keep = {}
    for _, k in ipairs(KEEP) do keep[k] = wild[k] end
    info.extra120 = keep
  end
end

return M
