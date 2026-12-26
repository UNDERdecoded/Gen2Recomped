-- ADVENTURE RED's own abilities.
--
-- The hack keeps Hoenn's 76 abilities under their old rules and adds 61 newer ones (79 SKILL LINK .. 139 PROTEAN).
-- The engine files it under generation 3, so src/battle/Gen45Abilities.lua, which answers for the same names on
-- Platinum and Black / White, stays silent for it. This file is the hack's answer, read out of its own code
-- (ROM 0x908060-0x909C00, 0x90A380-0x90A460, 0x90BBE8-0x90CC10, 0x16ADCF0). Several values are not the ones a
-- main-series game uses, and the hack's are the ones kept:
--
--   PRANKSTER / GALE WINGS  no extra priority: the holder goes first inside the move's own bracket (0x90C290)
--   SUPER LUCK              two critical stages, not one (0x9082C0)
--   RIVALRY                 x1.25 / x0.75, HEATPROOF halves Fire, DRY SKIN takes x1.25 from it (0x909E04)
--   LIGHTNINGROD            takes the move and raises Sp. Atk (0x90C130)
--   GOOEY                   answers a physical move, touching or not (0x90C6A0)
--   CURSED BODY             one time in three, and only against contact (0x90C5A0)
--   MOODY                   may pick accuracy and evasion (0x908F6A)
--   SNOW WARNING            its hail does not stop (0x9099A2)
--
-- NOT FOUND IN THE ROM (no code compares against their number): ADAPTABILITY, DARK AURA, FAIRY AURA, AURA BREAK,
-- DOWNLOAD's compare and NO GUARD's against a hidden target. Those follow the ability's own description, with the
-- main series' numbers.

local Strings = require("src.core.Strings")

local M = {}
local floor = math.floor
local A -- src/battle/Abilities.lua, set by install

function M.active() return require("src.core.GameVersion").get() == "adventure_red" end
local active = M.active

