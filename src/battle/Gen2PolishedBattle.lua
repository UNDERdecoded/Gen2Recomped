-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BATTLE RULES (round 111), on the tables the importer read
-- off the player's ROM (field.polished.battle111, src/import/Gen2PolishedBattle).
-- With no table -- any other game, or an import from before round 111 --
-- every function here answers nil and the battle runs as before.
--
--   INVERSE BATTLE   `loadvar wBattleType, BATTLETYPE_INVERSE` before a
--                    startbattle: _CheckTypeMatchup reads InverseTypeMatchups
--                    instead of TypeMatchups for that battle (the AI's checks
--                    included, they call the same routine), and
--                    BattleCommand_supereffectivetext keeps
--                    wInverseBattleScore: +1 per super-effective text (never
--                    past 127), -2 per not-very-effective one, as 8-bit
--                    arithmetic -- so once negative it cannot climb back
--   HIDDEN POWER     BattleCommand_hiddenpower -> SetHiddenPowerType: the
--                    move's type comes from the low bit of each of the six
--                    DVs; its power is the move's own (the table's row)
local M = {}

local function tables(data)
  local f = data and data.field
  local p = f and f.polished
  return p and p.battle111 or nil
end
M.tables = tables

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV and GV.get and GV.get() == "polishedcrystal" or false
end

function M.active(data)
  return isPolished() and tables(data) ~= nil
end

-- ---------------------------------------------------------------------------
-- HIDDEN POWER
-- ---------------------------------------------------------------------------
local ORDER = { "hp", "attack", "defense", "speed", "spatk", "spdef" }

-- the type name GetHiddenPowerType answers for these six DVs, or nil
function M.hiddenPowerType(data, dvs)
  local t = M.active(data) and tables(data).hiddenPower
  if not (t and type(dvs) == "table" and dvs.spdef ~= nil) then return nil end
  local b = 0
  for i, k in ipairs(ORDER) do
    if (tonumber(dvs[k]) or 0) % 2 == 1 then b = b + 2 ^ (i - 1) end
  end
  if b == t.allOdd then return t.allOddType end
  local types = t.types or {}
  return types[math.floor(b / 4)] or types[tostring(math.floor(b / 4))]
end

-- the move as SetHiddenPowerType leaves it (BATTLE_VARS_MOVE_TYPE set), or nil
function M.hiddenPowerMove(battle, user, move)
  local mon = user and user.mon
  local typeName = mon and M.hiddenPowerType(battle and battle.data, mon.dvs)
  if not typeName then return nil end
  return setmetatable({ type = typeName }, { __index = move })
end

-- ---------------------------------------------------------------------------
-- THE INVERSE BATTLE
-- ---------------------------------------------------------------------------
function M.inverseFor(data, battleType)
  local inv = M.active(data) and tables(data).inverse
  if inv and battleType ~= nil and tonumber(battleType) == inv.battleType then return inv end
  return nil
end

local function wram(save)
  if not save then return nil end
  save.g2Wram = save.g2Wram or {}
  return save.g2Wram
end

-- arms `battle` as an inverse battle: the chart swapped for this battle and
-- the score DoBattle zeroes kept as the effectiveness texts print
function M.arm(battle, inv, save)
  if not (battle and inv) then return end
  battle.inverse = inv
  require("src.battle.TypeChart").useMatchups(inv.matchups)
  local s = inv.score
  local mem = s and wram(save)
  if not mem then return end
  mem[s.address] = 0
  battle.onEffectiveness = function(typeMult, ctx)
    -- the text prints once per move on the cartridge (a multi-hit move only
    -- on its last strike); the port reprints it per strike, so count a move
    -- once
    if ctx then
      if ctx.inverseCounted then return end
      ctx.inverseCounted = true
    end
    local v = tonumber(mem[s.address]) or 0
    if typeMult > 10 then
      v = (v + s.se) % 256               -- inc [hl]
      if v >= 128 then v = v - 1 end     -- bit 7, [hl] / jr z / dec [hl]
    elseif typeMult < 10 then
      v = (v + s.nve) % 256              -- dec [hl] / dec [hl]
    end
    mem[s.address] = v
  end
