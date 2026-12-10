-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 132: SPIKES BY THE CARTRIDGE, AND TRICK ROOM'S END LINE.
--
-- SPIKES.  The port gave every Gen 2 cartridge Gold's single layer (and an
-- eighth) with its own "is hurt by SPIKES!" line.  Polished Crystal and Prism
-- stack three layers -- Polished in bits 4-5 of the hazard byte, Get<n>MaxHP
-- picked by layer (an eighth, a sixth, a quarter); Prism in bits 0-1 of the
-- screens byte, max HP / (N - 1 - 2 * layers) -- and each cartridge prints its
-- own lines, Polished after the damage and Gold / Crystal / Prism before it.
-- The hazards also run in the cartridge's order: Polished's Spikes before its
-- Toxic Spikes, Prism's Lava Pool before its Spikes.  All of that is
-- field.gen2RomTables.spikes132 (src/import/Gen2Parity132.lua); without it
-- (a cache imported before round 132) nothing here answers and the old path
-- runs.
--
-- TRICK ROOM.  HandleTrickRoom's end-of-turn line (trickRoomEnd132) replaces
-- the port's own string.  Nothing here holds cartridge data.
local Strings = require("src.core.Strings")

local M = {}

local function gen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

local function H131() return require("src.battle.Gen2HackEffects131") end

local function tables(battle, name)
  return H131().tables(battle, name)
end

local function spikes(battle)
  if not gen2() then return nil end
  local S = tables(battle, "spikes132")
  return type(S) == "table" and tonumber(S.maxLayers) and S or nil
end
M.table = spikes

function M.owns(battle) return spikes(battle) ~= nil end

local function displayName(b) return b.isPlayer and b.name or ("Enemy " .. b.name) end

function M.layers(side)
  if not side or not side.spikes then return 0 end
  if side.spikes == true then return 1 end
  return tonumber(side.spikes) or 0
end

-- the divisor of max HP at `layers` layers
function M.divisor(S, layers)
  if S.divisors and #S.divisors > 0 then
    return tonumber(S.divisors[math.max(1, math.min(layers, #S.divisors))])
  end
  if S.formula then
    return (tonumber(S.formula.base) or 10) - (tonumber(S.formula.perLayer) or 2) * layers
  end
  return 8
end

-- BattleCommand_Spikes: nil when this is not a Gen 2 cartridge with the table
function M.set(battle, user, target)
  local S = spikes(battle)
  if not S then return nil end
  local side = battle.sideOf and battle:sideOf(target)
  if not side then return nil end
  local layers = M.layers(side)
  if layers >= S.maxLayers then return { Strings("But, it failed!") } end
  side.spikes = (S.maxLayers == 1) and true or (layers + 1)
  return { H131().fill(S.setText, user, target)
    or Strings("SPIKES were\nscattered all around\nthe foe's side!") }
end

local function grounded(b)
  -- round 135: Polished's CheckAirborne (Air Balloon, Iron Ball; src/battle/Gen2PolishedItems135.lua)
  local okP, pc = pcall(require("src.battle.Gen2PolishedItems135").grounded, nil, b)
  if okP and pc ~= nil then return pc end
  for _, t in ipairs(b.curTypes or {}) do if t == "FLYING" then return false end end
  local okA, A = pcall(require, "src.battle.Abilities")
  if okA and A.of and A.of(b) == "LEVITATE" then return false end
  return true
end

-- the damage a battler arriving on `layers` layers takes
function M.damage(S, maxHp, layers)
  local d = M.divisor(S, layers)
  if not d or d <= 0 then return 0 end
  return math.max(1, math.floor((tonumber(maxHp) or 1) / d))
end

local function spikesOn(battle, b, S)
  local side = battle:sideOf(b)
  local layers = M.layers(side)
  if layers <= 0 or not grounded(b) then return end
  local max = (b.mon.stats and b.mon.stats.hp) or b.mon.hp
  local line = (S.hurtText and (H131().fill(S.hurtText, b, b):gsub("\f", "\v"))) or Strings("%s is hurt\nby SPIKES!", displayName(b))
  if S.textFirst then battle:sayNext(line) end
  battle:applyDamage(b, M.damage(S, max, layers))
  battle:drainNext()
  if not S.textFirst then battle:sayNext(line) end
  if b.mon.hp <= 0 then battle:onFaint(b) end
end

-- the Gen 2 hazards on arrival, in the cartridge's order; false when the
-- caller's own paths should run (not Gen 2, or no table)
function M.onSwitchIn(battle, b)
  local S = spikes(battle)
  if not S then return false end
  if not (b and b.mon and b.mon.hp > 0 and battle.sideOf and battle:sideOf(b)) then return true end
  if S.otherAfter == false then pcall(H131().onSwitchIn, battle, b) end
  if b.mon.hp > 0 then spikesOn(battle, b, S) end
  if S.otherAfter ~= false and b.mon.hp > 0 then pcall(H131().onSwitchIn, battle, b) end
  return true
end

-- HandleTrickRoom's line, nil when the cartridge has none
function M.trickRoomEnded(battle)
  if not gen2() then return nil end
  local t = tables(battle, "trickRoomEnd132")
  -- a para (\f) in a battle box reads as a scroll here
  return type(t) == "table" and type(t.text) == "string" and (t.text:gsub("\f", "\v")) or nil
end

return M
