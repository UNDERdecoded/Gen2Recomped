-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: THE HACKS' EFFECTS THAT HAD NO HANDLER.
--
-- Polished Crystal and Prism added effects Crystal never had (Bulk Up, Calm
-- Mind, Dragon Dance, Shell Smash, Close Combat, Laughing Gas, Metallurgy
-- ...).  Until now tools/polished_tables.py and tools/prism_symbols.py mapped
-- them to NO_ADDITIONAL_EFFECT, so the move did nothing.  The ones whose
-- behaviour a shared handler already has (Will-O-Wisp, Hail, Trick ...) are
-- mapped onto it there; the rest run here, driven by what the cartridge's own
-- effect script says (field.gen2RomTables.effects130, read by
-- src/import/Gen2Effects130.lua):
--
--   ROM_STATS130_EFFECT      a status move: the script's stat rows, in order
--                            (Prism Growth: its sun rows when the sun is up)
--   ROM_STATS_HIT130_EFFECT  a damaging move: the rows after the damage
--                            (Close Combat's own drops, Flame Charge's
--                            effect-chance Speed, Laughing Gas's two drops)
--   KNOCK_OFF130_EFFECT      Polished's DoKnockOff: x1.5 while the target can
--                            lose its item, then the item is knocked off
--   CHANGE_TYPE130_EFFECT    Prism's ChangeType (Metallurgy, Vaporize)
--   SLEEP_SIDE130_EFFECT     effectchance + sleep after the hit
--   FREEZE130_EFFECT         a freeze STATUS move (DoFreeze)
--   FREEZE_BURN130_EFFECT    Prism: effect chance, then freeze or burn 50/50
--   LEECH_HIT130_EFFECT      Prism Spring Buds: the hit, then LeechSeed
--
-- Merged into the move-effect records through Gen3MoveEffects' tables (a
-- name already defined anywhere wins).  Nothing here holds cartridge data.
local Strings = require("src.core.Strings")

local M = { primary = {}, secondary = {}, full = {}, accuracyChecked = {} }

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

local function tables(battle)
  local f = battle and battle.data and battle.data.field
  return f and f.gen2RomTables and f.gen2RomTables.effects130 or nil
end

-- the cartridge's script for this move, by its effect byte
function M.effectOf(battle, move)
  local T = tables(battle)
  if not (T and move) then return nil end
  local idx = T.moves and T.moves[tonumber(move.index) or -1]
  return idx and T.byIndex and T.byIndex[idx] or nil
end

local WEATHER_IDS = { [1] = "RAIN", [2] = "SUN", [3] = "SANDSTORM", [4] = "HAIL" }
M.WEATHER_IDS = WEATHER_IDS

local function changeStage(battle, who, stat, delta, fromEnemy)
  return require("src.battle.MoveEffects").changeStage(battle, who, stat, delta, fromEnemy)
end

-- the rows a status move applies (nil: no script found)
function M.statusRows(battle, e)
  if not (e and e.rows) then return nil end
  local rows = e.rows
  if e.weather then
    local W = require("src.battle.Weather")
    if W.current(battle) == WEATHER_IDS[e.weather.id] then rows = e.weather.rows end
  end
  return rows
end

M.primary.ROM_STATS130_EFFECT = function(battle, user, target, move)
  local rows = M.statusRows(battle, M.effectOf(battle, move))
  if not rows then return { Strings("But, it failed!") } end
  local out, moved = {}, false
  for _, r in ipairs(rows) do
    local who = r.self and user or target
    local before = who.stages[r.stat] or 0
    for _, line in ipairs(changeStage(battle, who, r.stat, r.stages, not r.self)) do
      if not tostring(line):find("Nothing happened", 1, true) then out[#out + 1] = line end
    end
    if (who.stages[r.stat] or 0) ~= before then moved = true end
  end
  if not moved and #out == 0 then return { Strings("Nothing happened!") } end
  return out
end

M.full.ROM_STATS_HIT130_EFFECT = {
  afterDamage = function(ctx, dealt)
    local e = M.effectOf(ctx.battle, ctx.move)
    if not (e and e.rows) or (dealt or 0) <= 0 then return end
    local battle, user, target = ctx.battle, ctx.user, ctx.target
    local rolled
    for _, r in ipairs(e.rows) do
      if r.after then
        local who = r.self and user or target
        if who.mon.hp <= 0 then goto continue end
        if not r.self and target.substituteHP then goto continue end
        if r.chance then
          if rolled == nil then
            local odds = tonumber(ctx.move.effectChance) or 0
            if odds <= 0 then odds = 256 end
            rolled = battle.rng(0, 255) < odds
          end
          if not rolled then goto continue end
        end
        -- round 135: a drop on the target is the foe's doing (Prism's Competitive)
        local ME135 = require("src.battle.MoveEffects")
        ME135.foeCaused135 = (not r.self) or nil
        local okL, lines = pcall(changeStage, battle, who, r.stat, r.stages, false)
        ME135.foeCaused135 = nil
        if not okL then error(lines, 0) end
        for _, line in ipairs(lines) do
          if not tostring(line):find("Nothing happened", 1, true) then battle:sayNext(line) end
        end
      end
      ::continue::
    end
  end,
}

