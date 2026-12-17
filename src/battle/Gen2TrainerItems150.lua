-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 150: A TRAINER'S ITEMS (AI_TryItem, engine/battle/ai/items.asm).
--
-- The port's class AI (src/battle/TrainerAI.lua) only knew Red / Blue's
-- OPP_* classes, so a Gold / Silver / Crystal / Polished trainer never used
-- the two items TrainerClassAttributes gives its class -- and the
-- "<ENEMY> used <ITEM> on <MON>!" line round 148 decoded could never print.
-- This runs AI_TryItem's walk before the trainer picks a move:
--   * only while the active mon is the highest level the trainer has
--     (.IsHighestLevel)
--   * AI_Items' rows in order; a row the trainer holds runs its handler:
--     HealItem (the class's flag byte: context use = above half -> no,
--     below a quarter -> yes, else a roll; plain = below half and below a
--     quarter, or a roll), Status (Full Heal: a status, then the flag byte
--     and rolls, toxic or sleep / freeze), XItem (first turn out or not, the
--     flag byte and rolls), Full Restore (heal, else status)
--   * a used item leaves its slot empty (`xor a / ld [de], a`)
-- The rows, the flag bits, the roll thresholds, the heal amounts and every
-- class's items are field.gen2RomTables.trainerItems150
-- (src/import/Gen2Parity150.lua); the walk is the routine's control flow.
-- NOT PORTED: the switch half (AI_SwitchOrTryItem's SWITCH_* flags /
-- CheckAbleToSwitch), Prism (its AI_Items handlers carry no labels).
local M = {}

function M.tables(data)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = data and data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.trainerItems150
  if type(T) ~= "table" or type(T.rows) ~= "table" or type(T.classes) ~= "table" then return nil end
  return T
end

local function itemByIndex(data, n)
  for id, it in pairs(data.items or {}) do
    if type(it) == "table" and tonumber(it.index) == n then return id, it end
  end
  return nil
end

-- the class number TrainerClassAttributes is indexed by (class - 1)
function M.classOf(battle)
  local data = battle.data
  local t = battle.trainer
  if not t then return nil end
  local row = data.trainers and (data.trainers[battle.oppClass] or data.trainers[t.class] or data.trainers[t.id])
  return row and tonumber(row.index) or tonumber(t.classIndex)
end

-- the two items the class carries, once per battle (GetTrainerAttributes)
function M.slots(battle, T)
  if battle.g2items150 then return battle.g2items150 end
  local c = M.classOf(battle)
  local row = c and (T.classes[c] or T.classes[tostring(c)])
  battle.g2items150 = { row and row[1] or 0, row and row[2] or 0, flags = row and row[3] or 0 }
  return battle.g2items150
end

local function bit(v, n) return math.floor((v or 0) / 2 ^ n) % 2 == 1 end
local function rand(battle) return battle.rng and battle.rng(0, 255) or math.random(0, 255) end

-- the handler's operands, `n`th of a kind
local function opn(list, kind, n)
  local k = 0
  for _, o in ipairs(list or {}) do
    if o[kind] ~= nil then k = k + 1 if k == n then return o[kind] end end
  end
  return nil
end

-- AICheckEnemyHalfHP / QuarterHP: carry = HP above the fraction
local function above(mon, div) return (mon.hp or 0) * div > (mon.stats and mon.stats.hp or 0) end

local function healItem(battle, T, F)
  local H = T.handlers.HealItem
  local mon = battle.enemy.mon
  if bit(F, opn(H, "bit", 1) or 6) then
    -- .CheckHalfOrQuarterHP
    if above(mon, 2) then return false end
    if not above(mon, 4) then return true end
    return rand(battle) < (opn(H, "cp", 3) or 50)
  end
  if above(mon, 2) then return false end
  if bit(F, opn(H, "bit", 2) or 5) then
    -- .CheckQuarterHP
    if above(mon, 4) then return false end
    return not (rand(battle) < (opn(H, "cp", 2) or 50))
  end
  if not above(mon, 4) then return true end
  return rand(battle) < (opn(H, "cp", 1) or 128)
end

local function status(battle, T, F)
  local S = T.handlers.Status
  local enemy = battle.enemy
  local st = enemy.mon.status
  if not st or st == "" then return false end
  if not bit(F, opn(S, "bit", 1) or 6) then
    if bit(F, opn(S, "bit", 2) or 4) then return true end
    return rand(battle) < (opn(S, "cp", 1) or 50)
  end
  -- .StatusCheckContext: badly poisoned for a while -> a roll
  if (enemy.toxicCounter or 0) >= 4 and enemy.toxic then
    if rand(battle) < (opn(S, "cp", 2) or 128) then return true end
  end
  -- .FailToxicCheck: `and mask` of the status byte (sleep counter / freeze ...)
  local s = tostring(st):upper()
  return s == "SLP" or s == "FRZ"
