-- Evolution handling (engine/pokemon/evos_moves.asm semantics):
-- level evolutions trigger after battles once the level is reached,
-- stone evolutions on item use, and trade evolutions when a link trade
-- completes (src/link/Protocol.lua TradeSession:apply).
--
-- Method dispatch runs through the merged evolution_methods registry:
-- a record's check(game, mon, evo, trigger) answers whether that
-- evolutions[] row fires for the trigger ({ kind = "levelup" | "item" |
-- "trade" | "manual" | <mod>, item = id?, ... }), wrapped by the
-- evolution.check hook so a mod can cancel or force any evolution.

local Music = require("src.core.Music")
local Runtime = require("src.mods.Runtime")
local Screens = require("src.ui.Screens")
local Stats = require("src.pokemon.Stats")
local TextBox = require("src.render.TextBox")
local Strings = require("src.core.Strings")

local Evolution = {}

Evolution.METHODS = {
  -- Gen4 NARC records retain their numeric target and parameter. Keep these
  -- methods usable for installed caches as well as fresh imports.
  level = {
    check = function(game, mon, evo, trigger)
      -- coordfix bwevo: the DS games' own Everstone test (Black / White's item records name no hold effect)
      return trigger.kind == "levelup" and not require("src.pokemon.Gen45Evolution").everstoneBlocks(game, mon)
        and mon.level >= (tonumber(evo.param) or 0)
    end,
    describe = function(evo) return Strings("Level %d", evo.param or 0) end,
  },
  LEVEL = {
    check = function(game, mon, evo, trigger)
      if Evolution.holdsEverstone(game, mon) then return false end
      return trigger.kind == "levelup" and mon.level >= (evo.level or 0)
    end,
    describe = function(evo)
      return Strings("Level %d", evo.level or 0)
    end,
  },
  ITEM = {
    check = function(game, mon, evo, trigger)
      return trigger.kind == "item" and trigger.item == evo.item
    end,
    describe = function(evo, data)
      return (data and data.items[evo.item] or {}).name or evo.item
    end,
    consumesItem = true,
  },
  -- EVOLVE_TRADE (engine/pokemon/evolve.asm:143-166).  In order, which is
  -- the order below:
  --
  --   wLinkMode must be non-zero      -- a real cable trade, not an NPC one
  --   IsMonHoldingEverstone           -- blocks it outright
  --   the evo's item byte, `b`        -- $FF means "no item needed", proceed
  --   wLinkMode /= LINK_TIMECAPSULE   -- a Gen 1 link cannot carry held items
  --   wTempMonItem == b               -- the mon must be HOLDING that item
  --   wTempMonItem = 0                -- and the item is CONSUMED
  --
  -- Only the first of those was implemented, so every item-gated trade
  -- evolution fired on any trade: an ONIX with nothing in its hands came back
  -- a STEELIX, and the METAL COAT stayed in the bag.  Ten species on the base
  -- carts and fourteen on Prism take this path.
  TRADE = {
    check = function(game, mon, evo, trigger)
      if trigger.kind ~= "trade" then return false end
      if Evolution.holdsEverstone(game, mon) then return false end
      if not evo.heldItem then return true end
      -- LINK_TIMECAPSULE: Gen 1 has no held items, so the ROM refuses these
      -- rather than evolving on an empty hand
      if trigger.timeCapsule then return false end
      return Evolution.itemMatches(game, mon.item, evo.heldItem)
    end,
    describe = function(evo, data)
      if not evo.heldItem then return Strings("Trade") end
      local item = (data and data.items and data.items[evo.heldItem] or {}).name
      return Strings("Trade holding %s", item or evo.heldItem)
    end,
    -- the held item is taken by the evolution, not by the bag
    consumesHeldItem = true,
  },
  -- Gen2 EVOLVE_HAPPINESS (engine/pokemon/evolve.asm): the mon's happiness
  -- byte must have reached HAPPINESS_TO_EVOLVE, and TR_MORNDAY / TR_NITE
  -- additionally gate on the clock the way GSC's time-of-day bands do.
  HAPPINESS = {
    check = function(game, mon, evo, trigger)
      if trigger.kind ~= "levelup" then return false end
      if Evolution.holdsEverstone(game, mon) then return false end
      -- Polished Crystal: its own threshold and the spiky-eared Pichu that
      -- never evolves (CheckHowToEvolve.happiness, field.polished.evo113)
      local pe = Evolution.polishedHappiness(game, mon)
      if pe == false then return false end
      if (mon.happiness or 0) < (pe or Evolution.romHappiness125(game) or Evolution.HAPPINESS_TO_EVOLVE) then
        return false
      end
      if not evo.timeOfDay then return true end
      local night = Evolution.isNight()
      if evo.timeOfDay == "NITE" then return night end
      return not night   -- TR_MORNDAY: morn or day
    end,
    describe = function(evo)
      if evo.timeOfDay == "NITE" then return Strings("Happiness (night)") end
      if evo.timeOfDay == "MORNDAY" then return Strings("Happiness (day)") end
      return Strings("Happiness")
    end,
  },
  -- WURMPLE'S TWO COCOONS.
  --
  -- Emerald picks between them from the Pokemon's own PERSONALITY -- the same
  -- 32-bit value its nature, ability and IVs come out of -- and not from
  -- anything the player did: `(personality & 0xFFFF) % 10 <= 4` is a SILCOON
  -- and the rest are CASCOON.  So the answer is fixed the moment the Wurmple
  -- is generated, which is why two players who catch one in the same patch of
  -- grass get different cocoons.
  --
  -- A mon with no personality -- an older save, or a Gen 1/2 one -- takes the
  -- first branch, which keeps the pair deterministic instead of random.
  LEVEL_SILCOON = {
    check = function(game, mon, evo, trigger)
      return Evolution.cocoon(game, mon, evo, trigger) == "SILCOON"
    end,
    describe = function(evo) return Strings("Level %d", evo.level or 0) end,
  },
  LEVEL_CASCOON = {
    check = function(game, mon, evo, trigger)
      return Evolution.cocoon(game, mon, evo, trigger) == "CASCOON"
    end,
    describe = function(evo) return Strings("Level %d", evo.level or 0) end,
  },
  -- NINCADA'S SECOND HALF.  On the cartridge the Nincada becomes a NINJASK
  -- (an ordinary level evolution, and that row is filed as one) and a
  -- SHEDINJA APPEARS BESIDE IT in a free party slot (FRLG also needs a ball).
  -- That is a party operation, not an evolution of this mon, and letting it
  -- through here would turn the Nincada INTO a Shedinja and lose the Ninjask.
  -- Named so the row is accounted for rather than silently unmatched.
  LEVEL_SHEDINJA = {
    check = function() return false end,
    describe = function(evo) return Strings("Level %d", evo.level or 0) end,
  },
  -- FEEBAS, on contest BEAUTY.
  --
  -- The row has always been extracted -- method BEAUTY, parameter 170 -- and
  -- it could not be checked, because a Pokemon in this engine had no contest
  -- stats to check it against.  With those on the mon it is an ordinary
  -- level-up gate: the beauty a MILOTIC costs is 170 of a possible 255, which
  -- is a case of Dry Pokeblocks and a nature that likes them.
  --
  -- The RAW STAT, not the pentagon's condition.  The cartridge reads
  -- MON_DATA_BEAUTY straight; the neighbours-and-sheen sum belongs to the
  -- contest screen and would let a mon over the line on somebody else's
  -- numbers.
  BEAUTY = {
    check = function(game, mon, evo, trigger)
      if trigger.kind ~= "levelup" then return false end
      if Evolution.holdsEverstone(game, mon) then return false end
      local want = tonumber(evo.beauty)
      if not want then return false end
      local Contest = require("src.pokemon.Contest")
      return Contest.get(mon, "beauty") >= want
    end,
    describe = function(evo)
      return Strings("Beauty %d", tonumber(evo.beauty) or 0)
    end,
  },
  -- Gen2 EVOLVE_STAT (TYROGUE): a level gate plus an attack/defense
  -- comparison of the mon's own current stats.
  STAT = {
    check = function(game, mon, evo, trigger)
      if trigger.kind ~= "levelup" then return false end
      if Evolution.holdsEverstone(game, mon) then return false end
      if mon.level < (evo.level or 0) then return false end
      local atk = mon.stats and mon.stats.attack or 0
      local def = mon.stats and mon.stats.defense or 0
      if evo.compare == "ATK_LT_DEF" then return atk < def end
      if evo.compare == "ATK_GT_DEF" then return atk > def end
      if evo.compare == "ATK_EQ_DEF" then return atk == def end
      return false
    end,
    describe = function(evo)
      return Strings("Level %d", evo.level or 0)
    end,
  },
}