local function set(words) local out = {}; for w in words:gmatch("%S+") do out[w] = true end return out end
-- the hack's move lists, ROM address first
M.RECKLESS = set("DOUBLE_EDGE HI_JUMP_KICK JUMP_KICK SUBMISSION TAKE_DOWN VOLT_TACKLE BRAVE_BIRD FLARE_BLITZ HEAD_SMASH WILD_CHARGE WOOD_HAMMER") -- 0x908720
M.IRON_FIST = set("COMET_PUNCH DIZZY_PUNCH FIRE_PUNCH ICE_PUNCH THUNDERPUNCH DYNAMICPUNCH FOCUS_PUNCH MACH_PUNCH MEGA_PUNCH METEOR_MASH SHADOW_PUNCH SKY_UPPERCUT BULLET_PUNCH DRAIN_PUNCH HAMMER_ARM") -- 0x908738
M.MEGA_LAUNCHER = set("WATER_PULSE DARK_PULSE DRAGON_PULSE AURA_SPHERE HEAL_PULSE") -- 0x908844
M.STRONG_JAW = set("BITE CRUNCH POISON_FANG BUG_BITE FIRE_FANG ICE_FANG THUNDER_FANG") -- 0x908850
M.SOUND = set("GROWL ROAR SING SUPERSONIC SCREECH SNORE UPROAR METAL_SOUND GRASSWHISTLE HYPER_VOICE BUG_BUZZ SNARL CHARMING_CRY BOOMBURST") -- 0x904800
M.POWDER = set("COTTON_SPORE RAGE_POWDER STUN_SPORE SLEEP_POWDER POISONPOWDER SPORE") -- 0x904820
M.BULLET = set("ACID_SPRAY AURA_SPHERE BARRAGE BULLET_SEED EGG_BOMB ENERGY_BALL FOCUS_BLAST ICE_BALL MAGNET_BOMB MIST_BALL MUD_BOMB OCTAZOOKA ROCK_WRECKER SEED_BOMB SHADOW_BALL SLUDGE_BOMB WEATHER_BALL ZAP_CANNON") -- 0x904830
M.SHEER_FORCE = set([[ACID ANCIENTPOWER ASTONISH AURORA_BEAM BITE BLAZE_KICK BLIZZARD BODY_SLAM BONE_CLUB BOUNCE BUBBLE BUBBLEBEAM
  CONFUSION CONSTRICT CRUNCH CRUSH_CLAW DIZZY_PUNCH DRAGONBREATH DYNAMICPUNCH EMBER EXTRASENSORY FAKE_OUT FIRE_BLAST FIRE_PUNCH
  FLAME_WHEEL FLAMETHROWER HEADBUTT HEAT_WAVE HYPER_FANG ICE_BEAM ICE_PUNCH ICY_WIND IRON_TAIL LICK LUSTER_PURGE METAL_CLAW
  METEOR_MASH MIST_BALL MUD_SHOT MUD_SLAP MUDDY_WATER NEEDLE_ARM OCTAZOOKA POISON_FANG POISON_STING POISON_TAIL POWDER_SNOW
  PSYBEAM PSYCHIC ROCK_SLIDE ROCK_SMASH ROCK_TOMB ROLLING_KICK SACRED_FIRE SECRET_POWER SHADOW_BALL SIGNAL_BEAM SILVER_WIND
  SKY_ATTACK SLUDGE SLUDGE_BOMB SMOG SNORE SPARK STEEL_WING STOMP THUNDER THUNDERBOLT THUNDERSHOCK THUNDERPUNCH TRI_ATTACK
  TWINEEDLE TWISTER VOLT_TACKLE WATER_PULSE WATERFALL ZAP_CANNON ACID_SPRAY AIR_SLASH BUG_BUZZ CHARGE_BEAM BULLDOZE CROSS_POISON
  DARK_PULSE DISCHARGE EARTH_POWER ELECTROWEB ENERGY_BALL FIERY_DANCE FIRE_FANG FLAME_CHARGE FLARE_BLITZ FLASH_CANNON FOCUS_BLAST
  FORCE_PALM GUNK_SHOT HEART_STAMP HURRICANE ICE_FANG THUNDER_FANG ICICLE_CRASH INFERNO IRON_HEAD LAVA_PLUME LEAF_TORNADO
  LOW_SWEEP MIRROR_SHOT MUD_BOMB OMINOUS_WIND POISON_JAB RAZOR_SHELL ROCK_CLIMB SCALD SNARL STEAMROLLER STRUGGLE_BUG ZEN_HEADBUTT]]) -- 0x908758

-- SMALL HELPERS -----------------------------------------------------------------------------------------------------
local function of(b) return A.of(b) end
local function norm(t) return A.normalizeType(t) end
local function name(b) return require("src.battle.BattleText").displayName(b) end
local function maxHP(b) local m = b.mon; return (m.stats and m.stats.hp) or m.maxHp or 1 end
local function special(move) return move.category == "special" end
local function current() return require("src.battle.Gen45Abilities").battle end
local function weather(battle) return battle and require("src.battle.Weather").current(battle) or nil end
local function roll(battle, lo, hi) return ((battle and battle.rng) or love.math.random)(lo, hi) end
local function label(battle, ability)
  return require("src.battle.BattleText").abilityName(battle and battle.data or package.loaded["src.core.Data"], ability)
    or (tostring(ability):gsub("_", " "))
