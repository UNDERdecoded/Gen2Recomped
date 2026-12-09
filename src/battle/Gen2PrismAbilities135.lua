-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM, ROUND 135: what rounds 133/134 left of its abilities, and its
-- hit-chance engine, each as Prism's own code does it.  The numbers come from
-- field.gen2RomTables.prismAbilities135 (src/import/Gen2Parity135.lua); every
-- entry point hands back to what it wraps off Prism or on an older cache.
--
--   Mold Breaker  GetAbility_CheckMoldBreaker: while the OTHER side's ability
--                 is Mold Breaker, an ability on its list counts as none.  The
--                 cartridge's self-checks (GetUserAbility_IgnoreMoldBreaker:
--                 residual, weather, entrance, end of turn, its own stat
--                 changes, the ability lines) still see it -- those run
--                 inside `M.raw` here.
--   Klutz         GetItemHeldEffect answers no held effect for its holder
--   Unburden      UseOpponentItem / Thief set a substatus bit on the holder
--                 when its item goes; GetSpeed doubles while it is set (the
--                 battler record is new on every switch-in, as the bit clears)
--   Tangled Feet  inside the hit chance: the ratio's denominator doubles while
--                 the target is confused
--   Inner Focus   the flinch still lands; at its turn CheckPlayerTurn prints
--                 the ability's line and the move goes ahead
--   Pickup        CheckPickup after a won battle: 10% per holder with empty
--                 hands, the item by the cumulative rows and the level column,
--                 rolled from the last party slot back, printed in party order
--   Competitive   on a secondary drop as well (DoStatDownMessage runs for every
--                 drop the acting side causes; MoveEffects.foeCaused135)
--   Contrary      vs Intimidate: StatDownMessage's ContraryCheckOpp prints
--                 DoStatUpMessage for the holder -- "X's Contrary raised its
--                 Attack!" (Gen2Abilities133's abilityStage asks lineFor)
--   hit chance    BattleCommand_CheckHit: stage ratio row (Keen Eye's clamp),
--                 Tangled Feet, Sand Veil / Snow Cloak in their weather,
--                 BrightPowder, Hustle / Compound Eyes as the rational num/den;
--                 accuracy x num / den as a percentage: >= 100 hits, a roll
--                 0-99 below it hits, equal to it hits by the remainder
local P = require("src.battle.Gen2PrismAbilities133")

local M = {}
local installed = false

M.raw = 0

local function dataOf(data)
  if data then return data end
  local G45 = package.loaded["src.battle.Gen45Abilities"]
  local b = G45 and G45.battle
  if b and b.data then return b.data end
  local D = package.loaded["src.core.Data"]
  if type(D) == "table" and D.field then return D end
  return nil
end

function M.tables(data)
  if not P.isPrism() then return nil end
  data = dataOf(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.prismAbilities135 or nil
  return type(t) == "table" and t or nil
end

local function battleOf()
  local G45 = package.loaded["src.battle.Gen45Abilities"]
  return G45 and G45.battle or nil
end

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

local function foeOf(b)
  local battle = battleOf()
  if not (battle and b) then return nil end
  local f = b.isPlayer and battle.enemy or battle.player
  if f == b then return nil end
  return f
end

-- round 133's idOf without this round's suppression
local baseIdOf

local function rawId(b)
  if not baseIdOf then return P.idOf(b) end
  return baseIdOf(b)
end
M.rawId = rawId

-- true when the foe's Mold Breaker turns b's ability off
function M.suppressed(b, id)
  if M.raw > 0 then return false end
  local T = M.tables()
  local MB = T and T.moldBreaker
  if not (MB and b and b.mon and id and id ~= 0) then return false end
  local on = false
  for _, v in ipairs(MB.list or {}) do if v == id then on = true break end end
  if not on then return false end
  local f = foeOf(b)
  if not (f and f.mon and f.mon.hp and f.mon.hp > 0) then return false end
  return rawId(f) == MB.ability
end

-- run f with the cartridge's IgnoreMoldBreaker reads
local unpack = unpack or table.unpack
local function pack(...) return { n = select("#", ...), ... } end

local function asRaw(f, ...)
  M.raw = M.raw + 1
  local r = pack(pcall(f, ...))
  M.raw = M.raw - 1
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2, r.n)
end
M.asRaw = asRaw

-- ------------------------------------------------------------- Inner Focus
-- BattleState's flinch arm: true = the line was said and the move goes ahead
function M.innerFocus(battle, user)
  local T = M.tables(battle and battle.data)
  local I = T and T.innerFocus
  if not (I and user and user.mon) then return false end
  if P.idOf(user) ~= I.ability then return false end
  local line = I.text and P.line(I.text, { USER = displayName(user) })
  if line then battle:sayNext(line) end
  return true
end

-- ------------------------------------------------------------------ Pickup
local function itemByIndex(data, idx)
  for id, def in pairs(data.items or {}) do
    if type(def) == "table" and tonumber(def.index) == idx then return id, def end
  end
  return nil
end

function M.pickup(battle)
  local T = M.tables(battle and battle.data)
  local K = T and T.pickup
  if not (K and battle.game and battle.game.save) then return end
  -- not in a link battle (WinTrainerBattle's link branch skips it)
  if battle.kind ~= "wild" and battle.kind ~= "trainer" then return end
  local data = battle.data
  local party = battle.game.save.party or {}
  local rng = battle.rng or love.math.random
  local got = {}
  for i = #party, 1, -1 do
    local mon = party[i]
    if mon and not mon.isEgg and not mon.egg then
      local id = P.abilityId(data, mon)
      if id == K.ability and rng(0, 99) < K.chance and not (mon.item or mon.heldItem) then
        local roll = rng(0, 99)
        local row
        for r, thr in ipairs(K.thresholds) do
          if roll < thr then row = r break end
        end
        row = row or #K.thresholds
        local col = math.floor(((tonumber(mon.level) or 1) - 1) / (K.levelStep or 10)) + 1
        local idx = K.items[row] and K.items[row][col]
        local itemId, def = itemByIndex(data, idx)
        if itemId then
          mon.item = itemId
          got[i] = def
        end
      end
    end
  end
  for i = 1, #party do
    local def = got[i]
    if def then
      local mon = party[i]
      local nick = mon.nickname or (data.pokemon[mon.species] and data.pokemon[mon.species].name) or ""
      local line = K.text and P.line(K.text, { ["RAM:wStringBuffer2"] = nick, ["RAM:wStringBuffer1"] = def.name or "" })
      if line then battle:sayNext(line) end
    end
  end
end

-- --------------------------------------------------------- the hit chance
local WEATHER_ID = { RAIN = 1, SUN = 2, SANDSTORM = 3, HAIL = 4 } -- GetWeatherAfterAbilities' values (code constants)

function M.hitChance(move, attacker, defender, accuracyRaw, data, weather)
  local T = M.tables(data)
  local A = T and T.accuracy
  if not (A and move and attacker and defender) then return nil end
  local acc = tonumber(move.accuracy) or 100
  if accuracyRaw then acc = math.floor(accuracyRaw * 100 / 255 + 0.5) end
  -- the stored stages run 1-13 with 7 neutral
  local b = (attacker.stages and attacker.stages.accuracy or 0) + 7
  local c = (defender.stages and defender.stages.evasion or 0) + 7
  if A.keenEye and asRaw(P.idOf, attacker) == A.keenEye and c > A.keenEyeClamp then c = A.keenEyeClamp end
  local idx = A.neutral + b - c
  if idx < 0 then idx = 0 end
  if idx > A.maxIndex then idx = A.maxIndex end
  local row = A.ratios[idx + 1]
  local num, den = row[1], row[2]
  local dId = P.idOf(defender)
  if A.tangledFeet and dId == A.tangledFeet and defender.confusedTurns then den = den * 2 end
  local wid = WEATHER_ID[weather or ""]
  for _, r in ipairs(A.weatherEvasion or {}) do
    if dId == r.ability and wid == r.weather and A.weatherMod then
      num, den = num * A.weatherMod[1], den * A.weatherMod[2]
      break
    end
  end
  if A.itemEffect then
    local HI = require("src.battle.HeldItems")
    local okE, eff = pcall(HI.effect, data, defender)
    if okE and eff == A.itemEffect then num, den = num * A.itemMod[1], den * A.itemMod[2] end
  end
  local uId = asRaw(P.idOf, attacker)
  if A.hustle and uId == A.hustle then
    local cat = move.category or "physical"
    if cat == "physical" then num, den = num * A.hustleMod[1], den * A.hustleMod[2] end
  elseif A.compoundEyes and uId == A.compoundEyes then
    num, den = num * A.compoundMod[1], den * A.compoundMod[2]
  end
  local n = num * acc
  return math.floor(n / den), n % den, den
end

function M.accuracyRoll(move, attacker, defender, rng, accuracyRaw, data, weather)
  local q, r, den = M.hitChance(move, attacker, defender, accuracyRaw, data, weather)
  if q == nil then return nil end
  if q >= 100 then return true end
  rng = rng or love.math.random
  local roll = rng(0, 99)
  if roll < q then return true end
  if roll > q or r == 0 then return false end
  return rng(0, den - 1) < r
end

-- ------------------------------------------------- the Intimidate line
-- Gen2Abilities133's abilityStage: the line for a drop `holder`'s ability
-- caused on `who`, or nil to keep round 133's.  Contrary turns it round.
function M.lineFor(battle, who, stat, delta, holder)
  local T4 = require("src.battle.Gen2PrismAbilities134").tables(battle and battle.data)
  local S = T4 and T4.stats
  if not (S and S.contrary and who and holder and who ~= holder and delta < 0) then return nil end
  if P.idOf(who) ~= S.contrary then return nil end
  local t = P.text(battle.data, "AbilityStatUpText")
  if not t then
    local T = M.tables(battle and battle.data)
    t = T and T.texts and T.texts.AbilityStatUpText
  end
  if not t then return nil end
  local id = rawId(who)
  return P.line(t, { USER = displayName(who), ["RAM:wStringBuffer1"] = P.name(battle.data, id) or "",
    ["RAM:wStringBuffer2"] = P.statName(battle.data, stat) or stat })
end

-- ----------------------------------------------------------------- install
function M.install(BattleState)
  if installed then return end
  installed = true
  -- (Polished: the boots and the balloon around the hazards)
  pcall(function() require("src.battle.Gen2PolishedItems135").install() end)
  -- Mold Breaker: round 133's ability reads, with the list turned off
  baseIdOf = P.idOf
  P.idOf = function(b)
    local id = baseIdOf(b)
    if id and id ~= 0 and M.suppressed(b, id) then return 0 end
    return id
  end
  local baseOf = P.of
  P.of = function(b)
    local s = baseOf(b)
    if s and M.tables() and M.suppressed(b, rawId(b)) then return false end
    return s
  end

  -- the cartridge's own-ability reads see through Mold Breaker
  local Status = require("src.battle.Status")
  local baseRes = Status.residual
  Status.residual = function(...) return asRaw(baseRes, ...) end
  local W = require("src.battle.Weather")
  local baseUp = W.upkeep
  W.upkeep = function(...) return asRaw(baseUp, ...) end
  local G133 = require("src.battle.Gen2Abilities133")
  local baseSw = G133.prismSwitchIn
  G133.prismSwitchIn = function(...) return asRaw(baseSw, ...) end
  local baseEot = G133.prismEndOfTurn
  G133.prismEndOfTurn = function(...) return asRaw(baseEot, ...) end
  local ME = require("src.battle.MoveEffects")
  local baseChange = ME.changeStage
  ME.changeStage = function(battle, who, stat, delta, fromEnemy, ...)
    if not (fromEnemy or ME.foeCaused135) and M.tables(battle and battle.data) then
      return asRaw(baseChange, battle, who, stat, delta, fromEnemy, ...)
    end
    return baseChange(battle, who, stat, delta, fromEnemy, ...)
  end

  -- Klutz: no held effect for its holder
  local HI = require("src.battle.HeldItems")
  local baseEffect = HI.effect
  HI.effect = function(data, holder)
    local T = M.tables(data)
    if T and T.klutz and type(holder) == "table" and holder.mon and rawId(holder) == T.klutz then
      return HI.EFFECT.NONE, 0
    end
    return baseEffect(data, holder)
  end
  -- Unburden: the item going sets the bit
  HI.onConsume135 = function(holder)
    local T = M.tables()
    local U = T and T.unburden
    if U and type(holder) == "table" and holder.mon and (holder.mon.item or holder.mon.heldItem)
       and rawId(holder) == U.ability then
      holder.prismUnburden135 = true
    end
  end
  local okG3, G3 = pcall(require, "src.battle.Gen3MoveEffects")
  local thief = okG3 and G3.full and G3.full.THIEF_EFFECT
  if thief and thief.afterDamage then
    local baseThief = thief.afterDamage
    thief.afterDamage = function(ctx, ...)
      local tgt = ctx and ctx.target
      local had = tgt and tgt.mon and (tgt.mon.item or tgt.mon.heldItem)
      local r = pack(baseThief(ctx, ...))
      local T = M.tables(ctx and ctx.data)
      local U = T and T.unburden
      if U and had and not (tgt.mon.item or tgt.mon.heldItem) and P.idOf(tgt) == U.ability then
        tgt.prismUnburden135 = true
      end
      return unpack(r, 1, r.n)
    end
  end
  local P135 = require("src.battle.Gen2PolishedItems135")
  local baseSpeed = P135.speed
  P135.speed = function(battler, battle, spd)
    spd = baseSpeed(battler, battle, spd)
    local T = M.tables(battle and battle.data)
    local U = T and T.unburden
    if U and battler and battler.prismUnburden135 and tonumber(spd) then spd = spd * (U.speedMul or 2) end
    return spd
  end

  -- Inner Focus does not stop the flinch; CheckPlayerTurn answers it (the
  -- turn's flinch check is Status.beforeMove's; BattleState's recharge-turn
  -- arm asks M.innerFocus too)
  local baseBefore = Status.beforeMove
  Status.beforeMove = function(battler, rng, battle)
    local T = M.tables(battle and battle.data)
    local I = T and T.innerFocus
    if I and battler and battler.flinched and battler.mon and P.idOf(battler) == I.ability then
      battler.flinched = false
      local r = pack(baseBefore(battler, rng, battle))
      local line = I.text and P.line(I.text, { USER = displayName(battler) })
      if line then
        r[2] = r[2] or {}
        table.insert(r[2], 1, line)
        if r.n < 2 then r.n = 2 end
      end
      return unpack(r, 1, r.n)
    end
    return baseBefore(battler, rng, battle)
  end
  local A = require("src.battle.Abilities")
  local baseRefuse = A.refusesFlinch
  A.refusesFlinch = function(b)
    local T = M.tables()
    if T and T.innerFocus then return false end
    return baseRefuse(b)
  end

  -- the hit chance
  local Damage = require("src.battle.Damage")
  local baseAcc = Damage.accuracyRoll
  Damage.accuracyRoll = function(ruleset, move, attacker, defender, rng, accuracyRaw, data, weather, deepFog)
    if attacker and attacker.xAccuracy then return true end
    local r = M.accuracyRoll(move, attacker, defender, rng, accuracyRaw, data, weather)
    if r ~= nil then return r end
    return baseAcc(ruleset, move, attacker, defender, rng, accuracyRaw, data, weather, deepFog)
  end
end

return M
