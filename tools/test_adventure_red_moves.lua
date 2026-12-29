-- Adventure Red's own move effects (src/battle/AdventureRedMoves.lua), played through the real battle code.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = require("tests.love_stub")
require("src.core.GameVersion").set("adventure_red")
local Data = require("src.core.Data"); Data:load()
local BattleState = require("src.battle.BattleState"); local Pokemon = require("src.pokemon.Pokemon")
local Moves = require("src.battle.AdventureRedMoves")
local checks, failed = 0, {}
local function ok(what, cond, note) checks = checks + 1; if not cond then failed[#failed + 1] = what; print("FAIL " .. what .. "  " .. tostring(note)) else print("ok   " .. what) end end

for id in pairs(Moves.records) do ok("the game has " .. id, Data.moves[id] ~= nil) end

local function battle(mine, theirs, opts)
  opts = opts or {}
  local party = {}; for _, s in ipairs(mine) do party[#party + 1] = Pokemon.new(Data, s, 60) end
  local game = { data = Data, save = { party = party, bag = {}, inventory = {}, options = {}, player = { name = "RED" }, flags = {}, pokedex = { seen = {}, owned = {} } } }
  local b = BattleState.newWild(game, theirs[1], 60, {})
  if #theirs > 1 then
    b.kind = "trainer"; b.trainer = b.trainer or { name = "TEST", class = "TEST" }
    b.enemyParty = { b.enemy.mon }; b.enemyIndex = 1
    for i = 2, #theirs do b.enemyParty[i] = Pokemon.new(Data, theirs[i], 60) end
  end
  b.queue = {}; b.rng = opts.rng or function(lo, hi) return lo end
  b:syncSides()
  for _, x in ipairs({ b.player, b.enemy }) do -- everybody the same, so that two runs can be compared
    x.mon.item, x.mon.heldItem = nil, nil; x.mon.stats.hp, x.mon.hp = 600, 600
    for _, k in ipairs({ "attack", "defense", "speed", "special", "spatk", "spdef" }) do if x.curStats[k] then x.curStats[k] = 100 end end
  end
  b.player.abilityOverride, b.enemy.abilityOverride = false, false
  b.accuracyRoll = function() return true end -- these are damage checks; the fixed dice would miss
  b.said, b.ui_ = {}, nil
  return b
end
-- the queue without the screen: functions run, lines are kept, a menu is answered with the party member asked for
local function drain(b, pick)
  for _ = 1, 400 do
    local row = table.remove(b.queue, 1); if not row then return end
    b.nextInsert = 0
    if row.fn then row.fn() elseif row.text then b.said[#b.said + 1] = row.text
    elseif row.ui then local mon = pick; b.buildScreen = function(_, _, o) b.menu = (b.menu or 0) + 1; if mon then o.onSwitch(mon) end; return {} end; row.ui() end
  end
  error("the queue never ends")
end
local function use(b, who, id, pick)
  local user = who == "player" and b.player or b.enemy; local target = who == "player" and b.enemy or b.player
  b.nextInsert = 0; b:executeAction(user, target, { id = id, pp = 10 }); drain(b, pick)
end
local function stages(x) local out = {}; for _, s in ipairs({ "attack", "defense", "speed", "spatk", "spdef", "accuracy" }) do out[#out + 1] = tostring(x.stages[s] or 0) end return table.concat(out, " ") end

for id, want in pairs({ HONE_CLAWS = "1 0 0 0 0 1", WORK_UP = "1 0 0 1 0 0", COIL = "1 1 0 0 0 1", QUIVER_DANCE = "0 0 1 1 1 0", SHIFT_GEAR = "1 0 2 0 0 0",
  COTTON_GUARD = "0 3 0 0 0 0", TAIL_GLOW = "0 0 0 3 0 0", SHELL_SMASH = "2 -1 2 2 -1 0", GROWTH = "1 0 0 1 0 0", ACUPRESSURE = "2 0 0 0 0 0" }) do
  local b = battle({ "SNORLAX" }, { "SNORLAX" }); use(b, "player", id); ok(id, stages(b.player) == want and stages(b.enemy) == "0 0 0 0 0 0", stages(b.player))
end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); require("src.battle.Weather").start(b, require("src.battle.Weather").SUN); use(b, "player", "GROWTH"); ok("GROWTH in the sun", stages(b.player) == "2 0 0 2 0 0", stages(b.player)) end
do local b = battle({ "VENUSAUR" }, { "SNORLAX" }); use(b, "player", "ROTOTILLER"); ok("ROTOTILLER helps Grass only", stages(b.player) == "1 0 0 1 0 0" and stages(b.enemy) == "0 0 0 0 0 0", stages(b.player)) end
for id, want in pairs({ CLOSE_COMBAT = "0 -1 0 0 -1 0", HAMMER_ARM = "0 0 -1 0 0 0", FLAME_CHARGE = "0 0 1 0 0 0", CHARGE_BEAM = "0 0 0 1 0 0" }) do
  local b = battle({ "SNORLAX" }, { "SNORLAX" }); local hp = b.enemy.mon.hp; use(b, "player", id)
  ok(id, stages(b.player) == want and stages(b.enemy) == "0 0 0 0 0 0" and b.enemy.mon.hp < hp, stages(b.player) .. " / " .. stages(b.enemy) .. " / " .. (hp - b.enemy.mon.hp))
end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); use(b, "player", "ACID_SPRAY"); ok("ACID_SPRAY", stages(b.enemy) == "0 0 0 0 -2 0", stages(b.enemy)) end

-- damage with and without the condition
local function dealt(id, prepare, mine, theirs)
  local b = battle({ mine or "SNORLAX" }, { theirs or "SNORLAX" }); b.rng = function(lo, hi) return hi == 255 and lo or hi end
  if prepare then prepare(b) end; local hp = b.enemy.mon.hp; use(b, "player", id); return hp - b.enemy.mon.hp, b
end
local function twice(id, prepare, times, mine, theirs, undo)
  local a, c = dealt(id, undo, mine, theirs), dealt(id, prepare, mine, theirs); times = times or 2
  ok(id .. " x" .. times, a > 2 and math.abs((c - 2) / (a - 2) - times) < 0.12 --[[ the formula adds a flat 2 ]], a .. " -> " .. c)
end
twice("VENOSHOCK", function(b) b.enemy.mon.status = "PSN" end); twice("HEX", function(b) b.enemy.mon.status = "PAR" end, 2, "SNORLAX", "ALAKAZAM")
twice("ASSURANCE", function(b) b.enemy.hurtThisTurn = true end); twice("WAKE_UP_SLAP", function(b) b.enemy.mon.status = "SLP"; b.enemy.sleepTurns = 3 end, 2, "ABRA")
twice("ACROBATICS", function(b) b.player.mon.item = nil end, 2, nil, nil, function(b) b.player.mon.item = "ORAN_BERRY" end)
twice("KNOCK_OFF", function(b) b.enemy.mon.item = "LEFTOVERS" end, 1.5)
twice("PUNISHMENT", function(b) b.enemy.stages.speed = 3 end); twice("STORED_POWER", function(b) b.player.stages.speed = 2 end, 3)
do local half = function(b) b.enemy.mon.hp = math.floor(b.enemy.mon.stats.hp / 2) end; twice("BRINE", half, 2, "ABRA") end
do local _, b = dealt("WAKE_UP_SLAP", function(b) b.enemy.mon.status = "SLP" end, "ABRA"); ok("WAKE_UP_SLAP wakes", b.enemy.mon.status == nil) end
do local d, b = dealt("STORM_THROW", nil, "ABRA"); local text = table.concat(b.said, "|"); ok("STORM_THROW is critical", d > 0 and text:find("Critical"), text) end
-- recoil: a share of what was done
for id, share in pairs({ DOUBLE_EDGE = 3, VOLT_TACKLE = 3, FLARE_BLITZ = 3, TAKE_DOWN = 4, HEAD_SMASH = 4 }) do
  local before; local d, b = dealt(id, function(b) before = b.player.mon.hp end, "ABRA", "SNORLAX"); local paid = before - b.player.mon.hp
  ok(id .. " recoil", d > 0 and paid == math.min(before, math.max(1, math.floor(d / share))), d .. " cost " .. paid)
end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.accuracyRoll = function() return false end; local hp, max = b.player.mon.hp, b.player.mon.stats.hp; use(b, "player", "JUMP_KICK"); ok("JUMP_KICK crash", hp - b.player.mon.hp == math.floor(max / 2), hp - b.player.mon.hp) end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); use(b, "player", "GEOMANCY"); local first = stages(b.player); b:executeAction(b.player, b.enemy, b.player.charging); drain(b); ok("GEOMANCY takes a turn", first == "0 0 0 0 0 0" and stages(b.player) == "0 0 2 2 2 0", first .. " / " .. stages(b.player)) end

-- SUCKER PUNCH
do
  local function try(plan) local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.enemy.plannedAction = plan; local hp = b.enemy.mon.hp; use(b, "player", "SUCKER_PUNCH"); return b.enemy.mon.hp < hp end
  ok("SUCKER_PUNCH meets an attack", try({ id = "TACKLE" })); ok("SUCKER_PUNCH fails on a status move", not try({ id = "GROWL" })); ok("SUCKER_PUNCH fails when the foe has moved", not try(nil))
end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.enemy.stages.attack = 3; b.player.stages.speed = -2; use(b, "player", "CLEAR_SMOG"); ok("CLEAR_SMOG", stages(b.enemy) == "0 0 0 0 0 0" and stages(b.player) == "0 0 0 0 0 0") end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.enemy.mon.item = "ORAN_BERRY"; use(b, "player", "INCINERATE"); ok("INCINERATE", b.enemy.mon.item == nil) end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.enemy.mon.hp = 10; use(b, "player", "HEAL_PULSE"); ok("HEAL_PULSE", b.enemy.mon.hp == 10 + math.floor(b.enemy.mon.stats.hp / 2), b.enemy.mon.hp) end
do local b = battle({ "PIDGEOT" }, { "SNORLAX" }); b.player.mon.hp = 10; use(b, "player", "ROOST"); local down = table.concat(b.player.curTypes, " "); Moves.turnEnded(b); ok("ROOST", not down:find("FLYING") and table.concat(b.player.curTypes, " "):find("FLYING") and b.player.mon.hp > 10, down) end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); local speed = require("src.battle.TurnOrder").effectiveSpeed; local s = speed(b.player, b); use(b, "player", "TAILWIND"); local up = speed(b.player, b); for _ = 1, 4 do Moves.turnEnded(b) end; ok("TAILWIND", up == s * 2 and speed(b.player, b) == s and speed(b.enemy, b) == s, s .. " " .. up) end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.enemy.abilityOverride = nil; use(b, "player", "WORRY_SEED"); local A = require("src.battle.Abilities"); local got = A.of(b.enemy); use(b, "player", "GASTRO_ACID"); ok("WORRY_SEED, GASTRO_ACID", got == "INSOMNIA" and A.of(b.enemy) == nil, got) end
do local b = battle({ "SNORLAX" }, { "SNORLAX" }); b.player.abilityOverride = "SKILL_LINK"; local hits = Moves.recordFor(Data.moves.FURY_SWIPES).hitCount({ user = b.player, move = Data.moves.FURY_SWIPES, rng = b.rng, battle = b }); ok("SKILL_LINK", hits == 5, hits) end

