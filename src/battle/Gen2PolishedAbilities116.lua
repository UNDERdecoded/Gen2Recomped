-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: the damage-hook abilities of round 116, and the step they
-- run at.  Installed into Gen2PolishedAbilityHooks (its RULES table); every
-- entry point answers nil / false off Polished Crystal or on a cache from
-- before round 116.  Parameters come from the handlers' own code
-- (field.polished.battle113.damage) and field.polished.battle116
-- (src/import/Gen2PolishedDamage116.lua); nothing here holds cartridge data.
--
-- WHERE THEY RUN.  BattleCommand_damagecalc multiplies the level term by the
-- power and the attack (DamagePass1/2), then -- once the stat boosts are in
-- -- calls ApplyDamageAbilities (the user's handler, then the target's after
-- GetOpponentAbilityAfterMoldBreaker), each a MultiplyAndDivide on that
-- PRODUCT, and only afterwards divides by the defence and by 50
-- (DamagePass3).  The _AfterTypeMatchup tables run later, at stab_done.  So
-- Damage.compute hands this module the product (`beforeDivision`) and the
-- finished damage after the matchup (`stage = "after"`).
--
--   TOUGH CLAWS  CheckContactMove: Protective Pads -> none; a Punching
--                Glove and a punching move -> none; otherwise the category
--                byte compared with 1 for AbnormalContactMoves, 0 for the rest
--   SHEER FORCE  a move whose script carries either secondary-effect command
--                (battle116.sheerForce.moves); CheckSheerForceNegation also
--                refuses that move's secondary effect (MoveEffects sideChance)
--   RECKLESS     the move's effect byte is one the handler compares
--   ANALYTIC     the user moves second this turn (wEnemyGoesFirst xor
--                hBattleTurn); the Future Sight case is not modelled
--   PIXILATE / GALVANIZE  AteAbilities: a type-0 move becomes the handler's
--                `ld b, type` for the rest of the damage (STAB, the chart,
--                type items) and is multiplied
--   HUGE POWER, the four pinch abilities, THICK FAT, MARVEL SCALE -- the
--                same table, so they move to the product too, and
--                src/battle/Abilities.lua stands aside for them (`handles`)
--   MOLD BREAKER  a target ability on MoldBreakerSuppressedAbilities counts
--                as none for the whole damage (`moldBreaker` wraps it)
local M = {}

