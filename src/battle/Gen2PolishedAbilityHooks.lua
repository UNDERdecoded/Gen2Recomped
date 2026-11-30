-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S ABILITIES IN BATTLE (round 115).  Polished Crystal only;
-- every entry point answers nil on any other cartridge.
--
-- WHICH ABILITY: GetAbility (Gen2PolishedBattle.abilityOf) -- the option bit,
-- the personality byte's ability bits, the species' (or variant form's) three
-- ids.  A mon the port made without a personality byte gets one the way the
-- cartridge rolls a wild one (first or second slot at random, its nature and
-- shininess kept), stored on the mon so it stays the same ability and the
-- save codec writes it.
--
-- WHAT IT IS CALLED: the ROM's own AbilityNames (field.polished.battle113.
-- names), slugged the way src/battle/Abilities.lua keys its rules, so every
-- rule that file already has -- the pinch boosts, the attack / defence
-- modifiers, the immunities and absorbs, the switch-in, contact, weather and
-- end-of-turn abilities, the accuracy and speed modifiers -- applies to this
-- cartridge's mons
-- through Abilities.of.
--
-- WHAT THAT FILE DOES NOT HAVE: the damage hooks ApplyDamageAbilities /
-- _AfterTypeMatchup run for abilities newer than Gen 3.  Their parameters --
-- the multiplier nibbles, thresholds, move lists, types -- come from the
-- handlers' own code (field.polished.battle113.damage, Gen2PolishedAbilities
-- import); the rule each applies is below, keyed by the ability's name.
local M = {}

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() == "polishedcrystal" or false
end
M.active = isPolished

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  return type(D) == "table" and D or nil
end

local function b113(data)
  local f = data and data.field
  local p = f and type(f.polished) == "table" and f.polished
  return p and p.battle113 or nil
end
M.tables = b113

-- a name's words upper-cased and joined by _, and the two that
-- Abilities.lua spells as one word, as Emerald's name table does
local ALIAS = { COMPOUND_EYES = "COMPOUNDEYES", LIGHTNING_ROD = "LIGHTNINGROD" }
function M.slug(name)
  if type(name) ~= "string" or name == "" then return nil end
  local s = name:upper():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
  if s == "" then return nil end
  return ALIAS[s] or s
end

-- A personality byte for a mon the port made without one: GetAbility's own
-- bit values for the first / second slot (battle113.abilities.first/second),
-- the nature the port keeps, the shiny flag (save114.masks.shiny).
function M.ensurePersonality(data, mon)
  if type(mon) ~= "table" or mon.pcPersonality ~= nil or not isPolished() then return end
  local t = b113(data)
  local a = t and t.abilities
  if not (a and a.first and a.second) then return end
  local shiny = false
  local okP, Pokemon = pcall(require, "src.pokemon.Pokemon")
  if okP and Pokemon.isShiny then
    local ok, v = pcall(Pokemon.isShiny, mon)
    shiny = ok and v == true
  end
  -- first or second slot, decided by the mon itself rather than a roll, so
  -- both ends of a link battle (and every reload) agree on it
  local dv = type(mon.dvs) == "table" and mon.dvs or {}
  local h = (tonumber(dv.attack) or 0) + (tonumber(dv.defense) or 0) * 3 + (tonumber(dv.speed) or 0) * 5
    + (tonumber(dv.special or dv.spatk) or 0) * 7 + (tonumber(mon.otId or mon.id) or 0)
  local p = (h % 2 == 0) and a.first or a.second
  p = p + ((tonumber(mon.pcNature) or 0) % 32)
  local P = data.field and data.field.polished
  local s = P and P.save114
  local mask = s and s.masks and tonumber(s.masks.shiny)
  if shiny and mask then p = require("bit").bor(p, mask) end
  mon.pcPersonality = p % 256
  if shiny then mon.shiny = true end
end

-- the ability id (0 = none) or nil
function M.abilityId(data, mon)
  if not isPolished() then return nil end
  data = dataOf(data)
  if not b113(data) then return nil end
  M.ensurePersonality(data, mon)
  return require("src.battle.Gen2PolishedBattle").abilityOf(data, mon)
end

-- Abilities.of for a Polished battler: the slug, false for none, nil when
-- this cartridge's rules do not apply (another game, an old cache)
function M.of(battler)
  if not isPolished() or type(battler) ~= "table" then return nil end
  local data = dataOf()
  local t = b113(data)
  if not (t and t.names) then return nil end
  -- Mold Breaker's target, for one damage computation (round 116)
  if battler._pcAbilityOff then return false end
  local id = M.abilityId(data, battler.mon)
  if id == nil then return nil end
  if id == 0 then return false end
  return M.slug(t.names[id]) or false
end

-- ---------------------------------------------------------------------------
-- the damage hooks
-- ---------------------------------------------------------------------------
local function mul(d, md)
  md = tonumber(md)
  if not md then return d end
  local n, q = math.floor(md / 16), md % 16
  if q == 0 then return d end
  return math.floor(d * n / q)
end