-- ADVENTURE RED'S OWN METHODS, 16 to 25 (jump table at 088B0000; the imported rows keep the number as `method`, found here as "AR_<n>").  All of
-- them are asked at a level-up.  16 knows a Fairy move; 17 level with a Dark Pokemon in the party; 18/19 level and male/
-- female; 20 level on a rainy map; 21/22 level at night/by day (night is 21:00-5:59); 23/24 holds the item at night/by day,
-- which is used up; 25 knows the move.
do
  local function clock()
    local hour = require("src.world.AdventureRedDayNight").currentHour()
    return hour >= 21 or hour < 6
  end
  local function knows(game, mon, test)
    local moves = game.data.moves or {}
    for _, mv in ipairs(mon.moves or {}) do if moves[mv.id] and test(moves[mv.id]) then return true end end
    return false
  end
  local function holds(game, mon, number)
    local order = (game.data.constants or {}).itemOrder or {}
    return Evolution.itemMatches(game, mon.item, order[tonumber(number) or 0])
  end
  local function grown(mon, evo) return (mon.level or 0) >= (tonumber(evo.param) or 0) end
  local function gender(game, mon) return require("src.pokemon.Pokemon").genderOf(game.data, mon) end
  local own = {
    [16] = function(game, mon) return knows(game, mon, function(m) return m.type == "FAIRY" end) end,
    [17] = function(game, mon, evo)
      if not grown(mon, evo) then return false end
      for _, other in ipairs((game.save or {}).party or {}) do
        for _, t in ipairs((game.data.pokemon[other.species] or {}).types or {}) do if t == "DARK" then return true end end
      end
      return false
    end,
    [18] = function(game, mon, evo) return grown(mon, evo) and gender(game, mon) == "male" end,
    [19] = function(game, mon, evo) return grown(mon, evo) and gender(game, mon) == "female" end,
    [20] = function(game, mon, evo)
      local map = game.overworld and game.overworld.map
      local weather = map and map.def and tonumber(map.def.weather)
      return grown(mon, evo) and (weather == 3 or weather == 5 or weather == 13)
    end,
    [21] = function(_, mon, evo) return grown(mon, evo) and clock() end,
    [22] = function(_, mon, evo) return grown(mon, evo) and not clock() end,
    [23] = function(game, mon, evo) return clock() and holds(game, mon, evo.param) end,
    [24] = function(game, mon, evo) return not clock() and holds(game, mon, evo.param) end,
    [25] = function(game, mon, evo)
      return knows(game, mon, function(m) return m.index == tonumber(evo.param) end)
    end,
  }
  for number, test in pairs(own) do
    Evolution.METHODS["AR_" .. number] = {
      check = function(game, mon, evo, trigger)
        if trigger.kind ~= "levelup" or Evolution.holdsEverstone(game, mon) then return false end
        return test(game, mon, evo)
      end,
      describe = function() return Strings("Special") end,
      consumesHeldItem = number == 23 or number == 24,
    }
  end
