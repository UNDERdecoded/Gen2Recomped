-- ADVENTURE RED'S OWN MOVE EFFECTS.
--
-- The hack's effect table (ROM 0x903B70) has sixteen effects FireRed never had and new scripts for twenty-five it did:
-- the script asks which MOVE is being used and goes its own way.  So this file is keyed by move, and a move that is not
-- here keeps the record its effect number gives it.  BattleState:effectRecord asks here first, for this game only.
local Abilities = require("src.battle.Abilities")
local Gen3 = require("src.battle.Gen3MoveEffects")
local MoveEffects = require("src.battle.MoveEffects")
local Strings = require("src.core.Strings")
local Weather = require("src.battle.Weather")

local M = { records = {} }
local R = M.records
local FAILED = "But, it failed!"

local function name(b) return require("src.battle.BattleText").displayName(b) end
local function maxHp(b) return (b.mon.stats and b.mon.stats.hp) or b.mon.maxHp or 1 end
local function itemOf(b) return b.mon.item or b.mon.heldItem end
local function hasType(b, t) for _, own in ipairs(b.curTypes or {}) do if own == t then return true end end return false end
local function each(ids, record) for id in ids:gmatch("%S+") do R[id] = record end end
local function shim(fn) return function(ctx) return fn(ctx.battle, ctx.user, ctx.target, ctx.move, ctx.moveInst) end end
local function status(fn, checked) return { kind = "primary", run = shim(fn), accuracyChecked = checked or nil } end
local function hit(spec) spec.kind = "full"; return spec end
local function field(battle)
  local out = {}
  for pos = 0, 3 do local b = battle:battlerAt(pos); if b and b.mon and b.mon.hp > 0 then out[#out + 1] = b end end
  return out
end

-- STAT STAGES --------------------------------------------------------------------------------------------------------
local function raise(...) return status(Gen3.stagesOn("user", { ... })) end
R.HONE_CLAWS = raise({ "attack", 1 }, { "accuracy", 1 })
R.WORK_UP = raise({ "attack", 1 }, { "spatk", 1 })
R.COIL = raise({ "attack", 1 }, { "defense", 1 }, { "accuracy", 1 })
R.QUIVER_DANCE = raise({ "spatk", 1 }, { "spdef", 1 }, { "speed", 1 })
R.SHIFT_GEAR = raise({ "attack", 1 }, { "speed", 2 })
R.COTTON_GUARD = raise({ "defense", 3 })
R.TAIL_GLOW = raise({ "spatk", 3 })
R.GEOMANCY = raise({ "spatk", 2 }, { "spdef", 2 }, { "speed", 2 })
R.GEOMANCY.charge = { anim = "XSTATITEM_ANIM", enemyAnim = "XSTATITEM_DUPLICATE_ANIM" }
-- the price first, then the gain
do
  local cost = Gen3.stagesOn("user", { { "defense", -1 }, { "spdef", -1 } })
  local gain = Gen3.stagesOn("user", { { "attack", 2 }, { "spatk", 2 }, { "speed", 2 } })
  R.SHELL_SMASH = status(function(battle, user, target)
    local out = cost(battle, user, target)
    for _, line in ipairs(gain(battle, user, target)) do out[#out + 1] = line end
    return out
  end)
  -- GROWTH is worth two stages while the sun is out
  local one = Gen3.stagesOn("user", { { "attack", 1 }, { "spatk", 1 } })
  local two = Gen3.stagesOn("user", { { "attack", 2 }, { "spatk", 2 } })
  R.GROWTH = status(function(battle, user, target)
    return (Weather.current(battle) == Weather.SUN and two or one)(battle, user, target)
  end)
end
-- every GRASS type on the field, the foe's included
local function grassStages(rows)
  return status(function(battle)
    local out, found = {}, false
    for _, b in ipairs(field(battle)) do
      if hasType(b, "GRASS") then
        found = true
        for _, line in ipairs(Gen3.stagesOn("user", rows)(battle, b, b)) do out[#out + 1] = line end
      end
    end
    return found and out or { Strings(FAILED) }
  end)
end
R.FLOWER_GUARD = grassStages({ { "defense", 1 } })
R.ROTOTILLER = grassStages({ { "attack", 1 }, { "spatk", 1 } })
R.ACUPRESSURE = status(function(battle, user, target)
  local open = {}
  for _, stat in ipairs({ "attack", "defense", "speed", "spatk", "spdef", "accuracy", "evasion" }) do
    if (user.stages[stat] or 0) < 6 then open[#open + 1] = stat end
  end
  if #open == 0 then return { Strings(FAILED) } end
  return MoveEffects.changeStage(battle, user, open[battle.rng(1, #open)], 2, false)
end)

-- A HIT THAT MOVES A STAT -------------------------------------------------------------------------------------------
each("CLOSE_COMBAT", hit(Gen3.selfCost({ { "defense", -1 }, { "spdef", -1 } })))
each("HAMMER_ARM", hit(Gen3.selfCost({ { "speed", -1 } })))
local ArAbilities = require("src.battle.AdventureRedAbilities")
do
  local up = Gen3.selfCost({ { "speed", 1 } })
  each("FLAME_CHARGE", hit({ afterDamage = function(ctx, dealt) if not ArAbilities.sheer(ctx.user, ctx.move) then up.afterDamage(ctx, dealt) end end }))
end
local function rolls(ctx)
  if ArAbilities.sheer(ctx.user, ctx.move) then return false end
  local n, d = tonumber(ctx.move.secondaryChance) or 100, 100
  if Abilities.of(ctx.user) == "SERENE_GRACE" then n = n * 2 end
  return ctx.rng(0, d - 1) < n
end
each("CHARGE_BEAM FIERY_DANCE", hit({ afterDamage = function(ctx, dealt)
  if dealt > 0 and rolls(ctx) then
    for _, line in ipairs(MoveEffects.quietStage(ctx.battle, ctx.user, "spatk", 1, false)) do ctx.say(line) end
  end
end }))
R.ACID_SPRAY = hit({ run = function(ctx)
  if ctx.target.substituteHP or Abilities.of(ctx.target) == "SHIELD_DUST" then return {} end
  return MoveEffects.quietStage(ctx.battle, ctx.target, "spdef", -2, true)
end })
-- the three FANGS roll their flinch and their status apart
local function fang(statusId)
  return hit({ run = function(ctx)
    local out = {}
    for _, id in ipairs({ "FLINCH_SIDE_EFFECT1", statusId }) do
      for _, line in ipairs(MoveEffects.secondary[id](ctx.battle, ctx.user, ctx.target, ctx.move, ctx.moveInst)) do out[#out + 1] = line end
    end
    return out
  end })
end
R.FIRE_FANG, R.ICE_FANG, R.THUNDER_FANG = fang("BURN_SIDE_EFFECT2"), fang("FREEZE_SIDE_EFFECT1"), fang("PARALYZE_SIDE_EFFECT1")

-- RECOIL ------------------------------------------------------------------------------------------------------------
-- a share of the damage that was really done; ROCK HEAD and MAGIC GUARD pay none, and nobody is let off STRUGGLE
local function recoil(share)
  return function(ctx, dealt)
    if dealt <= 0 then return end
    local ability = Abilities.of(ctx.user)
    if ctx.move.id ~= "STRUGGLE" and (ability == "MAGIC_GUARD" or Abilities.ignoresRecoil(ctx.user)) then return end
    ctx.say(Strings("%s's\nhit with recoil!", name(ctx.user)))
    ctx.battle:applyDamage(ctx.user, math.max(1, math.floor(dealt / share)))
  end
end
each("STRUGGLE SUBMISSION TAKE_DOWN WILD_CHARGE HEAD_SMASH", hit({ afterDamage = recoil(4) }))
each("BRAVE_BIRD DOUBLE_EDGE WOOD_HAMMER", hit({ afterDamage = recoil(3) }))
R.VOLT_TACKLE = hit({ afterDamage = recoil(3) })
R.FLARE_BLITZ = hit({ afterDamage = recoil(3), run = shim(MoveEffects.secondary.BURN_SIDE_EFFECT2) })
each("JUMP_KICK HI_JUMP_KICK", hit({ onMiss = function(ctx, reason)
  if reason ~= "accuracy" or Abilities.of(ctx.user) == "MAGIC_GUARD" then return end
  ctx.say(Strings("%s\nkept going and\ncrashed!", name(ctx.user)))
  ctx.damage(ctx.user, math.max(1, math.floor(maxHp(ctx.user) / 2)))
end }))

-- POWER THAT DEPENDS ------------------------------------------------------------------------------------------------
local function doubled(when) return hit({ powerMultiplier = function(ctx) return when(ctx) and 2 or 1 end }) end
R.VENOSHOCK = doubled(function(ctx) return ctx.target.mon.status == "PSN" or ctx.target.mon.status == "TOX" end)
R.HEX = doubled(function(ctx) return ctx.target.mon.status ~= nil end)
R.ACROBATICS = doubled(function(ctx) return not itemOf(ctx.user) end)
R.ASSURANCE = doubled(function(ctx) return ctx.target.hurtThisTurn end)
R.BRINE = doubled(function(ctx) return ctx.target.mon.hp <= math.floor(maxHp(ctx.target) / 2) end)
-- twenty for every stage, and a lowered stat counts against it, as the hack adds them up
local function stagePower(base, who, stats)
  return hit({ powerMultiplier = function(ctx)
    local sum = 0
    for _, stat in ipairs(stats) do sum = sum + ((ctx[who].stages or {})[stat] or 0) end
    return math.max(1, base + 20 * sum) / math.max(1, ctx.move.power)
  end })
end
R.PUNISHMENT = stagePower(60, "target", { "attack", "defense", "speed", "spatk", "spdef" })
R.STORED_POWER = stagePower(20, "user", { "attack", "defense", "speed", "spatk", "spdef", "accuracy", "evasion" })
R.WAKE_UP_SLAP = hit({
  powerMultiplier = function(ctx)
    ctx.wakes = ctx.target.mon.status == "SLP" and not ctx.target.substituteHP
    return ctx.wakes and 2 or 1
  end,
  afterDamage = function(ctx)
    if not ctx.wakes or ctx.target.mon.hp <= 0 then return end
    ctx.target.mon.status, ctx.target.sleepTurns = nil, nil
    ctx.say(Strings("%s\nwoke up!", name(ctx.target)))
  end,
})
-- KNOCK OFF hits half as hard again while there is something to knock off
R.KNOCK_OFF = hit({
  powerMultiplier = function(ctx) return itemOf(ctx.target) and 1.5 or 1 end,
  afterDamage = Gen3.full.KNOCK_OFF_EFFECT.afterDamage,
})
-- always a critical hit; SHELL ARMOR and BATTLE ARMOR still say no
each("FROST_BREATH STORM_THROW", hit({ chooseDamage = function(ctx)
  local ability = Abilities.of(ctx.target)
  return ctx.battle:computeDamage(ctx.user, ctx.target, ctx.move,
    { rng = ctx.rng, forceCrit = ability ~= "SHELL_ARMOR" and ability ~= "BATTLE_ARMOR" })
end }))

-- THE REST ----------------------------------------------------------------------------------------------------------
-- SUCKER PUNCH needs a foe that is about to attack: one that chose a move with power and has not used it yet
R.SUCKER_PUNCH = hit({ gate = function(ctx)
  local plan = ctx.target.plannedAction
  local def = plan and not plan.special and plan.id and ctx.data.moves[plan.id]
  if def and (def.power or 0) > 0 then return true end
  return false, Strings(FAILED)
end })
R.CLEAR_SMOG = hit({ afterDamage = function(ctx, dealt)
  if dealt <= 0 then return end
  for _, b in ipairs(field(ctx.battle)) do b.stages = {} end
  ctx.say(Strings("All stat changes were\neliminated!"))
end })
R.INCINERATE = hit({ afterDamage = function(ctx, dealt)
  local id = itemOf(ctx.target)
  if dealt <= 0 or ctx.target.substituteHP or not id or not tostring(id):find("BERRY") then return end
  ctx.target.mon.item, ctx.target.mon.heldItem = nil, nil
  local def = ctx.data.items and ctx.data.items[id]
  ctx.say(Strings("%s's\n%s was burnt up!", name(ctx.target), def and def.name or "Berry"))
end })
R.HEAL_PULSE = status(function(battle, user, target)
  local max = maxHp(target)
  if target.mon.hp >= max or target.substituteHP then return { Strings(FAILED) } end
  target.mon.hp = math.min(max, target.mon.hp + math.max(1, math.floor(max / 2)))
  return { Strings("%s\nregained health!", name(target)) }
end)
-- ROOST puts a FLYING type on the ground until the turn is over
R.ROOST = status(function(battle, user, target, move, inst)
  local out = MoveEffects.primary.HEAL_EFFECT(battle, user, target, move, inst)
  if out[1] ~= Strings(FAILED) and hasType(user, "FLYING") and not user.roostTypes then
    user.roostTypes = user.curTypes
    local left = {}
    for _, t in ipairs(user.curTypes) do if t ~= "FLYING" then left[#left + 1] = t end end
    user.curTypes = #left > 0 and left or { "NORMAL" }
  end
  return out
end)
R.TAILWIND = status(function(battle, user)
  battle.tailwind = battle.tailwind or {}
  local side = user.isPlayer and "player" or "enemy"
  if (battle.tailwind[side] or 0) > 0 then return { Strings(FAILED) } end
  battle.tailwind[side] = 4
  return { Strings(user.isPlayer and "The tailwind blew from\nbehind your team!" or "The tailwind blew from\nbehind the foe's team!") }
end)
R.WORRY_SEED = status(function(battle, user, target)
  local has = Abilities.of(target)
  if has == "TRUANT" or has == "INSOMNIA" then return { Strings(FAILED) } end
  target.abilityOverride = "INSOMNIA"
  local out = { Strings("%s acquired\nInsomnia!", name(target)) }
  if target.mon.status == "SLP" then
    target.mon.status, target.sleepTurns = nil, nil
    out[2] = Strings("%s\nwoke up!", name(target))
  end
  return out
end, true)
R.GASTRO_ACID = status(function(battle, user, target)
  if not Abilities.of(target) then return { Strings(FAILED) } end
  target.abilityOverride = false
  return { Strings("%s's ability\nwas suppressed!", name(target)) }
end, true)
-- SKILL LINK always gets all five
do
  local plain = MoveEffects.full.TWO_TO_FIVE_ATTACKS_EFFECT
  M.multiHit = hit({ hitCount = function(ctx)
    return Abilities.of(ctx.user) == "SKILL_LINK" and 5 or plain.hitCount(ctx)
  end })
end

-- MOVES THAT CHANGE WHO IS STANDING THERE ---------------------------------------------------------------------------
-- who could come in for this battler: indexes into its party
local function bench(battle, b)
  local party, out = b.isPlayer and battle.game.save.party or battle.enemyParty or {}, {}
  if not b.isPlayer and battle.kind == "wild" then return out, party end
  local Party = require("src.pokemon.Party")
  for i, mon in ipairs(party) do
    local out_there = false
    for pos = 0, 3 do local x = battle:battlerAt(pos); if x and x.mon == mon then out_there = true end end
    if mon.hp > 0 and not out_there and not Party.isEgg(mon) then out[#out + 1] = i end
  end
  return out, party
end
M.bench = bench

local function bring(battle, b, index)
  local _, party = bench(battle, b)
  if b.isPlayer then
    battle:switchPlayerInto(b.position or 0, party[index])
  else
    battle:sendEnemyInto(b.position or 1, index)
  end
end

-- the user leaves by its own choice (U-TURN, VOLT SWITCH, BATON PASS)
function M.leave(battle, b)
  battle:actNext(function()
    if battle.result or b.mon.hp <= 0 or battle:battlerAt(b.position or 0) ~= b then return end
    local foes = false
    for _, x in ipairs(field(battle)) do if x.isPlayer ~= b.isPlayer then foes = true end end
    -- the last foe went down: the battle is over, nobody needs to change
    if not foes and (battle.kind == "wild" or b.isPlayer and #bench(battle, { isPlayer = false }) == 0) then return end
    local open, party = bench(battle, b)
    if #open == 0 then return end
    if not b.isPlayer or b.ally then return bring(battle, b, open[1]) end
    local function ask()
      battle:uiNext(function()
        return battle:buildScreen("PartyMenu", { battle = battle, forceSwitch = true, onSwitch = function(mon)
          battle.nextInsert = 0
          for _, i in ipairs(open) do if party[i] == mon then return bring(battle, b, i) end end
          ask() -- fainted, an Egg, or already out there: choose again
        end })
      end)
    end
    ask()
  end)
end

-- the target is thrown out for another (ROAR, WHIRLWIND, DRAGON TAIL, CIRCLE THROW)
local function throwOut(ctx, onRefuse)
  local battle, b = ctx.battle, ctx.target
  if Abilities.refusesPhasing(b) then
    ctx.say(Strings("%s\nanchored itself\nwith SUCTION CUPS!", name(b))); return true
  end
  if b.ingrained then ctx.say(Strings("%s anchored\nitself with its\nroots!", name(b))); return true end
  if battle.kind == "wild" then
    if ctx.user.mon.level < b.mon.level then return false end
    battle.result, battle.afterQueue = "run", "finish"
    return true
  end
  local open = bench(battle, b)
  if #open == 0 then return false end
  local index = open[battle.rng(1, #open)]
  battle:actNext(function()
    if battle.result or b.mon.hp <= 0 or battle:battlerAt(b.position or 0) ~= b then return end
    bring(battle, b, index)
  end)
  return true
end
each("DRAGON_TAIL CIRCLE_THROW", hit({ afterDamage = function(ctx, dealt)
  if dealt > 0 and ctx.target.mon.hp > 0 and ctx.user.mon.hp > 0 and not ctx.target.substituteHP then throwOut(ctx) end
end }))
do -- a wild battle keeps the ordinary record; a Trainer's Pokemon is changed for another
  local plain = MoveEffects.full.SWITCH_AND_TELEPORT_EFFECT.perform
  each("ROAR WHIRLWIND", hit({ perform = function(ctx)
    if ctx.battle.kind == "wild" then return plain(ctx) end
    if ctx.target.protecting and ctx.move.protectAffected ~= false then
      ctx.battle:cancelMoveAnim(); ctx.say(Strings("%s\nprotected itself!", name(ctx.target))); return
    end
    if ctx.target.invulnerable or not ctx.accuracyRoll() then
      ctx.battle:cancelMoveAnim(); ctx.say(Strings("%s's\nattack missed!", name(ctx.user))); return
    end
    if not throwOut(ctx) then ctx.battle:cancelMoveAnim(); ctx.say(Strings(FAILED)) end
  end }))
end
each("U_TURN VOLT_SWITCH", hit({ afterDamage = function(ctx, dealt)
  if dealt > 0 and ctx.user.mon.hp > 0 then ctx.user.wantsSwitch = true end
end }))
R.BATON_PASS = status(function(battle, user, target)
  if #bench(battle, user) == 0 then return { Strings(FAILED) } end
  return Gen3.primary.BATON_PASS_EFFECT(battle, user, target)
end)
-- the user faints, and whoever comes next arrives in full health
each("HEALING_WISH LUNAR_DANCE", status(function(battle, user)
  if #bench(battle, user) == 0 then return { Strings(FAILED) } end
  battle.healingWish = battle.healingWish or {}
  battle.healingWish[user.isPlayer and "player" or "enemy"] = true
  user.mon.hp = 0
  return { Strings("%s made\na healing wish!", name(user)) }
end))
function M.arrived(battle, b)
  local side = b.isPlayer and "player" or "enemy"
  if not (battle.healingWish and battle.healingWish[side]) then return end
  battle.healingWish[side] = nil
  if b.mon.hp >= maxHp(b) and not b.mon.status then return end
  b.mon.hp, b.mon.status, b.toxicCounter, b.sleepTurns = maxHp(b), nil, nil, nil
  battle:sayNext(Strings("The healing wish came\ntrue for %s!", name(b)))
  battle:drainNext()
end

-- the turn is over: ROOST lifts off, TAILWIND dies down, nobody has a plan any more
function M.turnEnded(battle)
  for _, b in ipairs(field(battle)) do
    if b.roostTypes then b.curTypes, b.roostTypes = b.roostTypes, nil end
    b.plannedAction = nil
  end
  for side, left in pairs(battle.tailwind or {}) do battle.tailwind[side] = left > 1 and left - 1 or nil end
end

function M.recordFor(move)
  if not move then return nil end
  return R[move.id] or (move.effect == "TWO_TO_FIVE_ATTACKS_EFFECT" and M.multiHit) or nil
end

return M