-- moves that change who is standing there
for _, id in ipairs({ "U_TURN", "VOLT_SWITCH" }) do
  local b = battle({ "SNORLAX", "PIKACHU" }, { "SNORLAX", "ABRA" }); local hp, foe = b.enemy.mon.hp, b.enemy.mon; use(b, "player", id, b.game.save.party[2])
  ok(id, foe.hp < hp and b.player.mon.species == "PIKACHU" and b.menu == 1, b.player.mon.species)
  b = battle({ "SNORLAX" }, { "SNORLAX", "ABRA" }); use(b, "player", id); ok(id .. " alone", b.player.mon.species == "SNORLAX" and not b.menu)
  b = battle({ "SNORLAX" }, { "SNORLAX", "ABRA" }); use(b, "enemy", id); ok(id .. " by the foe", b.enemy.mon.species == "ABRA" and b.enemyIndex == 2, b.enemy.mon.species)
end
do local b = battle({ "SNORLAX", "PIKACHU" }, { "SNORLAX" }); b.player.stages.attack = 2; use(b, "player", "BATON_PASS", b.game.save.party[2]); ok("BATON_PASS", b.player.mon.species == "PIKACHU" and b.player.stages.attack == 2, b.player.mon.species) end
for _, id in ipairs({ "DRAGON_TAIL", "CIRCLE_THROW", "ROAR", "WHIRLWIND" }) do
  local b = battle({ "SNORLAX" }, { "SNORLAX", "PIDGEOT" }); use(b, "player", id); ok(id, b.enemy.mon.species == "PIDGEOT" and not b.result, b.enemy.mon.species)
  b = battle({ "SNORLAX", "PIDGEOT" }, { "SNORLAX", "ABRA" }); use(b, "enemy", id); ok(id .. " by the foe", b.player.mon.species == "PIDGEOT", b.player.mon.species)
  b = battle({ "SNORLAX" }, { "SNORLAX" }); use(b, "player", id); ok(id .. " in the wild", b.result == "run", b.result)