end

-- Which cocoon this Wurmple is, or nil when the row does not apply yet.
function Evolution.cocoon(game, mon, evo, trigger)
  if trigger.kind ~= "levelup" then return nil end
  if Evolution.holdsEverstone(game, mon) then return nil end
  if (mon.level or 0) < (evo.level or 0) then return nil end
  local personality = tonumber(mon.personality) or 0
  return ((personality % 65536) % 10 <= 4) and "SILCOON" or "CASCOON"
end

-- An item id the way the mon carries it (ITEM_112) or the way a script names
-- it (EVERSTONE); the two spellings both occur, so match on either.
function Evolution.itemMatches(game, held, wanted)
  if not (held and wanted) then return false end
  if held == wanted then return true end
  local items = game and game.data and game.data.items
  local a = items and items[held]
  local b = items and items[wanted]
  if a and b then return a.index ~= nil and a.index == b.index end
  if a and a.key == wanted then return true end
  if b and b.key == held then return true end
  return false
end

-- IsMonHoldingEverstone (engine/pokemon/evolve.asm).  The stone blocks EVERY
-- evolution except the item-triggered ones -- .item never calls it -- which
-- is why this is consulted per method rather than once up front.
Evolution.EVERSTONE = "EVERSTONE"

function Evolution.holdsEverstone(game, mon)
  if not (mon and mon.item) then return false end
  if Evolution.itemMatches(game, mon.item, Evolution.EVERSTONE) then
    return true
  end
  -- ...and by HOLD EFFECT, which is what a Gen 3 dataset answers with.  The
  -- id match above still works on Emerald (the item really is keyed
  -- EVERSTONE), but the effect is the cartridge's own test and covers a mod
  -- that renames the stone or adds a second one.
  local items = game and game.data and game.data.items
  return require("src.battle.HoldItems").preventsEvolution(mon, items)