end

local function xItem(battle, T, F)
  local X = T.handlers.XItem
  if (battle.enemy.turnsOut or 0) == 0 then
    if bit(F, opn(X, "bit", 1) or 4) then return true end
    if rand(battle) < (opn(X, "cp", 1) or 128) then return false end
    if bit(F, opn(X, "bit", 2) or 6) then return true end
    if rand(battle) < (opn(X, "cp", 2) or 128) then return false end
    return true
  end
  if not bit(F, opn(X, "bit", 3) or 4) then return false end
  return rand(battle) < (opn(X, "cp", 3) or 50)
end

local HEAL_KINDS = { Potion = true, SuperPotion = true, HyperPotion = true, MaxPotion = true }

-- the handler's verdict: true = use it
function M.wants(battle, T, kind, F)
  if HEAL_KINDS[kind] then return healItem(battle, T, F) end
  if kind == "FullRestore" then
    if healItem(battle, T, F) then return true end
    if not bit(F, opn(T.handlers.FullRestore, "bit", 1) or 6) then return false end
    return status(battle, T, F)
  end
  if kind == "FullHeal" then return status(battle, T, F) end
  if kind and kind:match("^X") or kind == "GuardSpec" or kind == "DireHit" then return xItem(battle, T, F) end
  return false
end

-- AI_TryItem: { special = "aiItem", gen2item150 = {...} } or nil
function M.action(battle)
  if battle.kind ~= "trainer" or battle.link or battle.towerBattle or battle.arena then return nil end
  local T = M.tables(battle.data)
  if not T then return nil end
  local enemy = battle.enemy
  if not (enemy and enemy.mon) then return nil end
  local S = M.slots(battle, T)
  if (S[1] or 0) == 0 and (S[2] or 0) == 0 then return nil end
  -- .IsHighestLevel
  local top = 0
  for _, m in ipairs(battle.enemyParty or {}) do top = math.max(top, tonumber(m.level) or 0) end
  if (tonumber(enemy.mon.level) or 0) < top then return nil end
  for _, row in ipairs(T.rows) do
    local slot = (S[1] == row.item and 1) or (S[2] == row.item and 2) or nil
    if slot and row.kind and M.wants(battle, T, row.kind, S.flags) then
      S[slot] = 0
      local id, it = itemByIndex(battle.data, row.item)
      return { special = "aiItem", item = id, gen2item150 = { kind = row.kind, name = it and it.name or tostring(row.item) } }
    end
  end
  return nil
end

-- the item's effect (EnemyUsedPotion ... : `ld b, n` heals, Max Potion /
-- Full Restore fill, Full Heal / Full Restore cure, an X item one stage)
-- and the line, which Gen2Enemy148.translate turns into the cartridge's
local XSTAT = { XAttack = "attack", XDefend = "defense", XSpeed = "speed", XSpecial = "special",
  XSpAtk = "spatk", XSpDef = "spdef", XAccuracy = "accuracy" }
function M.apply(battle, action)
  local T = M.tables(battle.data)
  local g = action.gen2item150
  local enemy = battle.enemy
  local mon = enemy.mon
  local kind = g.kind
  local max = mon.stats and mon.stats.hp or mon.hp
  local heal = T and opn(T.handlers[kind], "heal", 1)
  if heal then mon.hp = math.min(max, (mon.hp or 0) + heal)
  elseif kind == "MaxPotion" or kind == "FullRestore" then mon.hp = max end
  if kind == "FullHeal" or kind == "FullRestore" then mon.status = nil enemy.toxicCounter = nil enemy.confused = nil end
  local stat = XSTAT[kind]
  if stat and enemy.stages then enemy.stages[stat] = math.min(6, (enemy.stages[stat] or 0) + 1) end
  if kind == "GuardSpec" then enemy.mist = true end
  if kind == "DireHit" then enemy.focusEnergy = true end
  local Strings = require("src.core.Strings")
  local line = Strings("%s\nused %s!", battle.trainer.name, g.name)
  -- the cartridge's own line (EnemyUsedOnText / its X-item form) with <ENEMY>
  local okT, rom = pcall(require("src.battle.Gen2Enemy148").translate, battle, line)
  return { okT and rom or line }
end

return M