end
do -- a whole turn: the one thrown out does not act any more, and the slower move meets the newcomer
  local b = battle({ "SNORLAX" }, { "SNORLAX", "PIDGEOT" }); b.enemyAction = function() return { id = "TACKLE", pp = 10 } end; b.endOfTurn = function() end
  local hp = b.player.mon.hp; require("src.battle.TurnOrder").firstMover = function() return true end
  b:resolveTurn({ id = "DRAGON_TAIL", pp = 10 }); drain(b); ok("thrown out before it moved", b.enemy.mon.species == "PIDGEOT" and b.player.mon.hp == hp, b.player.mon.hp .. "/" .. hp)
end
do
  local b = battle({ "SNORLAX", "PIKACHU" }, { "SNORLAX", "ABRA" }); local next_ = b.game.save.party[2]; next_.hp, next_.status = 1, "PSN"
  b.onFaint = function() end; use(b, "player", "HEALING_WISH"); local down = b.player.mon.hp; b.nextInsert = 0; b:switchPlayerInto(0, next_); drain(b)
  ok("HEALING_WISH", down == 0 and next_.hp == next_.stats.hp and next_.status == nil, next_.hp)
end
if #failed > 0 then error(#failed .. " of " .. checks .. " failed") end
print("PASS moves: " .. checks .. " checks")