end

-- Polished Crystal's happiness rule, read off its ROM (Gen2PolishedWild.evolution):
-- false = this mon never evolves by happiness, a number = the threshold, nil =
-- not that cartridge (the threshold below stands)
function Evolution.polishedHappiness(game, mon)
  local data = game and game.data
  local f = data and data.field and data.field.polished
  local e = f and f.evo113
  if not (e and require("src.core.GameVersion").get() == "polishedcrystal") then return nil end
  local no = e.noHappinessEvo
  if no and mon and mon.species == no.species and (tonumber(mon.form) or 0) == (tonumber(no.form) or -1) then
    return false
  end
  return tonumber(e.happiness)
end

-- r125: a Gen 2 cartridge's own EVOLVE_HAPPINESS threshold (EvolveAfterBattle's
-- `cp n`, field.gen2RomTables.evoHappy125, src/import/Gen2Parity125.lua)
function Evolution.romHappiness125(game)
  if not require("src.core.GameVersion").isGen2() then return nil end
  local t = require("src.import.Gen2RomTables").get(game or package.loaded["src.core.Game"], "evoHappy125")
  return t and tonumber(t.threshold) or nil
end

-- HAPPINESS_TO_EVOLVE / BASE_HAPPINESS (constants/pokemon_data_constants.asm)
Evolution.HAPPINESS_TO_EVOLVE = 220
Evolution.BASE_HAPPINESS = 70

-- GSC time-of-day bands (constants/time_constants.asm): MORN 4-9, DAY
-- 10-17, NITE 18-3.  The port has no in-game clock, so the wall clock is
-- what GSC's RTC would have been.
function Evolution.isNight()
  local hour = tonumber(os.date("%H")) or 12
  return hour >= 18 or hour < 4
end

