-- Adventure Red's own abilities (src/battle/AdventureRedAbilities.lua), played through the real battle code.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = require("tests.love_stub")
local GameVersion = require("src.core.GameVersion"); GameVersion.set("adventure_red")
local Data = require("src.core.Data"); Data:load()
local BattleState, Pokemon = require("src.battle.BattleState"), require("src.pokemon.Pokemon")
local Weather, TurnOrder, Damage = require("src.battle.Weather"), require("src.battle.TurnOrder"), require("src.battle.Damage")
local Status, Abilities = require("src.battle.Status"), require("src.battle.Abilities")
local AR = require("src.battle.AdventureRedAbilities")
local checks, failed = 0, 0
local function ok(what, cond, note)
  checks = checks + 1
  if cond then print("ok " .. what) else failed = failed + 1; print("FAIL " .. what .. "  " .. tostring(note)) end
end
local function same(what, got, want) ok(what, got == want, "got " .. tostring(got) .. ", wanted " .. tostring(want)) end

-- everybody has 100 in everything and 600 HP; the dice give their lowest unless a test says otherwise
local function battle(mine, theirs, opts)
  opts = opts or {}
  local party = { Pokemon.new(Data, opts.me or "SNORLAX", 60), Pokemon.new(Data, "SNORLAX", 60) }
  local game = { data = Data, save = { party = party, bag = {}, inventory = {}, options = {}, player = { name = "RED" }, flags = opts.flags or {},
    pokedex = { seen = {}, owned = {} }, badges = {} } }
  local b = BattleState.newWild(game, opts.foe or "SNORLAX", 60, {})
  b.queue, b.said = {}, {}
  b.dice = opts.dice or function(lo) return lo end
  b.rng = function(lo, hi) return b.dice(lo, hi) end
  b:syncSides()
  for _, x in ipairs({ b.player, b.enemy }) do
    x.mon.item, x.mon.heldItem = nil, nil; x.mon.stats.hp, x.mon.hp = 600, 600
    for _, k in ipairs({ "attack", "defense", "speed", "special", "spatk", "spdef" }) do if x.curStats[k] then x.curStats[k] = 100 end end
    x.curTypes = { "NORMAL" }
  end
  b.player.abilityOverride, b.enemy.abilityOverride = mine or false, theirs or false
  if not opts.aim then b.accuracyRoll = function() return true end end
  require("src.battle.Gen45Abilities").battle = b
  return b
