-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM'S ABILITIES, ROUND 134 -- the ones round 133 left on the
-- port's Hoenn rules or on nothing, each as Prism's own code does it.  The
-- numbers come from field.gen2RomTables.prismAbilities134
-- (src/import/Gen2Parity134.lua); every entry point answers nil / hands back
-- to what it wraps off Prism or on a cache from before prism-parity134-v1.
--
--   residual   (Status.residual) Shed Skin rolls at the poison / burn step and
--              a cure skips that turn's bite; Poison Heal prints its line and
--              heals the bite's fraction (the Toxic count still climbs);
--              Heatproof halves the burn
--   weather    (Weather.upkeep, Abilities.ignoresWeatherDamage) inside
--              HandleWeather: Dry Skin loses an eighth in sun and gains one in
--              rain, Rain Dish a sixteenth in rain, Ice Body a sixteenth in
--              hail and takes no hail damage -- none of them at full HP but the
--              sun's -- each with the cartridge's line
--   moody      (EndTurn_Abilities) three different stats: the third down one,
--              the first two up one, plain stat lines, silent at a limit
--   stats      (MoveEffects.changeStage) Simple doubles a change, Contrary
--              turns it round, Competitive answers a foe's drop
--   noGuard    (BattleState:accuracyRoll) either side's No Guard hits
--   crit       (Damage.critRoll) Prism's stages and BattleRandom masks; the
--              multiplier and stage rule in Damage.compute (damageTerms)
--   stab/matchup  Adaptability, Naljo Fury (its region), Tinted Lens, Solid Rock
--   scrappy    the Ghost immunity lifted the way Foresight lifts it
--   steadfast  Speed up after a flinch, with the ability line
--   leafGuard  no BRN / PAR / PSN / SLP in the sun
--   power      AbilityBasePowerBoosts and FlashFireBuff run from their own
--              instructions (src/core/Sm83Lite133.lua) on the move power
local P = require("src.battle.Gen2PrismAbilities133")
local Sm83 = require("src.core.Sm83Lite133")

local M = {}
local installed = false

local bit = require("bit")

-- Gen 2's stat indices (the cartridge's own order, GetStatName's list)
local STAT_ORDER = { "attack", "defense", "speed", "spatk", "spdef", "accuracy", "evasion" }
M.STAT_ORDER = STAT_ORDER
-- the WEATHER_* values GetWeatherAfterAbilities answers (code constants)
local WEATHER_ID = { RAIN = 1, SUN = 2, SANDSTORM = 3, HAIL = 4 }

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
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.prismAbilities134 or nil
  return type(t) == "table" and t or nil
end

function M.powerReady(data)
  local T = M.tables(data)
  return T and T.power and T.power.code and true or false
end

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

local function maxHp(b)
  local m = b.mon
  return (m.stats and m.stats.hp) or m.maxHp or 1
end

local function abilityName(data, b)
  return P.name(data, P.idOf(b)) or ""
end

local function battleOf()
  local ok, G45 = pcall(require, "src.battle.Gen45Abilities")
  return ok and G45.battle or nil
end

