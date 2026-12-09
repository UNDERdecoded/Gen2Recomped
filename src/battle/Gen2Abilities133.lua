-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 133: PRISM'S ABILITIES AT BATTLESTATE'S ABILITY SEAMS, AND POLISHED
-- CRYSTAL'S ABILITY BANNER.  Installed once from the end of BattleState.lua;
-- every wrapper hands straight back to what it wraps off Prism (and, for the
-- banner, off Polished), so no other cartridge sees a difference.
--
-- PRISM (src/battle/Gen2PrismAbilities133.lua has the tables and the rules
-- of which ability a mon has):
--   Abilities.of             the ROM's ability names, slugged
--   Abilities.blocks         GetAbilityDamageModifier's "none" rows
--   Abilities.defenceMultiplier  no Hoenn Thick Fat (Prism halves the matchup)
--   Abilities.curesOnSwitchOut   Natural Cure works on the way in instead
--   Gen2PolishedAbilityHooks.damage  the "half" rows, Technician / Iron Fist
--                            / Sharpness / Reckless / Rivalry (base power)
--   BattleState:abilitySwitchIn / :abilityOnContact / :abilityAbsorb /
--   :abilityEndOfTurn        CheckAbilityOnMonEntrance, ContactAbilityEffect,
--                            CheckAbilityImmunities, EndTurn_Abilities with
--                            the cartridge's own lines
-- POLISHED: the "X's ABILITY!" line becomes PerformAbilityGFX's banner
-- (src/battle/Gen2PolishedBanner133.lua).
local P = require("src.battle.Gen2PrismAbilities133")

local M = {}
local installed = false

local function Strings(...) return require("src.core.Strings")(...) end

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