local function last(list) return list and list[#list] end

local function has(list, v)
  for _, x in ipairs(list or {}) do if x == v then return true end end
  return false
end

local function moveType(move)
  local A = require("src.battle.Abilities")
  return A.normalizeType(move and move.type)
end

local function hp(b)
  local mon = b and b.mon
  return mon and mon.hp, mon and ((mon.stats and mon.stats.hp) or mon.maxHp)
end

local function genderOf(data, b)
  local okP, Pokemon = pcall(require, "src.pokemon.Pokemon")
  if not (okP and Pokemon.genderOf and b and b.mon) then return nil end
  local ok, g = pcall(Pokemon.genderOf, data, b.mon)
  return ok and g or nil
end

-- the matchup in the cartridge's own units (wTypeModifier): the chart's
-- tenths scaled to its neutral value
local function typeModifier(data, mult)
  local P = data.field and data.field.polished
  local b111 = P and P.battle111
  local n = b111 and b111.damage112 and tonumber(b111.damage112.neutral) or 16
  return math.floor((tonumber(mult) or 10) * n / 10)
end

M.RULES = {
  -- attacker ("user") side
  TECHNICIAN = function(c, p) if (tonumber(c.move.power) or 0) < (p.cp[1] or 0) then return last(p.lda) end end,
  TINTED_LENS = function(c, p) if typeModifier(c.data, c.mult) < (p.cp[1] or 0) then return last(p.lda) end end,
  IRON_FIST = function(c, p) if has(p.moves, c.move.id) then return p.ldb[1] end end,
  MEGA_LAUNCHER = function(c, p) if has(p.moves, c.move.id) then return p.ldb[1] end end,
  SHARPNESS = function(c, p) if has(p.moves, c.move.id) then return p.ldb[1] end end,
  STEELY_SPIRIT = function(c, p) if moveType(c.move) == p.ldbTypes[1] then return last(p.lda) end end,
  GORILLA_TACTICS = function(c, p) if not c.special then return last(p.lda) end end,
  SOLAR_POWER = function(c, p) if c.special and c.weather == "SUN" then return last(p.lda) end end,
  SAND_FORCE = function(c, p)
    if c.weather ~= "SANDSTORM" then return nil end
    local t = moveType(c.move)
    for i = 2, #p.types do if p.types[i] == t then return last(p.lda) end end
  end,
  RIVALRY = function(c, p)
    local a, b = genderOf(c.data, c.attacker), genderOf(c.data, c.defender)
    if not ((a == "male" or a == "female") and (b == "male" or b == "female")) then return nil end
    if a == b then return p.lda[1] end
    return p.lda[2]
  end,
  -- defender ("target") side
  FILTER = function(c, p) if typeModifier(c.data, c.mult) >= (p.cp[1] or 999) then return last(p.lda) end end,
  SOLID_ROCK = function(c, p) if typeModifier(c.data, c.mult) >= (p.cp[1] or 999) then return last(p.lda) end end,
  MULTISCALE = function(c, p)
    local cur, max = hp(c.defender)
    if cur and max and cur >= max then return last(p.lda) end
  end,
  FUR_COAT = function(c, p) if not c.special then return last(p.lda) end end,
  DRY_SKIN = function(c, p) if moveType(c.move) == p.types[1] then return last(p.lda) end end,
}
M.RULES.PRISM_ARMOR = M.RULES.FILTER

-- d after this cartridge's damage-hook abilities that src/battle/Abilities.lua
-- does not already apply; d unchanged off Polished
function M.damage(attacker, defender, move, d, opts)
  if not isPolished() or type(d) ~= "number" or not move then return d end
  local data = dataOf(opts and opts.data)
  local t = b113(data)
  if not (t and t.damage and t.names) then return d end
  local c = { data = data, attacker = attacker, defender = defender, move = move,
              mult = opts and opts.mult, special = opts and opts.special, weather = opts and opts.weather,
              retyped = opts and opts.retyped }
  -- round 116: `stage` "before" (the product, Gen2PolishedAbilities116
  -- beforeDivision) or "after" (the matchup); nil runs both, as before
  local stage = opts and opts.stage
  for _, side in ipairs({ { attacker, "user" }, { defender, "target" } }) do
    local b = side[1]
    local id = b and not b._pcAbilityOff and M.abilityId(data, b.mon)
    local p = id and id > 0 and t.damage[id]
    if p and stage and p.stage ~= stage then p = nil end
    local rule = p and p.side == side[2] and M.RULES[M.slug(t.names[id]) or ""]
    if rule then
      local ok, md = pcall(rule, c, p)
      if ok and md then d = mul(d, md) end
    end
  end
  return d
end

-- round 116: Tough Claws, Sheer Force, Reckless, Analytic, Pixilate /
-- Galvanize, the product step, Mold Breaker (src/battle/Gen2PolishedAbilities116)
require("src.battle.Gen2PolishedAbilities116").install(M)
-- round 118: Neutralizing Gas and Guts on the product (src/battle/Gen2PolishedHeld118)
require("src.battle.Gen2PolishedHeld118").install(M)

return M