-- ChangeHappiness (engine/pokemon/mon_stats.asm): the delta depends on the
-- mon's current happiness band (<100 / <200 / rest).  Only the events the
-- port can actually observe are listed.
local HAPPINESS_CHANGES = {
  LEVELUP = { 5, 3, 2 },
  WALKING = { 2, 2, 1 },
  USEDITEM = { 5, 3, 2 },
  FAINT = { -1, -1, -1 },
  -- Emerald FRIENDSHIP_EVENT_FAINT_FIELD_PSN; bonuses apply only to gains.
  POISONFAINT = { -5, -5, -10 },
  -- Gen 4's FRIENDSHIP_EVENT_POISON_SURVIVE (pokeplatinum
  -- sFriendshipChangeTable): fired when field poison walks a Pokemon down to
  -- 1 HP and cures it. The name says survive and the numbers say otherwise --
  -- friendship DROPS, because the Pokemon was carried around poisoned.
  --
  -- THE SAME THREE NUMBERS AS GEN 2's PIKAHAPPY_PSNFNT, and over the same
  -- bands (LOW_FRIENDSHIP_LIMIT 100, MED_FRIENDSHIP_LIMIT 200, which is what
  -- the band split below already is). So Gen 4 did not change the penalty at
  -- all -- only WHEN it fires: on reaching 1 HP instead of on fainting, because
  -- in Sinnoh field poison cannot faint anything. See
  -- `OverworldState:applyFieldPoison`.
  POISON_SURVIVE = { -5, -5, -10 },
}

function Evolution.changeHappiness(mon, reason)
  if not mon then return end
  -- Gen 4 / 5: Pokemon_UpdateFriendship's table with the Luxury Ball, egg
  -- location and Soothe Bell bonuses (src/pokemon/Gen45Friendship.lua)
  local G45 = require("src.pokemon.Gen45Friendship")
  if G45.applies() and G45.TABLE[G45.ALIAS[reason] or reason] then
    G45.update(nil, mon, reason)
    return
  end
  -- r125: these rows are Gen 3's; a Gen 2 cartridge runs its own ChangeHappiness
  -- (src/pokemon/Gen2Happiness122.lua) and never these
  if require("src.core.GameVersion").isGen2() and require("src.pokemon.Gen2Happiness122").rules() then
    require("src.pokemon.Gen2Happiness122").change(mon, reason)
    return
  end
  local row = HAPPINESS_CHANGES[reason]
  if not row then return end
  local h = mon.happiness
  if h == nil then return end   -- Gen1 mons carry no happiness byte
  local band = h < 100 and 1 or h < 200 and 2 or 3
  mon.happiness = math.max(0, math.min(255, h + row[band]))
end

-- GEN 4 AND GEN 5's methods by name, and Black / White's by number
-- (src/pokemon/Gen45Evolution.lua)
require("src.pokemon.Gen45Evolution").install(Evolution.METHODS)

function Evolution.registerInto(registry, _, owner)
  for id, record in pairs(Evolution.METHODS) do
    registry:register(id, record, owner)
  end
end

-- Single dispatch point over the merged registry, wrapped by the
-- evolution.check hook.  Returns species, evo for the first matching
-- evolutions[] row, or nil.
function Evolution.pendingFor(game, mon, trigger)
  trigger = trigger or { kind = "manual" }
  local data = game.data
  local def = data.pokemon[mon.species]
  -- Polished Crystal: a regional form's own evolutions (Gen2PolishedForms)
  def = require("src.pokemon.Gen2PolishedForms").def(data, mon, def)
  local methods = data.evolution_methods or Evolution.METHODS
  -- Adventure Red's cartridge walks all its rows at a level-up and keeps the last that fits; everything else takes the first
  local last = trigger.kind == "levelup" and require("src.core.GameVersion").get() == "adventure_red"
  local target, row
  for _, evo in ipairs(def.evolutions or {}) do
    local method = methods[evo.method] or (type(evo.method) == "number"
      and require("src.core.GameVersion").isAdventureRed() and methods["AR_" .. evo.method])
    -- Black / White carry the method as a number (Gen45Evolution.nameOf)
    -- coordfix bwevo: `not method`, not `== nil`: outside Adventure Red the line above leaves FALSE, and no
    -- Black / White Pokemon evolved by level, friendship or trade (Ducklett, Joltik and every other)
    if not method and type(evo.method) == "number" then
      local name = require("src.pokemon.Gen45Evolution").nameOf(evo.method)
      method = name and methods[name]
    end
    if method and method.check then
      local should
      if Runtime.wantsHook("evolution.check") then
        should = Runtime.call("evolution.check", function(g, m, e, t)
          return method.check(g, m, e, t)
        end, game, mon, evo, trigger)
      else
        should = method.check(game, mon, evo, trigger)
      end
      if should then
        target, row = evo.species or evo.target, evo
        if not last then break end
      end
    end
  end
  return target, row