end
local function drain(b)
  for _ = 1, 400 do
    local row = table.remove(b.queue, 1); if not row then return end
    b.nextInsert = 0
    if row.fn then row.fn() elseif row.text then b.said[#b.said + 1] = row.text end
  end
  error("the queue never ends")
end
local function use(b, who, id)
  local user, target = b.player, b.enemy; if who == "enemy" then user, target = target, user end
  b.nextInsert = 0; b:executeAction(user, target, { id = id, pp = 10 }); drain(b)
end
local function hears(b, words) for _, l in ipairs(b.said) do if l:gsub("\n", " "):find(words, 1, true) then return true end end return false end
-- damage of one hit with the best roll and no critical
local function hit(mine, theirs, id, opts)
  opts = opts or {}
  local b = battle(mine, theirs, opts)
  if opts.before then opts.before(b) end
  local move = AR.asUsed(b.player, Data.moves[id])
  local d, info = Damage.compute(b.ruleset, b.player, b.enemy, move, { rng = function(lo, hi) return hi end, forceCrit = opts.crit or false, weather = opts.sky })
  return d, info, b
end
local function ratio(what, mine, theirs, id, want, opts, plain)
  local with, without = hit(mine, theirs, id, opts), hit(plain, nil, id, opts)
  ok(what, math.abs(with / math.max(1, without) - want) < 0.06, ("%d against %d = %.3f, wanted %.3f"):format(with, without, with / math.max(1, without), want))
end

-- THE POWER OF A MOVE
ratio("Reckless", "RECKLESS", nil, "TAKE_DOWN", 1.2); ratio("Reckless leaves the rest", "RECKLESS", nil, "TACKLE", 1)
ratio("Iron Fist", "IRON_FIST", nil, "FIRE_PUNCH", 1.2); ratio("Sheer Force", "SHEER_FORCE", nil, "FLAMETHROWER", 1.3)
ratio("Mega Launcher", "MEGA_LAUNCHER", nil, "DARK_PULSE", 1.5); ratio("Strong Jaw", "STRONG_JAW", nil, "CRUNCH", 1.5)
ratio("Tough Claws", "TOUGH_CLAWS", nil, "SLASH", 1.33); ratio("Tough Claws leaves the rest", "TOUGH_CLAWS", nil, "EARTHQUAKE", 1)
ratio("Sniper", "SNIPER", nil, "SLASH", 1.5, { crit = true }); ratio("Sniper without a critical", "SNIPER", nil, "SLASH", 1)
ratio("Sand Force", "SAND_FORCE", nil, "EARTHQUAKE", 1.3, { sky = "SANDSTORM" }); ratio("Sand Force in the calm", "SAND_FORCE", nil, "EARTHQUAKE", 1)
ratio("Solar Power", "SOLAR_POWER", nil, "PSYCHIC", 1.5, { sky = "SUN" }); ratio("Solar Power, physical", "SOLAR_POWER", nil, "SLASH", 1, { sky = "SUN" })
ratio("Technician", "TECHNICIAN", nil, "QUICK_ATTACK", 1.5); ratio("Technician over 60", "TECHNICIAN", nil, "SLASH", 1)
ratio("Adaptability", "ADAPTABILITY", nil, "SLASH", 4 / 3); ratio("Adaptability, another type", "ADAPTABILITY", nil, "PSYCHIC", 1)
ratio("Heatproof", nil, "HEATPROOF", "FLAMETHROWER", 0.5); ratio("Dry Skin and fire", nil, "DRY_SKIN", "FLAMETHROWER", 1.25)
ratio("Multiscale", nil, "MULTISCALE", "SLASH", 0.5)
ratio("Multiscale once hurt", nil, "MULTISCALE", "SLASH", 1, { before = function(b) b.enemy.mon.hp = 599 end })
local rock = { before = function(b) b.enemy.curTypes = { "ROCK" } end }
local ice = { before = function(b) b.enemy.curTypes = { "ICE" } end }
ratio("Tinted Lens", "TINTED_LENS", nil, "SLASH", 2, rock); ratio("Filter", nil, "FILTER", "FLAMETHROWER", 0.75, ice); ratio("Solid Rock", nil, "SOLID_ROCK", "FLAMETHROWER", 0.75, ice)
ratio("Filter leaves a plain hit", nil, "FILTER", "SLASH", 1)
ratio("Dark Aura", "DARK_AURA", nil, "CRUNCH", 1.33); ratio("Dark Aura works for the foe too", nil, "DARK_AURA", "CRUNCH", 1.33)
ratio("Aura Break", "DARK_AURA", "AURA_BREAK", "CRUNCH", 0.75); ratio("Fairy Aura", "FAIRY_AURA", nil, "MOONBLAST", 1.33)
ratio("Analytic, second", "ANALYTIC", nil, "PSYCHIC", 1.3, { before = function(b) b.turnCount = 3; b.enemy.actedTurn = 3 end }); ratio("Analytic, first", "ANALYTIC", nil, "PSYCHIC", 1)
ratio("Plus beside Minus", "PLUS", "MINUS", "PSYCHIC", 1.5)
do
  local boy, girl
  for _, g in ipairs({ { "male", "male", 1.25, "Rivalry, the same" }, { "male", "female", 0.75, "Rivalry, the other" } }) do
    ratio(g[4], "RIVALRY", nil, "SLASH", g[3], { before = function(b) b.player.mon.gender, b.enemy.mon.gender = g[1], g[2] end })
  end
end
-- TYPES
local ghost = { before = function(b) b.enemy.curTypes = { "GHOST" } end }
same("a ghost and Slash", (hit(nil, nil, "SLASH", ghost)), 0); ok("Scrappy", hit("SCRAPPY", nil, "SLASH", ghost) > 0)
for ab, t in pairs({ REFRIGERATE = "ICE", PIXILATE = "FAIRY", AERILATE = "FLYING" }) do
  local b = battle(ab); same(ab, AR.asUsed(b.player, Data.moves.SLASH).type, t); same(ab .. " leaves fire", AR.asUsed(b.player, Data.moves.EMBER).type, "FIRE")
end
do local b = battle("NORMALIZE"); same("Normalize", AR.asUsed(b.player, Data.moves.EMBER).type, "NORMAL"); same("the game's own record stays", Data.moves.EMBER.type, "FIRE") end
do local b = battle("PROTEAN"); use(b, "player", "EMBER"); same("Protean", b.player.curTypes[1], "FIRE"); ok("Protean says so", hears(b, "Protean")) end
do -- the inverse battle's flag
  local on = { flags = { [AR.INVERSE_FLAG] = true }, before = ghost.before }
  ok("inverse battle: Normal hurts a ghost twice", math.abs(hit(nil, nil, "SLASH", on) / hit(nil, nil, "SLASH") - 2) < 0.06)
  on.before = ice.before; local _, info = hit(nil, nil, "FLAMETHROWER", on); same("inverse battle: fire on ice is poor", info.typeMult, 5)
end
-- WHAT A MOVE MEETS
for ab, row in pairs({ LIGHTNINGROD = { "THUNDERBOLT", "spatk" }, MOTOR_DRIVE = { "THUNDER_WAVE", "speed" }, STORM_DRAIN = { "SURF", "spatk" }, SAP_SIPPER = { "LEECH_SEED", "attack" } }) do
  local b = battle(nil, ab); use(b, "player", row[1])
  ok(ab, b.enemy.mon.hp == 600 and b.enemy.stages[row[2]] == 1 and not b.enemy.mon.status and not b.enemy.leechSeeded, table.concat(b.said, " / "))
end
do local b = battle(nil, "STORM_DRAIN"); use(b, "player", "RAIN_DANCE"); ok("Storm Drain does not drink the rain", Weather.current(b) == "RAIN" and (b.enemy.stages.spatk or 0) == 0) end
do local b = battle(nil, "DRY_SKIN"); b.enemy.mon.hp = 300; use(b, "player", "SURF"); same("Dry Skin drinks", b.enemy.mon.hp, 450) end
for ab, ids in pairs({ SOUNDPROOF = { "HYPER_VOICE", "SING", "ROAR" }, OVERCOAT = { "SLEEP_POWDER", "SPORE" }, BULLETPROOF = { "SHADOW_BALL" } }) do
  for _, id in ipairs(ids) do
    local b = battle(nil, ab); use(b, "player", id); ok(ab .. " and " .. id, b.enemy.mon.hp == 600 and not b.enemy.mon.status and hears(b, "blocks"), table.concat(b.said, " / "))
  end
end
do
  local b = battle(nil, "MAGIC_BOUNCE"); use(b, "player", "THUNDER_WAVE"); ok("Magic Bounce", b.player.mon.status == "PAR" and not b.enemy.mon.status, table.concat(b.said, " / "))
  b = battle("MAGIC_BOUNCE", "MAGIC_BOUNCE"); use(b, "player", "THUNDER_WAVE"); ok("two Magic Bounces end", b.player.mon.status == "PAR", table.concat(b.said, " / "))
end
do local b = battle(nil, "BIG_PECKS"); use(b, "player", "TAIL_WHIP"); ok("Big Pecks", (b.enemy.stages.defense or 0) == 0); use(b, "player", "GROWL"); same("Big Pecks keeps only that", b.enemy.stages.attack, -1) end
do local b = battle("CLEAR_BODY"); use(b, "player", "SUPERPOWER"); same("Clear Body pays for Superpower", b.player.stages.attack, -1) end
do
  local b = battle("INFILTRATOR"); b.enemy.substituteHP = 100; use(b, "player", "SLASH"); ok("Infiltrator and a Substitute", b.enemy.mon.hp < 600 and b.enemy.substituteHP == 100)
  b = battle(); b.enemy.substituteHP = 100; use(b, "player", "SLASH"); same("anyone else hits the Substitute", b.enemy.mon.hp, 600)
  local wall = { before = function(x) x.enemy.reflect = 5 end }
  ok("Infiltrator and Reflect", hit("INFILTRATOR", nil, "SLASH", wall) > hit(nil, nil, "SLASH", wall) * 1.8)
end
-- ADDED EFFECTS
do
  local b = battle(); use(b, "player", "FLAMETHROWER"); same("a burn, with these dice", b.enemy.mon.status, "BRN")
  b = battle("SHEER_FORCE"); use(b, "player", "FLAMETHROWER"); same("Sheer Force gives it up", b.enemy.mon.status, nil)
  b = battle("SHEER_FORCE"); use(b, "player", "FLAME_CHARGE"); same("...and Flame Charge's", b.player.stages.speed or 0, 0)
end
do local b = battle("SKILL_LINK"); use(b, "player", "FURY_ATTACK"); ok("Skill Link", hears(b, "5 times"), table.concat(b.said, " / ")) end
-- AFTER THE HIT
do
  local b = battle("MOXIE"); b.enemy.mon.hp = 1; use(b, "player", "SLASH"); same("Moxie", b.player.stages.attack, 1)
  b = battle("MOXIE"); use(b, "player", "SLASH"); same("Moxie needs a knockout", b.player.stages.attack or 0, 0)
  b = battle(nil, "AFTERMATH"); b.enemy.mon.hp = 1; use(b, "player", "SLASH"); same("Aftermath", b.player.mon.hp, 450)
  b = battle(nil, "AFTERMATH"); b.enemy.mon.hp = 1; use(b, "player", "EMBER"); same("Aftermath needs a touch", b.player.mon.hp, 600)
  b = battle(nil, "GOOEY"); use(b, "player", "SLASH"); same("Gooey", b.player.stages.speed, -1)
  b = battle(nil, "GOOEY"); use(b, "player", "EMBER"); same("Gooey, special", b.player.stages.speed or 0, 0)
  b = battle(nil, "IRON_BARBS"); use(b, "player", "SLASH"); same("Iron Barbs", b.player.mon.hp, 600 - 37)
  b = battle(nil, "MUMMY"); b.player.abilityOverride = "GUTS"; use(b, "player", "SLASH"); same("Mummy", Abilities.of(b.player), "MUMMY")
  b = battle(nil, "CURSED_BODY"); b.player.curMoves = { { id = "SLASH", pp = 10 } }; use(b, "player", "SLASH"); same("Cursed Body", b.player.disabledSlot, 1)
end
-- ORDER, AIM, CRITICALS
do
  local b = battle("PRANKSTER"); b.enemy.curStats.speed = 200
  local wave, slash, quick = Data.moves.THUNDER_WAVE, Data.moves.SLASH, Data.moves.QUICK_ATTACK
  local function first(m, f) return TurnOrder.firstMover(b.player, m, b.enemy, f, b.rng, false, b, Data) end
  ok("Prankster", first(wave, slash)); ok("Prankster, an attack", not first(slash, slash)); ok("Prankster does not beat priority", not first(wave, quick))
  b.player.abilityOverride = "GALE_WINGS"; ok("Gale Wings", first(Data.moves.WING_ATTACK, slash))
  b.player.abilityOverride = "QUICK_FEET"; b.player.mon.status = "PAR"; b.enemy.curStats.speed = 140; ok("Quick Feet, paralysed", first(slash, slash))
  b.player.mon.status = nil; ok("Quick Feet, well", not first(slash, slash))
  b.player.abilityOverride = "SAND_RUSH"; b.enemy.curStats.speed = 190; Weather.start(b, "SANDSTORM"); ok("Sand Rush", first(slash, slash))
end
do
  local function chance(mine, theirs, id, setup)
    local b = battle(mine, theirs, { aim = true }); if setup then setup(b) end
    local n = 0; for r = 1, 100 do b.dice = function() return r end; if b:accuracyRoll(Data.moves[id], b.player, b.enemy) then n = n + 1 end end
    return n
  end
  same("Thunder's aim", chance(nil, nil, "THUNDER"), 70); same("No Guard", chance("NO_GUARD", nil, "THUNDER"), 100); same("No Guard across the field", chance(nil, "NO_GUARD", "THUNDER"), 100)
  same("Victory Star", chance("VICTORY_STAR", nil, "THUNDER"), 77)
  same("Snow Cloak", chance(nil, "SNOW_CLOAK", "SLASH", function(b) Weather.start(b, "HAIL") end), 80)
  same("Tangled Feet", chance(nil, "TANGLED_FEET", "SLASH", function(b) b.enemy.confusedTurns = 3 end), 50)
  local b = battle("SUPER_LUCK"); local top; Damage.critRoll(b.ruleset, b.player, "TACKLE", function(_, hi) top = hi; return hi end, false, Data); same("Super Luck", top, 4)
end
-- WEATHER, STATUS, THE END OF THE TURN
do
  local b = battle("SNOW_WARNING"); b:abilitySwitchIn(b.player); drain(b); ok("Snow Warning", Weather.current(b) == "HAIL" and b.field.weatherPermanent)
  b = battle("DOWNLOAD"); b.enemy.curStats.spdef = 50; b:abilitySwitchIn(b.player); drain(b); same("Download, soft inside", b.player.stages.spatk, 1)
  b = battle("DOWNLOAD"); b.enemy.curStats.defense = 50; b:abilitySwitchIn(b.player); drain(b); same("Download, soft outside", b.player.stages.attack, 1)
  for _, r in ipairs({ { "ICE_BODY", "HAIL", 337 }, { "DRY_SKIN", "RAIN", 375 }, { "DRY_SKIN", "SUN", 225 }, { "SOLAR_POWER", "SUN", 225 } }) do
    b = battle(r[1]); b.player.mon.hp = 300; Weather.start(b, r[2]); b:abilityEndOfTurn(b.player); drain(b); same(r[1] .. " in " .. r[2], b.player.mon.hp, r[3])
  end
  b = battle("HYDRATION"); b.player.mon.status = "PSN"; Weather.start(b, "RAIN"); b:abilityEndOfTurn(b.player); drain(b); same("Hydration", b.player.mon.status, nil)
  b = battle("MOODY"); b:abilityEndOfTurn(b.player); drain(b); same("Moody up", b.player.stages.attack, 2); same("Moody down", b.player.stages.defense, -1)
  for ab, skies in pairs({ OVERCOAT = "HAIL SANDSTORM", MAGIC_GUARD = "HAIL SANDSTORM", SNOW_CLOAK = "HAIL", ICE_BODY = "HAIL", SAND_RUSH = "SANDSTORM", SAND_FORCE = "SANDSTORM" }) do
    b = battle(ab); for sky in skies:gmatch("%S+") do ok(ab .. " in " .. sky, Abilities.ignoresWeatherDamage(b.player, sky)) end
  end
  local function residual(ab, status, toxic, seeded)
    local x = battle(ab); x.player.mon.hp, x.player.mon.status, x.player.toxicCounter, x.player.leechSeeded = 300, status, toxic, seeded
    Status.residual(x.player, x.enemy, x); return x.player.mon.hp
  end
  same("poison", residual(nil, "PSN"), 225); same("Poison Heal", residual("POISON_HEAL", "PSN"), 375); same("Poison Heal, bad poison", residual("POISON_HEAL", "PSN", 5), 375)
  same("Magic Guard, poison", residual("MAGIC_GUARD", "PSN"), 300); same("Magic Guard, burn", residual("MAGIC_GUARD", "BRN"), 300); same("Heatproof, burn", residual("HEATPROOF", "BRN"), 263)
  same("Leech Seed", residual(nil, nil, nil, true), 225); same("Magic Guard, Leech Seed", residual("MAGIC_GUARD", nil, nil, true), 300)
  b = battle("REGENERATOR"); b.player.mon.hp = 100; b:abilitySwitchOut(b.player); same("Regenerator", b.player.mon.hp, 300)
end
-- OBEDIENCE (src/battle/AdventureRedObedience.lua)
do
  local function tries(level, badge, rolls, traded)
    local b = battle(nil, nil, { flags = badge and { ["FLAG_G3_" .. badge] = true } or {} })
    b.player.mon.level, b.player.mon.traded = level, traded ~= false or nil
    b.player.curMoves = { { id = "SLASH", pp = 10 }, { id = "EMBER", pp = 10 } }
    b.dice = function(lo, hi) if hi == 255 and #rolls > 0 then return table.remove(rolls, 1) end return lo end
    use(b, "player", "SLASH"); return b, table.concat(b.said, " / "):gsub("\n", " ")
  end
  local b, said = tries(60, nil, { 255 }, false); ok("one's own always listens", said:find("used Slash"), said)
  b, said = tries(10, nil, { 255 }); ok("level 10 listens", said:find("used Slash"), said)
  b, said = tries(30, "0821", { 255 }); ok("level 30 with the second badge", said:find("used Slash"), said)
  b, said = tries(60, "0827", { 255 }); ok("anyone with the eighth", said:find("used Slash"), said)
  b, said = tries(60, nil, { 0 }); ok("sometimes it listens anyway", said:find("used Slash"), said)
  b, said = tries(60, nil, { 255, 0 }); ok("another move", said:find("ignored orders") and said:find("used Ember"), said)
  b, said = tries(60, nil, { 255, 255, 0 }); ok("a nap", b.player.mon.status == "SLP" and said:find("began to nap"), said)
  b, said = tries(60, nil, { 255, 255, 60 }); ok("it hurts itself", b.player.mon.hp < 600 and said:find("won't obey"), said)
  b, said = tries(60, nil, { 255, 255, 255 }); ok("it loafs", b.player.mon.hp == 600 and said:find("loafing"), said)
end
-- PICKUP
do
  local b = battle(); local mon = b.game.save.party[2]; mon.species = nil
  for id, def in pairs(Data.pokemon) do if type(def) == "table" and def.abilities and def.abilities[1] == "PICKUP" then mon.species = id; mon.abilitySlot = 1 break end end
  mon.item, mon.heldItem = nil, nil; AR.pickup(b); same("Pickup", mon.item and Data.items[mon.item].index, 139)
  b.dice = function(_, hi) return hi end; mon.item = nil; AR.pickup(b); same("Pickup, nothing found", mon.item, nil)
end
-- every ability a Pokemon of this game can have is one the battle code knows by name
do
  local src = {}
  for _, f in ipairs({ "AdventureRedAbilities", "Abilities", "Gen45Abilities", "BattleState", "Damage", "AdventureRedMoves" }) do local h = assert(io.open("src/battle/" .. f .. ".lua")); src[#src + 1] = h:read("*a"); h:close() end
  src = table.concat(src); local lost = {}
  for _, def in pairs(Data.pokemon) do for _, ab in ipairs(type(def) == "table" and def.abilities or {}) do
    if type(ab) == "string" and ab ~= "NONE" and not ab:find("^ABILITY_") and not src:find("%f[%w_]" .. ab .. "%f[^%w_]") then lost[ab] = true end
  end end
  local n = {}; for k in pairs(lost) do n[#n + 1] = k end; ok("no ability without code", #n == 0, table.concat(n, " "))
end
-- and the other games do not have them
GameVersion.set("firered")
do local b = battle("PRANKSTER", "SAP_SIPPER"); ok("FireRed is left alone", not Abilities.blocks(b.enemy, Data.moves.RAZOR_LEAF) and AR.critStages(b.player) == 0 and not AR.goesFirst(b.player, Data.moves.THUNDER_WAVE)) end
print(("%s: %d checks, %d failed"):format(failed == 0 and "PASS" or "FAIL", checks, failed))
if failed > 0 then os.exit(1) end
