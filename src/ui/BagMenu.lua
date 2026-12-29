-- The bag: lists inventory, uses items via ItemEffects.
-- opts.battle = BattleState when opened mid-battle (balls throwable,
-- using an item consumes the turn).

local ItemEffects = require("src.inventory.ItemEffects")
local ListMenu = require("src.ui.ListMenu")
local TextBox = require("src.render.TextBox")
local Font = require("src.render.Font")

local BagMenu = {}

local Bag = require("src.inventory.Bag")
local Strings = require("src.core.Strings")

-- The money line under the bag, with the cartridge's own sign -- Kanto's
-- U+00A5 is the JAPANESE YEN KANJI in Platinum's font.  See
-- GameVersion.moneySign.
local function moneyLine(game)
  local sign = require("src.core.GameVersion").moneySign()
  return ("%s%d"):format(sign, (game.save or {}).money or 0)
end

-- Gen2's pack has four pages (engine/items/pack.asm): ITEM, BALL, KEY ITEM
-- and TM/HM, switched with LEFT/RIGHT.  The pocket lives on the item record
-- (ItemAttributes byte 5); a cache from before that was extracted -- and
-- every Gen1 item -- is classified from the fields the port already has, so
-- the page split degrades to something sensible rather than emptying.
local POCKETS = {
  { key = "ITEM", title = "ITEMS" },
  { key = "BALL", title = "BALLS" },
  { key = "KEY_ITEM", title = "KEY ITEMS" },
  { key = "TM_HM", title = "TM/HM" },
}

local function pocketOf(def, id)
  if def and def.pocket then return def.pocket end
  if def and def.machine then return "TM_HM" end
  if def and def.ball then return "BALL" end
  if def and def.keyItem then return "KEY_ITEM" end
  if type(id) == "string" and (id:find("^TM_") or id:find("^HM_")) then
    return "TM_HM"
  end
  return "ITEM"
end

-- acquisition order like wBagItems (Bag.order), not alphabetical
local function buildItems(game, pocket)
  local items = {}
  for _, id in ipairs(Bag.order(game.save)) do
    local def = game.data.items[id]
    -- r152: Polished's six pockets (src/ui/Gen2PackScreen152.lua)
    local p152 = pocket and select(2, pcall(require("src.ui.Gen2PackScreen152").pocketKey, game, def)) or nil
    if not pocket or (type(p152) == "string" and p152 or pocketOf(def, id)) == pocket then
      table.insert(items, {
        value = id,
        label = def and def.name or id,
        right = "x" .. game.save.inventory[id],
      })
    end
  end
  -- GEN 2'S TM/HM POCKET IS IN MACHINE ORDER, not the order things were
  -- picked up: TMHM_DisplayPocketItems walks the machine numbers 1..n (TMs,
  -- then HMs), whatever the bag's own list says (round 115)
  -- GEN 2 (round 151): the machine rows as TMHM_DisplayPocketItems prints
  -- them (src/ui/Gen2Pack151.lua)
  if pocket == "TM_HM" then pcall(require("src.ui.Gen2Pack151").machineRows, game, items) end
  if pocket == "TM_HM" and require("src.core.GameVersion").isGen2() then
    local function key(row)
      local m = (game.data.items[row.value] or {}).machine
      if type(m) ~= "table" then return 3000 end
      return (m.kind == "HM" and 1000 or m.kind == "TM" and 0 or 2000) + (tonumber(m.number) or 0)
    end
    table.sort(items, function(a, b)
      local ka, kb = key(a), key(b)
      if ka ~= kb then return ka < kb end
      return tostring(a.value) < tostring(b.value)
    end)
  end
  -- r152: the scrolling menu's CANCEL row (src/ui/Gen2PackScreen152.lua)
  if pocket then pcall(require("src.ui.Gen2PackScreen152").addCancel, game, items) end
  return items
end

local function consume(game, id)
  Bag.remove(game.save, id, 1)
end

local function save_name(game)
  return game.save.player.name
end

local function showMessages(game, msgs, onDone)
  if not msgs or #msgs == 0 then
    if onDone then onDone() end
    return
  end
  game.stack:push(TextBox.new(game, table.concat(msgs, "\f"), onDone))
end

-- FireRed's Rare Candy result window lives on the party screen and has two
-- pages: first the six stat gains, then the six resulting values.  The source
-- window is sLevelUpStatsWindowTemplate at (19,1), 10x11 tiles with a standard
-- frame around it (party_menu.c / pokemon_special_anim_scene.c).
local Gen3LevelUpStats = {}
Gen3LevelUpStats.__index = Gen3LevelUpStats

function Gen3LevelUpStats.new(game, beforeStats, afterStats, onDone)
  return setmetatable({ game = game, before = beforeStats or {},
                        after = afterStats or {}, page = 1,
                        onDone = onDone }, Gen3LevelUpStats)
end

function Gen3LevelUpStats:uiSize() return 240, 160 end
function Gen3LevelUpStats:wantsFillScale() return true end

function Gen3LevelUpStats:update()
  local input = self.game.input
  if not (input:wasPressed("a") or input:wasPressed("b")) then return end
  pcall(function() require("src.core.Sound").play(self.game.data, "Press_AB") end)
  if self.page == 1 then
    self.page = 2
    return
  end
  self.game.stack:pop()
  if self.onDone then self.onDone() end
end

function Gen3LevelUpStats:draw()
  -- AddWindow is 10x11 interior tiles at (19,1); DrawStdFrame adds the one-tile
  -- border, reaching exactly to the GBA screen's right edge.
  Font.drawBox(18, 0, 12, 13)
  love.graphics.setColor(0, 0, 0, 1)
  local rows = {
    { "MAX. HP", "hp" }, { "ATTACK", "attack" },
    { "DEFENSE", "defense" }, { "SP. ATK", "spatk" },
    { "SP. DEF", "spdef" }, { "SPEED", "speed" },
  }
  for i, row in ipairs(rows) do
    local y = 8 + (i - 1) * 15
    Font.draw(row[1], 152, y)
    local after = tonumber(self.after[row[2]]) or 0
    local value
    if self.page == 1 then
      local before = tonumber(self.before[row[2]]) or 0
      local diff = after - before
      value = (diff >= 0 and "+" or "-") .. tostring(math.abs(diff))
    else
      value = tostring(after)
    end
    Font.draw(value, 224 - Font.width(value), y)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- HOW MANY ARE LEFT, ON WHATEVER SCREEN ASKED.