end

-- Find a pending level evolution for a mon (nil if none).  Frozen v1
-- shim: callers pass a plain data table, so it stays a hookless LEVEL
-- check; game-holding callers use pendingFor.
function Evolution.pendingLevelEvo(data, mon)
  local def = data.pokemon[mon.species]
  def = require("src.pokemon.Gen2PolishedForms").def(data, mon, def)
  for _, evo in ipairs(def.evolutions) do
    if evo.method == "LEVEL" and mon.level >= evo.level then
      return evo.species
    end
  end
  return nil
end

-- Mutate the mon into the new species (stats, HP delta, dex flags).
-- via is the evolution method id when the caller knows it.
local shedinjaPending = setmetatable({}, { __mode = "k" })

function Evolution.createShedinja(game, mon, fromSpecies)
  if (game.data.constants or {}).gen == 4 or #game.save.party >= 6 then return end
  local original = game.data.pokemon[fromSpecies]
  if not Stats.isGen3(original) then return end
  for _, row in ipairs(original and original.evolutions or {}) do
    if row.method == "LEVEL_SHEDINJA" and mon.level >= (row.level or row.param or 20) then
      local def = game.data.pokemon[row.species]
      if not def then return end
      local frlg = (game.data.constants or {}).gen3FRLGNaming
        or require("src.core.GameVersion").get() == "firered"
      if frlg and ((game.save.inventory or {}).POKE_BALL or 0) < 1 then return end
      local function copy(value)
        if type(value) ~= "table" then return value end
        local out = {}
        for k, v in pairs(value) do out[k] = copy(v) end
        return out
      end
      -- Emerald copies the evolved Ninjask after learning its moves. Unlike
      -- FRLG/Gen4, Emerald does not require or consume a spare Poke Ball.
      local extra = copy(mon)
      extra.species, extra.nickname = row.species, nil  -- shown as the species name, in the player's language
      extra.item, extra.heldItem, extra.mail = nil, nil, nil
      extra.markings, extra.ribbons, extra.status = 0, {}, nil
      extra.stats = Stats.calcGen3(def, extra.level, extra.ivs, extra.evs, extra.nature)
      extra.hp = extra.stats.hp
      if frlg then require("src.inventory.Bag").remove(game.save,"POKE_BALL",1) end
      game.save.party[#game.save.party + 1] = extra
      if game.save.pokedex then
        game.save.pokedex.seen[row.species] = true
        game.save.pokedex.owned[row.species] = true
      end
      return extra
    end
  end
end

function Evolution.apply(game, mon, newSpecies, via, evo)
  local newDef = game.data.pokemon[newSpecies]
  assert(newDef, "evolve into unknown species " .. tostring(newSpecies))
  if require("src.core.GameVersion").isGen4() and game.save then
    pcall(function() require("src.pokemon.Gen4GameRecords").evolved(game.save) end)
  elseif require("src.core.GameVersion").isGen3() and game.save then
    require("src.pokemon.Gen3GameStats").increment(game.save, 14)      -- GAME_STAT_EVOLVED_POKEMON
  end
  -- `xor a / ld [wTempMonItem], a` (evolve.asm:164): an item-gated TRADE
  -- evolution eats the item it needed.  A KING'S ROCK is not returned to the
  -- bag and is not still on the POLITOED afterwards.
  if evo and evo.heldItem and Evolution.itemMatches(game, mon.item, evo.heldItem) then
    mon.item = nil
  end
  if (via == 23 or via == 24) and require("src.core.GameVersion").isAdventureRed() then mon.item = nil end   -- Adventure Red's held-item evolutions use the item up
  local fromSpecies = mon.species
  local hpLost = mon.stats.hp - mon.hp
  mon.species = newSpecies
  if (game.data.constants or {}).gen==4 then
    newDef=require('src.pokemon.Gen4Forms').definition(game.data,mon)
    mon.stats=Stats.calc(newDef,mon.level,mon.ivs,nil,mon.evs,mon.nature)
  elseif Stats.isGen3(newDef) then
    -- Black / White: the evolved FORM's personal row (Burmy -> Wormadam's
    -- cloaks, gen5_forms via Gen45FormData)
    if (game.data.constants or {}).gen==5 then
      newDef=require('src.pokemon.Gen4Forms').definition(game.data,mon) or newDef
    end
    mon.stats = Stats.calcGen3(newDef, mon.level, mon.ivs, mon.evs, mon.nature)
    shedinjaPending[mon] = fromSpecies
  else
    -- Polished Crystal: the target's form (Gen2PolishedForms.evolve)
    newDef = require("src.pokemon.Gen2PolishedForms").evolve(game.data, mon, evo) or newDef
    mon.stats = Stats.calc(newDef, mon.level, mon.dvs, mon.statExp, nil, mon.pcNature)
  end
  mon.hp = math.max(1, mon.stats.hp - hpLost)
  if game.save.pokedex then
    game.save.pokedex.seen[newSpecies] = true
    game.save.pokedex.owned[newSpecies] = true
  end
  -- Gen 4 / 5: a held-item method uses the item; Nincada's Shedinja
  -- (src/pokemon/Gen45Evolution.lua)
  if evo and game.save then
    pcall(require("src.pokemon.Gen45Evolution").afterApply, game, mon, fromSpecies, evo)
  end
  Runtime.emit("pokemon.evolved", {
    mon = mon, fromSpecies = fromSpecies, toSpecies = newSpecies, via = via,
  })