local function foesOf(battle, b)
  local out = {}
  if battle.sides then
    local side = battle.sides[b.isPlayer and 2 or 1]
    for _, x in ipairs(side and side.battlers or {}) do
      if x and x.mon and x.mon.hp > 0 then out[#out + 1] = x end
    end
  end
  if #out == 0 then
    local f = b.isPlayer and battle.enemy or battle.player
    if f and f.mon and f.mon.hp > 0 then out[1] = f end
  end
  return out
end

local function maxHp(b)
  local m = b.mon
  return (m.stats and m.stats.hp) or m.maxHp or 1
end

local function abilityName(data, b)
  local id = P.idOf(b)
  return P.name(data, id) or ""
end

-- a ROM line, or nil when the cache has none
local function rom(battle, key, fills)
  local t = P.text(battle.data, key)
  if not t then return nil end
  return P.line(t, fills)
end

-- a stat change with Prism's ability line in place of the move's
local function abilityStage(battle, who, stat, delta, holder, data)
  local cur = who.stages and who.stages[stat] or 0
  local ME = require("src.battle.MoveEffects")
  local msgs = ME.changeStage(battle, who, stat, delta, delta < 0)
  local after = who.stages and who.stages[stat] or 0
  if after == cur then
    -- refused by the foe's own ability: AbilityPreventsStatDownsText
    if delta < 0 and require("src.battle.Abilities").refusesStatDrop(who, stat) then
      local line = rom(battle, "AbilityPreventsStatDownsText", {
        TARGET = displayName(who), ["RAM:wStringBuffer1"] = abilityName(data, who),
        ["RAM:wStringBuffer2"] = P.statName(data, stat) or stat })
      if line then battle:sayNext(line) return end
    end
    -- wFailedMessage: the cartridge stays quiet
    return
  end
  -- round 135: a Contrary target's StatDownMessage is DoStatUpMessage for it
  -- (src/battle/Gen2PrismAbilities135.lua lineFor)
  local okC135, line135 = pcall(require("src.battle.Gen2PrismAbilities135").lineFor, battle, who, stat, delta, holder)
  if okC135 and line135 then
    battle:sayNext(line135)
    for i = 2, #(msgs or {}) do battle:sayNext(msgs[i]) end
    return
  end
  local key = delta < 0 and "AbilityStatDropText" or "AbilityStatUpText"
  local line = rom(battle, key, { USER = displayName(holder), ["RAM:wStringBuffer1"] = abilityName(data, holder),
    ["RAM:wStringBuffer2"] = P.statName(data, stat) or stat })
  if line then battle:sayNext(line) else for _, m in ipairs(msgs) do battle:sayNext(m) end end
end

-- ------------------------------------------------------------- entrance
function M.prismSwitchIn(battle, battler, depth)
  local row, E = P.entranceRow(battler)
  if not row then return end
  local data = battle.data
  local foes = foesOf(battle, battler)
  if row.needsFoe and #foes == 0 then return end
  local who = displayName(battler)
  local name = abilityName(data, battler)
  local kind = row.kind
  if kind == "weather" then
    local W = E.weather and E.weather[row.ability]
    if not W or not W.weather then return end
    local Weather = require("src.battle.Weather")
    if Weather.raw and Weather.raw(battle) == W.weather then return end
    Weather.start(battle, W.weather, false)
    -- ApplyWeather: five turns, eight when the user holds the weather's rock
    local turns = E.turns
    if turns and battle.field then
      local n = turns.normal or 5
      local item = battler.mon.item or battler.mon.heldItem
      local def = item and data.items and data.items[item]
      if def and turns.rocks and tonumber(def.index) == turns.rocks[W.weather] then n = turns.rock or n end
      battle.field.weatherTurns = n
    end
    local line = W.text and P.line(W.text, { USER = who })
    battle:sayNext(line or Strings("%s's\n%s!", who, name))
    return
  end
  if kind == "intimidate" then
    for _, f in ipairs(foes) do
      if f.substituteHP then
        -- a substitute takes it: the cartridge's AttackDown fails quietly
      else
        abilityStage(battle, f, "attack", -1, battler, data)
      end
    end
    return
  end
  if kind == "download" then
    local f = foes[1]
    if not f then return end
    local cs = f.curStats or (f.mon and f.mon.stats) or {}
    local def, spd = tonumber(cs.defense) or 0, tonumber(cs.spdef or cs.special) or 0
    abilityStage(battle, battler, spd < def and "spatk" or (spd > def and "attack" or "spatk"), 1, battler, data)
    return
  end
  if kind == "trace" then
    local f = foes[1]
    if not f then return end
    local id = P.idOf(f)
    if not id or id == 0 or id == row.ability then return end
    battler.abilityOverrideId133 = id
    battler.abilityOverride = P.slug(P.name(data, id)) or false
    local line = E.texts and E.texts[row.ability] and P.line(E.texts[row.ability], {
      USER = who, TARGET = displayName(f), ["RAM:wStringBuffer1"] = P.name(data, id) or "" })
    battle:sayNext(line or Strings("%s TRACED\n%s's\n%s!", who, displayName(f), P.name(data, id) or ""))
    -- `jr .do_check`: the copied ability's own entrance runs
    if (depth or 0) < 1 then M.prismSwitchIn(battle, battler, (depth or 0) + 1) end
    return
  end
  if kind == "frisk" then
    local f = foes[1]
    local item = f and (f.mon.item or f.mon.heldItem)
    local def = item and data.items and data.items[item]
    if not def then return end
    local line = E.texts and E.texts[row.ability] and P.line(E.texts[row.ability], {
      USER = who, ["RAM:wStringBuffer1"] = def.name or tostring(item) })
    if line then battle:sayNext(line) end
    return
  end
  if kind == "cureStatus" then
    -- Natural Cure: the status goes on the way in, silently
    if battler.mon.status then
      battler.mon.status = nil
      battler.toxicCounter = nil
      battler.sleepTurns = nil
      if battle.syncShownStatus then battle:syncShownStatus() end
    end
    return
  end
  if kind == "text" then
    local t = E.texts and E.texts[row.ability]
    if t then battle:sayNext(P.line(t, { USER = who })) end
    return
  end
end

-- --------------------------------------------------------------- contact
local function moveIndex(data, move)
  local m = data and data.moves and move and data.moves[move.id]
  return m and tonumber(m.index) or tonumber(move and move.index)
end

function M.prismContact(battle, user, target, move)
  if not (user and target and move) then return end
  if target.substituteHP then return end
  local row, C = P.contactRow(target)
  if not row then return end
  local data = battle.data
  -- UsedContactMove
  if C.moves then
    local idx, hit = moveIndex(data, move), false
    for _, m in ipairs(C.moves) do if m == idx then hit = true break end end
    if not hit then return end
  end
  local rng = battle.rng or love.math.random
  local roll
  if row.ability ~= C.noRoll then
    roll = rng(0, 99)
    if roll >= (C.pct or 30) then return end
  end
  local holder = displayName(target)
  local name = abilityName(data, target)
  if row.kind == "aftermath" then
    -- only when the holder fainted
    if target.mon.hp > 0 or user.mon.hp <= 0 then return end
    local hurt = math.max(1, math.floor(maxHp(user) / (C.aftermathDiv or 4)))
    battle:applyDamage(user, hurt)
    battle:drainNext()
    local line = C.aftermathText and P.line(C.aftermathText, { USER = displayName(user), ["RAM:wStringBuffer1"] = name })
    battle:sayNext(line or Strings("%s's\nhurt by %s!", displayName(user), name))
    if user.mon.hp <= 0 then battle:onFaint(user) end
    return
  end
  if user.mon.hp <= 0 then return end
  local status = row.kind
  if status == "spore" then
    local S = C.spore or {}
    status = S.rest or "SLP"
    for _, cut in ipairs(S) do
      if roll < cut.below then status = cut.kind break end
    end
    -- CheckForSafetyGoggles
    local item = user.mon.item or user.mon.heldItem
    local def = item and data.items and data.items[item]
    if def and tostring(def.name or ""):upper():find("GOGGLES", 1, true) then return end
  end
  if status == "infatuate" then
    if not require("src.pokemon.Pokemon").oppositeGenders(data, user.mon, target.mon) then return end
    if user.infatuated then return end
    local A = require("src.battle.Abilities")
    if A.refusesStatus(user, "INFATUATION") then return end
    user.infatuated = target
    battle:sayNext(Strings("%s fell in love!", displayName(user)))
    return
  end
  local SR = require("src.battle.StatusRegistry")
  local msgs = SR.inflict(battle, user, status, { secondary = true, user = target, source = row.ability })
  if #msgs == 0 then return end
  -- the cartridge's line names the ability (wMoveIsAnAbility)
  local key = ({ PAR = "PrzAbilityText", BRN = "AbilityBurnedText", PSN = "AbilityPoisonText",
                 SLP = "AbilitySleepText" })[status]
  local line = key and rom(battle, key, { USER = holder, TARGET = displayName(user), ["RAM:wStringBuffer1"] = name })
  if line then battle:sayNext(line) else for _, m in ipairs(msgs) do battle:sayNext(m) end end
end

-- --------------------------------------------------------------- absorbs
-- CheckAbilityImmunities: what the "none" row's holder does with the move
function M.prismAbsorb(battle, target, move)
  local data = battle.data
  local slug = require("src.battle.Abilities").of(target)
  local who = displayName(target)
  local name = abilityName(data, target)
  local A = require("src.battle.Abilities")
  local mt = A.normalizeType(move.type)
  if slug == "FLASH_FIRE" and mt == "FIRE" then
    if target.flashFire then return true end
    target.flashFire = true
    local line = P.text(data, "flashFire")
    battle:sayNext(line and P.line(line, { USER = who, TARGET = who }) or Strings("%s's FIRE\nmoves were\npowered up!", who))
    return true
  end
  if (slug == "WATER_ABSORB" and mt == "WATER") or (slug == "VOLT_ABSORB" and mt == "ELECTRIC") then
    local max = maxHp(target)
    local before = target.mon.hp
    target.mon.hp = math.min(max, before + math.max(1, math.floor(max / 4)))
    if target.mon.hp ~= before then battle:drainNext(target, target.mon.hp) end
    local line = rom(battle, "AbilityRestoreHPText", { USER = who, ["RAM:wStringBuffer1"] = name })
    battle:sayNext(line or Strings("%s\nrestored health!", who))
    return true
  end
  if slug == "MOTOR_DRIVE" and mt == "ELECTRIC" then abilityStage(battle, target, "speed", 1, target, data) return true end
  if slug == "LIGHTNINGROD" and mt == "ELECTRIC" then abilityStage(battle, target, "spatk", 1, target, data) return true end
  return false
end

-- -------------------------------------------------------------- end turn
function M.prismEndOfTurn(battle, battler)
  local row = P.endTurnRow(battler)
  if not row then return false end
  if row.handler == "DoSpeedUpCommandWithStatUpMessage" then
    abilityStage(battle, battler, "speed", 1, battler, battle.data)
    return true
  end
  return false
end

-- ---------------------------------------------------------------- damage
local function prismDamage(attacker, defender, move, d, opts)
  local data = opts and opts.data or nil
  local T = P.tables(data)
  if not T or type(d) ~= "number" then return d end
  -- GetAbilityDamageModifier's "half" rows act on the matchup
  local mod = P.immunity(defender, move, data)
  if mod == 1 then d = math.floor(d / 2) end
  -- AbilityBasePowerBoosts
  local id = P.idOf(attacker)
  local slug = id and P.slug(P.name(data, id)) or nil
  local power = tonumber(move.power) or 0
  -- (round 134: with the cartridge's own routine in the import cache the boost
  -- goes on the move power instead -- src/battle/Gen2PrismAbilities134.lua)
  local onPower = require("src.battle.Gen2PrismAbilities134").powerReady(data)
  for _, r in ipairs(not onPower and T.basePower or {}) do
    if r.ability == id then
      local idx = moveIndex(data or (require("src.battle.Gen45Abilities").battle or {}).data or package.loaded["src.core.Data"], move)
      local listed = false
      for _, m in ipairs(r.moves or {}) do if m == idx then listed = true end end
      if slug == "TECHNICIAN" and power > 0 and power <= (r.threshold or 60) then d = math.floor(d * 3 / 2)
      elseif slug == "IRON_FIST" and listed then d = math.floor(d * 6 / 5)
      elseif slug == "SHARPNESS" and listed then d = math.floor(d * 3 / 2)
      elseif slug == "RIVALRY" then
        local Pk = require("src.pokemon.Pokemon")
        local okA, ga = pcall(Pk.genderOf, data, attacker.mon)
        local okB, gb = pcall(Pk.genderOf, data, defender.mon)
        if okA and okB and (ga == "male" or ga == "female") and (gb == "male" or gb == "female") then
          if ga == gb then d = math.floor(d * 5 / 4) else d = math.floor(d * 3 / 4) end
        end
      end
    end
  end
  return d
end
M.prismDamage = prismDamage

-- ---------------------------------------------------------------- install
function M.install(BattleState)
  if installed then return end
  installed = true
  local A = require("src.battle.Abilities")
  local baseOf = A.of
  A.of = function(b)
    if type(b) == "table" and b.abilityOverride == nil and P.isPrism() then
      local s = P.of(b)
      if s ~= nil then return s or nil end
    end
    return baseOf(b)
  end
  local baseBlocks = A.blocks
  A.blocks = function(defender, move, typeMult)
    if P.isPrism() and P.tables() then
      local G = require("src.battle.Gen45Abilities").battle
      return P.immunity(defender, move, G and G.data or nil) == 0 and (tonumber(move and move.power) or 0) > 0
    end
    return baseBlocks(defender, move, typeMult)
  end
  local baseDef = A.defenceMultiplier
  A.defenceMultiplier = function(defender, move, special)
    if P.isPrism() and P.tables() then
      local ab = A.of(defender)
      if ab == "MARVEL_SCALE" and not special and defender.mon and defender.mon.status then return 3, 2 end
      return 1, 1
    end
    return baseDef(defender, move, special)
  end
  local baseCures = A.curesOnSwitchOut
  A.curesOnSwitchOut = function(b)
    if P.isPrism() and P.tables() then return false end
    return baseCures(b)
  end
  local baseSwitch = A.onSwitchIn
  A.onSwitchIn = function(b)
    if P.isPrism() and P.tables() then
      if P.entranceRow(b) then return { kind = "prism133", ability = A.of(b) } end
      return nil
    end
    return baseSwitch(b)
  end
  local baseContact = A.onContact
  A.onContact = function(defender, move)
    if P.isPrism() and P.tables() then
      if P.contactRow(defender) then return { kind = "prism133", ability = A.of(defender) } end
      return nil
    end
    return baseContact(defender, move)
  end
  local baseEnd = A.endOfTurn
  A.endOfTurn = function(b, weather)
    if P.isPrism() and P.tables() then
      if P.endTurnRow(b) then return { kind = "prism133", ability = A.of(b) } end
      local act = baseEnd(b, weather)
      -- Speed Boost / Moody are EndTurn_Abilities' alone
      if act and act.kind == "statUp" then return nil end
      return act
    end
    return baseEnd(b, weather)
  end

  -- the damage hook Damage.compute already calls on every cartridge
  local H = require("src.battle.Gen2PolishedAbilityHooks")
  local baseDamage = H.damage
  H.damage = function(attacker, defender, move, d, opts)
    local out = baseDamage(attacker, defender, move, d, opts)
    if P.isPrism() then out = prismDamage(attacker, defender, move, out, opts) end
    return out
  end

  -- BattleState's seams
  local G45 = require("src.battle.Gen45Abilities")
  local baseG45 = G45.switchInEffect
  G45.switchInEffect = function(battle, battler, act)
    if act and act.kind == "prism133" then M.prismSwitchIn(battle, battler) return true end
    return baseG45(battle, battler, act)
  end
  local baseOnContact = BattleState.abilityOnContact
  BattleState.abilityOnContact = function(self, user, target, move)
    if P.isPrism() and P.tables(self.data) then return M.prismContact(self, user, target, move) end
    return baseOnContact(self, user, target, move)
  end
  local baseAbsorb = BattleState.abilityAbsorb
  BattleState.abilityAbsorb = function(self, target, move)
    if P.isPrism() and P.tables(self.data) then return M.prismAbsorb(self, target, move) end
    return baseAbsorb(self, target, move)
  end
  local baseEOT = BattleState.abilityEndOfTurn
  BattleState.abilityEndOfTurn = function(self, battler)
    if P.isPrism() and P.tables(self.data) and battler and battler.mon and battler.mon.hp > 0 then
      if M.prismEndOfTurn(self, battler) then return end
    end
    return baseEOT(self, battler)
  end
  -- a battler leaving drops whatever Trace gave it
  local baseOut = BattleState.abilitySwitchOut
  BattleState.abilitySwitchOut = function(self, previous)
    if previous then previous.abilityOverrideId133 = nil end
    return baseOut(self, previous)
  end


  -- hazards (field.gen2RomTables.hazards133): Prism's Levitate skips every
  -- hazard and its full Spikes print PrintDidntAffect; Polished's skip ability
  -- (`.Spikes`: ld a, b / cp n / ret z) takes no Spikes damage
  local B132 = require("src.battle.Gen2Battle132")
  local function hz(battle)
    local f = battle and battle.data and battle.data.field
    local t = f and f.gen2RomTables and f.gen2RomTables.hazards133
    return type(t) == "table" and t or nil
  end
  local baseSet = B132.set
  B132.set = function(battle, user, target)
    local r = baseSet(battle, user, target)
    local Z = P.isPrism() and hz(battle)
    if Z and Z.failText and type(r) == "table" and r[1] == Strings("But, it failed!") then
      local line = require("src.battle.Gen2HackEffects131").fill(Z.failText, user, target)
      if line then return { (line:gsub("\f", "\v")) } end
    end
    return r
  end
  local baseHaz = B132.onSwitchIn
  B132.onSwitchIn = function(battle, b)
    local Z = hz(battle)
    if Z and b and b.mon and B132.owns(battle) then
      if P.isPrism() and Z.skipAll and P.idOf(b) == Z.skipAll then return true end
      if Z.spikesSkip and require("src.core.GameVersion").get() == "polishedcrystal" then
        local okH, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
        local id = okH and H.abilityId(battle.data, b.mon)
        if id == Z.spikesSkip then
          -- the other hazard still runs (Toxic Spikes)
          pcall(require("src.battle.Gen2HackEffects131").onSwitchIn, battle, b)
          return true
        end
      end
    end
    return baseHaz(battle, b)
  end

  -- POLISHED: the banner in place of the line
  pcall(function() require("src.battle.Gen2PolishedBanner133").install(BattleState) end)
end

return M