local function last(list) return list and list[#list] end
local function has(list, v)
  for _, x in ipairs(list or {}) do if x == v then return true end end
  return false
end

local H -- Gen2PolishedAbilityHooks, set by install

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  return type(D) == "table" and D or nil
end

local function t116(data)
  data = dataOf(data)
  local f = data and data.field
  local p = f and type(f.polished) == "table" and f.polished
  return p and p.battle116 or nil
end
M.tables = t116

local function moveType(move)
  return require("src.battle.Abilities").normalizeType(move and move.type)
end

local function heldEffect(data, b)
  local mon = b and b.mon
  local id = mon and mon.item
  local def = id and data and data.items and data.items[id]
  return def and tonumber(def.heldEffect) or nil
end

local CATEGORY = { physical = 0, special = 1, status = 2 }

function M.contact(c)
  local t = t116(c.data)
  local k = t and t.contact
  if not (k and c.move) then return false end
  local eff = heldEffect(c.data, c.attacker)
  if eff and k.pads and eff == k.pads then return false end
  if eff and k.glove and eff == k.glove and has(k.punching, c.move.id) then return false end
  local cat = CATEGORY[c.move.category or (c.special and "special" or "physical")] or 0
  local want = has(k.abnormal, c.move.id) and 1 or 0
  return cat == want
end

local function hpOf(b)
  local mon = b and b.mon
  return mon and mon.hp, mon and ((mon.stats and mon.stats.hp) or mon.maxHp)
end

-- CheckPinch: GetThirdMaxHP / CompareHP -- at or under a third
local function pinch(b)
  local cur, max = hpOf(b)
  if not (cur and max) then return false end
  return cur <= math.max(1, math.floor(max / 3))
end

local function physical(c)
  local cat = c.move and c.move.category
  if cat then return cat == "physical" end
  return not c.special
end

local RULES = {
  TOUGH_CLAWS = function(c, p) if M.contact(c) then return last(p.lda) end end,
  SHEER_FORCE = function(c, p)
    local t = t116(c.data)
    if t and t.sheerForce and has(t.sheerForce.moves, c.move.id) then return last(p.lda) end
  end,
  RECKLESS = function(c, p)
    local t = t116(c.data)
    local e = t and t.effects and t.effects[c.move.id]
    if e and has(p.cp, e) then return last(p.lda) end
  end,
  ANALYTIC = function(c, p)
    local slot = c.attacker and tonumber(c.attacker.turnSlot)
    if slot and slot > 1 then return last(p.lda) end
  end,
  PIXILATE = function(c, p) if c.retyped then return last(p.lda) end end,
  HUGE_POWER = function(c, p) if physical(c) then return last(p.lda) end end,
  THICK_FAT = function(c, p) if has(p.types, moveType(c.move)) then return last(p.lda) end end,
  MARVEL_SCALE = function(c, p)
    local mon = c.defender and c.defender.mon
    if mon and mon.status and mon.status ~= "" and physical(c) then return last(p.lda) end
  end,
}
RULES.GALVANIZE = RULES.PIXILATE
RULES.PURE_POWER = RULES.HUGE_POWER
-- PinchAbility: `ld b, type / jr PinchAbility -> CheckPinch / jr z,
-- TypeDependentAbility` -- the type is the handler's `ld b`, the multiplier
-- TypeDependentAbility's (battle116.pinch, read off its code)
local function pinchRule(c, p)
  local t = t116(c.data)
  local mod = t and t.pinch and t.pinch.mod
  if mod and pinch(c.attacker) and moveType(c.move) == p.ldbTypes[1] then return mod end
end
RULES.OVERGROW, RULES.BLAZE, RULES.TORRENT, RULES.SWARM = pinchRule, pinchRule, pinchRule, pinchRule

-- the move as AteAbilities leaves it: a copy carrying the new type, or nil
function M.retype(data, attacker, move)
  data = dataOf(data)
  if not (H and H.active() and move) then return nil end
  local t, b = t116(data), H.tables(data)
  if not (t and t.normalType and b and b.damage and b.names) then return nil end
  local id = H.abilityId(data, attacker and attacker.mon)
  local slug = id and id > 0 and H.slug(b.names[id])
  -- AteAbilities' handlers (Pixilate, Galvanize): the rule they share
  if not slug or H.RULES[slug] ~= RULES.PIXILATE then return nil end
  local p = b.damage[id]
  local to = p and p.ldbTypes and p.ldbTypes[1]
  if not to or moveType(move) ~= t.normalType then return nil end
  local copy = {}
  for k, v in pairs(move) do copy[k] = v end
  copy.type = to
  return copy
end

-- true when this cartridge's hooks apply the battler's ability themselves,
-- so src/battle/Abilities.lua must not apply it a second time
function M.handles(data, battler)
  data = dataOf(data)
  if not (H and H.active() and t116(data)) then return false end
  local b = H.tables(data)
  if not (b and b.damage and b.names) then return false end
  if battler and battler._pcAbilityOff then return false end
  local id = H.abilityId(data, battler and battler.mon)
  local p = id and id > 0 and b.damage[id]
  return (p and p.stage == "before" and H.RULES[H.slug(b.names[id]) or ""]) and true or false
end

-- MOLD BREAKER: marks the target's ability as none for the length of one
-- damage computation; returns the undo, or nil when it does not apply
function M.moldBreaker(data, attacker, defender)
  data = dataOf(data)
  if not (H and H.active() and type(defender) == "table") then return nil end
  local t, b = t116(data), H.tables(data)
  local mb = t and t.moldBreaker
  if not (mb and b) then return nil end
  local uid = H.abilityId(data, attacker and attacker.mon)
  if uid ~= mb.id then return nil end
  local did = H.abilityId(data, defender.mon)
  if not (did and did > 0 and has(mb.suppressed, did)) then return nil end
  if defender._pcAbilityOff then return nil end
  defender._pcAbilityOff = true
  return function() defender._pcAbilityOff = nil end
end

-- the product's step: AteAbilities' retype, then the user's handler and the
-- target's; answers the product and the move the rest of the damage uses
function M.beforeDivision(attacker, defender, move, product, opts)
  if not (H and H.active()) then return product, move end
  local data = dataOf(opts and opts.data)
  local retyped = M.retype(data, attacker, move)
  local m = retyped or move
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.data = data
  o.stage, o.retyped = "before", retyped and true or nil
  return H.damage(attacker, defender, m, product, o), m
end

-- CheckSheerForceNegation: the move's secondary effect does not happen
function M.negatesSecondary(user, move)
  if not (H and H.active() and move and user) then return false end
  local data = dataOf(nil)
  local t, b = t116(data), H.tables(data)
  local sf = t and t.sheerForce
  if not (sf and b) then return false end
  if H.abilityId(data, user.mon) ~= sf.ability then return false end
  return has(sf.moves, move.id)
end

function M.install(hooks)
  H = hooks
  for k, f in pairs(RULES) do
    if hooks.RULES[k] == nil then hooks.RULES[k] = f end
  end
end

return M