end

-- After the "evolved into" text, Gen1 re-runs the level-up learn check on
-- the EVOLVED species (engine/pokemon/evos_moves.asm EvolveMon calls the
-- LearnMoveFromLevelUp predef, engine/pokemon/learn_move.asm) -- a mon
-- evolving at exactly a learnset level gains that move (GYARADOS learns
-- BITE at 20, so MAGIKARP->GYARADOS @20 learns BITE, @21 does not) (#12).
-- Mirrors the rare-candy learn loop in src/ui/BagMenu.lua so a full move
-- list opens the forget prompt.  mon.species is already the new species
-- (Evolution.apply ran before the congrats text).  onDone runs once the
-- learn list is exhausted, replacing the caller's direct onDone.
function Evolution.learnEvolutionMoves(game, mon, onDone)
  local Experience = require("src.battle.Experience")
  local def = game.data.pokemon[mon.species]
  -- Gen 4 / 5: the evolved FORM's learnset (Burmy -> Wormadam's three cloaks)
  if require("src.core.GameVersion").isNds() then
    def = require("src.pokemon.Gen4Forms").definition(game.data, mon) or def
  end
  def = require("src.pokemon.Gen2PolishedForms").def(game.data, mon, def)
  -- movesLearnedAt uses entry.level == level (exact Gen1 rule); do NOT use
  -- Pokemon.movesAtLevel (<= level), which would over-grant older moves.
  local moves = Experience.movesLearnedAt(def, mon.level)
  local i = 0
  local function nextStep()
    i = i + 1
    local moveId = moves[i]
    if not moveId then
      local from = shedinjaPending[mon]
      shedinjaPending[mon] = nil
      if from then Evolution.createShedinja(game, mon, from) end
      if onDone then onDone() end
      return
    end
    for _, mv in ipairs(mon.moves) do
      if mv.id == moveId then return nextStep() end
    end
    local mdef = game.data.moves[moveId]
    if not mdef then return nextStep() end
    local name = mon.nickname or def.name
    if #mon.moves < 4 then
      table.insert(mon.moves, { id = moveId, pp = mdef.pp })
      Runtime.emit("pokemon.move_learned", { mon = mon, moveId = moveId })
      game.stack:push(TextBox.new(game,
        require("src.ui.Gen5MoveLearnMenu").learnedLine(game, name, mdef.name)
          or Strings("%s learned\n%s!", name, mdef.name), nextStep))
    else
      -- LearnMoveFromLevelUp with a full moveset: the forget UI
      Screens.push(game, "MoveLearnMenu", mon, moveId, nextStep)
    end
  end
  nextStep()