end

-- ---------------------------------------------------------------------------
-- THE DAMAGE'S ONE MULTIPLY (round 112, battle111.damage112)
--
-- BattleCommand_stab: wTypeMatchup starts at the neutral value n, each chart
-- row doubles or halves it (_CheckTypeMatchup), STAB adds half of it
-- (`srl b / add a, b`), sun / rain add half or halve it (DoWeatherModifiers),
-- and only then is the damage multiplied by it and divided by n -- one floor,
-- where Crystal floors after STAB and after every row.  `rows` are the chart's
-- multipliers in tenths (TypeChart.rows), `weather` the weather's (15 / 5 /
-- nil, Weather.modifier).  Answers nil off Polished or on an older cache.
-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- ABILITIES / ITEMS IN THE MULTIPLY (round 113, field.polished.battle113 --
-- src/import/Gen2PolishedAbilities.lua).  GetAbility: none at all with the
-- wInitialOptions bit clear; otherwise the personality byte's bits pick one
-- of the three BaseData ids (the variant form's own row).  A mon whose
-- personality the port never stored (no pcPersonality) answers nil --
-- unknown, not "no ability".
-- ---------------------------------------------------------------------------
local function b113(data)
  local p = data and data.field and data.field.polished
  return p and p.battle113 or nil
end

function M.abilityOf(data, mon)
  local t = isPolished() and b113(data)
  local a = t and t.abilities
  if not (a and type(mon) == "table") then return nil end
  local okS, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
  local st = okS and PS.tables and PS.tables(data)
  local initial = st and st.options and tonumber(st.options.initial) or 0
  if math.floor(initial / (tonumber(a.option) or 1)) % 2 == 0 then return 0 end
  local p = tonumber(mon.pcPersonality)
  if not p then return nil end
  local key = tostring(mon.species)
  if mon.form and a.species[key .. "_F" .. tostring(mon.form)] then key = key .. "_F" .. tostring(mon.form) end
  local row = a.species[key]
  if not row then return nil end
  local bits = require("bit").band(p, tonumber(a.mask) or 0)
  if bits == a.first then return row[1] end
  if bits == a.second then return row[2] end
  return row[3]
end

function M.matchupDamage(data, d, rows, stab, weather, skipZero, extra)
  local t = M.active(data) and tables(data).damage112
  local n = t and tonumber(t.neutral)
  if not n then return nil end
  local m = n
  for _, r in ipairs(rows or {}) do
    if not (skipZero and r == 0) then m = math.floor(m * r / 10) end
  end
  -- wTypeModifier: the chart's matchup before STAB (Expert Belt reads it)
  local chart = m % 256
  local t113 = extra and b113(data)
  local attacker = extra and extra.attacker
  local adapt = t113 and t113.adaptability and attacker
    and M.abilityOf(data, attacker.mon) == t113.adaptability
  if stab and adapt then m = m * 2               -- .stab: add a, a
  elseif stab then m = m + math.floor(m / 2) end
  if weather == 15 then m = m + math.floor(m / 2)
  elseif weather == 5 then m = math.floor(m / 2) end
  m = m % 256                     -- the matchup is one byte
  local out = d * m
  -- Expert Belt: `cp T / ld a, $MD / call nc, MultiplyAndDivide` on the
  -- product, before the divide by the neutral value
  local eb = t113 and t113.expertBelt
  if eb and attacker and chart >= eb.threshold then
    local def = require("src.battle.HoldItems").defOf(attacker)
    if def and tonumber(def.heldEffect) == eb.effect then
      out = math.floor(out * eb.mul / eb.div)
    end
  end
  out = math.floor(out / n)
  if out > 0xFFFF then out = 0xFFFF end
  -- .damage_ok: a zero result is raised to 1 (or b / ret nz / inc a)
  return math.max(out, 1)
end

-- back to the cartridge's ordinary chart once the battle is over
function M.disarm(data)
  if data and data.type_chart then
    pcall(require("src.battle.TypeChart").load, data)
  end
end

return M