-- a stat change with Prism's ability line (AbilityStatUpText / ...DropText);
-- silent when the stage does not move (the cartridge's failed StatUp)
local function abilityStage(battle, who, stat, delta, holder)
  local ME = require("src.battle.MoveEffects")
  local cur = who.stages and who.stages[stat] or 0
  local msgs = ME.changeStage(battle, who, stat, delta, false)
  if (who.stages and who.stages[stat] or 0) == cur then return false end
  local t = P.text(battle.data, delta < 0 and "AbilityStatDropText" or "AbilityStatUpText")
  local line = t and P.line(t, { USER = displayName(holder), ["RAM:wStringBuffer1"] = abilityName(battle.data, holder),
    ["RAM:wStringBuffer2"] = P.statName(battle.data, stat) or stat })
  if line then battle:sayNext(line) else for _, m in ipairs(msgs) do battle:sayNext(m) end end
  return true
end
M.abilityStage = abilityStage

-- ------------------------------------------------------------- residual
function M.residual(base, battler, opponent, battle)
  local T = M.tables(battle and battle.data)
  local R = T and T.residual
  if not (R and battler and battler.mon and battler.mon.hp > 0) then return nil end
  local mon = battler.mon
  local id = P.idOf(battler)
  local msgs = {}
  local function rest()
    -- the residual after the poison / burn step (Leech Seed, Nightmare ...)
    local st = mon.status
    mon.status = nil
    local ok, out = pcall(base, battler, opponent, battle)
    mon.status = st
    if not ok then error(out, 0) end
    for _, m in ipairs(out or {}) do msgs[#msgs + 1] = m end
  end
  -- Shed Skin: BattleRandomPercentage < k, the status gone, its line, and no
  -- bite this turn (`jp .seed`)
  if R.shedSkin and id == R.shedSkin.ability and mon.status then
    local rng = battle.rng or love.math.random
    if rng(0, 99) < (R.shedSkin.pct or 30) then
      mon.status = nil
      battler.toxicCounter = nil
      battler.sleepTurns = nil
      if battle.syncShownStatus then battle:syncShownStatus() end
      msgs[#msgs + 1] = P.line(R.shedSkin.text, { USER = battler.name }) or (battler.name .. " shed its status!")
      rest()
      return msgs
    end
    return nil
  end
  local st = mon.status
  -- Poison Heal: its line where the poison's would be, then the bite's
  -- fraction back; a badly poisoned holder's count still goes up
  if R.poisonHeal and id == R.poisonHeal.ability and st == "PSN" then
    msgs[#msgs + 1] = P.line(R.poisonHeal.text, { USER = battler.name }) or (battler.name .. " recovered!")
    local max = maxHp(battler)
    mon.hp = math.min(max, mon.hp + math.max(1, math.floor(max / (R.div or 8))))
    if battler.toxicCounter then battler.toxicCounter = battler.toxicCounter + 1 end
    rest()
    return msgs
  end
  -- Heatproof: the burn's bite halved (`srl b / rr c`, at least one)
  if R.heatproof and id == R.heatproof.ability and st == "BRN" then
    local seeded = battler.leechSeeded
    battler.leechSeeded = nil
    local before = mon.hp
    local ok, out = pcall(base, battler, opponent, battle)
    battler.leechSeeded = seeded
    if not ok then error(out, 0) end
    local dealt = before - mon.hp
    if dealt > 0 then mon.hp = before - math.max(1, math.floor(dealt / 2)) end
    for _, m in ipairs(out or {}) do msgs[#msgs + 1] = m end
    rest()
    return msgs
  end
  return nil
end

-- --------------------------------------------------------------- weather
local function weatherRows(battle, battler, wid)
  local T = M.tables(battle and battle.data)
  if not (T and T.weather and battler and battler.mon) then return nil end
  local id = P.idOf(battler)
  for _, r in ipairs(T.weather) do
    if r.ability == id and r.weather == wid then return r end
  end
  return nil
end

-- one HandleWeather ability arm; true when it ran
local function weatherArm(battle, battler, r)
  local max = maxHp(battler)
  if r.fullCheck and battler.mon.hp >= max then return true end
  local amount = math.max(1, math.floor(max / (r.div or 16)))
  local fills = { USER = displayName(battler), ["RAM:wStringBuffer1"] = abilityName(battle.data, battler) }
  if r.heal then
    battler.mon.hp = math.min(max, battler.mon.hp + amount)
    battle:drainNext(battler, battler.mon.hp)
    if r.text then battle:sayNext(P.line(r.text, fills)) end
  else
    battle:applyDamage(battler, amount)
    battle:drainNext()
    if r.text then battle:sayNext(P.line(r.text, fills)) end
    if battler.mon.hp <= 0 then battle:onFaint(battler) end
  end
  return true
end

-- the sun / rain arms, both sides, after the weather's own line
function M.weatherUpkeep(battle)
  local W = require("src.battle.Weather")
  local field = battle and battle.field
  local w = field and field.weather
  if not w or W.suppressor(battle) then return end
  local wid = WEATHER_ID[w]
  if wid ~= WEATHER_ID.RAIN and wid ~= WEATHER_ID.SUN then return end
  -- SetFastestTurn: the faster side first
  local order = { battle.player, battle.enemy }
  local okT, TO = pcall(require, "src.battle.TurnOrder")
  if okT and TO.effectiveSpeed and battle.player and battle.enemy then
    local ok1, sp = pcall(TO.effectiveSpeed, battle.player, battle)
    local ok2, se = pcall(TO.effectiveSpeed, battle.enemy, battle)
    if ok1 and ok2 and (tonumber(se) or 0) > (tonumber(sp) or 0) then order = { battle.enemy, battle.player } end
  end
  for _, b in ipairs(order) do
    if b and b.mon and b.mon.hp > 0 then
      local r = weatherRows(battle, b, wid)
      if r then weatherArm(battle, b, r) end
    end
  end
end

-- the hail arm: Ice Body heals (or, at full HP, does nothing) instead of the
-- hail's bite; true = no hail damage
function M.hailArm(battler, weather)
  if weather ~= "HAIL" then return nil end
  local battle = battleOf()
  local r = battle and weatherRows(battle, battler, WEATHER_ID.HAIL)
  if not r then return nil end
  weatherArm(battle, battler, r)
  return true
end

-- ------------------------------------------------------------------ moody
function M.moody(battle, battler)
  local T = M.tables(battle.data)
  local Mo = T and T.moody
  if not Mo then return false end
  local rng = battle.rng or love.math.random
  local picks = {}
  local function taken(v) for _, p in ipairs(picks) do if p == v then return true end end return false end
  for _ = 1, 3 do
    local v
    for _ = 1, 500 do
      local r = bit.band(rng(0, 255), Mo.statCount)
      if r ~= 0 and not taken(r - 1) then v = r - 1 break end
    end
    if v == nil then print("[prism134] moody: no free stat after 500 rolls") return true end
    picks[#picks + 1] = v
  end
  local ME = require("src.battle.MoveEffects")
  local function step(pick, delta)
    local stat = STAT_ORDER[picks[pick] + 1]
    if not stat then return end
    local cur = battler.stages and battler.stages[stat] or 0
    M._selfChange = true
    local ok, msgs = pcall(ME.changeStage, battle, battler, stat, delta, false)
    M._selfChange = nil
    if not ok then error(msgs, 0) end
    -- a stage that did not move: the failed StatUp / StatDown prints nothing
    if (battler.stages and battler.stages[stat] or 0) == cur then return end
    for _, m in ipairs(msgs) do battle:sayNext(m) end
  end
  step(Mo.downPick or 3, -1)
  for _, k in ipairs(Mo.upPicks or { 1, 2 }) do step(k, 1) end
  return true
end

-- ------------------------------------------------------------------ stats
-- SimpleAndContraryCheck: the amount nibble gets bit 4, or bits 4 and 5 when
-- it had bit 4 already (+1 -> +2, +2 -> +4, +3 -> +4)
local function simple(delta)
  local s = delta < 0 and -1 or 1
  local n = math.abs(delta) - 1
  if n < 0 then return delta end
  if n % 2 == 0 then n = bit.bor(n, 1) else n = bit.bor(n, 3) end
  return s * (n + 1)
end
M.simple = simple

function M.changeStage(base, battle, who, stat, delta, fromEnemy)
  local T = M.tables(battle and battle.data)
  local S = T and T.stats
  if not (S and who and who.mon and type(delta) == "number" and delta ~= 0) then return nil end
  local id = P.idOf(who)
  if S.simple and id == S.simple then delta = simple(delta) end
  if S.contrary and id == S.contrary then delta = -delta end
  local cur = who.stages and who.stages[stat] or 0
  local msgs = base(battle, who, stat, delta, fromEnemy)
  local moved = (who.stages and who.stages[stat] or 0) ~= cur
  -- Competitive: a drop the foe caused raises its stat (DoStatDownMessage)
  local C = S.competitive
  -- (round 135: a secondary drop is the foe's doing too -- MoveEffects.foeCaused135)
  if C and id == C.ability and delta < 0 and moved and (fromEnemy or require("src.battle.MoveEffects").foeCaused135)
     and not M._selfChange then
    local st = STAT_ORDER[(C.stat or 3) + 1]
    local before = who.stages and who.stages[st] or 0
    base(battle, who, st, C.stages or 2, false)
    if (who.stages and who.stages[st] or 0) ~= before then
      local t = P.text(battle.data, "AbilityStatUpText")
      local line = t and P.line(t, { USER = displayName(who), ["RAM:wStringBuffer1"] = abilityName(battle.data, who),
        ["RAM:wStringBuffer2"] = P.statName(battle.data, st) or st })
      msgs = msgs or {}
      msgs[#msgs + 1] = line or (displayName(who) .. "'s " .. st .. " rose!")
    end
  end
  return msgs
end

-- ------------------------------------------------------------------- crit
local function moveIndex(data, id)
  local m = data and data.moves and data.moves[id]
  return m and tonumber(m.index) or nil
end

function M.critRoll(attacker, moveId, rng, data)
  local T = M.tables(data)
  local C = T and T.crit
  if not (C and C.masks and attacker) then return nil end
  rng = rng or love.math.random
  local stage = 0
  local idx = moveIndex(dataOf(data), moveId)
  for _, m in ipairs(C.highMoves or {}) do if m == idx then stage = stage + (C.highAdd or 1) break end end
  if attacker.focusEnergy then stage = stage + (C.focusAdd or 2) end
  local okH, HI = pcall(require, "src.battle.HeldItems")
  if okH and HI.criticalStageBonus then
    local okB, add = pcall(HI.criticalStageBonus, dataOf(data), attacker)
    if okB then stage = stage + (tonumber(add) or 0) end
  end
  if C.ability and P.idOf(attacker) == C.ability then stage = stage + (C.abilityAdd or 1) end
  if stage >= (C.always or #C.masks) then return true end
  local mask = C.masks[stage + 1] or C.masks[#C.masks]
  return bit.band(rng(0, 255), mask) == 0
end

-- ------------------------------------------------------------------ power
local function powerRom(T)
  local PW = T.power
  if PW._seg then return PW._seg end
  local seg = {}
  for _, c in ipairs(PW.code or {}) do
    seg[#seg + 1] = { bank = c.bank, lo = c.start, hi = c.start + #c.hex / 2 - 1, hex = c.hex }
  end
  PW._seg = seg
  return seg
end

local function genders(data, a, b)
  local Pk = require("src.pokemon.Pokemon")
  local okA, ga = pcall(Pk.genderOf, data, a.mon)
  local okB, gb = pcall(Pk.genderOf, data, b.mon)
  ga, gb = okA and ga or nil, okB and gb or nil
  local known = (ga == "male" or ga == "female") and (gb == "male" or gb == "female")
  return known and ga ~= gb
end

-- the move power fraction (numerator, divisor) after the user's ability and
-- Flash Fire, from the cartridge's routines; nil when the cache has none
function M.powerFraction(data, attacker, defender, move, power)
  local T = M.tables(data)
  local PW = T and T.power
  if not (PW and PW.code and PW.rows) then return nil end
  data = dataOf(data)
  local idx = moveIndex(data, move.id) or tonumber(move.index)
  local row = idx and PW.rows[idx]
  if not row then return nil end
  local seg = powerRom(T)
  local function rom(bank, addr)
    if addr < 0x4000 then bank = 0 end
    for _, s in ipairs(seg) do
      if s.bank == bank and addr >= s.lo and addr <= s.hi then
        local i = (addr - s.lo) * 2 + 1
        return tonumber(s.hex:sub(i, i + 1), 16)
      end
    end
    return nil
  end
  local hooks = { [0x0008] = Sm83.prismFarcallHook }
  -- Divide16: bc / de, the quotient in de and the remainder in bc
  if PW.divide16 then
    hooks[PW.divide16] = function(c)
      local bc, de = c.b * 256 + c.c, c.d * 256 + c.e
      local q, r = 0xFFFF, bc
      if de > 0 then q, r = math.floor(bc / de), bc % de end
      c.d, c.e = math.floor(q / 256) % 256, q % 256
      c.b, c.c = math.floor(r / 256), r % 256
      c.pc = c:pop()
    end
  end
  local cpu = Sm83.new({ rom = rom, hooks = hooks })
  -- CheckOppositeGender: no carry for an opposite pair; carry and zero for a
  -- same-gender pair or a genderless one (its `xor b / jr z / scf` and
  -- GetGender's `add a, 1 / ret c`)
  cpu.bankHooks = {
    [PW.bank * 65536 + PW.gender] = function(c)
      local opp = defender and genders(data, attacker, defender)
      c.fc, c.fz = not opp, not opp
      c.pc = c:pop()
    end,
  }
  local ram = cpu.ram
  for k = 0, (PW.rowBytes or 7) - 1 do
    ram[PW.moveStruct + k] = tonumber(row:sub(k * 2 + 1, k * 2 + 2), 16) or 0
  end
  power = math.max(0, math.min(255, math.floor(power)))
  ram[PW.movePower] = power
  if PW.turn then ram[PW.turn] = 0 end
  ram[PW.num], ram[PW.num + 1], ram[PW.den] = 0, power, 1
  cpu.a = P.idOf(attacker) or 0
  local ok, why = cpu:call(PW.bank, PW.entry, 20000)
  if not ok then print("[prism134] AbilityBasePowerBoosts: " .. tostring(why)) return nil end
  if attacker.flashFire and PW.flashFire then
    ok, why = cpu:call(PW.bank, PW.flashFire, 20000)
    if not ok then print("[prism134] FlashFireBuff: " .. tostring(why)) return nil end
  end
  local num, den = (ram[PW.num] or 0) * 256 + (ram[PW.num + 1] or 0), ram[PW.den] or 1
  if den == 0 then den = 1 end
  return num, den
end

-- -------------------------------------------------------- damage terms
-- RegionCheck: the current map's landmark (the outdoor map's when it has
-- none) against the cartridge's thresholds
local function landmarkRegion(thresholds)
  local b = battleOf()
  local ow = b and b.game and b.game.overworld
  local lm = ow and ow.map and ow.map.def and tonumber(ow.map.def.landmark)
  if lm == 0 and ow then
    local last = ow.lastOutdoor
    local maps = b.data and b.data.maps
    local def = last and maps and maps[last.id]
    lm = def and tonumber(def.landmark) or lm
  end
  if not lm then return nil end
  local e = 0
  for _, t in ipairs(thresholds or {}) do
    if lm < t then return e end
    e = e + 1
  end
  return e
end

function M.stabFactor(battle, attacker)
  local T = M.tables(battle and battle.data)
  local S = T and T.stab
  local normal = S and S.normal or { 3, 2 }
  if not S then return normal end
  local id = P.idOf(attacker)
  if S.doubled and id == S.doubled.ability then return S.doubled.factor end
  if S.region and id == S.region.ability then
    if battle and (battle.kind == "link" or battle.isLink or battle.link) then return S.region.factor end
    local r = landmarkRegion(S.region.thresholds)
    if r == (S.region.needsRegion or 0) then return S.region.factor end
  end
  return normal
end

function M.damageTerms(data, attacker, defender, move, opts, crit)
  local T = M.tables(data)
  if not (T and attacker and attacker.mon and move) then return nil end
  local power = tonumber(move.power) or 0
  if opts and opts.powerMultiplier and opts.powerMultiplier ~= 1 then
    power = math.max(1, math.floor(power * opts.powerMultiplier))
  end
  local pn, pd = M.powerFraction(data, attacker, defender, move, power)
  local num, den = 1, 1
  if pn and power > 0 then num, den = pn, pd * power end
  if crit and T.crit and T.crit.factor then
    local count = 1
    if T.crit.sniper and P.idOf(attacker) == T.crit.sniper and T.crit.sniperBit and T.crit.critBit then
      count = (T.crit.sniperBit - 3)
    end
    for _ = 1, count do num, den = num * T.crit.factor[1], den * T.crit.factor[2] end
  end
  return { num = num, den = den, stab = M.stabFactor(battleOf(), attacker) }
end

-- Tinted Lens / Solid Rock on the finished damage (the matchup's multiplier)
function M.matchup(attacker, defender, d, mult, data)
  local T = M.tables(data)
  local S = T and T.stab
  if not (S and type(d) == "number" and mult) then return d end
  if S.tinted and mult < 10 and mult > 0 and P.idOf(attacker) == S.tinted.ability then
    d = math.floor(d * S.tinted.factor[1] / S.tinted.factor[2])
  end
  if S.solid and mult > 10 and P.idOf(defender) == S.solid.ability then
    d = math.floor(d * S.solid.factor[1] / S.solid.factor[2])
  end
  return d
end

-- ---------------------------------------------------------------- install
function M.install(BattleState)
  if installed then return end
  installed = true
  -- (Polished: the ability banner's sound, src/battle/Gen2PolishedBanner134.lua)
  pcall(function() require("src.battle.Gen2PolishedBanner134").install(BattleState) end)
  local A = require("src.battle.Abilities")
  local Status = require("src.battle.Status")
  local W = require("src.battle.Weather")
  local ME = require("src.battle.MoveEffects")
  local Damage = require("src.battle.Damage")

  local baseResidual = Status.residual
  Status.residual = function(battler, opponent, battle)
    local out = M.residual(baseResidual, battler, opponent, battle)
    if out then return out end
    return baseResidual(battler, opponent, battle)
  end

  -- Rain Dish and Shed Skin are HandleWeather's and the residual's now
  local baseEnd = A.endOfTurn
  A.endOfTurn = function(b, weather)
    local act = baseEnd(b, weather)
    if act and (act.kind == "heal" or act.kind == "shedSkin") and M.tables() then return nil end
    return act
  end

  local baseUpkeep = W.upkeep
  W.upkeep = function(battle)
    baseUpkeep(battle)
    if M.tables(battle and battle.data) then M.weatherUpkeep(battle) end
  end
  local baseIgnores = A.ignoresWeatherDamage
  A.ignoresWeatherDamage = function(battler, weather)
    if M.tables() then
      local r = M.hailArm(battler, weather)
      if r then return true end
    end
    return baseIgnores(battler, weather)
  end

  -- Moody, through round 133's EndTurn_Abilities rows
  local G133 = require("src.battle.Gen2Abilities133")
  local baseEOT = G133.prismEndOfTurn
  G133.prismEndOfTurn = function(battle, battler)
    local row = P.endTurnRow(battler)
    if row and row.handler == "BattleCommand_Moody" and M.tables(battle.data) and M.tables(battle.data).moody then
      return M.moody(battle, battler)
    end
    return baseEOT(battle, battler)
  end

  local baseChange = ME.changeStage
  ME.changeStage = function(battle, who, stat, delta, fromEnemy)
    local out = M.changeStage(baseChange, battle, who, stat, delta, fromEnemy)
    if out then return out end
    return baseChange(battle, who, stat, delta, fromEnemy)
  end

  local baseAcc = BattleState.accuracyRoll
  BattleState.accuracyRoll = function(self, move, user, target, accuracyRaw)
    local T = M.tables(self.data)
    if T and T.noGuard and user and target and (P.idOf(user) == T.noGuard or P.idOf(target) == T.noGuard) then
      return true
    end
    return baseAcc(self, move, user, target, accuracyRaw)
  end

  local baseCrit = Damage.critRoll
  Damage.critRoll = function(ruleset, attacker, moveId, rng, highCrit, data)
    local r = M.critRoll(attacker, moveId, rng, data)
    if r ~= nil then return r end
    return baseCrit(ruleset, attacker, moveId, rng, highCrit, data)
  end

  -- Flash Fire rides the power fraction
  local baseFF = A.flashFireBoost
  A.flashFireBoost = function(attacker, move)
    if M.powerReady() and M.tables() and M.tables().power.flashFire then return 1, 1 end
    return baseFF(attacker, move)
  end

  -- Scrappy: the Ghost row lifted, as Foresight lifts it
  local baseCompute = Damage.compute
  Damage.compute = function(ruleset, attacker, defender, move, opts)
    local T = M.tables(opts and opts.data)
    local S = T and T.scrappy
    if S and attacker and defender and not defender.identified and P.idOf(attacker) == S.ability then
      local isGhost = false
      for _, t in ipairs(defender.curTypes or {}) do
        if A.normalizeType(t) == A.normalizeType(S.typeName or "GHOST") then isGhost = true end
      end
      if isGhost then
        defender.identified = true
        local ok, r1, r2 = pcall(baseCompute, ruleset, attacker, defender, move, opts)
        defender.identified = nil
        if not ok then error(r1, 0) end
        return r1, r2
      end
    end
    return baseCompute(ruleset, attacker, defender, move, opts)
  end

  -- Tinted Lens / Solid Rock, after round 133's damage hook
  local Hk = require("src.battle.Gen2PolishedAbilityHooks")
  local baseHook = Hk.damage
  Hk.damage = function(attacker, defender, move, d, opts)
    local out = baseHook(attacker, defender, move, d, opts)
    if M.tables(opts and opts.data) then out = M.matchup(attacker, defender, out, opts and opts.mult, opts and opts.data) end
    return out
  end

  -- Steadfast: the flinch line, then Speed with the ability's line
  local G45 = require("src.battle.Gen45Abilities")
  local baseFlinch = G45.onFlinch
  G45.onFlinch = function(battle, user)
    local T = M.tables(battle and battle.data)
    local Sf = T and T.steadfast
    if Sf and user and P.idOf(user) == Sf.ability then
      abilityStage(battle, user, STAT_ORDER[(Sf.stat or 2) + 1], Sf.stages or 1, user)
      return
    end
    return baseFlinch(battle, user)
  end

  -- Leaf Guard in the sun
  local baseRefuses = A.refusesStatus
  A.refusesStatus = function(battler, status)
    local T = M.tables()
    local L = T and T.leafGuard
    if L and battler and battler.mon and P.idOf(battler) == L.ability and L.statuses and L.statuses[status] then
      local battle = battleOf()
      if battle and WEATHER_ID[W.current(battle) or ""] == L.weather then return true end
    end
    return baseRefuses(battler, status)
  end
end

return M