end

-- Play the evolution movie (flashing forms), then apply + text.
-- Headless (no real graphics) falls back to the plain text flow.
-- `evo` is the evolutions[] row that fired, when the caller knows it; it is
-- what tells apply() to eat an item-gated trade evolution's held item.
function Evolution.evolve(game, mon, newSpecies, onDone, via, evo)
  if love.image and love.image.newImageData then
    -- forward `via` so EvolutionState can keep trade evolutions
    -- non-cancelable (LINK_STATE_TRADING) while others accept B (#213)
    Screens.push(game, "EvolutionState", mon, newSpecies, onDone, via, evo)
    return
  end
  Music.play(game.data, Music.special(game.data, "evolution"))
  local oldName = mon.nickname or game.data.pokemon[mon.species].name
  Evolution.apply(game, mon, newSpecies, via, evo)
  local msg = Strings("What?\n%s is\nevolving!\fCongratulations!\nYour %s\nevolved into\n%s!",
                      oldName, oldName, game.data.pokemon[newSpecies].name)
  game.stack:push(TextBox.new(game, msg, function()
    Music.restoreMap(game.data)
    -- re-run the evolved species' level-up learn check before onDone
    -- (evos_moves.asm EvolveMon -> learn_move.asm LearnMoveFromLevelUp, #12)
    Evolution.learnEvolutionMoves(game, mon, onDone)
  end))
end

-- Entry point for mods whose methods fire outside the vanilla moments
-- (location or time triggers): runs pendingFor with the caller's trigger
-- and, on a match, plays the standard evolve movie.  Returns the target
-- species or nil.
function Evolution.request(game, mon, trigger, onDone)
  local species, evo = Evolution.pendingFor(game, mon, trigger)
  if not species then
    if onDone then onDone() end
    return nil
  end
  Evolution.evolve(game, mon, species, onDone, evo and evo.method)
  return species
end

-- After-battle hook: evolve mons that leveled this battle and still
-- qualify (queued one at a time, party order).  Gen1 EvolveAfterBattle
-- only considers mons that gained a level during the fight -- a B-cancel
-- means "not this time", and the next offer waits for the next level-up
-- (or Rare Candy / stone, which call Evolution.evolve directly).
-- leveledUp is a set of party mon tables; nil/empty yields no evolutions.
function Evolution.checkParty(game, onDone, leveledUp)
  local pending = {}
  if leveledUp then
    for _, mon in ipairs(game.save.party) do
      if leveledUp[mon] then
        local target, evo = Evolution.pendingFor(game, mon, { kind = "levelup" })
        if target then
          table.insert(pending, { mon = mon, to = target, via = evo and evo.method, evo = evo })
        end
      end
    end
  end
  local i = 0
  local function nextOne()
    i = i + 1
    local p = pending[i]
    if not p then
      if onDone then onDone() end
      return
    end
    -- the row too: a held-item method eats its item, Nincada makes Shedinja
    Evolution.evolve(game, p.mon, p.to, nextOne, p.via, p.evo)
  end
  nextOne()
  return #pending
end

return Evolution
