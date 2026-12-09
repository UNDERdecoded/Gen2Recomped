-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 135: WHO IS OFF THE GROUND, by the cartridge's own
-- CheckAirborne_GotAbility and the code around it (field.gen2RomTables.
-- polishedItems135, src/import/Gen2Parity135.lua):
--
--   airborne   the grounding held effect (Iron Ball) answers "grounded" before
--              anything else; then a Flying type (unless the caller skips the
--              type check), the floating held effect (Air Balloon), the
--              floating ability (Levitate)
--   Ground     CheckTypeMatchup: a Ground move against an airborne target does
--              nothing.  Polished's TypeMatchups has NO Ground-on-Flying row --
--              the immunity lives here -- so before this round a Flying type
--              took Earthquake at neutral in the port.  Ring Target's effect or
--              an inverse battle skip the Flying check (inverse: the chart's
--              own Ground-on-Flying row then counts).  An Iron Ball grounds a
--              Levitate holder and a Flying type alike.
--   hazards    SpikesDamage_GotAbility: airborne skips Spikes and Toxic Spikes;
--              the boots' held effect skips every hazard; the balloon is
--              announced after the hazards (HandleEntryItems)
--   the pop    BattleCommand_posthiteffects: a hit that leaves the target
--              standing and its substitute down pops the balloon, its line,
--              then the item is consumed
--   speed      GetSpeed: paralysis halves (by the ROM's mod) unless the user
--              has the paralysis ability (Quick Feet); the Iron Ball's mod;
--              the choice item's speed variant (Choice Scarf)
-- Off Polished Crystal, or on a cache without the table, every entry point
-- answers nil and the caller keeps its own path.
local M = {}

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() == "polishedcrystal" or false
end

local function dataOf(battle)
  local d = battle and battle.data
  if type(d) == "table" then return d end
  local D = package.loaded["src.core.Data"]
  return type(D) == "table" and D or nil
end

local function tables(battle)
  if not isPolished() then return nil end
  local data = dataOf(battle)
  local f = data and data.field
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.polishedItems135
  return type(t) == "table" and t or nil
end
M.tables = tables

local function heldOf(data, b)
  local mon = b and b.mon
  local id = mon and (mon.item or mon.heldItem)
  local def = id and data and data.items and data.items[id]
  if type(def) ~= "table" then return nil, 0 end
  return tonumber(def.heldEffect), tonumber(def.heldParam) or 0, def
end
M.heldOf = heldOf

local function abilityOf(data, b)
  if not (b and b.mon) or b._pcAbilityOff then return 0 end
  local ok, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
  if not ok then return 0 end
  local okA, id = pcall(H.abilityId, data, b.mon)
  return okA and tonumber(id) or 0
end
M.abilityOf = abilityOf

local function typeName(data, id)
  local ids = data and data.type_chart and data.type_chart.ids
  return ids and ids[id] or nil
end

local function isType(b, name)
  for _, t in ipairs(b and b.curTypes or {}) do if t == name then return true end end
  return false
end

local function mulMod(v, mod)
  mod = tonumber(mod)
  if not mod then return v end
  local n, d = math.floor(mod / 16), mod % 16
  if d == 0 then return v end
  return math.floor(v * n / d)
end
M.mulMod = mulMod

-- CheckAirborne_GotAbility: 0 grounded, else the ROM's code (Flying type,
-- balloon, Levitate).  skipType = the caller's d != 0.
function M.airborne(battle, b, skipType)
  local T = tables(battle)
  if not (T and b and b.mon) then return nil end
  local data = dataOf(battle)
  local he = heldOf(data, b)
  if he and he == T.groundEffect then return 0 end
  if not skipType and isType(b, "FLYING") then return T.flyingCode or 5 end
  if he and he == T.floatEffect then return T.floatCode or 1 end
  if T.floatAbility and abilityOf(data, b) == T.floatAbility then return T.levitateCode or 3 end
  return 0
end

-- Damage.compute, before the ability blocks: "immune" (a Ground move on an
-- airborne target; `ability` is the floating ability's slug when that is
-- what held it up), "grounded" (Levitate / Flying do not count), or nil
-- (not a Ground move, not Polished)
function M.groundCheck(attacker, defender, move, opts)
  local battle = { data = opts and opts.data }
  local T = tables(battle)
  if not (T and move and defender and defender.mon) then return nil end
  local data = dataOf(battle)
  local ground = typeName(data, T.groundType or 4) or "GROUND"
  if move.type ~= ground then return nil end
  local he = heldOf(data, defender)
  local skip = (T.ringEffect and he == T.ringEffect)
  -- the inverse battle (wBattleType == inverseBattleType): Gen2PolishedBattle.arm
  -- swaps TypeChart onto InverseTypeMatchups for the battle, and that chart is
  -- the only one of the two with a Ground-on-Flying row -- the cartridge's
  -- own normal chart has none (above)
  if T.inverseBattleType and not skip then
    local okC, TC = pcall(require, "src.battle.TypeChart")
    local okR, rows = false, nil
    if okC then okR, rows = pcall(TC.rows, ground, { "FLYING" }) end
    if okR and type(rows) == "table" and #rows > 0 then skip = true end
  end
  local code = M.airborne(battle, defender, skip)
  if code == nil then return nil end
  if code == 0 then return "grounded" end
  if code == (T.levitateCode or 3) then return "immune", "LEVITATE" end
  return "immune"
