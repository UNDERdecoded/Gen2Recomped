-- Adventure Red's Mega Evolution (src/battle/AdventureRedMega.lua): asked for with START, once for each side, undone afterwards.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = require("tests.love_stub")
local GameVersion = require("src.core.GameVersion"); GameVersion.set("adventure_red")
local Data = require("src.core.Data"); Data:load()
local BattleState, Pokemon, Mega = require("src.battle.BattleState"), require("src.pokemon.Pokemon"), require("src.battle.AdventureRedMega")
local checks, failed = 0, 0
local function same(what, got, want)
  checks = checks + 1
  if got == want then print("ok " .. what) else failed = failed + 1; print(("FAIL %s: got %s, wanted %s"):format(what, tostring(got), tostring(want))) end
end
local function battle(me, stone, foe, foeStone)
  local a, c = Pokemon.new(Data, me, 60), Pokemon.new(Data, "SNORLAX", 60); a.item, c.item = stone, nil
  local game = { data = Data, save = { party = { a, c }, bag = {}, inventory = {}, options = {}, player = { name = "RED" }, flags = {}, pokedex = { seen = {}, owned = {} }, badges = {} } }
  local b = BattleState.newWild(game, foe or "SNORLAX", 60, {})
  b.queue, b.said = {}, {}; b.rng = function(lo) return lo end; b:syncSides(); b.enemy.mon.item, b.enemy.mon.heldItem = foeStone, nil
  return b
end
local function drain(b)
  for _ = 1, 600 do
    local row = table.remove(b.queue, 1); if not row then return end
    b.nextInsert = 0; if row.fn then row.fn() elseif row.text then b.said[#b.said + 1] = row.text end
  end
  error("the queue never ends")
end
local function begin(b) b.nextInsert = 0; Mega.turn(b, { { b.player, b.enemy, { id = "TACKLE" } }, { b.enemy, b.player, { id = "TACKLE" } } }); drain(b) end

local b = battle("CHARIZARD", "CHARIZARDITX")
begin(b); same("nothing without START", b.player.mon.species, "CHARIZARD")
same("START", Mega.press(b, b.player), true); same("asked", b.player.megaWanted, true)
Mega.press(b, b.player); same("START again takes it back", b.player.megaWanted, nil); Mega.press(b, b.player)
b.player.mon.hp = b.player.mon.hp - 20; local hp, name = b.player.mon.hp, b.player.name
begin(b)
local def = Data.pokemon.CHARIZARDX
same("the new form", b.player.mon.species, "CHARIZARDX"); same("its types", b.player.curTypes[2], def.types[2]); same("its ability", require("src.battle.Abilities").of(b.player), def.abilities[1])
same("its stats", b.player.curStats.attack, b.player.mon.stats.attack); same("the damage stays", b.player.mon.stats.hp - b.player.mon.hp, 20); same("HP", b.player.mon.hp, hp)
same("the name stays", b.player.name, name); same("two lines", #b.said >= 2, true); same("the stone stays", b.player.mon.item, "CHARIZARDITX")
same("spent", Mega.press(b, b.player), false)
Mega.finished(b); same("back afterwards", b.player.mon.species, "CHARIZARD"); same("no nickname left behind", b.player.mon.nickname, nil)
same("HP afterwards", b.player.mon.hp, hp)
b = battle("CHARIZARD", "BLASTOISNITX"); same("another one's stone", Mega.press(b, b.player), false)
b = battle("CHARIZARD", nil); same("no stone", Mega.press(b, b.player), false)
b = battle("CHARIZARD", "CHARIZARDITY"); b.player.mon.nickname = "Zip"; Mega.press(b, b.player); begin(b); Mega.finished(b); same("a nickname stays", b.player.mon.nickname, "Zip")
b = battle("SNORLAX", nil, "GENGAR", "GENGARITE"); begin(b); same("the foe does it unasked", b.enemy.mon.species, "GENGARX")
b = battle("SNORLAX", nil, "GENGAR", "GENGARITE"); b.nextInsert = 0; b:executeAction(b.enemy, b.player, { id = "TACKLE", pp = 10 }); drain(b); same("...also when the player switched", b.enemy.mon.species, "GENGARX")
same("...and then acts", b.player.mon.hp < b.player.mon.stats.hp, true)
do -- double battles: each side once, whichever of the two asks
  local a, c = Pokemon.new(Data, "CHARIZARD", 60), Pokemon.new(Data, "GENGAR", 60); a.item, c.item = "CHARIZARDITX", "GENGARITE"
  local game = { data = Data, save = { party = { a, c }, bag = {}, inventory = {}, options = {}, player = { name = "RED" }, flags = {}, pokedex = { seen = {}, owned = {} }, badges = {} } }
  local d = BattleState.newWild(game, "GENGAR", 60, {}); d.enemy.mon.item = "GENGARITE"
  local second = Pokemon.new(Data, "CHARIZARD", 60); second.item = "CHARIZARDITY"; d:makeWildDouble(second)
  d.queue, d.said, d.nextInsert = {}, {}, 0; d.rng = function(lo) return lo end
  local all = {}; for _, x in d:activeBattlers() do if x and x.mon then all[#all + 1] = x end end
  same("four on the field", #all, 4)
  local mine = {}; for _, x in ipairs(all) do if x.isPlayer then mine[#mine + 1] = x end end
  same("the first asks", Mega.press(d, mine[1]) and mine[1].megaWanted, true); Mega.press(d, mine[2]); same("so the second cannot", mine[2].megaWanted, nil)
  local acts = {}; for _, x in ipairs(all) do acts[#acts + 1] = { x, x.isPlayer and d.enemy or d.player, { id = "TACKLE" } } end
  Mega.turn(d, acts); drain(d)
  local n = { player = 0, enemy = 0 }; for _, x in ipairs(all) do if Mega.baseOf(Data, x.mon) then local k = x.isPlayer and "player" or "enemy"; n[k] = n[k] + 1 end end
  same("one of mine", n.player, 1); same("one of theirs", n.enemy, 1); same("no second", Mega.press(d, mine[2]), false)
  Mega.finished(d); same("both back", a.species .. c.species, "CHARIZARDGENGAR")
end
-- every form in the table can be reached and leads back
local n, bad = 0, {}
for id, d in pairs(Data.pokemon) do
  for _, row in ipairs(type(d) == "table" and d.evolutions or {}) do
    if tonumber(row.gen3Method) == 254 and (tonumber(row.param) or 0) > 0 and row.into ~= id then
      n = n + 1
      if not (Data.pokemon[row.into] and Mega.baseOf(Data, { species = row.into })) then bad[#bad + 1] = id .. ">" .. tostring(row.into) end
    end
  end
end
print(n .. " forms"); same("every form leads back but the one the ROM forgot", table.concat(bad, " "), "MARSHADOW>MARSHADOWZ")
b = battle("MARSHADOW", "DARK_CREST"); Mega.press(b, b.player); begin(b); same("...which changes", b.player.mon.species, "MARSHADOWZ"); Mega.finished(b); same("...and comes back all the same", b.player.mon.species, "MARSHADOW")
GameVersion.set("firered"); same("FireRed has none", Mega.formOf(Data, { species = "CHARIZARD", item = "CHARIZARDITX" }), nil)
print(("%s: %d checks, %d failed"):format(failed == 0 and "PASS" or "FAIL", checks, failed)); if failed > 0 then os.exit(1) end