end
local function announce(battle, b, ability) battle:sayNext(Strings("%s's\n%s!", name(b), label(battle, ability))) end
local function everyone(battle)
  local out = {}
  for _, side in ipairs(battle and battle.sides or {}) do
    for _, b in pairs(side.battlers or {}) do if b and b.mon and (b.mon.hp or 0) > 0 then out[#out + 1] = b end end
  end
  if #out == 0 and battle then
    for _, b in pairs({ battle.player or false, battle.enemy or false }) do if b and b.mon and b.mon.hp > 0 then out[#out + 1] = b end end
  end
  return out
end
local function anyOther(battle, except, ability)
  for _, b in ipairs(everyone(battle)) do if b ~= except and of(b) == ability then return b end end
end
local function stage(battle, b, stat, delta, fromFoe)
  for _, line in ipairs(require("src.battle.MoveEffects").changeStage(battle, b, stat, delta, fromFoe or false)) do battle:sayNext(line) end
end
local function hurt(battle, b, amount)
  if b.mon.hp <= 0 or of(b) == "MAGIC_GUARD" then return end
  battle:applyDamage(b, math.max(1, floor(amount))); battle:drainNext()
  if b.mon.hp <= 0 then battle:onFaint(b) end
end
local function gender(b)
  local g = require("src.pokemon.Pokemon").genderOf((current() or {}).data or package.loaded["src.core.Data"], b.mon)
  return (g == "male" or g == "female") and g or nil
end

-- WHAT A MOVE MEETS -------------------------------------------------------------------------------------------------
local DRINKS = { LIGHTNINGROD = { "ELECTRIC", "spatk" }, MOTOR_DRIVE = { "ELECTRIC", "speed" }, STORM_DRAIN = { "WATER", "spatk" }, SAP_SIPPER = { "GRASS", "attack" } }
local SHUTS_OUT = { SOUNDPROOF = M.SOUND, OVERCOAT = M.POWDER, BULLETPROOF = M.BULLET }

function M.install(Abilities)
  A = Abilities
  local base = {}
  for _, k in ipairs({ "blocks", "absorbs", "endOfTurn", "ignoresWeatherDamage", "speedMultiplier", "onSwitchIn", "onContact",
                       "refusesStatDrop", "secondaryOdds", "curesOnSwitchOut" }) do base[k] = Abilities[k] end

  function Abilities.blocks(defender, move, typeMult)
    if base.blocks(defender, move, typeMult) then return true end
    if not (move and active()) then return false end
    local ab, t = of(defender), norm(move.type)
    if DRINKS[ab] and DRINKS[ab][1] == t then return true end
    if ab == "DRY_SKIN" and t == "WATER" and (tonumber(move.power) or 0) > 0 then return true end
    return SHUTS_OUT[ab] ~= nil and SHUTS_OUT[ab][move.id] == true
  end
  function Abilities.absorbs(defender, move)
    if not (move and active()) then return base.absorbs(defender, move) end
    local ab, t = of(defender), norm(move.type)
    if DRINKS[ab] and DRINKS[ab][1] == t then return { kind = "boost", ability = ab, stat = DRINKS[ab][2] } end
    if ab == "DRY_SKIN" and t == "WATER" then return { kind = "heal", ability = ab, numerator = 1, denominator = 4 } end
    if SHUTS_OUT[ab] and SHUTS_OUT[ab][move.id] then return { kind = "shut", ability = ab, move = move } end
    return base.absorbs(defender, move)
  end
  function Abilities.endOfTurn(battler, sky)
    local act = base.endOfTurn(battler, sky)
    if act or not active() then return act end
    local ab, mon = of(battler), battler and battler.mon
    if not (ab and mon) then return nil end
    local full = (mon.hp or 0) >= maxHP(battler)
    if ab == "ICE_BODY" and sky == "HAIL" and not full then return { kind = "heal", ability = ab, numerator = 1, denominator = 16 } end
    if ab == "DRY_SKIN" and sky == "RAIN" and not full then return { kind = "heal", ability = ab, numerator = 1, denominator = 8 } end
    if (ab == "DRY_SKIN" or ab == "SOLAR_POWER") and sky == "SUN" then return { kind = "hurt", ability = ab, numerator = 1, denominator = 8 } end
    if ab == "HYDRATION" and sky == "RAIN" and mon.status then return { kind = "shedSkin", ability = ab, oneIn = 1 } end
  end
  function Abilities.ignoresWeatherDamage(battler, sky)
    if base.ignoresWeatherDamage(battler, sky) then return true end
    if not active() then return false end
    local ab = of(battler)
    if ab == "OVERCOAT" or ab == "MAGIC_GUARD" then return true end
    if sky == "HAIL" then return ab == "ICE_BODY" or ab == "SNOW_CLOAK" end
    return sky == "SANDSTORM" and (ab == "SAND_RUSH" or ab == "SAND_FORCE")
  end
  function Abilities.speedMultiplier(battler, sky)
    local n, d = base.speedMultiplier(battler, sky)
    if not active() then return n, d end
    local ab, status = of(battler), battler and battler.mon and battler.mon.status
    if ab == "QUICK_FEET" and status then
      n, d = n * 3, d * 2
      if tostring(status):upper() == "PAR" then n = n * 4 end -- the quarter TurnOrder has already taken is given back
    end
    if ab == "SAND_RUSH" and sky == "SANDSTORM" then n = n * 2 end
    return n, d
  end
  function Abilities.onSwitchIn(battler)
    local act = base.onSwitchIn(battler)
    if act or not active() then return act end
    if of(battler) == "DOWNLOAD" then return { kind = "download", ability = "DOWNLOAD" } end
  end
  function Abilities.onContact(defender, move)
    if active() and of(defender) == "IRON_BARBS" then
      if move and move.makesContact == false then return nil end
      return { kind = "recoil", ability = "IRON_BARBS", numerator = 1, denominator = 16 } -- ROUGH SKIN's own share
    end
    return base.onContact(defender, move)
  end
  function Abilities.refusesStatDrop(battler, stat)
    if active() then
      if M.lowersItself == battler then return false end -- CLEAR BODY never stood between a Pokemon and its own move
      if of(battler) == "BIG_PECKS" and stat == "defense" then return true end
    end
    return base.refusesStatDrop(battler, stat)
  end
  function Abilities.secondaryOdds(attacker, defender, chance)
    if active() and M.sheer(attacker, M.move) then return 0 end
    return base.secondaryOdds(attacker, defender, chance)
  end
end

-- SHEER FORCE: the move's added effect is what is given up
function M.sheer(user, move) return move ~= nil and active() and of(user) == "SHEER_FORCE" and M.SHEER_FORCE[move.id] == true end

-- the move as this user makes it: REFRIGERATE, PIXILATE and AERILATE retype a Normal move, NORMALIZE every one
local TURNS_INTO = { REFRIGERATE = "ICE", PIXILATE = "FAIRY", AERILATE = "FLYING" }
local OWN_TYPE = set("HIDDEN_POWER WEATHER_BALL STRUGGLE") -- these set their type for themselves
local retyped = setmetatable({}, { __mode = "k" })
function M.asUsed(user, move)
  if not (move and active()) or (tonumber(move.power) or 0) == 0 or OWN_TYPE[move.id] then return move end
  local ab = of(user)
  local to = norm(move.type) == "NORMAL" and TURNS_INTO[ab] or ab == "NORMALIZE" and "NORMAL" or nil
  if not to or to == move.type then return move end
  retyped[move] = retyped[move] or {}
  if not retyped[move][to] then
    local copy = {}; for k, v in pairs(move) do copy[k] = v end
    copy.type = to; retyped[move][to] = copy
  end
  return retyped[move][to]
end

-- before the move does anything: PROTEAN takes on its type
function M.beforeMove(battle, user, move)
  M.move = move
  if not active() or of(user) ~= "PROTEAN" or move.id == "STRUGGLE" or not move.type then return end
  local own = user.curTypes or {}
  if #own > 0 and own[1] == move.type and (own[2] == nil or own[2] == move.type) then return end
  user.curTypes = { move.type }
  announce(battle, user, "PROTEAN")
  battle:sayNext(Strings("%s transformed\ninto the %s type!", name(user), tostring(move.type)))
end

-- A STATUS MOVE at somebody whose ability has an answer. Returns "stop", or "bounce" when it goes back.
local AT_A_POKEMON = { [0] = true, [4] = true, [8] = true, [32] = true }
function M.statusMove(battle, user, target, move)
  if not active() or target == user or (tonumber(move.power) or 0) > 0 then return nil end
  local ab, t = of(target), norm(move.type)
  -- MAGIC BOUNCE returns whatever MAGIC COAT would (move flag 4)
  if ab == "MAGIC_BOUNCE" and move.magicCoatAffected and not M.bouncing then
    battle:sayNext(Strings("%s's %s\nwas bounced back by\n%s's %s!", name(user), move.name or "move", name(target), label(battle, ab)))
    return "bounce"
  end
  if not AT_A_POKEMON[tonumber(move.target) or 0] then return nil end
  if (DRINKS[ab] and DRINKS[ab][1] == t) or (ab == "FLASH_FIRE" and t == "FIRE") or (SHUTS_OUT[ab] and SHUTS_OUT[ab][move.id]) then
    battle:cancelMoveAnim(); battle:abilityAbsorb(target, move)
    return "stop"
  end
end

-- the absorbing abilities' lines (BattleState:abilityAbsorb)
function M.absorb(battle, target, act)
  if act.kind == "shut" then
    battle:sayNext(Strings("%s's %s\nblocks %s!", name(target), label(battle, act.ability), act.move.name or "the move"))
    return true
  end
  announce(battle, target, act.ability)
  stage(battle, target, act.stat, 1)
  return true
end

-- INFILTRATOR and sound go past a SUBSTITUTE (0x90C320, 0x90C3A0)
function M.passesSubstitute(user, move) return active() and (of(user) == "INFILTRATOR" or M.SOUND[move.id] == true) end

-- DAMAGE (Damage.compute) -------------------------------------------------------------------------------------------
-- one ability of the attacker, then one of the target, in hundredths of the move's power (0x909E04)
function M.power(attacker, defender, move, power, crit, opts)
  local ab, pct, id = of(attacker), 100, move.id
  local sky = opts.weather
  if ab == "RECKLESS" and M.RECKLESS[id] then pct = 120
  elseif ab == "IRON_FIST" and M.IRON_FIST[id] then pct = 120
  elseif ab == "SHEER_FORCE" and M.SHEER_FORCE[id] then pct = 130
  elseif ab == "MEGA_LAUNCHER" and M.MEGA_LAUNCHER[id] then pct = 150
  elseif ab == "STRONG_JAW" and M.STRONG_JAW[id] then pct = 150
  elseif ab == "TOUGH_CLAWS" and move.makesContact then pct = 133
  elseif ab == "SNIPER" and crit then pct = 150
  elseif ab == "SAND_FORCE" and sky == "SANDSTORM" and ({ GROUND = true, ROCK = true, STEEL = true })[norm(move.type)] then pct = 130
  elseif ab == "SOLAR_POWER" and sky == "SUN" and special(move) then pct = 150
  elseif ab == "RIVALRY" then
    local a, b = gender(attacker), gender(defender)
    if a and b then pct = a == b and 125 or 75 end
  end
  if pct ~= 100 then power = math.max(1, floor(power * pct / 100)) end
  local dab, t = of(defender), norm(move.type)
  if t == "FIRE" and dab == "HEATPROOF" then power = math.max(1, floor(power / 2)) end
  if t == "FIRE" and dab == "DRY_SKIN" then power = floor(power * 125 / 100) end
  return power
end

-- the attacking stat: TECHNICIAN on a move of 60 or less, PLUS beside MINUS, MULTISCALE on the other side of it
function M.attack(attacker, defender, move, atk)
  local ab = of(attacker)
  if ab == "TECHNICIAN" and (tonumber(move.power) or 0) <= 60 then atk = floor(atk * 150 / 100) end
  if special(move) and ((ab == "PLUS" and anyOther(current(), attacker, "MINUS")) or (ab == "MINUS" and anyOther(current(), attacker, "PLUS"))) then
    atk = floor(atk * 150 / 100)
  end
  if of(defender) == "MULTISCALE" and defender.mon.hp >= maxHP(defender) then atk = floor(atk / 2) end
  return math.max(1, atk)
end

function M.stab(attacker) if of(attacker) == "ADAPTABILITY" then return 2, 1 end return 3, 2 end
function M.critStages(attacker) return active() and of(attacker) == "SUPER_LUCK" and 2 or 0 end
function M.seesGhosts(attacker) return of(attacker) == "SCRAPPY" end
function M.pastScreens(attacker) return active() and of(attacker) == "INFILTRATOR" end

-- the hack's INVERSE BATTLE, a story flag its type step reads (0x1407918)
M.INVERSE_FLAG = "FLAG_G3_023D"
function M.inverse()
  local b = current()
  local save = b and b.game and b.game.save
  return (save and save.flags and save.flags[M.INVERSE_FLAG]) and true or false
end
-- one row of the type chart: TINTED LENS doubles a poor one, SOLID ROCK and FILTER take a quarter off a good one (0x908AA0)
function M.row(attacker, defender, row, inverse)
  if inverse then row = (row == 0 or row == 5) and 20 or row == 20 and 5 or row end
  if row > 0 and row < 10 and of(attacker) == "TINTED_LENS" then row = row * 2 end
  local dab = of(defender)
  if row > 10 and (dab == "SOLID_ROCK" or dab == "FILTER") then row = row - floor(row / 4) end
  return row
end

-- on the finished damage: the two auras, and ANALYTIC for whoever moves after its target (0x90C8E0)
function M.finish(attacker, defender, move, d)
  local battle, t = current(), norm(move.type)
  local aura = t == "DARK" and "DARK_AURA" or t == "FAIRY" and "FAIRY_AURA" or nil
  if aura and anyOther(battle, nil, aura) then
    if anyOther(battle, nil, "AURA_BREAK") then d = floor(d * 3 / 4) else d = floor(d * 133 / 100) end
  end
  if of(attacker) == "ANALYTIC" and battle and defender.actedTurn ~= nil and defender.actedTurn == battle.turnCount then d = floor(d * 130 / 100) end
  return math.max(1, d)
end

-- ORDER AND ACCURACY ------------------------------------------------------------------------------------------------
function M.goesFirst(battler, move)
  if not (battler and move and active()) then return false end
  local ab = of(battler)
  return (ab == "PRANKSTER" and move.category == "status") or (ab == "GALE_WINGS" and norm(move.type) == "FLYING")
end

-- the hit rate once the stages and Hoenn's abilities have had their say; nil = it cannot miss
function M.hitRate(battle, move, user, target, rate)
  if not active() then return rate end
  if of(user) == "NO_GUARD" or of(target) == "NO_GUARD" then return nil end
  local dab = of(target)
  if dab == "SNOW_CLOAK" and weather(battle) == "HAIL" then rate = floor(rate * 80 / 100) end
  if dab == "TANGLED_FEET" and (target.confusedTurns or 0) > 0 then rate = floor(rate * 50 / 100) end
  local partner = battle and battle.partnerOf and battle:partnerOf(user)
  if of(user) == "VICTORY_STAR" or (partner and partner.mon and partner.mon.hp > 0 and of(partner) == "VICTORY_STAR") then rate = floor(rate * 110 / 100) end
  return rate
end

-- AFTER THE HIT -----------------------------------------------------------------------------------------------------
function M.afterHit(battle, user, target, move, dealt, behindSubstitute)
  if not active() or dealt <= 0 or user == target then return end
  local tab, contact = of(target), move.makesContact == true
  if target.mon.hp <= 0 then
    if tab == "AFTERMATH" and contact and user.mon.hp > 0 and not anyOther(battle, nil, "DAMP") then
      announce(battle, target, tab); battle:sayNext(Strings("%s is hurt!", name(user))); hurt(battle, user, maxHP(user) / 4)
    end
    if of(user) == "MOXIE" and user.mon.hp > 0 and (user.stages.attack or 0) < 6 then announce(battle, user, "MOXIE"); stage(battle, user, "attack", 1) end
    return
  end
  if behindSubstitute or user.mon.hp <= 0 then return end
  if tab == "GOOEY" and move.category == "physical" and not A.refusesStatDrop(user, "speed") and (user.stages.speed or 0) > -6 then
    announce(battle, target, tab); stage(battle, user, "speed", -1, true)
  elseif tab == "CURSED_BODY" and contact and not user.disabledSlot and roll(battle, 0, 2) == 0 then
    for i, m in ipairs(user.curMoves or user.mon.moves or {}) do
      if m.id == move.id then
        user.disabledSlot, user.disabledTurns = i, math.max(4, roll(battle, 0, 7))
        announce(battle, target, tab); battle:sayNext(Strings("%s's %s\nwas disabled!", name(user), move.name or "move"))
        break
      end
    end
  elseif tab == "MUMMY" and contact then
    local own = of(user)
    if own ~= "MUMMY" and own ~= "WONDER_GUARD" and own ~= "GOOEY" then
      user.abilityOverride = "MUMMY"
      battle:sayNext(Strings("%s's ability\nbecame %s!", name(user), label(battle, "MUMMY")))
    end
  end
end

-- SWITCHING ---------------------------------------------------------------------------------------------------------
function M.download(battle, battler)
  local def, spdef = 0, 0
  local Stats = require("src.pokemon.Stats")
  for _, f in ipairs(everyone(battle)) do
    if f.isPlayer ~= battler.isPlayer then
      def = def + Stats.applyStage(f.curStats.defense or 0, f.stages and f.stages.defense or 0)
      spdef = spdef + Stats.applyStage(f.curStats.spdef or 0, f.stages and f.stages.spdef or 0)
    end
  end
  announce(battle, battler, "DOWNLOAD")
  stage(battle, battler, def < spdef and "attack" or "spatk", 1)
end
function M.leaves(b) -- REGENERATOR takes a third back (0x908534)
  if active() and b.mon.hp > 0 and of(b) == "REGENERATOR" then b.mon.hp = math.min(maxHP(b), b.mon.hp + floor(maxHP(b) / 3)) end
end

-- THE END OF THE TURN -----------------------------------------------------------------------------------------------
-- poison and burn: nil = as usual, a table = the lines instead of the damage, a number = divide the damage by it
function M.residual(b, status)
  if not active() then return nil end
  local ab = of(b)
  if ab == "POISON_HEAL" and status == "PSN" then
    if b.mon.hp >= maxHP(b) then return {} end
    b.mon.hp = math.min(maxHP(b), b.mon.hp + math.max(1, floor(maxHP(b) / 8)))
    return { Strings("%s's\n%s!", name(b), label(current(), ab)), Strings("%s\nrestored health!", name(b)) }
  end
  if ab == "MAGIC_GUARD" then return {} end
  if ab == "HEATPROOF" and status == "BRN" then return 2 end
end
local MOODS = { "attack", "defense", "speed", "spatk", "spdef", "accuracy", "evasion" }
function M.endOfTurn(battle, b)
  if not active() then return end
  local ab = of(b)
  if ab == "HEALER" then
    local ally = battle.partnerOf and battle:partnerOf(b)
    if ally and ally.mon and ally.mon.hp > 0 and ally.mon.status and roll(battle, 0, 2) == 0 then
      ally.mon.status, ally.toxicCounter, ally.sleepTurns = nil, nil, nil
      if battle.syncShownStatus then battle:syncShownStatus() end
      announce(battle, b, ab); battle:sayNext(Strings("%s's\nstatus returned to\nnormal!", name(ally)))
    end
  elseif ab == "MOODY" then
    local up, down = {}, {}
    for _, s in ipairs(MOODS) do if (b.stages[s] or 0) < 6 then up[#up + 1] = s end end
    local raised = #up > 0 and up[roll(battle, 1, #up)] or nil
    for _, s in ipairs(MOODS) do if s ~= raised and (b.stages[s] or 0) > -6 then down[#down + 1] = s end end
    announce(battle, b, ab)
    if raised then stage(battle, b, raised, 2) end
    if #down > 0 then M.lowersItself = b; stage(battle, b, down[roll(battle, 1, #down)], -1); M.lowersItself = nil end
  end
end

-- PICKUP: after a won battle each holder with free hands has one chance in ten (0x250848: item, and the roll it lies below)
M.PICKUP = { { 139, 15 }, { 133, 25 }, { 134, 35 }, { 104, 45 }, { 136, 55 }, { 137, 65 }, { 140, 75 }, { 140, 80 }, { 139, 85 }, { 139, 90 },
             { 133, 95 }, { 133, 96 }, { 134, 97 }, { 110, 98 }, { 111, 99 }, { 68, 100 } }
function M.pickup(battle)
  if not active() or not (battle.game and battle.game.save) then return end
  local data = battle.data
  for _, mon in ipairs(battle.game.save.party or {}) do
    local def = data.pokemon[mon.species]
    local own = def and def.abilities and (def.abilities[tonumber(mon.abilitySlot) or 1] or def.abilities[1])
    if own == "PICKUP" and not mon.isEgg and not mon.egg and not (mon.item or mon.heldItem) and roll(battle, 0, 9) == 0 then
      local n = roll(battle, 0, 99)
      for _, row in ipairs(M.PICKUP) do
        if n < row[2] then
          for id, item in pairs(data.items) do if type(item) == "table" and tonumber(item.index) == row[1] then mon.item = id break end end
          break
        end
      end
    end
  end
end

return M
