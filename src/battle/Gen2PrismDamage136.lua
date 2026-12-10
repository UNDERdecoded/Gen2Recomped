-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM'S DAMAGE, ROUND 136: ONE FRACTION, ONE ROUNDED DIVISION.
--
-- Prism does not floor its way through the damage formula the way Gold and
-- Crystal do.  Its battle commands leave a small state (wCurDamage's
-- neighbours, found from the routine's own operands by
-- src/import/Gen2Parity136.lua) -- the move-power fraction, the two stats,
-- the level, a percentage, two 2-bit counts of x3/2 (attack side, critical
-- hit) and one of x2/3 (defence side), a power-of-two exponent, a 24-bit /
-- 16-bit modifier fraction and the random byte -- and _GetCurrentDamage
-- builds one big-number fraction out of it:
--
--   (level term x attack x power x percentage, over defence x power divisor,
--    PLUS TWO) x modifiers x (100 - r) / 100 x 2^exponent
--
-- and divides once, rounding, at least 1 and at most $FFFF.  The routine's
-- own instructions are in the import cache and src/core/Sm83Lite133.lua runs
-- them; this file only fills the state the way the commands before it do:
--   PlayerAttackDamage   power fraction (AbilityBasePowerBoosts, Flash Fire --
--                        round 134's runner), attack / defence words (no
--                        TruncateHL_BC: Prism never quarters them), a screen
--                        that stays on a critical hit unless the defence was
--                        raised (CheckCriticalDiscardStatBoosts swaps in the
--                        plain stat only then), Light Ball (attack x2, either
--                        category), Guts / Hustle (x3/2 count), Huge Power
--                        (attack x2), Marvel Scale / Eviolite / Rock in a
--                        sandstorm (x2/3 count), Metal Powder (defence x2)
--   DamageCalc           Explosion's power x2, the type item's percentage,
--                        the critical-hit count (Sniper's two)
--   TypeMatchup          weather, STAB (Adaptability / Naljo Fury), the pinch
--                        abilities, the half rows, the type chart, Tinted Lens,
--                        Solid Rock, the super-effective item's percentage
--   DamageVariation      r = BattleRandom & mask
-- Prism only; nil (the old path) on every other cartridge or when the cache
-- predates prism-parity136-v1.
local Sm83 = require("src.core.Sm83Lite133")

local M = {}

local WEATHER_ID = { RAIN = 1, SUN = 2, SANDSTORM = 3, HAIL = 4 } -- GetWeatherAfterAbilities' values (code constants)

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  if type(D) == "table" and D.field then return D end
  local G = package.loaded["src.core.Game"]
  return type(G) == "table" and G.data or nil
end

function M.tables(data)
  local P = require("src.battle.Gen2PrismAbilities133")
  if not P.isPrism() then return nil end
  data = dataOf(data)
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.prism136
  return type(t) == "table" and t.damage and t.damage.code and t.damage.state and t.damage or nil
end

-- ------------------------------------------------------------ the runner
-- the cached code as one flat table, (bank * 65536 + address) -> byte
local function bytes(D)
  if D._bytes then return D._bytes end
  local t = {}
  for _, c in ipairs(D.code or {}) do
    for i = 0, #c.hex / 2 - 1 do
      t[c.bank * 65536 + c.start + i] = tonumber(c.hex:sub(i * 2 + 1, i * 2 + 2), 16)
    end
  end
  D._bytes = t
  return t
end

local function newCpu(D)
  local t = bytes(D)
  local function rom(bank, addr)
    if addr < 0x4000 then bank = 0 end
    return t[bank * 65536 + addr]
  end
  local hooks = { [0x0008] = Sm83.prismFarcallHook }
  -- GenericBankswitch: `rst $10 / db n` -- a WRAM bank for $90-$97 (the RAM
  -- here is flat, so only the inline byte is stepped over)
  hooks[0x0010] = function(c)
    local ret = c:pop()
    local v = c:read(ret)
    if v >= 0x90 and v < 0x98 then c.ram[0xFF70] = v - 0x90 end
    c.pc = (ret + 1) % 0x10000
  end
  -- CopyBytes: bc bytes from hl to de
  hooks[0x0030] = function(c)
    local hl, de, bc = c.h * 256 + c.l, c.d * 256 + c.e, c.b * 256 + c.c
    for i = 0, bc - 1 do c:write(de + i, c:read(hl + i)) end
    hl, de = (hl + bc) % 0x10000, (de + bc) % 0x10000
    c.h, c.l, c.d, c.e, c.b, c.c = math.floor(hl / 256), hl % 256, math.floor(de / 256), de % 256, 0, 0
    c.pc = c:pop()
  end
  return Sm83.new({ rom = rom, hooks = hooks })
end

local function put16(ram, a, v) v = math.max(0, math.min(0xFFFF, math.floor(v))) ram[a], ram[a + 1] = math.floor(v / 256), v % 256 end

-- run _GetCurrentDamage over a state: { level, pnum, pden, atk, def, pct,
-- atkMods, defMods, critCount, exp, rnd, modN, modD } -> damage | nil, why
function M.run(D, st)
  local cpu = newCpu(D)
  local ok, why = cpu:call(0, D.reset, 2000)
  if not ok then return nil, "ResetDamage: " .. tostring(why) end
  local S, ram = D.state, cpu.ram
  ram[S.level] = math.max(0, math.min(255, st.level or 1))
  put16(ram, S.pnum, st.pnum or 0)
  ram[S.pden] = math.max(1, math.min(255, st.pden or 1))
  put16(ram, S.atk, st.atk or 1)
  put16(ram, S.def, st.def or 1)
  ram[S.pct] = math.max(0, math.min(255, st.pct or ram[S.pct] or 100))
  local am, dm, cc = math.min(3, st.atkMods or 0), math.min(3, st.defMods or 0), math.min(3, st.critCount or 0)
  ram[S.flags] = am + dm * 4 + cc * 16
  ram[S.exp] = (st.exp or 0) % 256
  ram[S.rnd] = (st.rnd or 0) % 256
  local n = math.max(1, math.min(0xFFFFFF, math.floor(st.modN or 1)))
  ram[S.modN], ram[S.modN + 1], ram[S.modN + 2] = math.floor(n / 65536), math.floor(n / 256) % 256, n % 256
  put16(ram, S.modD, st.modD or 1)
  ok, why = cpu:call(D.bank, D.entry, 400000)
  if not ok then return nil, "_GetCurrentDamage: " .. tostring(why) end
  return (ram[S.result] or 0) * 256 + (ram[S.result + 1] or 0), cpu.steps
end

-- ------------------------------------------------------------ the state
local function itemIndex(data, mon)
  local id = mon and (mon.item or mon.heldItem)
  local def = id and data and data.items and data.items[id]
  return def and tonumber(def.index) or nil
end

local function speciesIndex(data, mon)
  local def = mon and data and data.pokemon and data.pokemon[mon.species]
  return def and tonumber(def.index) or nil
end

local function hasType(battler, typeName)
  local A = require("src.battle.Abilities")
  for _, t in ipairs(battler.curTypes or {}) do
    if A.normalizeType(t) == A.normalizeType(typeName) then return true end
  end
  return false
end

-- the 2-adic split of a fraction: odd numerator, odd denominator, exponent
local function split(n, d)
  local e = 0
  while n > 0 and n % 2 == 0 do n = n / 2 e = e + 1 end
  while d > 0 and d % 2 == 0 do d = d / 2 e = e - 1 end
  return n, d, e
end
M._split = split

-- c = { ruleset, attacker, defender, move, opts, crit, atk, dfn, special,
-- atkStat, defStat, rng } with atk / dfn as Damage.compute has them before
-- the species items and the abilities.  Returns damage, info or nil.
function M.compute(c)
  local opts = c.opts or {}
  local data = dataOf(opts.data)
  local D = M.tables(data)
  if not D or opts.typeless then return nil end
  local attacker, defender, move = c.attacker, c.defender, c.move
  if not (attacker and attacker.mon and defender and defender.mon and move) then return nil end
  local A = require("src.battle.Abilities")
  local P133 = require("src.battle.Gen2PrismAbilities133")
  local P134 = require("src.battle.Gen2PrismAbilities134")
  local HeldItems = require("src.battle.HeldItems")
  local TypeChart = require("src.battle.TypeChart")
  local Damage = require("src.battle.Damage")
  local W = require("src.battle.Weather")
  local special = c.special
  local T134 = P134.tables(data) or {}

  -- the move power fraction
  local power = tonumber(move.power) or 0
  if opts.powerMultiplier and opts.powerMultiplier ~= 1 then
    power = math.max(1, math.floor(power * opts.powerMultiplier))
  end
  if power <= 0 then return nil end
  local pnum, pden = P134.powerFraction(data, attacker, defender, move, power)
  if not pnum then pnum, pden = power, 1 end
  if pnum <= 0 then return nil end
  -- BattleCommand_DamageCalc: Explosion's `sla / rl` on the power numerator
  if opts.explode then pnum = pnum * 2 end

  -- the stats
  local atk, dfn = math.max(1, c.atk or 1), math.max(1, c.dfn or 1)
  -- (round 137) a critical hit's unboosted stats (src/battle/Gen2PrismParity137.lua)
  atk, dfn = require("src.battle.Gen2PrismParity137").critStats(c, atk, dfn)
  local atkMods, defMods = 0, 0
  if not special then
    -- PhysicalAbilityModifiers
    local an, ad = A.attackMultiplier(attacker, move, special)
    if an == 2 and ad == 1 then atk = atk * 2
    elseif an == 3 and ad == 2 then atkMods = atkMods + 1 end
    local dn, dd = A.defenceMultiplier(defender, move, special)
    if dn == 3 and dd == 2 then defMods = defMods + 1 end
  elseif D.sandRock and D.sandRock.typeName then
    -- RockBoostInSand
    if WEATHER_ID[opts.weather or ""] == D.sandRock.weather then
      if hasType(defender, D.sandRock.typeName) then defMods = defMods + 1 end
    end
  end
  -- LightBallBoost: the attacker's species and item, either category
  local LB = D.lightBall
  if LB and speciesIndex(data, attacker.mon) == LB.species and itemIndex(data, attacker.mon) == LB.item then
    atk = atk * 2
  end
  -- CheckEviolite: the defender's item, and a species that still evolves
  if D.eviolite and itemIndex(data, defender.mon) == D.eviolite then
    local def = data.pokemon and data.pokemon[defender.mon.species]
    if def and type(def.evolutions) == "table" and #def.evolutions > 0 then defMods = defMods + 1 end
  end
  -- DittoMetalPowder: the defender's species and item
  local MP = D.metalPowder
  if MP and speciesIndex(data, defender.mon) == MP.species and itemIndex(data, defender.mon) == MP.item then
    dfn = dfn * 2
  end
  -- a critical hit keeps the screen unless the defence stage was raised
  -- (then CheckCriticalDiscardStatBoosts loaded the plain stat instead)
  if c.crit and Damage.stageOf(defender, c.defStat) <= 0 then
    local screens = opts.screens
    if screens == nil then screens = defender end
    if screens and ((special and screens.lightScreen) or (not special and screens.reflect)) then
      dfn = dfn * 2
    end
  end

  -- the critical-hit count: one, or Sniper's two
  local critCount = 0
  if c.crit then
    critCount = 1
    local C = T134.crit
    if C and C.sniper and P133.idOf(attacker) == C.sniper and C.sniperBit and C.critBit then
      critCount = C.sniperBit - 3
    end
  end

  -- the percentage: the type item's (DamageCalc_CheckItem)
  local pct = 100
  do
    local probe = 1000000
    local okB, boosted = pcall(HeldItems.applyTypeBoost, data, attacker, move.type, probe)
    if okB and tonumber(boosted) and boosted ~= probe then
      pct = 100 + math.floor((boosted - probe) / (probe / 100) + 0.5)
    end
  end

  -- the modifiers after the +2
  local fn, fd = 1, 1
  local function mul(n, d) fn, fd = fn * n, fd * d end
  -- DoWeatherModifiers
  if opts.weather then
    local wm = W.modifier(opts.weather, move.type, move.effect)
    if wm and wm ~= 10 then mul(wm, 10) end
  end
  -- STAB
  local stab = false
  for _, t in ipairs(attacker.curTypes or {}) do
    if t == move.type then stab = true break end
  end
  if stab then
    local f = P134.stabFactor(require("src.battle.Gen45Abilities").battle, attacker)
    mul(f[1], f[2])
  end
  -- InAPinchBoost
  do
    local pn, pd = A.damageMultiplier(attacker, move)
    if pn ~= 1 or pd ~= 1 then mul(pn, pd) end
  end
  -- GetAbilityDamageModifier's half (and any double) rows
  do
    local mod = P133.immunity(defender, move, data)
    if mod == 1 then mul(1, 2) elseif mod and mod >= 2 then mul(2, 1) end
  end
  -- the type chart
  local mult = TypeChart.effectiveness(move.type, defender.curTypes)
  local foresight = defender.identified
    and (A.normalizeType(move.type) == "NORMAL" or A.normalizeType(move.type) == "FIGHTING")
  if mult == 0 and foresight then mult = 10 end
  if mult == 0 then return 0, { crit = false, typeMult = 0 } end
  if A.blocks(defender, move, mult) then
    return 0, { crit = false, typeMult = 0, ability = A.of(defender) }
  end
  for _, m in ipairs(TypeChart.rows(move.type, defender.curTypes)) do
    if not (foresight and m == 0) then mul(m, 10) end
  end
  -- Tinted Lens / Solid Rock (BattleCommand_TypeMatchup's tail)
  local S = T134.stab
  if S and S.tinted and mult < 10 and mult > 0 and P133.idOf(attacker) == S.tinted.ability then
    mul(S.tinted.factor[1], S.tinted.factor[2])
  end
  if S and S.solid and mult > 10 and P133.idOf(defender) == S.solid.ability then
    mul(S.solid.factor[1], S.solid.factor[2])
  end
  -- the super-effective held item's percentage
  if mult > 10 and D.superEffect then
    local okE, he, param = pcall(HeldItems.effect, data, attacker)
    if okE and he == D.superEffect then pct = (D.superAdd or 100) + (tonumber(param) or 0) end
  end
  -- Charge: the next Electric move x2
  if attacker.charged and A.normalizeType(move.type) == "ELECTRIC" then mul(2, 1) end

  -- the random byte: hi on the port's rng is the strongest roll (r = 0)
  local mask = tonumber(D.randMask) or 15
  local rng = c.rng or love.math.random
  local rnd = mask - (rng(0, mask) or 0)

  -- (round 137) DoBadgeTypeBoosts, after the weather (src/battle/Gen2PrismParity137.lua)
  local P137 = require("src.battle.Gen2PrismParity137")
  do
    local bn, bd = P137.badgeFactor(data, attacker, move, opts)
    if bn then mul(bn, bd) end
  end
  local modN, modD, exp = split(fn, fd)
  -- (round 137) GUARD: DamageVariation's `dec [exp]` on a non-critical hit
  exp = exp - P137.guardSteps(data, defender, c.crit)
  local st = {
    level = attacker.mon.level, pnum = pnum, pden = pden or 1, atk = atk, def = dfn, pct = pct,
    atkMods = atkMods, defMods = defMods, critCount = critCount,
    exp = exp, rnd = rnd, modN = modN, modD = modD,
  }
  M.last = st
  local d, why = M.run(D, st)
  if not d then
    print("[prism136] " .. tostring(why))
    return nil
  end
  return math.max(1, d), { crit = c.crit, typeMult = mult }
end

return M