-- POLISHED DoKnockOff: OpponentCanLoseItem, then damage + damage / 2
do
  local base
  M.full.KNOCK_OFF130_EFFECT = {
    powerMultiplier = function(ctx)
      local mon = ctx.target.mon
      local id = mon.item or mon.heldItem
      if id and not require("src.battle.Abilities").keepsItem(ctx.target) then return 1.5 end
      return 1
    end,
    afterDamage = function(ctx, dealt)
      base = base or require("src.battle.Gen3MoveEffects").full.KNOCK_OFF_EFFECT
      if base and base.afterDamage then return base.afterDamage(ctx, dealt) end
    end,
  }
end

-- PRISM ChangeType: user (Metallurgy) or target (Vaporize) takes the type
M.primary.CHANGE_TYPE130_EFFECT = function(battle, user, target, move)
  local e = M.effectOf(battle, move)
  local ct = e and e.changeType
  if not ct then return { Strings("But, it failed!") } end
  local who = ct.target and target or user
  local t = who.curTypes or {}
  local t1, t2 = t[1], t[2] or t[1]
  local pure
  if t1 == ct.type then
    if t2 == ct.type then return { Strings("But, it failed!") } end
    t2, pure = ct.type, true
  elseif t2 == ct.type then
    t1, pure = ct.type, true
  else
    t2, pure = ct.type, false
  end
  who.curTypes = { t1, t2 }
  local line = ct.texts and ct.texts[(pure and 0 or 2) + (ct.target and 2 or 1)]
  local typeName = ct.type
  if line then
    line = line:gsub("{USER}", displayName(user)):gsub("{TARGET}", displayName(target))
      :gsub("{RAM:wStringBuffer1}", typeName)
    return { line }
  end
  return { Strings("%s\nis now %s-type!", displayName(who), typeName) }
end

local function inflict(battle, target, status, move, secondary)
  return require("src.battle.StatusRegistry").inflict(battle, target, status,
    { moveType = move and move.type, source = move and move.id, secondary = secondary })
end

local function odds(move)
  local n = tonumber(move and move.effectChance) or 0
  return n > 0 and n or 256
end

M.secondary.SLEEP_SIDE130_EFFECT = function(battle, user, target, move)
  if target.substituteHP or target.mon.status then return {} end
  if battle.rng(0, 255) >= odds(move) then return {} end
  return inflict(battle, target, "SLP", move, true)
end

M.secondary.FREEZE_BURN130_EFFECT = function(battle, user, target, move)
  if target.substituteHP or target.mon.status then return {} end
  if battle.rng(0, 255) >= odds(move) then return {} end
  -- BattleRandom and 1: the StatusFunctionJumptable's first two rows
  local status = (battle.rng(0, 255) % 2 == 0) and "FRZ" or "BRN"
  return inflict(battle, target, status, move, true)
end

M.primary.FREEZE130_EFFECT = function(battle, user, target, move)
  if target.mon.status then return { Strings("But, it failed!") } end
  local msgs = inflict(battle, target, "FRZ", move, false)
  if #msgs == 0 then return { Strings("But, it failed!") } end
  return msgs
end
M.accuracyChecked.FREEZE130_EFFECT = true

M.full.LEECH_HIT130_EFFECT = {
  afterDamage = function(ctx, dealt)
    if (dealt or 0) <= 0 or ctx.target.mon.hp <= 0 then return end
    local fn = require("src.battle.MoveEffects").primary.LEECH_SEED_EFFECT
    if not fn then return end
    for _, line in ipairs(fn(ctx.battle, ctx.user, ctx.target, ctx.move) or {}) do
      if not tostring(line):find("failed", 1, true) then ctx.battle:sayNext(line) end
    end
  end,
}

-- into Gen3MoveEffects' tables, which MoveEffects merges (non-destructive)
function M.mergeInto(G3)
  for _, kind in ipairs({ "primary", "secondary", "full" }) do
    G3[kind] = G3[kind] or {}
    for id, v in pairs(M[kind]) do if G3[kind][id] == nil then G3[kind][id] = v end end
  end
  G3.accuracyChecked = G3.accuracyChecked or {}
  for id in pairs(M.accuracyChecked) do G3.accuracyChecked[id] = true end
end

return M