--
-- Reported from play as a blue screen: "bad argument #1 to 'ipairs' (table
-- expected, got nil)" the moment a POTION was used from Hoenn's bag.  This
-- flow is shared -- useItem is published precisely so the Gen 3 bag does not
-- carry a second copy of what a POTION MEANS -- and its contract said `list`
-- only has to answer close().  One place broke that contract: the count
-- refresh reached straight into `list.items`, which is Gen 1/2's ListMenu row
-- array, and Emerald's bag is a different screen with no such field.
--
-- THE PCALL AROUND THE CALL DID NOT CATCH IT, and could not: Gen3BagMenu:act
-- wraps useItem, but the throw happens later, inside the party picker's
-- onSwitch, after act has returned.  Wrapping it wider would have hidden the
-- bug rather than fixed it -- what is wrong is the contract, so the contract
-- is what this widens: a screen answers close(), and refreshes itself either
-- by carrying `items` rows or by answering rebuild().
local function refreshCount(game, list, id)
  if not list then return end
  if type(list.items) == "table" then
    for i, it in ipairs(list.items) do
      if it.value == id then
        local left = game.save.inventory[id]
        if left then it.right = "x" .. left else table.remove(list.items, i) end
        break
      end
    end
    list.index = math.min(list.index or 1, math.max(1, #list.items))
    return
  end
  if type(list.rebuild) == "function" then pcall(list.rebuild, list) end
end

-- published so the suite can drive the seam itself: the throw this replaced
-- happened inside a party picker's callback, which no test can reach by
-- calling useItem and waiting
BagMenu.refreshCount = refreshCount

-- run the use-flow for an item on a chosen target.  `picker` is the party
-- menu when it was opened with keepOpen (HP medicine only): it is still on
-- the stack, so every exit that prints has to close it afterwards.  For
-- every other item the picker popped itself first and closePicker's identity
-- check makes it a no-op (#252).
local function useOn(game, battle, id, target, list, moveIndex, picker)
  -- PLATINUM / HGSS: EMBARGO keeps the bag off a battler under it -- refused
  -- with its line, the item kept and the turn not spent (battle_bag.c
  -- TryUseItem, battle_party.c PartyUseItemScreen; Gen4MoveEffects)
  if battle and battle.g4fx then
    local why = require("src.battle.Gen4MoveEffects").embargoRefusal(battle, target, id)
    if why then
      showMessages(game, { why }, function() if picker then picker:close() end end)
      return
    end
  end
  -- PRISM (round 118): a key item that queues a script -- the Smelter --
  -- closes the menus and runs it (src/script/Gen2PrismField118.useItem)
  if not battle and require("src.script.Gen2PrismField118").useItem(game, list, id) then return end
  -- POLISHED (round 132): the Candy Jar's own flow (src/ui/Gen2CandyJar132.lua)
  if not battle and require("src.ui.Gen2CandyJar132").use(game, battle, id, target, list, picker) then return end
  -- HGSS: the party screen's own msg_0300 line for the item (src/ui/Gen4PartyText.lua)
  local PartyText = require("src.ui.Gen4PartyText")
  local g4Before = (not battle and target) and PartyText.snapshot(game, target) or nil
  local result, payload, extra = ItemEffects.use(game.data, game.save, id, target,
                                                 battle, moveIndex, game.overworld)
  if g4Before then
    payload = PartyText.itemUseMessages(game, id, target, g4Before, result, payload, moveIndex)
  end
  local function closePicker()
    if picker then picker:close() end
  end
  -- BLACK / WHITE's own field uses: the bike, repels, the Dowsing MCHN ...
  -- (src/inventory/Gen5ItemUse.lua)
  if type(result) == "string" and result:sub(1, 3) == "bw_" then
    require("src.inventory.Gen5ItemUse").handle(game, list, id, result, payload, extra, showMessages)
    return
  end

  -- field POKé FLUTE: play the tune, then the no-effect text
  if result == "flute_field" then
    require("src.core.Sound").play(game.data, "Pokeflute")
    showMessages(game, payload)
    return
  end

  -- field POKé FLUTE next to a not-yet-beaten Snorlax: "had effect" text,
  -- then the woke-up/battle sequence (data/scripts/story.lua snorlaxWake)
  if result == "flute_wake" then
    list:close()
    require("src.core.Sound").play(game.data, "Pokeflute")
    showMessages(game, payload, function()
      local ow = game.overworld
      local mod = ow and require("data.scripts.init").get(extra.mapId)
      if ow and mod and mod.snorlaxWake then
        ow.runner:run(mod.snorlaxWake.script, { npc = extra.npc })
      end
    end)
    return
  end

  if result == "vs_seeker" then
    list:close()
    local outcome, count = require("src.world.VsSeeker").use(game.data, game.save,
                                                               game.overworld)
    if outcome == "charging" then
      showMessages(game, { Strings("The V.S. SEEKER's\nBATTERY isn't charged.\nIt needs %d more steps.", count) })
    elseif outcome == "no_trainers" then
      showMessages(game, { Strings("There are no TRAINERS\nwithin range.") })
    elseif outcome == "none" then
      showMessages(game, { Strings("The TRAINERS are\nnot ready to battle.") })
    else
      require("src.core.Sound").play(game.data, "Press_AB")
      showMessages(game, { Strings("The V.S. SEEKER\nfound %d TRAINER%s ready!", count,
        count == 1 and "" or "S") })
    end
    return
  end

  if result == "consumed_escape" then -- Poké Doll
    consume(game, id)
    list:close()
    showMessages(game, payload, function()
      -- ItemUsePokeDoll sets wEscapedFromBattle and never touches
      -- wBattleResult, so a script that reads the result afterwards sees
      -- 0 -- "defeated". The ghost MAROWAK's script keys on exactly that
      -- (the Poke Doll trick); the flag lets it tell this escape from an
      -- ordinary RUN, which writes $2.
      battle.pokeDollEscape = true
      battle.result = "run"
      battle.afterQueue = "finish"
      battle.phase = "messages"
    end)
    return
  end

  -- THE EXPLORER KIT: down to the Underground, and back up again.
  --
  -- Both of the cartridge's entry points do the same one thing --
  -- UseExplorerKitFromMenu and UseExplorerKitInField each build a
  -- MapChangeUndergroundContext and run FieldTask_MapChangeToUnderground -- so
  -- there is one arm here and not two.
  --
  -- THE ORDER OF THESE TWO TESTS MATTERS. `canUse` refuses underground, on
  -- purpose, because CanUseExplorerKit does: it reads the map label and the
  -- Underground's is "Mystery Zone". So "am I down there already?" has to be
  -- asked first, or climbing out would be answered with the refusal for being
  -- down there.
  if result == "explorer_kit" then
    local Underground = require("src.world.Gen4Underground")
    local ow = game.overworld
    if Underground.isUnderground(ow) then
      list:close()
      local up, why = Underground.leave(game, ow)
      -- A refusal here is not cosmetic: it means nothing recorded where the
      -- player came down, and saying so beats a silent no-op in a place with
      -- no other way out.
      if not up then
        require("src.core.Logger").warn(
          "explorer kit: could not leave the Underground -- %s", tostring(why))
      end
      return
    end
    local can, why = Underground.canUse(game, ow)
    if not can then
      -- STAND-IN WORDING. The cartridge prints
      -- CommonStrings_Text_CantDoThatRightNow from TEXT_BANK_COMMON_STRINGS
      -- with the player's name substituted (BagContext_FormatErrorMessage, the
      -- `default` arm). That bank is not in this dataset -- searched, not
      -- assumed -- so this is a paraphrase of the string's own name and should
      -- be replaced by the real line the moment the bank is joined. The reason
      -- goes to the log rather than the screen, because the cartridge gives the
      -- player one generic refusal for all eight causes.
      require("src.core.Logger").info("explorer kit refused: %s", tostring(why))
      showMessages(game, { Strings("%s!\nYou can't do that right now.",
                                   game.save.player.name) })
      return
    end
    list:close()
    Underground.enter(game, ow)
    return
  end
  -- PLATINUM: an item whose use is a field script (Gen4ItemUse) -- the berry
  -- patch's planting, mulching and watering, the Vs. Seeker.  The bag closes,
  -- the item goes in VAR_0x8000 (SCRIPT_DATA_PARAMETER_0) and the script runs
  -- with the faced object as its target, as sub_02068540 starts it.
  if result == "gen4_script" and extra then
    list:close()
    local ow = game.overworld
    local rows = require("src.world.Gen4TileScripts").compile(game.data, extra.band, extra.entry)
    if ow and rows then
      local C = require("src.script.Gen4Commands")
      if C.setVar then C.setVar(game.save, 0x8000, extra.item) end
      ow.runner:run(rows, { npc = extra.npc, mapId = ow.map and ow.map.id })
    end
    return
  end
  -- Mail: the mail reader over the bag, back to the bag when it closes
  -- (StartMenu_ExitMail returns to the bag); nothing is used up
  if result == "gen4_mail" and extra then
    local MailView = require("src.ui.Gen4MailView")
    game.stack:push(MailView.new(game, extra.mailType))
    return
  end
  -- HGSS UNOWN Report: the book over the bag, back to the bag when it closes
  -- (Task_ReturnToMenuFromAppItem); from the registered button, back to the
  -- field (src/ui/HgssUnownReport.lua). Nothing is used up.
  if result == "hgss_unown_report" then
    local Report = require("src.ui.HgssUnownReport")
    if Report.available(game) then
      game.stack:push(Report.new(game))
    else
      require("src.core.Logger").warn("UNOWN Report: gen4_hgss_unown_report is not in this cache -- re-import the ROM")
    end
    return
  end
  -- HGSS Dowsing MCHN: the touch-screen dowsing mode (src/world/HgssDowsing.lua)
  if result == "hgss_dowsing" then
    list:close()
    local ow = game.overworld
    if ow then require("src.world.HgssDowsing").toggle(game, ow) end
    return
  end
  -- Honey: taken from the bag and Sweet Scent's lure task run
  if result == "honey" then
    list:close()
    consume(game, id)
    local ow = game.overworld
    if ow and ow.gen4SweetScent then ow:gen4SweetScent() end
    return
  end
  if result == "bicycle" then
    -- StartMenu_Item .useOrTossItem (engine/menus/start_sub_menus.asm):
    -- while BIT_ALWAYS_ON_BIKE of wStatusFlags6 is set -- the Cycling Road,
    -- armed by the forced-bike tiles and cleared by the Route 16/18 gate
    -- scripts -- the BICYCLE refuses with _CannotGetOffHereText and jumps
    -- back to ItemMenuLoop, so the bag stays open and no dismount happens
    -- (#513).  The gate sits ahead of UseItem, before ItemUseBicycle ever
    -- runs, which is why it precedes list:close() here.
    if game.save.forcedBike then
      showMessages(game, { Strings("You can't get off\nhere.") })
      return
    end
    list:close()
    local ow = game.overworld
    local Music = require("src.core.Music")
    -- IsBikeRidingAllowed (home/overworld.asm) for Gen1, BikeFunction
    -- .CheckEnvironment for Gen2; the overworld owns both rules.
    local function bikeAllowed()
      if not (ow and ow:bikeAllowed(ow.map.id)) then return false end
      local p = ow.player
      -- GEN 4: CanUseBicycle (pokeplatinum item_use_functions.c) /
      -- ItemCheckUseFunc_Bicycle (pokeheartgold field_use_item.c): no partner,
      -- no Rocket disguise, not standing in very tall grass or mud
      if ow.map.def and ow.map.def.generation == 4 and p then
        if require("src.world.Gen4Follower").hasPartner(game.save) then return false end
        if game.save.hgssRocketCostume then return false end
        local b = ow.map.cellBehaviour and ow.map:cellBehaviour(p.cellX, p.cellY)
        local name = b and require("src.import.Gen4Behaviors").name(b)
        if name == "VERY_TALL_GRASS" or name == "MUD" or name == "MUD_DEEP"
           or name == "MUD_WITH_GRASS" or name == "MUD_DEEP_WITH_GRASS" then return false end
      end
      return not (p and (p.surfing or (ow.map.runningBlockedAt
        and ow.map:runningBlockedAt(p.cellX, p.cellY))))
    end
    -- WHICH BIKE.  Hoenn has two and they ride differently: the Mach Bike
    -- climbs muddy slopes at speed, and the Acro Bike hops and wheelies over
    -- the five behaviours Collision already knows about but nothing ever
    -- gave it a rider for.  Kanto's single BICYCLE passes nil and rides as
    -- neither, which is exactly what it did before.
    if game.save.onBike then
      game.save.onBike = false
      game.save.bikeKind = nil
      Music.playMap(game.data, ow and ow.map.id, false)
      if not require("src.core.GameVersion").isGen4() then
        showMessages(game, { Strings("%s got off\nthe BICYCLE.", save_name(game)) })
      end
    elseif bikeAllowed() then
      game.save.onBike = true
      game.save.bikeKind = payload
      Music.playMap(game.data, ow.map.id, true)
      -- Platinum's UseBicycleFromMenu closes the bag and mounts, silently
      if not require("src.core.GameVersion").isGen4() then
        showMessages(game, { Strings("%s got on\nthe BICYCLE!", save_name(game)) })
      end
    elseif require("src.core.GameVersion").isGen4() then
      -- Rowan's / Oak's words (ITEM_USE_CANNOT_USE_GENERIC / _OAKSWORDS)
      showMessages(game, { require("src.inventory.Gen4ItemUse").rowanLine(game.data, game.save) })
    else
      showMessages(game, { Strings("No cycling\nallowed here.") })
    end
    return
  end

  if result == "fish" then
    list:close()
    local ow = game.overworld
    local p = ow and ow.player
    if ow and p then
      local fx, fy = p:facingCell()
      if ow.map:inBounds(fx, fy) and ow.map:isWaterCell(fx, fy) then
        ow:goFishing(id)
        return
      end
    end
    showMessages(game, { Strings("No good! It's not\neven near water.") })
    return
  end

  if result == "ball" then
    if not battle then
      showMessages(game, { Strings("OAK: %s!\nThis isn't the\ntime to use that!",
                              game.save.player.name) })
      return
    end
    -- BattleBag's hasTwoOpponents: no ball while two wild Pokemon stand
    if battle.kind == "wild" and battle.wildFoesStanding and battle:wildFoesStanding() > 1 then
      showMessages(game, { (game.data.text and game.data.text.TEXT_B0002_00044)
        or Strings("It's no good! It's impossible to aim\nwhen there are two POKéMON!") })
      return
    end
    consume(game, id)
    list:close()
    if require("src.core.GameVersion").isAdventureRed() then game.save.arLastBall = id end -- Adventure Red: R throws it again (src/world/ArQol.lua)
    -- Catching/AnimPlayer key off the Gen1 ball ids
    battle:throwBall(ItemEffects.alias(id, game.data.items[id]))
    return
  end

  if result == "learn" or result == "learnkept" then
    local moveId = payload
    local mdef = game.data.moves[moveId]
    local function teach()
      -- PIKAHAPPY_USEDTMHM on a successful teach (item_effects.asm:2500)
      local function taught()
        require("src.world.PikachuFollower")
          .modifyHappiness(game.save, "USEDTMHM", target)
        require("src.pokemon.Gen2Friendship").change(target,"LEARNMOVE")
      end
      if #target.moves < 4 then
        table.insert(target.moves, { id = moveId, pp = mdef.pp })
        local who = target.nickname or game.data.pokemon[target.species].name
        -- Black / White's own line (src/ui/Gen5MoveLearnMenu.lua), else this one
        showMessages(game, { require("src.ui.Gen5MoveLearnMenu").learnedLine(game, who, mdef.name)
          or Strings("%s learned\n%s!", who, mdef.name) })
        if result == "learn" then consume(game, id) end
        taught()
      else
        require("src.ui.Screens").push(game, "MoveLearnMenu", target, moveId,
          function(learned)
            if learned and result == "learn" then consume(game, id) end
            if learned then taught() end
          end)
      end
    end
    list:close()
    teach()
    return
  end

  -- THE POFFIN CASE: its list on top of the bag (src/ui/Gen4PoffinCase.lua)
  if result == "poffin_case" then
    require("src.ui.Gen4PoffinCase").open(game)
    return
  end

  -- THE POKE RADAR: close the bag and switch it on (src/world/Gen4Radar.lua)
  if result == "poke_radar" then
    local ow = game and game.overworld
    local refusal = ow and ow.gen4UseRadar and ow:gen4UseRadar()
    if refusal then
      showMessages(game, { Strings("Can't use that here.") })
      return
    end
    if list and list.close then list:close() end
    pcall(function()
      local stack = game.stack
      local guard = 0
      while stack.top and stack:top() and stack:top() ~= ow and guard < 8 do
        stack:pop(); guard = guard + 1
      end
    end)
    return
  end

  -- PLATINUM'S JOURNAL, over the Bag (src/ui/Gen4Journal.lua)
  if result == "journal" then
    local ok = pcall(function()
      game.stack:push(require("src.ui.Gen4Journal").new(game, { save = game.save }))
    end)
    if not ok then showMessages(game, { Strings("Can't use that here.") }) end
    return
  end

  -- the TOWN MAP screen (engine/menus/town_map.asm)
  if result == "townmap" then
    -- KANTO AND HOENN HAVE THEIR OWN MAP, AND IT IS NOT THIS ONE.
    --
    -- Reported from play with a screenshot: using the TOWN MAP in FireRed put
    -- up the Game Boy screen, and because a Gen 3 cache carries none of the
    -- Game Boy town-map art that screen fell through to its LIST layout --
    -- a banner and six rows reading MAP G03 N07, MAP G03 N08, MAP G03 N09.
    --
    -- The right screen was already built and already had its data: the wall
    -- map in a Pokemon Centre opens it through openRegionMap, which picks
    -- Hoenn's rectangles or FireRed's own cartridge grid.  The bag simply
    -- never asked.  It asks first now, and keeps the Game Boy screen as the
    -- fallback for the generations that own it.
    local ow = game and game.overworld
    if ow and ow.openRegionMap and ow:openRegionMap() then return end
    local ok = pcall(function()
      require("src.ui.Screens").push(game, "TownMap")
    end)
    if not ok then
      showMessages(game, { Strings("The TOWN MAP is\nunreadable here.") })
    end
    return
  end

  -- THE POKeBLOCK CASE.  Forty slots, and the screen that feeds them is the
  -- only thing in this port that moves a Pokemon's condition.
  if result == "pokeblock_case" then
    local ok = pcall(function()
      require("src.ui.Screens").push(game, "Gen3PokeblockCase", {})
    end)
    if not ok then
      showMessages(game, { Strings("The CASE won't open.") })
    end
    return
  end

  -- FireRed's TEACHY TV (teachy_tv.c).  It owns a full-screen tutorial menu,
  -- so close the bag first just as the cartridge fades out of ItemMenu.
  if result == "teachy_tv" then
    if list and list.close then list:close() end
    local ok = pcall(function()
      require("src.ui.Screens").push(game, "Gen3TeachyTV", {})
    end)
    if not ok then
      showMessages(game, { Strings("The TEACHY TV\nwon't turn on.") })
    end
    return
  end

  -- ITEMFINDER (engine/items/itemfinder.asm): responds if the current
  -- map still has an unfound hidden item
  if result == "itemfinder" then
    local ow = game.overworld
    local t = game.data.text
    if ow and ow:hasHiddenItemLeft() then
      showMessages(game, { t._ItemfinderFoundItemText
        or Strings("Yes! ITEMFINDER\nindicates there's\nan item nearby.") })
    else
      showMessages(game, { t._ItemfinderFoundNothingText
        or Strings("Nope! ITEMFINDER\nisn't responding.") })
    end
    return
  end

  -- POKé FLUTE in battle: not consumed, but uses the turn
  if result == "flute" then
    list:close()
    require("src.core.Sound").play(game.data, "Pokeflute")
    showMessages(game, payload, function() battle:itemUsed({}) end)
    return
  end

  if result == "escape_rope" then
    -- GEN 1 (ItemUseEscapeRope): only inside the dungeon tilesets
    -- (escape_rope_tilesets.asm), never in Agatha's room, and it sets
    -- BIT_ESCAPE_WARP so special_warps.asm warps to wLastBlackoutMap
    -- -- the last Pokémon Center town, same as Dig/Teleport (NOT the
    -- spot you entered the dungeon from).
    -- GEN 2 is a different item: see the escapePoint branch below.
    local ESCAPE_ROPE_TILESETS = { FOREST = true, CEMETERY = true,
                                   CAVERN = true, FACILITY = true,
                                   INTERIOR = true }
    -- Gen2 gates on the map header's environment byte instead
    -- (ENVIRONMENT_CAVE / ENVIRONMENT_DUNGEON, scripts/std_scripts.asm)
    local GEN2_ESCAPE_ROPE_ENVIRONMENTS = { [4] = true, [7] = true }
    -- GEN 3 SAYS IT IN THE MAP HEADER, one bit, and nothing read it.
    --
    -- The two tables above are Kanto's tileset names and Johto's environment
    -- bytes.  Hoenn has neither, so the gate below matched nothing on every
    -- one of the region's 518 maps and the ESCAPE ROPE could not be used
    -- anywhere -- in a cave, in Victory Road, in the Aqua Hideout, nowhere.
    -- The cartridge keeps it in the map header's flag byte
    -- (`allowEscaping`, alongside allowRunning and allowCycling, which are
    -- both already read), and it gates Escape Rope and Dig. Teleport uses
    -- its separate outdoor map-type gate.
    local ow = game.overworld
    local gen3 = require("src.core.GameVersion").isGen3()
    local allowed
    local gen4 = ow and ow.map and ow.map.def and ow.map.def.generation == 4
    if gen4 then
      -- CanUseEscapeRope (pokeplatinum item_use_functions.c; pokeheartgold
      -- field_use_item.c ItemCheckUseFunc_EscapeRope): a cave map whose header
      -- allows the rope, no partner, and (HGSS) no Rocket disguise; the warp
      -- is the recorded exit (FieldOverworldState_GetExitLocation)
      local def = ow.map.def
      local mt = tonumber(def.mapType)
      allowed = def.allowEscapeRope == true and (mt == nil or mt == 3)
        and not require("src.world.Gen4Follower").hasPartner(game.save)
        and not game.save.hgssRocketCostume
        and ow.escapePoint and ow:escapePoint() and true or false
    elseif gen3 then
      allowed = ow and ow.map and ow.map.def and ow.map.def.allowEscaping == true
    else
      allowed = ow and (ESCAPE_ROPE_TILESETS[ow.map.def.tileset]
        or GEN2_ESCAPE_ROPE_ENVIRONMENTS[ow.map.def.environment])
    end
    -- Gen 2 does NOT share Gen 1's destination.  .DoDig copies wDigWarpNumber
    -- into wNextWarp, so the rope puts you back out through the entrance you
    -- came in by -- the cave mouth or the door -- not the last Pokemon Center.
    -- .CheckCanDig refuses when no entrance has been recorded, so an unreached
    -- dig warp is a "can't use that here", not a silent teleport somewhere
    -- else.
    local gen2 = require("src.core.GameVersion").generation() == 2
    local escapePoint = (gen2 or gen3 or gen4) and ow and ow.escapePoint and ow:escapePoint()
    if (gen2 or gen3) and allowed and not escapePoint then allowed = false end

    if allowed and ow.map.id ~= "AGATHAS_ROOM" then
      list:close()
      consume(game, id)
      -- ESCAPE, carved on the Kabuto chamber wall, is an instruction.  The
      -- cartridge farcalls SpecialKabutoChamber on exactly this branch, before
      -- queueing the used-the-rope script (engine/events/overworld.asm:809);
      -- the chamber's own scene script plays the wall opening the next time
      -- the map loads.
      require("src.script.RuinsOfAlph").kabutoChamber(game)
      -- LeaveMapAnim spin-up + SFX_TELEPORT_EXIT_1, then a fade -- the shared
      -- departure helper Dig/Teleport also use.  Where it lands is the
      -- generation's business: Gen 1 the last Pokémon Center town door like
      -- Fly (#196), Gen 2 the recorded entrance.
      ow:beginTeleportOut(nil, { escape = escapePoint and true or nil })
    elseif gen4 then
      showMessages(game, { require("src.inventory.Gen4ItemUse").rowanLine(game.data, game.save) })
    else
      showMessages(game, { Strings(
        "OAK: %s!\nThis isn't the\ntime to use that!",
        game.save.player.name) })
    end
    return
  end

  if result == "consumed" then
    consume(game, id)
    if extra and extra.evolveTo then
      list:close()
      local Evolution = require("src.pokemon.Evolution")
      Evolution.evolve(game, target, extra.evolveTo)
      return
    end
    -- RARE CANDY: after the level text, the stat window, any level-up
    -- moves and a level evolution follow (item_effects.asm .useRareCandy
    -- runs PrintStatsBox, LearnMoveFromLevelUp and TryEvolvingMon)
    if extra and extra.leveledTo and target then
      local GameVersion = require("src.core.GameVersion")
      local gen3Candy = GameVersion.get() == "firered" and picker ~= nil
      -- FireRed keeps the item-target party screen underneath the level-up
      -- message and stat window.  Older generations keep their existing flow.
      if gen3Candy then refreshCount(game, list, id) else list:close() end
      showMessages(game, payload, function()
        local function afterStats()
          local Experience = require("src.battle.Experience")
          local def = game.data.pokemon[target.species]
          -- Polished Crystal: the form's own learnset (GetEvosAttacksPointer
          -- goes through the form index); every other cart keeps `def`
          def = require("src.pokemon.Gen2PolishedForms").def(game.data, target, def)
          local moves = Experience.movesLearnedAt(def, extra.leveledTo)
          local i = 0
          local function nextStep()
            i = i + 1
            local moveId = moves[i]
            if not moveId then
              local Evolution = require("src.pokemon.Evolution")
              local evoTo, evo = Evolution.pendingFor(game, target,
                                                     { kind = "levelup" })
              if gen3Candy and picker then picker:close() end
              if evoTo then
                Evolution.evolve(game, target, evoTo, nil, evo and evo.method, evo)
              end
              return
            end
            for _, mv in ipairs(target.moves) do
              if mv.id == moveId then return nextStep() end
            end
            local mdef = game.data.moves[moveId]
            if #target.moves < 4 then
              table.insert(target.moves, { id = moveId, pp = mdef.pp })
              local name = target.nickname or def.name
              showMessages(game, { require("src.ui.Gen5MoveLearnMenu").learnedLine(game, name, mdef.name)
                                   or Strings("%s learned\n%s!", name, mdef.name) },
                           nextStep)
            else
              require("src.ui.Screens").push(game, "MoveLearnMenu",
                                             target, moveId, nextStep)
            end
          end
          nextStep()
        end
        if gen3Candy then
          game.stack:push(Gen3LevelUpStats.new(game, extra.beforeStats,
                                               extra.afterStats, afterStats))
        else
          local StatBox = require("src.battle.BattleState").StatBox
          game.stack:push(StatBox.new(game, target, afterStats, nil, extra.beforeStats))
        end
      end)
      return
    end
    -- refresh counts on whichever screen asked
    refreshCount(game, list, id)
    -- HP medicine: fill the bar in the still-open picker first, then print
    -- and close, the order item_effects.asm .doneHealing runs in
    -- (SFX_HEAL_HP -> UpdateHPBar2 -> RedrawPartyMenu prints the message).
    -- Only a keepOpen picker is still on the stack to animate: every other
    -- item, and every in-battle use, popped it in PartyMenu before onSwitch,
    -- and takes the pop-then-print path below -- which is the path that
    -- spends the battle turn.  #252, #379
    -- ...AND ONLY A PICKER THAT CAN ANIMATE IS ASKED TO.
    --
    -- This screen is whichever party picker the generation opened, and it
    -- took `animateTo` on faith: Hoenn's opens Gen3PartyMenu, which had no
    -- such method, and every out-of-battle potion in the game crashed here.
    -- Gen3PartyMenu has one now -- but the message must print either way, so
    -- a picker that cannot animate falls through to the plain path rather
    -- than taking the game down with it.
    if picker and picker.keepOpen and extra and extra.healedFrom and target
       and type(picker.animateTo) == "function" then
      picker:animateTo(target, extra.healedFrom, function()
        showMessages(game, payload, closePicker)
      end)
      return
    end
    if battle then
      list:close()
      -- HGSS: an X item / Guard Spec. / Dire Hit used in battle lifts the
      -- walking Pokemon's mood +10 (battle_system.c ApplyItemEffectOnMonMood)
      pcall(require("src.pokemon.Gen45Friendship").battleItemMood, battle, target, id)
      showMessages(game, payload, function() battle:itemUsed({}) end)
    else
      showMessages(game, payload, closePicker)
    end
    return
  end

  -- .healingItemNoEffect prints over the still-drawn party menu too, so the
  -- refusal closes the picker the same way (#252)
  showMessages(game, payload, closePicker) -- failed
end

local function pickTargetAndUse(game, battle, id, list)
  -- pick a target from the party
  -- the ETHERs and PP UP open the move menu after picking a mon
  -- (ItemUsePPRestore / ItemUsePPUp); the ELIXERs hit every move
  local def = game.data.items[id]
  local key = ItemEffects.alias(id, def)
  local wantsMove = key == "ETHER" or key == "MAX_ETHER" or key == "PP_UP"
  local opts = {
    pickOnly = true,
    -- r145: UseItem's party line, PARTYMENUACTION_HEALING_ITEM (Gen2PartyText145)
    -- (Adventure Red: a Gold/Silver line its own party screen does not know, and would decline)
    partyText145 = not require("src.core.GameVersion").isAdventureRed() and 1 or nil,
    -- HP medicine animates its bar with the picker still up (#252).  Only
    -- out of battle: the in-battle tail closes the bag list underneath
    -- first, which needs the picker already gone.
    keepOpen = (not battle) and (ItemEffects.healsHP(id)
      or (id == "RARE_CANDY"
          and require("src.core.GameVersion").get() == "firered")
      -- round 137: Polished's Candy Jar loops on the party menu
      or require("src.ui.Gen2CandyJar137").keepOpen(game, id)),
    onSwitch = function(mon, picker)
      if not wantsMove then
        useOn(game, battle, id, mon, list, nil, picker)
        return
      end
      local rows = {}
      for mi, mv in ipairs(mon.moves) do
        local mdef = game.data.moves[mv.id]
        table.insert(rows, {
          value = mi,
          label = mdef and mdef.name or mv.id,
          right = ("%d"):format(mv.pp),
        })
      end
      -- WHICH MOVE, ON WHICHEVER CARTRIDGE IS LOADED.
      --
      -- ListMenu paints the Game Boy's 160x144 white page, so an ETHER used
      -- in Hoenn or Kanto opened a Gen 1 screen mid-way through a Gen 3 item
      -- flow -- the same leak the PC's item storage had.  There is no ripped
      -- move-picker window to reuse here, but `Menu` is bordered with the
      -- CARTRIDGE'S own nine-slice (Font.drawBox reads the extracted
      -- sWindowFrames), so on Gen 3 it is that frame and that font rather
      -- than the Game Boy's page.  PP rides in the label, which is where a
      -- one-column window has to put it.
      local okV, V = pcall(require, "src.core.GameVersion")
      if okV and V.isGen3() then
        local items = {}
        for _, row in ipairs(rows) do
          items[#items + 1] = {
            label = ("%s  %s"):format(row.label, row.right),
            onSelect = function()
              useOn(game, battle, id, mon, list, row.value)
            end,
          }
        end
        local picker = require("src.ui.Menu").new(game, items,
                                                  { tx = 0, ty = 0, tw = 16 })
        function picker:uiSize() return 240, 160 end
        game.stack:push(picker)
        return
      end
      game.stack:push(ListMenu.new(game, "Which move?", rows, {
        onChoose = function(row, l)
          l:close()
          useOn(game, battle, id, mon, list, row.value)
        end,
      }))
    end,
  }
  -- TM/HM: open the party menu in Gen 1's TM/HM display mode so each mon
  -- shows ABLE / NOT ABLE from its learnset and the prompt reads "Use TM on
  -- which POKeMON?" (engine/items/item_effects.asm ItemUseTMHM ->
  -- party_menu.asm TM/HM type). Stones and other pickOnly items keep the
  -- plain HP layout (Gen 1 shows no ABLE/NOT ABLE for them), so gate
  -- strictly on def.machine. #210
  if def and def.machine then
    opts.tmhm = { move = def.machine.move, kind = def.machine.kind }
  end
  -- PLATINUM'S BATTLE PARTY LIST picks the target on the bottom screen when
  -- the battle says it is the party screen there (BattleState:
  -- gen4ItemTargetScreen); it asks for the move itself (its RESTORE WHICH
  -- MOVE? page) and hands it to `onMove`.
  local screenId = "PartyMenu"
  if battle and type(battle.gen4ItemTargetScreen) == "function" and not opts.tmhm then
    local okS, sid = pcall(battle.gen4ItemTargetScreen, battle)
    if okS and sid then
      screenId = sid
      opts.mode, opts.itemId = "useItem", id
      if wantsMove then
        opts.onMove = function(mon, mi) useOn(game, battle, id, mon, list, mi) end
      end
    end
  end
  require("src.ui.Screens").push(game, screenId, opts)
end

-- TEXT_BANK_BAG, line 8 of generated/text_banks.txt (zero-based 7), and the
-- three machine lines in it.  Named rather than written into the lookup, so
-- the numbers are readable and appear once.
local BAG_TEXT_BANK = 7
local BAG_TEXT_BOOTED_TM = 58
local BAG_TEXT_BOOTED_HM = 59
local BAG_TEXT_CONTAINED = 60

local function useItem(game, battle, id, list)
  -- HGSS: the Escape Rope / Water Stone at a Ruins of Alph chamber wall
  -- (src/world/HgssAlphChambers.lua) runs the chamber's script instead
  if not battle and game.data and game.data.isGen4Cache
     and require("src.world.HgssAlphChambers").bagItem(game, id, list, battle) then
    return
  end
  -- BLACK / WHITE in battle: balls, medicine, battle items, Poke Dolls by
  -- the item's own battle pocket (src/battle/Gen5BagUse.lua)
  if battle and require("src.battle.Gen5BagUse").handles(game, battle) then
    return require("src.battle.Gen5BagUse").use(game, battle, id, list, showMessages)
  end
  local def = game.data.items[id]
  -- ItemUseTMHM checks wIsInBattle before BootedUpTMText
  if battle and def and def.machine then
    local _, payload = ItemEffects.use(game.data, game.save, id, nil, battle)
    showMessages(game, payload)
    return
  end
  if ItemEffects.needsTarget(id, def) and not ItemEffects.isBall(id) then
    -- TMs/HMs boot up and announce their move before the target picker
    -- (ItemUseTMHM: BootedUpTMText / BootedUpHMText + TeachMachineMoveText)
    if def and def.machine then
      local moveDef = game.data.moves[def.machine.move]
      local moveName = moveDef and moveDef.name or def.machine.move
      -- HOENN SAYS IT DIFFERENTLY, and asks.  Emerald's machine flow is
      -- "Booted up a TM." / "It contained {MOVE}." and then a question --
      -- "Teach {MOVE} to a POKeMON?" -- which the party picker only follows
      -- on a yes.  Both lines and the question are the cartridge's own
      -- (constants.gen3ItemText), so this is Hoenn's wording rather than
      -- Johto's with the exclamation marks filed off.
      -- SINNOH SAYS IT TOO, out of its own bank.
      --
      -- `TEXT_BANK_BAG` is bank 7, and the three lines are 58 "Booted up a
      -- TM.", 59 "Booted up an HM." and 60 "It contained {MOVE}. / Teach
      -- {MOVE} to a Pokemon?" -- which is the same shape Hoenn has, down to
      -- the question, and NOT the shape below it: Gen 1's wording ends in
      -- exclamation marks and never asks, so a Platinum player was reading
      -- Kanto's lines and being sent straight to the party with no question.
      --
      -- Entry 60 carries both halves and the wait-and-scroll between them --
      -- "It contained CUT." waits for the button, then "Teach CUT to a
      -- Pokemon?" scrolls up into the same box -- so it is handed to the box
      -- whole and pages exactly as the cartridge does.
      --
      -- THE MOVE NAME GOES IN A BUFFER, NOT A GSUB.  Both halves of entry 60
      -- say `{STRVAR_1 6 0 0}`, which is string slot 0, and
      -- `TMHMUseTask` fills it on the row before it formats the line:
      -- `StringTemplate_SetMoveName(controller->strTemplate, 0, move)`.  One
      -- buffer, two tokens, and the same expansion every other Gen 4 line
      -- gets -- which is why `resolve` is handed the game.
      local cart = (game.data.constants or {}).gen3ItemText
      if require("src.core.GameVersion").isGen4() then
        local Gen4Text = require("src.import.Gen4Text")
        Gen4Text.buffer(game, moveName)
        -- HGSS: bank 10, one later (src/ui/Gen4PartyText.lua)
        local PT = require("src.ui.Gen4PartyText")
        local function bag(i)
          local b, n = PT.bagIndex(game.data, i)
          if b ~= BAG_TEXT_BANK then i = n end
          return Gen4Text.resolve(game.data, b or BAG_TEXT_BANK, i, game)
        end
        local contained = bag(BAG_TEXT_CONTAINED)
        if contained then
          cart = {
            contained = contained,
            bootedTM = bag(BAG_TEXT_BOOTED_TM),
            bootedHM = bag(BAG_TEXT_BOOTED_HM),
          }
        end
      end
      if cart and type(cart.contained) == "string" then
        local asks = cart.contained:gsub("{VAR1}", moveName)
                                   :gsub("{STR_VAR1}", moveName)
        local booted = (def.machine.kind == "HM" and cart.bootedHM)
                       or cart.bootedTM
        local TextBox2 = require("src.render.TextBox")
        local function ask()
          -- `choice` IS THE CALLBACK, not a flag that turns one on.  Handed
          -- a boolean, TextBox reaches the yes/no answer and calls `true`,
          -- which is where "Teach {MOVE} to a POKeMON?" died.
          game.stack:push(TextBox2.new(game, asks, nil, {
            choice = function(yes)
              if yes then pickTargetAndUse(game, battle, id, list) end
            end,
          }))
        end
        if booted then showMessages(game, { booted }, ask) else ask() end
        return
      end
      local booted = def.machine.kind == "HM"
        and "Booted up an HM!" or Strings("Booted up a TM!")
      showMessages(game, { booted, Strings("It contained\n%s!", moveName) },
        function() pickTargetAndUse(game, battle, id, list) end)
      return
    end
    pickTargetAndUse(game, battle, id, list)
  else
    useOn(game, battle, id, nil, list)
  end
end

-- PUBLISHED, so the Gen 3 bag can use an item without carrying a second
-- copy of what using one MEANS.  Emerald's bag is a different SCREEN --
-- five pockets, a description panel, its own art -- but a POTION does the
-- same thing in Hoenn as in Johto, and the two screens disagreeing about
-- that is the bug this seam exists to prevent.
--
-- WHAT A SCREEN HAS TO ANSWER: close(), and -- if it wants its own row for
-- the item to show the new count -- either an `items` row array or
-- rebuild().  A screen that answers neither still works; its list simply
-- keeps the count it was drawn with until it is rebuilt.
BagMenu.useItem = useItem

-- GSC's GiveItem: pick a party mon, then hand it the item.  A mon that is
-- already holding something is offered the swap (TryGiveItemToMon).
-- TryGiveItemToMon: hand `id` to `mon`, offering the swap when it is already
-- holding something.  Key items and mail stay in the pack.
local function handOver(game, mon, id, onChanged, opts)
  local def = game.data.items[id]
  local name = (def and def.name) or id
  local monName = mon.nickname
    or (game.data.pokemon[mon.species] or {}).name or "?"
  if require("src.pokemon.Party").isEgg(mon) then
    showMessages(game, { Strings("An EGG can't hold\nan item.") })
    return
  end
  if def and def.keyItem then
    showMessages(game, { Strings("%s can't be\nheld.", name) })
    return
  end
  -- HGSS MAIL (src/ui/HgssMailParty.lua): a Mail is written before it is
  -- held, and a mon holding one takes nothing else
  if require("src.ui.HgssMailParty").handOver(game, mon, id, onChanged) then return end
  local held = mon.item
  local function hand()
    local changed
    if opts and opts.giveHeld then
      changed = opts.giveHeld(mon, id)
    else
      require("src.inventory.Bag").giveHeld(game.save, mon, id, game.data)
      changed = true
    end
    if changed == false then
      showMessages(game, { Strings("No room left to\nstore items.") })
      return false
    end
    if onChanged then onChanged() end
    return true
  end
  if not held then
    if hand() then
      -- HGSS: msg_0300 107 (src/ui/Gen4PartyText.lua)
      showMessages(game, { require("src.ui.Gen4PartyText").say(game, 107,
        Strings("%s is now holding\n%s.", monName, name), monName, name) })
    end
    return
  end
  local heldName = (game.data.items[held] or {}).name or held
  local ChoiceBox = require("src.ui.ChoiceBox")
  -- HGSS: msg_0300 79 (both sentences in one line) and 85
  local PartyTextH = require("src.ui.Gen4PartyText")
  local hgAsk = PartyTextH.say(game, 79, nil, monName, heldName)
  showMessages(game, hgAsk and { hgAsk } or {
    Strings("%s is already\nholding %s.", monName, heldName),
    Strings("Switch items?"),
  }, function()
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then return end
      if hand() then
        showMessages(game, { PartyTextH.say(game, 85, Strings("Took %s and\nmade it hold %s.",
          heldName, name), monName, heldName, name) })
      end
    end))
  end)
end

-- PUBLISHED for the party screen's own GIVE, which asks the question the
-- other way round: Emerald's party menu picks the POKeMON first and then
-- opens the bag, and what happens when the pick lands is the same thing.
BagMenu.handOver = handOver

-- GSC's GiveItem (pack.asm): pick a party mon, then hand it the item.
local function giveItem(game, id, onChanged)
  require("src.ui.Screens").push(game, "PartyMenu", {
    pickOnly = true,
    -- r145: GiveItem's party line, PARTYMENUACTION_GIVE_ITEM (Gen2PartyText145)
    -- (Adventure Red: a Gold/Silver line its own party screen does not know, and would decline)
    partyText145 = not require("src.core.GameVersion").isAdventureRed() and 8 or nil,
    onSwitch = function(mon) handOver(game, mon, id, onChanged) end,
  })
end

-- PUBLISHED for the same reason useItem is: Emerald's bag asks GIVE from its
-- own context menu, and handing an item to a party member means the same
-- thing in Hoenn as in Johto.
BagMenu.giveItem = giveItem

-- swap the two marked rows inside save.bagOrder by their item ids
local function swapRows(game, list)
  local a = list.items[list.swapIndex] and list.items[list.swapIndex].value
  local b = list.items[list.index] and list.items[list.index].value
  list.swapIndex = nil
  if not (a and b) or a == b then return end
  local order = Bag.order(game.save)
  local ia, ib
  for i, id in ipairs(order) do
    if id == a then ia = i end
    if id == b then ib = i end
  end
  if ia and ib then order[ia], order[ib] = order[ib], order[ia] end
end

-- _CGB_PackPals.PackPals (2:$596F): six palettes, then an attrmap that puts
-- 1 over the left half of the header row, 2 over the right half, 3 down the
-- cursor column, 4 on the pocket-name box and 5 on the pack picture.
local PACK_PALS = {
  { { 255, 255, 255 }, { 123, 123, 255 }, { 0, 0, 255 }, { 0, 0, 0 } },
  { { 255, 255, 255 }, { 123, 123, 255 }, { 0, 0, 255 }, { 0, 0, 0 } },
  { { 255, 90, 255 }, { 123, 123, 255 }, { 0, 0, 255 }, { 0, 0, 0 } },
  { { 255, 255, 255 }, { 123, 123, 255 }, { 0, 0, 255 }, { 255, 0, 0 } },
  { { 255, 255, 255 }, { 123, 123, 255 }, { 255, 0, 0 }, { 0, 0, 0 } },
  { { 255, 255, 255 }, { 58, 156, 58 }, { 58, 156, 58 }, { 0, 0, 0 } },
}

local function packPalettes()
  local P = require("src.render.PaletteFX")
  return {
    P.whole(PACK_PALS[1]),
    P.zone(PACK_PALS[2], 0, 0, 9, 0),
    P.zone(PACK_PALS[3], 10, 0, 19, 0),
    P.zone(PACK_PALS[4], 7, 2, 7, 10),
    P.zone(PACK_PALS[5], 0, 7, 4, 9),
    P.zone(PACK_PALS[6], 0, 3, 4, 5),
  }
end

function BagMenu.new(game, opts)
  opts = opts or {}
  local battle = opts.battle
  local list
  -- Gen2 pages the pack; Gen1's bag is one flat list (pocket = nil)
  local gen2 = require("src.core.GameVersion").isGen2()
  -- r152: Polished's six pockets in its own order (src/ui/Gen2PackScreen152.lua)
  local POCKETS = gen2 and select(2, pcall(require("src.ui.Gen2PackScreen152").pocketList, game)) or nil
  if type(POCKETS) ~= "table" then POCKETS = BagMenu.POCKETS end
  local pocketIndex = gen2 and (opts.pocketIndex or 1) or nil
  local function pocketKey()
    return pocketIndex and POCKETS[pocketIndex].key or nil
  end
  local function refresh(l)
    l.items = buildItems(game, pocketKey())
    l.index = math.min(l.index, math.max(1, #l.items))
    l.scroll = 0
  end
  list = ListMenu.new(game, pocketIndex and POCKETS[pocketIndex].title or "ITEMS",
    buildItems(game, pocketKey()), {
    kind = "bag",
    pocketIndex = pocketIndex and (pocketIndex - 1) or 0,
    onPocketSwitch = pocketIndex and function(l, delta)
      pcall(require("src.ui.Gen2PackScreen152").onSwitch, l, pocketIndex - 1)
      pocketIndex = ((pocketIndex - 1 + delta) % #POCKETS) + 1
      l.pocketIndex = pocketIndex - 1
      l.title = POCKETS[pocketIndex].title
      l.swapIndex = nil
      l.index = 1
      refresh(l)
      require("src.core.Sound").play(game.data, "Press_AB")
    end or nil,
    -- WHAT THE BOTTOM BOX SAYS.
    --
    -- Gen 1's bag has no description box; the money line is what it shows
    -- there.  Gen 2's PACK does, and it is the item's own description,
    -- repainted on every cursor move (UpdateItemDescription) -- so a money
    -- string here was not just the wrong content, it was the wrong KIND of
    -- content, and it never changed as the player scrolled.
    --
    -- A function of the highlighted row rather than a value, because what it
    -- says depends on where the cursor is (see ListMenu's footer resolve).
    --
    -- Falls back to the money line when the description is missing.  That is
    -- not defensive padding: `ItemDescriptions` was not extracted at all
    -- until now, so every cache imported before this carries none and would
    -- otherwise show an empty box on every row.  Re-importing fills them in.
    footer = gen2 and function(_, row)
      if row and row.cancel152 then return nil end -- UpdateItemDescription: CANCEL clears the box
      local def = row and row.value and game.data.items[row.value]
      local text = def and def.description
      -- GEN 2 (round 151): a machine shows its move's description
      -- (TMHM_ShowTMMoveDescription; src/ui/Gen2Pack151.lua)
      do
        local okM, mt = pcall(require("src.ui.Gen2Pack151").machineDesc, game, def)
        if okM and mt then text = mt end
      end
      if type(text) == "string" and text ~= "" then return text end
      return moneyLine(game)
    end or moneyLine(game),
    -- B returns to the start menu when the bag was opened from it
    onCancel = opts.onCancel,
    -- SELECT reorders items like the original bag (swap_items.asm).  A
    -- pocket page is a filtered view of Bag.order, so the swap is done by
    -- item id rather than by row number.
    onSelectKey = function(item, l)
      if not item or item.cancel152 then return end
      if not l.swapIndex then
        l.swapIndex = l.index
        return
      end
      swapRows(game, l)
      require("src.core.Sound").play(game.data, "Swap")
      refresh(l)
    end,
    onChoose = function(item)
      -- r152: CANCEL closes the pack like B
      if item and item.cancel152 and not list.swapIndex then
        game.stack:pop()
        if opts.onCancel then opts.onCancel() end
        return
      end
      local id = item.value
      local def = game.data.items[id]
      if list.swapIndex then -- A also completes a pending swap
        swapRows(game, list)
        require("src.core.Sound").play(game.data, "Swap")
        refresh(list)
        return
      end
      -- r127: a script's item pick (Polished's Special_ChooseItem -- the
      -- maniacs): A hands the item back instead of opening USE / TOSS
      if opts.pick and opts.onPick then list:close() opts.onPick(id) return end
      if opts.giveTo then
        -- opened from MonMenu's ITEM -> GIVE: the pick hands straight over
        list:close()
        handOver(game, opts.giveTo, id, nil)
        return
      end
      if battle then -- no tossing mid-battle
        useItem(game, battle, id, list)
        return
      end
      -- USE / TOSS submenu (the original's item options).
      -- data/text_boxes.asm USE_TOSS_MENU_TEMPLATE: box (13,10)-(19,14),
      -- text at (15,11); start_sub_menus.asm then sets wTopMenuItemY/X to
      -- 11/14 for the cursor.  Menu's own geometry reproduces all of that
      -- from the box alone, so this needs opts rather than a change to the
      -- shared Menu.  The old 12/10/8/6 box was a column too wide and a row
      -- too tall, which left the labels stranded near its top edge (#284).
      --
      -- Gen 2 has held items, so pack.asm's .ItemBallsKey_LoadSubmenu picks
      -- one of six headers instead: USE only when the item does something,
      -- GIVE and TOSS only when it is not a key item, always QUIT.  Its box
      -- is on the LEFT (menu_coords 0, y, SCREEN_WIDTH - 14, TEXTBOX_Y - 1)
      -- and grows upward from the text box.
      local Menu = require("src.ui.Menu")
      -- HOENN HIDES IT TOO.  Emerald's bag leaves TOSS off the list for
      -- anything gItems[].importance calls important, exactly as Gen 2 does
      -- for a key item -- and the refusal inside onSelect below was already
      -- generation-agnostic, so the only thing wrong was that Gen 3 still
      -- OFFERED the option and then refused it.  Gen 1's bag really does
      -- offer TOSS on everything, so it keeps the old behaviour.
      local keyish = (not def) or def.keyItem
                     or ItemEffects.alias(id, def):find("^HM_") ~= nil
      local hidesToss = gen2 or require("src.core.GameVersion").isGen3()
      local tossable = not (hidesToss and keyish)
      local options = {
        { label = Strings("USE"), onSelect = function()
            useItem(game, battle, id, list)
          end },
      }
      if gen2 and tossable then
        options[#options + 1] = { label = Strings("GIVE"),
          onSelect = function()
            giveItem(game, id, function() refresh(list) end)
          end }
      end
      if tossable then
        options[#options + 1] = { label = Strings("TOSS"), onSelect = function()
            -- KeyItemFlags + HMs decide tossability (not price:
            -- MOON STONE is price 0 but tossable)
            if not def or def.keyItem
               or ItemEffects.alias(id, def):find("^HM_") then
              showMessages(game, { Strings("That's too impor-\ntant to toss!") })
              return
            end
            local QuantityBox = require("src.ui.QuantityBox")
            -- round 139: GSC's TossMenu prints AskThrowAwayText in the
            -- description box while the quantity is asked
            local tossFooter139 = list.footer
            local okT139, ask139 = pcall(require("src.ui.Gen2Qty138").gscText, game, "AskThrowAwayText")
            if okT139 and ask139 then list.footer = ask139 end
            game.stack:push(QuantityBox.new(game, {
              max = game.save.inventory[id] or 1,
              onDone = function(qty)
                list.footer = tossFooter139
                if not qty then return end
                -- r128: Gen 2's own toss lines over the YES/NO (src/ui/Gen2RomLines128.lua)
                local R128 = require("src.ui.Gen2RomLines128")
                local itemName = def and def.name or id
                R128.choice(game, R128.tossAsk(game, itemName, qty), function(yes)
                  if not yes then return end
                  Bag.remove(game.save, id, qty)
                  refresh(list)
                  showMessages(game, { R128.threwAway(game, itemName, qty)
                    or Strings("Threw away\n%s.", itemName) })
                end)
              end,
            }))
          end }
      end
      -- SEL: the property byte's CANT_SELECT bit is what Pack's
      -- .selectable branches read, so the six key items GSC lets you put on
      -- the SELECT button (BICYCLE, ITEMFINDER, the three rods) offer it and
      -- nothing else does.
      local PCReg = gen2 and def and def.registerable and require("src.ui.Gen2PolishedRegister")
      if PCReg and PCReg.active(game) then
        -- Polished Crystal: four slots, SEL toggles (Gen2PolishedRegister)
        options[#options + 1] = { label = Strings("SEL"), onSelect = function()
            local r = PCReg.toggle(game, id)
            require("src.core.Sound").play(game.data, "Press_AB")
            showMessages(game, { (r == "registered" and Strings("Registered the\n%s.", def.name or id))
              or (r == "unregistered" and Strings("Unregistered the\n%s.", def.name or id))
              or Strings("There's no empty\nslot.") })
          end }
      elseif gen2 and def and def.registerable then
        options[#options + 1] = { label = Strings("SEL"), onSelect = function()
            game.save.registeredItem = id
            require("src.core.Sound").play(game.data, "Press_AB")
            showMessages(game, { Strings("Registered the\n%s.",
              def.name or id) })
          end }
      end
      if gen2 then
        options[#options + 1] = { label = Strings("QUIT"), onSelect = function() end }
      end
      local th = #options * 2 + 1
      game.stack:push(Menu.new(game, options, gen2
        and { tx = 0, ty = 12 - th, tw = 7, th = th }
        or { tx = 13, ty = 10, tw = 7, th = th }))
    end,
  })
  if gen2 then
    -- r152: the cartridge's own attribute map (src/ui/Gen2PackScreen152.lua)
    list.sgbPalettes = function(l)
      local okZ, z = pcall(require("src.ui.Gen2PackScreen152").zones, l or list)
      return okZ and z or packPalettes()
    end
  end
  return list
end

BagMenu.POCKETS = POCKETS
BagMenu.pocketOf = pocketOf

-- WHETHER AN ITEM MAY LIVE ON THE SELECT BUTTON, which the two cartridges
-- decide differently -- and the difference is why Hoenn's registration did
-- nothing.
--
-- GSC asks the ITEM: the property byte's CANT_SELECT bit names the six key
-- items you may put there (see the SEL row above), and the Gen 2 extractor
-- carries it as `registerable`.
--
-- EMERALD ASKS THE POCKET.  Its bag offers USE / REGISTER / CANCEL for the
-- whole KEY ITEMS pocket and per-item nothing, which is why Gen3BagMenu
-- already offers REGISTER off the pocket's own action list
-- (RomExtractorGen3:itemMenuActions) rather than off a flag.  No Hoenn item
-- carries `registerable` at all -- so asking for one here answered no for
-- every one of them, and the answer was not merely "nothing happened": the
-- line below CLEARS the registration on a no, so a Gen 3 save that reached
-- this would have quietly forgotten the item it had just registered.
function BagMenu.canRegister(game, id)
  local data = game and game.data
  local def = data and data.items and data.items[id]
  if not def then return false end
  local GameVersion = require("src.core.GameVersion")
  if GameVersion.isGen3() then
    -- ASKED OF HOENN'S OWN BAG, not answered here: its pocket names are the
    -- cartridge's and it folds them onto the engine's before it looks the
    -- action list up, and a second fold written out here is a second fold to
    -- keep in step.
    local ok, yes = pcall(function()
      return require("src.ui.Gen3BagMenu").canRegister(game, id)
    end)
    return (ok and yes) and true or false
  end
  -- GEN 4: the item record's own canRegister bit (Gen4Items, the packed
  -- ITEM_PARAM_CAN_REGISTER), which is what Gen4BagMenu offers REGISTER by
  if data.isGen4Cache and def.canRegister ~= nil then return def.canRegister and true or false end
  return def.registerable and true or false
end

-- The SELECT button's registered item (home/menu.asm CheckRegisteredItem):
-- the pack never opens, so the use flow runs against a stub list.  A
-- registration the player no longer holds is dropped and nothing happens,
-- which is .CheckRegisteredNo.
function BagMenu.useRegistered(game)
  -- Polished Crystal's four SELECT slots (src/ui/Gen2PolishedRegister.lua)
  local PCReg = require("src.ui.Gen2PolishedRegister")
  if PCReg.active(game) then
    return PCReg.useSelect(game, function(pick)
      useItem(game, nil, pick, { close = function() end, items = {}, index = 1 })
    end)
  end
  local id = game.save.registeredItem
  if not id then return false end
  if not BagMenu.canRegister(game, id) or not game.save.inventory[id] then
    -- SAID OUT LOUD, because the two ways this refuses look identical from
    -- the outside and both look like the button doing nothing: an item the
    -- player no longer carries, and an item this cartridge will not put on
    -- SELECT at all.  Three reports in a row on this button were each one
    -- log line away from being one.
    require("src.core.Logger").warn(
      "registered item %s dropped: carried=%s, may sit on SELECT=%s",
      tostring(id), tostring(game.save.inventory[id] ~= nil),
      tostring(BagMenu.canRegister(game, id)))
    game.save.registeredItem = nil
    return false
  end
  if require("src.ui.ArKeyItems").use(game, id) then return true end
  useItem(game, nil, id, { close = function() end, items = {}, index = 1 })
  return true
end

return BagMenu