end

-- the Gen 2 hazards' "is it on the ground" (Gen2Battle132 / Gen2HackEffects131
-- grounded()): true / false on Polished, nil elsewhere
function M.grounded(battle, b)
  local code = M.airborne(battle, b, false)
  if code == nil then return nil end
  return code == 0
end

-- SpikesDamage_GotAbility's `ret z` on the boots: true = no hazard at all
function M.bootsSkip(battle, b)
  local T = tables(battle)
  if not (T and T.bootsEffect and b) then return false end
  local he = heldOf(dataOf(battle), b)
  return he ~= nil and he == T.bootsEffect
end

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

local function fill(text, user, target, item)
  if type(text) ~= "string" then return nil end
  local s = text:gsub("{USER}", function() return user and displayName(user) or "" end)
  s = s:gsub("{TARGET}", function() return target and displayName(target) or "" end)
  s = s:gsub("{RAM:wStringBuffer1}", function() return item or "" end)
  s = s:gsub("\012", "\v")
  return s
end
M.fill = fill

local function itemName(def)
  local n = def and (def.name or def.key) or ""
  return tostring(n)
end

-- HandleEntryItems: the balloon announced on arrival (after the hazards)
function M.onEntry(battle, b)
  local T = tables(battle)
  if not (T and b and b.mon and b.mon.hp > 0) then return end
  -- SpikesDamage_GotAbility returns before HandleEntryItems on the boots
  if M.bootsSkip(battle, b) then return end
  local he, _, def = heldOf(dataOf(battle), b)
  if he and he == T.floatEffect and T.notifyText then
    battle:sayNext(fill(T.notifyText, b, nil, itemName(def)))
  end
end

-- BattleCommand_posthiteffects: the balloon pops on a hit the target survives
-- with no substitute up (EffectRegistry, after the contact abilities)
function M.afterHit(battle, user, target)
  local T = tables(battle)
  if not (T and target and target.mon and target.mon.hp > 0) then return end
  if target.substituteHP then return end
  local he = heldOf(dataOf(battle), target)
  if not (he and he == T.floatEffect) then return end
  if T.popText then battle:sayNext(fill(T.popText, user, target)) end
  local mon = target.mon
  mon.item, mon.heldItem = nil, nil
end

-- GetSpeed: the paralysis divisor TurnOrder uses (nil = no penalty), or the
-- caller's when this is not Polished
function M.parDiv(battler, div)
  local T = tables(nil)
  if not (T and T.parMod) then return div end
  if T.parAbility and abilityOf(dataOf(nil), battler) == T.parAbility then return nil end
  local n, d = math.floor(T.parMod / 16), T.parMod % 16
  if n ~= 1 or d == 0 then return div end
  return d
end

-- GetSpeed's held-item arm, on the finished speed
function M.speed(battler, battle, spd)
  local T = tables(battle)
  if not (T and battler and battler.mon) then return spd end
  local he, param = heldOf(dataOf(battle), battler)
  if not he then return spd end
  if he == T.groundEffect and T.groundSpeedMod then
    return math.max(1, mulMod(spd, T.groundSpeedMod))
  end
  if T.choiceEffect and he == T.choiceEffect and param == T.choiceParam and T.choiceSpeedMod then
    return math.max(1, mulMod(spd, T.choiceSpeedMod))
  end
  return spd
end

-- SpikesDamage_GotAbility around the Gen 2 hazards (Gen2Battle132.onSwitchIn,
-- already wrapped by round 133): the boots skip them all, the balloon is
-- announced after them.  Installed from Gen2PrismAbilities135.install.
local installed = false
function M.install()
  if installed then return end
  installed = true
  local B132 = require("src.battle.Gen2Battle132")
  local base = B132.onSwitchIn
  B132.onSwitchIn = function(battle, b)
    if not tables(battle) then return base(battle, b) end
    if not (b and b.mon and b.mon.hp > 0) then return base(battle, b) end
    if M.bootsSkip(battle, b) then return true end
    local r = base(battle, b)
    if r and b.mon and b.mon.hp > 0 then M.onEntry(battle, b) end
    return r
  end
end

return M
