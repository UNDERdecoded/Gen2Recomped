-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 118: BattleCommand_damagecalc's own steps on the
-- level x power x attack product, in its order, after the damage-hook
-- abilities and before DamagePass3 divides by the defence and by 50:
--
--   burn   a burned user's physical move x mod (half), unless it has Guts
--   crit   x mod (3/2), or Sniper's mod (9/4) -- the level is NOT doubled
--   user's held item, by held effect (GetUserItem: effect, parameter):
--          type boost      the move's type is the parameter     x 6/5
--          category boost  the move's category is the parameter x 11/10
--          choice          parameter 0 and a physical move, or the special
--                          parameter and a special move         x 3/2
--          Metronome       x (base + count * 16) nibbles, the count of
--                          straight uses (battler.pcMetronomeCount; 0 when
--                          the port has not counted)
--          punching glove  a punching move                      x 11/10
--          Life Orb                                              x 13/10
--   target's held item  a special move (not the skipped effect)  x 2/3
--
-- and NEUTRALIZING GAS: while one side's ability is it, the other side's
-- ability counts as none unless AbilityCanBeSuppressed keeps it.
--
-- Crystal's Charcoal-style x1.1 after the damage (HeldItems.applyTypeBoost)
-- never applied here -- Polished Crystal has no TypeBoostItems table -- so
-- every type booster was dead weight until this.  The tables are
-- field.polished.held118 (src/import/Gen2PolishedHeld118.lua); off Polished
-- Crystal, or on an older cache, every entry point leaves things alone.
local M = {}

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() == "polishedcrystal" or false
end

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  return type(D) == "table" and D or nil
end

local function tables(data)
  data = dataOf(data)
  local f = data and data.field
  local p = f and type(f.polished) == "table" and f.polished
  return p and p.held118 or nil
end
M.tables = tables

-- the product path is on: Polished, this round's tables, and round 116's
-- product step (Damage.compute's pcStage)
function M.active(data)
  if not isPolished() then return false end
  data = dataOf(data)
  if not tables(data) then return false end
  return require("src.battle.Gen2PolishedAbilities116").tables(data) ~= nil
end

local function mul(d, md)
  md = tonumber(md)
  if not md then return d end
  local n, q = math.floor(md / 16), md % 16
  if q == 0 then return d end
  return math.floor(d * n / q)
end

local function heldOf(data, battler)
  local mon = battler and battler.mon
  local id = mon and mon.item
  local def = id and data and data.items and data.items[id]
  if type(def) ~= "table" then return nil end
  return tonumber(def.heldEffect), tonumber(def.heldParam) or 0
end

local function abilityId(data, battler)
  if battler and battler._pcAbilityOff then return 0 end
  local H = require("src.battle.Gen2PolishedAbilityHooks")
  return H.abilityId(data, battler and battler.mon) or 0
end

local CATEGORY = { physical = 0, special = 1, status = 2 }

-- opts: special, crit, burned (the user's stat penalty is the burn's),
-- move effect name/number via moveEffect
function M.product(data, attacker, defender, move, product, opts)
  data = dataOf(data)
  local t = tables(data)
  if not (t and move) then return product end
  opts = opts or {}
  local special = opts.special and true or false
  -- the burn
  if t.burn and opts.burned and not special and abilityId(data, attacker) ~= t.burn.guts then
    product = mul(product, t.burn.mod)
  end
  -- (round 119) Flash Fire, between the burn and the crit
  product = require("src.battle.Gen2PolishedHeld119").flashFire(data, attacker, defender, move, product)
  -- the critical hit
  if t.crit and opts.crit then
    product = mul(product, abilityId(data, attacker) == t.crit.sniper and t.crit.sniperMod or t.crit.mod)
  end
  -- the user's held item
  local u = t.user or {}
  local effect, param = heldOf(data, attacker)
  local moveType = require("src.battle.Abilities").normalizeType(move.type)
  if effect then
    if u.type_boost and effect == u.type_boost.effect then
      local name = t.types and t.types[param]
      if name and require("src.battle.Abilities").normalizeType(name) == moveType then
        product = mul(product, u.type_boost.mod)
      end
    elseif u.category_boost and effect == u.category_boost.effect then
      local cat = CATEGORY[move.category or (special and "special" or "physical")]
      if cat == param then product = mul(product, u.category_boost.mod) end
    elseif u.choice and effect == u.choice.effect then
      if (param == 0 and not special) or (param == u.choice.special and special) then
        product = mul(product, u.choice.mod)
      end
    elseif u.metronome_item and effect == u.metronome_item.effect then
      local n = math.floor(tonumber(attacker and attacker.pcMetronomeCount) or 0)
      product = mul(product, (u.metronome_item.base + n * 16) % 256)
    elseif u.punching_glove and effect == u.punching_glove.effect then
      local P = data.field and data.field.polished
      local k = P and P.battle116 and P.battle116.contact
      for _, id in ipairs(k and k.punching or {}) do
        if id == move.id then product = mul(product, u.punching_glove.mod) break end
      end
    elseif u.life_orb and effect == u.life_orb.effect then
      product = mul(product, u.life_orb.mod)
    end
  end
  -- the target's held item
  local tg = t.target
  local dEffect = heldOf(data, defender)
  if tg and dEffect == tg.effect and special then
    local P = data.field and data.field.polished
    local e = P and P.battle116 and P.battle116.effects and P.battle116.effects[move.id]
    if not (tg.skipEffect and e == tg.skipEffect) then product = mul(product, tg.mod) end
  end
  return product
end

-- ---------------------------------------------------------------------------
-- NEUTRALIZING GAS: the ability id the cartridge's GetUserAbility /
-- GetOpponentAbility would answer -- 0 when the OTHER active battler's raw
-- ability is the gas and this one is not on the keep list
local function battleOf()
  local ok, G45 = pcall(require, "src.battle.Gen45Abilities")
  local b = ok and G45.battle or nil
  if type(b) ~= "table" or b.result ~= nil then return nil end
  return b
end

function M.install(H)
  if H._held118 then return end
  H._held118 = true
  local raw = H.abilityId
  H.abilityId = function(data, mon)
    local id = raw(data, mon)
    if not id or id == 0 then return id end
    local t = tables(dataOf(data))
    local gas = t and t.gas
    if not gas then return id end
    local b = battleOf()
    if not b then return id end
    local me, other
    if b.player and b.player.mon == mon then me, other = b.player, b.enemy
    elseif b.enemy and b.enemy.mon == mon then me, other = b.enemy, b.player end
    if not (me and other and other.mon) then return id end
    if (tonumber(other.mon.hp) or 0) <= 0 then return id end
    if raw(data, other.mon) ~= gas.id then return id end
    for _, k in ipairs(gas.keep or {}) do if k == id then return id end end
    return 0
  end
  -- GUTS is one of ApplyDamageAbilities' handlers (GutsAbility: any status
  -- -> ApplyPhysicalAttackDamageMod with its own multiplier), so it moves to
  -- the product like the others and Abilities.lua stands aside for it
  if H.RULES.GUTS == nil then
    H.RULES.GUTS = function(c, p)
      local mon = c.attacker and c.attacker.mon
      local status = mon and mon.status
      if status and status ~= "" and status ~= "OK" and not c.special then
        return p.lda and p.lda[#p.lda] or nil
      end
    end
  end
end

return M
