-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S FIELD ROUTINES, ROUND TWO (the runtime half).
--
-- Installed into Gen2HackParity's ASM / SPECIALS / dynamic tables (the VM
-- merges those; labels the base game already lowers keep their rows).  The
-- tables come from data.field.polished.field109, read off the player's ROM by
-- src/import/Gen2PolishedField.lua.  Nothing here holds cartridge data.
--
-- Gotcha kept from Gen2HackParity: a command's numeric return value is read
-- by ScriptRunner as a row to jump to, so every command returns nothing.

local Commands = require("src.script.Commands")
local Strings = require("src.core.Strings")
-- the base handlers this file wraps must already be on the table
require("src.script.Gen2Commands")

local M = {}

-- replaced by install(); answers "not eaten" until the VM has loaded
function M.overworldInput() return false end

local function f109(H, ctx, key)
  local p = H.polished(ctx, "field109")
  return p and p[key] or nil
end

local function isPolished()
  return require("src.core.GameVersion").get() == "polishedcrystal"
end

local function mapDef(ctx, id)
  local data = ctx.game and ctx.game.data
  return data and data.maps and data.maps[id] or nil
end

function M.install(H)
  local setVar, rand = H.setVar, H.rand

  -- callasm targets the import resolved (dotted labels arrive as BB:AAAA)
  H.dynamic[#H.dynamic + 1] = function(f, target)
    local p = f.polished and f.polished.field109
    return p and p.asmRows and p.asmRows[target] or nil
  end

  -- -------------------------------------------------------------------------
  -- CUT AND ROCK SMASH.  Polished's trees are objects whose std is
  -- AskCutTreeScript: `callasm HasCutAvailable` (CheckPartyMove CUT, then the
  -- HIVEBADGE engine flag: 0 = can, 1 = cannot -- g2_party_move's polarity),
  -- PrepareOverworldMove (= jp GetPartyNickname), `disappear LAST_TALKED`
  -- and CutDownTree, which only repaints.  AutoRockSmashScript ends in
  -- RockItemEncounter: one Random byte walked down RockItems' chances.
  -- -------------------------------------------------------------------------
  -- the move a check really looks for (HasRockSmash: BRICK_BREAK on 3.x)
  local basePartyMove = Commands.g2_party_move
  Commands.g2_party_move = function(ctx, moveId, ...)
    local alias = isPolished() and f109(H, ctx, "fieldMoves")
    local n = alias and alias[moveId]
    local order = n and ctx.game and ctx.game.data.constants and ctx.game.data.constants.moveOrder
    if order and order[n] then moveId = order[n] end
    return basePartyMove(ctx, moveId, ...)
  end
  H.ASM.HasCutAvailable = { "g2_party_move", "CUT" }
  H.ASM.PrepareOverworldMove = { "g2_party_nickname" }
  H.ASM.CutDownTree = { "g2_nop" }
  H.ASM.RefreshScreenFast = { "g2_nop" }
  H.ASM.RockItemEncounter = { "g2_pc_rock_item" }

  function Commands.g2_pc_rock_item(ctx)
    local rows = f109(H, ctx, "rockItems")
    if not rows then return setVar(ctx, 0) end
    local a = rand(256)
    for _, r in ipairs(rows) do
      a = a - r[1]
      if a < 0 then return setVar(ctx, r[2] or 0) end
    end
    setVar(ctx, 0)
  end

  -- `verbosegiveitem ITEM_FROM_MEM, n` (Gen2ScriptVM): the item the script
  -- variable holds
  function Commands.g2_verbose_give_item_from_var(ctx, qty)
    local n = math.floor(tonumber(ctx.g2Var) or 0) % 256
    if n == 0 then return end
    Commands.give_item(ctx, string.format("ITEM_%03d", n), math.max(1, tonumber(qty) or 1))
  end

  -- -------------------------------------------------------------------------
  -- PRESENTATION ONLY: palette fades / refreshes the port's renderer does by
  -- itself, the Galarian birds' flash (its battle follows as a plain
  -- `loadwildmon`), the Park Ball icon, GenericFinishBridge (a forced
  -- movement-permission refresh).
  -- -------------------------------------------------------------------------
  for _, name in ipairs({
    "DisableDynPalUpdates", "SetBlackObjectPals", "FadeInPalettes",
    "FadeInPalettes_EnableDynNoApply", "ClearSavedObjPals", "DelayFrame",
    "_UpdateSprites", "EnableDynPalUpdatesNoApply", "LoadBlindingFlashPalette",
    "GalarianArticunoEvent", "GalarianMoltresEvent", "GalarianZapdosEvent",
    "ShowParkBallIcon", "GenericFinishBridge",
  }) do
    H.ASM[name] = H.ASM[name] or { "g2_nop" }
  end
  H.ASM.Diploma = H.ASM.Diploma or { "g2_diploma" }
  -- PRISM'S LEAGUE ENDINGS: Lance's script ends in RunHallOfFameFromScript
  -- (the induction, the same one `halloffame` runs) and the Mystery Zone's
  -- Red in RunCreditsFromScript (the credits on their own)
  H.ASM.RunHallOfFameFromScript = H.ASM.RunHallOfFameFromScript or { "record_hall_of_fame" }
  H.ASM.RunCreditsFromScript = H.ASM.RunCreditsFromScript or { "push_screen", "Credits" }
  -- Prism's field-move scripts: GetPartyNick is GetNick of wCurPartyMon into
  -- the name buffers -- the mon the move check just found; the battle-font
  -- load and HandleNPCStep (one object step) are presentation
  H.ASM.GetPartyNick = H.ASM.GetPartyNick or { "g2_party_nickname" }
  H.ASM._LoadFontsBattleExtra = H.ASM._LoadFontsBattleExtra or { "g2_nop" }
  H.ASM.HandleNPCStep = H.ASM.HandleNPCStep or { "g2_nop" }

  -- -------------------------------------------------------------------------
  -- RegionCheck: the landmark of this map, or of the outdoor map it sits in
  -- when it has none (GetCurrentLandmark's backup-map fallback).
  -- -------------------------------------------------------------------------
  local function regionOf(ctx)
    local r = f109(H, ctx, "region")
    local ow = ctx.overworld
    if not (r and ow and ow.map) then return 0 end
    local lm = tonumber(ow.map.def and ow.map.def.landmark) or 0
    if lm == 0 then
      local last = ow.lastOutdoor or (ctx.save and ctx.save.lastOutdoor)
      local def = last and mapDef(ctx, last.id)
      lm = tonumber(def and def.landmark) or 0
    end
    if lm >= r.orange then return 2 end
    if lm >= r.kanto then return 1 end
    return 0
  end
  M.regionOf = regionOf

  function Commands.g2_pc_region_kanto(ctx)
    setVar(ctx, regionOf(ctx) == 1 and 1 or 0)
  end

  -- IsKantoRadioOffAir: in Kanto and the EngineFlags entry the import names
  -- (wStatusFlags bit 3 on this build) still clear
  function Commands.g2_pc_kanto_radio_off(ctx)
    local r = f109(H, ctx, "kantoRadio")
    if regionOf(ctx) ~= 1 or not r then return setVar(ctx, 0) end
    local Flags = require("src.script.Flags")
    local name = require("src.script.Gen2Flags").scriptFlag(r.engineFlag)
    setVar(ctx, (name and Flags.get(ctx.save, name)) and 0 or 1)
  end
  H.ASM.IsKantoRadioOffAir = { "g2_pc_kanto_radio_off" }

  -- CheckPartyForMail: 1 when any party mon holds mail (the trade desk
  -- refuses then)
  function Commands.g2_pc_party_has_mail(ctx)
    local items = ctx.game and ctx.game.data.items or {}
    for _, mon in ipairs(ctx.save and ctx.save.party or {}) do
      local def = mon.item and items[mon.item]
      local key = def and tostring(def.key or "") or ""
      if key:find("MAIL", 1, true) then return setVar(ctx, 1) end
    end
    setVar(ctx, 0)
  end
  H.ASM.CheckPartyForMail = { "g2_pc_party_has_mail" }

  -- -------------------------------------------------------------------------
  -- THE RUGGED ROAD BRIDGE.  RuggedRoadNorth's callback asks where the
  -- player came from -- wPrevWarp / wPrevMapGroup / wPrevMapNumber, the warp
  -- last taken -- and sets the south bridge's scene and wWalkingOnBridge to
  -- match.  The port's record of that warp is backupWarp (the cell the
  -- player left from), so the warp number is the one at that cell.
  -- -------------------------------------------------------------------------
  local function prevWarp(ctx)
    local ow = ctx.overworld
    local b = (ow and ow.backupWarp) or (ctx.save and ctx.save.backupWarp)
    local def = b and mapDef(ctx, b.id)
    if not def then return nil end
    local warp
    for i, w in ipairs(def.warps or {}) do
      if w.x == b.x and w.y == b.y then warp = i break end
    end
    return warp, tonumber(def.group), tonumber(def.number)
  end

  local function sceneMapFor(ctx, address)
    local vars = ctx.game.data.field and ctx.game.data.field.mapSceneVars or {}
    local best
    for id, at in pairs(vars) do
      if at == address and (best == nil or id < best) then best = id end
    end
    return best
  end

  function Commands.g2_pc_prev_warp_scene(ctx, key)
    local all = f109(H, ctx, "prevWarp")
    local p = all and all[key]
    if not p then return end
    local warp, group, number = prevWarp(ctx)
    if not warp then return end
    local value
    for _, c in ipairs(p.cases) do
      if c.warp == warp and c.group == group and c.number == number then value = c.value break end
    end
    if value == nil then return end
    for _, at in ipairs(p.stores) do
      if at == p.onBridge then
        if ctx.save then ctx.save.g2WalkingOnBridge = value end
      else
        local id = sceneMapFor(ctx, at)
        if id then Commands.g2_set_scene(ctx, id, value) end
      end
    end
  end

  -- -------------------------------------------------------------------------
  -- SNOWTOP MOUNTAIN'S OUTLOOK.  The start script hides the player, puts
  -- object 1 in their place wearing their sprite (PreparePlayerSubstitute,
  -- which also saves wXCoord) and sets wPanningAroundTinyMap; the invisible
  -- player is the camera.  CheckMenuOW then answers B -- and only B, START
  -- and SELECT do nothing -- by calling the stop script, which walks the
  -- camera back (CompareYCoord / CompareXCoord) and restores everything.
  -- -------------------------------------------------------------------------
  local function panFlag(ctx)
    local pan = f109(H, ctx, "panning")
    if not pan then return nil end
    return pan, H.wram(ctx)
  end

  function Commands.g2_pc_pan_start(ctx)
    local ow = ctx.overworld
    local pan, mem = panFlag(ctx)
    if not (ow and ow.player and pan) then return end
    if pan.saved then mem[pan.saved] = ow.player.cellX end
    ctx.save.g2PanSavedX = ow.player.cellX
    local npc = ow:npcByIndex(1)
    if npc then
      local SpriteRenderer = require("src.render.SpriteRenderer")
      local def = ow.player.sprite and ow.player.sprite.def
      if def then
        npc.sprite = SpriteRenderer.new(def, npc.id)
        pcall(function() require("src.world.PlayerPalette").apply(npc.sprite, ctx.game.data, ctx.save) end)
      end
      npc.cellX, npc.cellY = ow.player.cellX, ow.player.cellY
      npc.px, npc.py = npc.cellX * 16, npc.cellY * 16
      npc.facing = ow.player.facing
    end
    ow.player.hidden = true
  end

  function Commands.g2_pc_pan_compare(ctx, axis, base)
    local ow = ctx.overworld
    if not (ow and ow.player) then return setVar(ctx, 0) end
    -- the stop script only means anything mid-pan (its coord triggers are
    -- scene 1, which the pan sets); outside one there is nowhere to walk
    -- back to, and a blocked step would loop forever
    local pan0, mem0 = panFlag(ctx)
    if not (pan0 and (tonumber(mem0[pan0.flag]) or 0) ~= 0) then
      ow.player.hidden = nil
      return setVar(ctx, 0)
    end
    local key = axis .. ":" .. ow.player.cellX .. "," .. ow.player.cellY
    ctx.g2PanTries = (ctx.g2PanLast == key) and (ctx.g2PanTries or 0) + 1 or 0
    ctx.g2PanLast = key
    if ctx.g2PanTries > 2 then ow.player.hidden = nil return setVar(ctx, 0) end
    local v
    if axis == "y" then
      v = ow.player.cellY - (tonumber(base) or 0)
    else
      local pan, mem = panFlag(ctx)
      local saved = (pan and pan.saved and mem[pan.saved]) or ctx.save.g2PanSavedX or ow.player.cellX
      v = ow.player.cellX - saved
      -- `.Ready` follows the last compare: the player is back on the spot
      if v == 0 then ow.player.hidden = nil end
    end
    setVar(ctx, v % 256)
  end

  -- the overworld's input seam (OverworldState:handleInput): true = eaten
  function M.overworldInput(ow, input)
    if not isPolished() or not (ow and ow.runner) or ow.runner:isRunning() then return false end
    local save = require("src.core.Game").save
    local data = require("src.core.Game").data
    local p = data and data.field and data.field.polished
    local pan = p and p.field109 and p.field109.panning
    local mem = save and save.g2Wram
    if not (pan and mem and (tonumber(mem[pan.flag]) or 0) ~= 0) then return false end
    if input:wasPressed("b") then
      local rows = require("src.script.Gen2ScriptVM").compile(data, pan.stop)
      if rows then ow.runner:run(rows, { mapId = ow.map and ow.map.id }) end
      return true
    end
    return input:wasPressed("start") or input:wasPressed("select")
  end

  -- -------------------------------------------------------------------------
  -- APRICORNS.  Polished keeps them out of the bag, in wApricorns (seven
  -- counts, Red Blu Ylw Grn Wht Blk Pnk), filled from the trees -- a
  -- `fruittree` whose item is below 8 is an apricorn tree (PickBerryScript
  -- `ifless 8, PickApricornScript`), which wants the APRICORN BOX key item --
  -- and spent at Kurt, whose SelectApricornForKurt picks from that box.
  -- -------------------------------------------------------------------------
  local function apricorns(ctx)
    local save = ctx.save
    save.g2Apricorns = save.g2Apricorns or { 0, 0, 0, 0, 0, 0, 0 }
    return save.g2Apricorns
  end
  M.apricorns = apricorns

  local function apricornName(ctx, n)
    local a = f109(H, ctx, "apricorns")
    return a and a.names and a.names[n] or ("APRICORN " .. tostring(n))
  end

  function Commands.g2_pc_any_apricorns(ctx)
    local any = 0
    for _, c in ipairs(apricorns(ctx)) do any = any + (tonumber(c) or 0) end
    setVar(ctx, any > 0 and 1 or 0)
  end

  local baseFruitTree = Commands.g2_fruittree
  Commands.g2_fruittree = function(ctx, tree, fallback)
    local n = tonumber(fallback) or tonumber(tostring(fallback or ""):match("(%d+)$"))
    if not (isPolished() and n and n >= 1 and n < 8 and f109(H, ctx, "apricorns")) then
      return baseFruitTree(ctx, tree, fallback)
    end
    local save, t = ctx.save, ctx.game.data.text or {}
    save.g2FruitTrees = save.g2FruitTrees or {}
    if save.g2FruitTrees[tree] then
      return Commands.show_text(ctx, t._FruitBearingTreeText and "_FruitBearingTreeText"
        or Strings("A fruit tree."))
    end
    -- PickApricornScript: `checkkeyitem APRICORN_BOX`
    local box
    for id, def in pairs(ctx.game.data.items or {}) do
      if type(def) == "table" and def.key == "APRICORN_BOX" then box = id break end
    end
    if box and (tonumber((save.inventory or {})[box]) or 0) <= 0 then
      return Commands.show_text(ctx, Strings("If you had an\nAPRICORN BOX, you\ncould carry these."))
    end
    local name = apricornName(ctx, n)
    require("src.script.Gen2Commands").setStringBuffer(ctx.game, 3, name)
    Commands.show_text(ctx, t._HeyItsFruitText and "_HeyItsFruitText"
      or Strings("Found\n%s.", name), { RAM = name })
    local list = apricorns(ctx)
    local qty = math.random(1, 3)
    list[n] = math.min(99, (tonumber(list[n]) or 0) + qty)
    save.g2FruitTrees[tree] = true
    ctx.textOpts = ctx.textOpts or {}
    ctx.textOpts.auto = {
      sound = function() return require("src.core.Sound").play(ctx.game.data, "Get_Item1") end,
      wait = true,
    }
    local key = qty == 3 and "_ObtainedThreeFruitText" or qty == 2 and "_ObtainedTwoFruitText"
      or "_ObtainedOneFruitText"
    Commands.show_text(ctx, t[key] and key or t._ObtainedFruitText and "_ObtainedFruitText"
      or Strings("Obtained %d\n%s!", qty, name), { RAM = name })
  end

  -- Special_SelectApricornForKurt: which apricorn (1..7 -> the script
  -- variable), then how many -> wKurtApricornQuantity, taken from the box
  local baseSelect = Commands.g2_select_apricorn
  Commands.g2_select_apricorn = function(ctx)
    if not (isPolished() and f109(H, ctx, "apricorns")) then return baseSelect(ctx) end
    local game, runner, save = ctx.game, ctx.runner, ctx.save
    local Menu = require("src.ui.Menu")
    local list = apricorns(ctx)
    save.g2KurtApricorns = 0
    local picked, held = 0, 0
    local items = {}
    for i = 1, 7 do
      local c = tonumber(list[i]) or 0
      if c > 0 then
        items[#items + 1] = {
          label = string.format("%s x%d", apricornName(ctx, i), c),
          onSelect = function() picked, held = i, c runner:resume() end,
        }
      end
    end
    if #items == 0 or not runner then return setVar(ctx, 0) end
    game.stack:push(Menu.new(game, items, { onCancel = function() runner:resume() end }))
    runner:yield()
    if picked == 0 then return setVar(ctx, 0) end
    local count = 1
    if held > 1 then
      local rows = {}
      for k = 1, held do
        rows[#rows + 1] = { label = string.format("x%d", k), onSelect = function() count = k runner:resume() end }
      end
      game.stack:push(Menu.new(game, rows, { onCancel = function() count = 1 runner:resume() end }))
      runner:yield()
    end
    count = math.max(1, math.min(count, held))
    list[picked] = held - count
    save.g2KurtApricorns = count
    setVar(ctx, picked)
  end

  -- -------------------------------------------------------------------------
  -- THE LURES (Cherrygrove Bay's great tree).  CheckForLures leaves a bit
  -- mask of the three lures held; SetUpLureMenu shows the held ones
  -- (DoNthMenu over that index set) and answers the chosen lure 1..3, 0 on
  -- cancel -- the script then calls the matching Galarian bird.
  -- -------------------------------------------------------------------------
  function Commands.g2_pc_lure_menu(ctx)
    local mask = math.floor(tonumber(ctx.g2Var) or 0)
    local game, runner = ctx.game, ctx.runner
    local lures = H.polished(ctx, "lures") or {}
    if mask == 0 or not runner then return setVar(ctx, 0) end
    local picked = 0
    local items = {}
    for i, id in ipairs(lures) do
      if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then
        local def = game.data.items and game.data.items[string.format("KEY_ITEM_%03d", id)]
        items[#items + 1] = {
          label = def and def.name or ("LURE " .. i),
          onSelect = function() picked = i runner:resume() end,
        }
      end
    end
    if #items == 0 then return setVar(ctx, 0) end
    game.stack:push(require("src.ui.Menu").new(game, items, { onCancel = function() runner:resume() end }))
    runner:yield()
    setVar(ctx, picked)
  end
  H.ASM.SetUpLureMenu = { "g2_pc_lure_menu" }

  -- -------------------------------------------------------------------------
  -- SURFING PIKACHU (Route 19's beach house): CheckPartyMove SURF, then
  -- the mon that knows it must be a Pikachu ($19) whose form byte's bit 5
  -- (the extended-species bit) is clear
  -- -------------------------------------------------------------------------
  function Commands.g2_pc_surfing_pikachu(ctx)
    local ow = ctx.overworld
    local mon = ow and ow.partyKnows and ow:partyKnows("SURF") or nil
    -- partyKnows charges the badge as well; the special only asks the move
    if not mon then
      for _, m in ipairs(ctx.save and ctx.save.party or {}) do
        for _, mv in ipairs(m.moves or {}) do
          local id = type(mv) == "table" and mv.id or mv
          local def = ctx.game.data.moves and ctx.game.data.moves[id]
          if def and (def.key == "SURF" or def.name == "Surf" or def.name == "SURF") then mon = m break end
        end
        if mon then break end
      end
    end
    setVar(ctx, (mon and H.speciesNumber(mon.species) == 25) and 1 or 0)
  end
  H.SPECIALS.CheckForSurfingPikachu = "g2_pc_surfing_pikachu"

  -- -------------------------------------------------------------------------
  -- THE SHINY DITTO (Mr. Pokemon, for the Red Scale): SpecialGiveShinyDitto
  -- builds the mon by hand -- Ditto, level 5, the item, TRANSFORM, all-15
  -- DVs, the personality byte (shiny, its nature) -- with the nickname and OT
  -- read off the cartridge, and answers 1 in the party, 2 in a box, 0 no room.
  -- -------------------------------------------------------------------------
  function Commands.g2_pc_give_shiny_ditto(ctx)
    local d = f109(H, ctx, "shinyDitto")
    local data = ctx.game and ctx.game.data
    if not (d and data and ctx.save) then return setVar(ctx, 0) end
    local id = string.format("SPECIES_%03d", d.species)
    if not data.pokemon[id] then return setVar(ctx, 0) end
    local Pokemon = require("src.pokemon.Pokemon")
    local mon = Pokemon.new(data, id, d.level or 5)
    local order = data.constants and data.constants.moveOrder or {}
    local mid = order[d.move] or string.format("MOVE_%03d", d.move or 0)
    local md = data.moves and data.moves[mid]
    mon.moves = { { id = mid, pp = md and md.pp or 0 } }
    if d.item and d.item > 0 then mon.item = string.format("ITEM_%03d", d.item) end
    mon.dvs = { attack = 15, defense = 15, speed = 15, special = 15, hp = 15 }
    if require("src.pokemon.Gen2PolishedStats").active(data) then
      mon.dvs = require("src.pokemon.Gen2PolishedStats").fromBytes(0xFF, 0xFF, 0xFF)
    end
    mon.pcPersonality = d.personality
    mon.pcNature = d.personality and d.personality % 32 or mon.pcNature
    if mon.pcNature and mon.pcNature >= 25 then mon.pcNature = nil end
    mon.shiny = true
    if d.nickname and d.nickname ~= "" then mon.nickname = d.nickname end
    if d.ot and d.ot ~= "" then mon.ot = d.ot end
    if d.otId then mon.otId = d.otId end
    local def = data.pokemon[id]
    mon.stats = require("src.pokemon.Stats").calc(def, mon.level, mon.dvs, mon.statExp, nil, mon.pcNature)
    mon.hp = mon.stats.hp
    local Party = require("src.pokemon.Party")
    if Party.add(ctx.save.party, mon) then return setVar(ctx, 1) end
    local ok, stored = pcall(function() return require("src.pokemon.Boxes").deposit(ctx.save, mon) end)
    ctx.g2LastDepositBox = ok and stored or nil
    setVar(ctx, (ok and stored) and 2 or 0)
  end
  H.SPECIALS.SpecialGiveShinyDitto = "g2_pc_give_shiny_ditto"

  -- -------------------------------------------------------------------------
  -- REI'S BLESSING (Ecruteak shrine): MassageOrHaircut over Data_ReiBlessing
  -- -- pick a mon (0 backed out, 1 an egg), then one Random byte walked down
  -- (chance, answer, happiness change) rows; the answer goes to the script
  -- and the mon's happiness moves by HappinessChanges[change] for its band.
  -- -------------------------------------------------------------------------
  function Commands.g2_pc_rei_blessing(ctx)
    local rows = f109(H, ctx, "reiBlessing")
    local mon = H.pickPartyMon(ctx)
    if not mon then return setVar(ctx, 0) end
    if mon.isEgg or mon.egg then return setVar(ctx, 1) end
    H.adoptPicked(ctx, mon)
    local answer, change = 2, nil
    if rows then
      local a = rand(256)
      for _, r in ipairs(rows) do
        a = a - r[1]
        if a < 0 or r[1] == 0xFF then answer, change = r[2], r[3] break end
      end
    end
    -- (round 122) ChangeHappiness as the ROM runs it -- GetExtraHappiness's
    -- held-item and ball bonuses included (src/pokemon/Gen2Happiness122.lua)
    local H122 = require("src.pokemon.Gen2Happiness122")
    local R122 = change and H122.rules(ctx.game)
    if R122 then H122.byIndex(R122, mon, change, ctx.game.data) change = nil end
    local hc = f109(H, ctx, "happinessChanges")
    local deltas = change and hc and hc[change + 1]
    if deltas then
      local h = tonumber(mon.happiness) or 0
      local b = f109(H, ctx, "happinessBands") or { 100, 160 }
      local band = h < (b[1] or 100) and 1 or h < (b[2] or 160) and 2 or 3
      local dv = deltas[band] or 0
      if dv >= 128 then dv = dv - 256 end
      mon.happiness = math.max(0, math.min(255, h + dv))
    end
    setVar(ctx, answer)
  end
  H.SPECIALS.Special_ReiBlessing = "g2_pc_rei_blessing"

  -- -------------------------------------------------------------------------
  -- THE TRAINER HOUSE (Viridian).  The B1F callback keeps one opponent a day
  -- (wDailyTrainerHouseOpponent: RandomRange over the table, re-drawn when it
  -- is 0 or out of range -- the daily reset clears it) and dresses object 1
  -- in BTTrainerClassSprites[class]; the receptionist names them and loads
  -- the (class, id) pair for the battle.
  -- -------------------------------------------------------------------------
  local function trainerHouse(ctx)
    local th = f109(H, ctx, "trainerHouse")
    if not (th and th.opponents and ctx.save) then return nil end
    local s = ctx.save
    local today = os.date("%Y-%m-%d")
    s.g2TrainerHouse = s.g2TrainerHouse or {}
    local st = s.g2TrainerHouse
    if st.day ~= today then st.day, st.opp = today, nil end
    local n = tonumber(st.opp)
    if not n or n < 1 or n > #th.opponents then
      n = rand(#th.opponents) + 1
      st.opp = n
    end
    return th, th.opponents[n]
  end

  local function dressOpponent(ctx, th, opp)
    local ow = ctx.overworld
    local npc = ow and ow.npcByIndex and ow:npcByIndex(1)
    local byte = th.classSprites and th.classSprites[opp[1]]
    if not (npc and byte) then return end
    for _, sheet in pairs(ctx.game.data.sprites or {}) do
      if type(sheet) == "table" and sheet.index == byte and sheet.image then
        npc.sprite = require("src.render.SpriteRenderer").new(sheet, npc.id)
        return
      end
    end
  end

  function Commands.g2_pc_trainer_house_pick(ctx)
    local th, opp = trainerHouse(ctx)
    if opp then dressOpponent(ctx, th, opp) end
  end

  function Commands.g2_pc_trainer_house_name(ctx)
    local th, opp = trainerHouse(ctx)
    if not opp then return end
    Commands.g2_buffer_trainer_name(ctx, opp[1], opp[2], 0)
    dressOpponent(ctx, th, opp)
  end

  function Commands.g2_pc_trainer_house_load(ctx)
    local _, opp = trainerHouse(ctx)
    if opp then Commands.g2_load_trainer(ctx, opp[1], opp[2]) end
  end

  -- -------------------------------------------------------------------------
  -- THE HIDDEN POWER GURU (Celadon).  Special_HiddenPowerGuru: pick a mon
  -- (0 backed out, 1 an egg), then GetHiddenPowerType: one bit per DV's
  -- parity -- HP, Atk, Def, Spe, SAt, SDf from bit 0 up -- and the type is
  -- (bits >> 2) + 1, or 17 when all six are odd; its name goes to
  -- wStringBuffer1 and the answer is 2.  A mon in the six-DV model
  -- (Gen2PolishedStats) reads its own SAt and SDf; one still in Crystal's DV
  -- shape reads the one Special DV for both.
  -- -------------------------------------------------------------------------
  function M.hiddenPowerType(dvs)
    dvs = dvs or {}
    local order = { dvs.hp, dvs.attack, dvs.defense, dvs.speed,
                    dvs.spatk or dvs.special, dvs.spdef or dvs.special }
    local b = 0
    for i, v in ipairs(order) do
      if (tonumber(v) or 0) % 2 == 1 then b = b + 2 ^ (i - 1) end
    end
    if b == 63 then return 17 end
    return math.floor(b / 4) + 1
  end

  function Commands.g2_pc_hidden_power_guru(ctx)
    local mon = H.pickPartyMon(ctx)
    if not mon then return setVar(ctx, 0) end
    if mon.isEgg or mon.egg then return setVar(ctx, 1) end
    H.adoptPicked(ctx, mon)
    local G = require("src.script.Gen2Commands")
    local name = mon.nickname or ctx.game.stringBuffer
    G.setStringBuffer(ctx.game, 3, name)
    local id = M.hiddenPowerType(mon.dvs)
    local chart = ctx.game.data.type_chart or ctx.game.data.typeChart
    local typeName = chart and chart.ids and chart.ids[id]
    local types = ctx.game.data.types
    local pretty = types and types[typeName] and types[typeName].name or typeName
    G.setStringBuffer(ctx.game, 1, pretty or ("TYPE " .. id))
    setVar(ctx, 2)
  end
  H.SPECIALS.Special_HiddenPowerGuru = "g2_pc_hidden_power_guru"

  -- -------------------------------------------------------------------------
  -- WONDER TRADE (Goldenrod's Teala).  WonderTrade asks, picks the mon to
  -- send (an egg goes as an egg), then DoWonderTrade draws species until one
  -- whose ValidPokemonLevels band holds the sent mon's level -- and is not
  -- the same species -- and hands back that species at that level with a
  -- random OT from the two name lists.  Answers 1 traded, 0 backed out.
  -- (The GS Ball Pichu branch -- answer 2 -- needs the event the Ruins
  -- unlock and is left to the ordinary trade.)
  -- -------------------------------------------------------------------------
  local function ask(ctx, text)
    local yes = false
    if not (ctx.runner and text) then return false end
    Commands.show_text(ctx, text, nil, { choice = function(v) yes = v and true or false ctx.runner:resume() end })
    return yes
  end

  function Commands.g2_pc_wonder_trade(ctx)
    local w = f109(H, ctx, "wonderTrade")
    local data = ctx.game and ctx.game.data
    if not (w and data and ctx.save and ctx.runner) then return setVar(ctx, 0) end
    if not ask(ctx, w.texts.question or Strings("Would you like to\nWonder Trade?")) then return setVar(ctx, 0) end
    if w.texts.prompt then Commands.show_text(ctx, w.texts.prompt) end
    local mon = H.pickPartyMon(ctx)
    if not mon then return setVar(ctx, 0) end
    local slot = H.partySlot(ctx, mon)
    if not slot then return setVar(ctx, 0) end
    local level = tonumber(mon.level) or 5
    local give = H.speciesNumber(mon.species)
    local pick
    for _ = 1, 4096 do
      local n = rand(#w.levels)
      local band = w.levels[n + 1]
      if band and band[1] <= level and level <= band[2] and n + 1 ~= give then
        local id = string.format("SPECIES_%03d", n + 1)
        if data.pokemon[id] then pick = id break end
      end
    end
    if not pick then return setVar(ctx, 0) end
    local got = require("src.pokemon.Pokemon").new(data, pick, level)
    local ot = w.ot[rand(#w.ot) + 1]
    if ot and ot ~= "" then got.ot = ot end
    got.otId = rand(65536)
    if mon.isEgg or mon.egg then got.isEgg, got.nickname = true, "EGG" end
    require("src.script.Gen2Commands").setStringBuffer(ctx.game, 3, data.pokemon[pick].name or pick)
    ctx.save.party[slot] = got
    if w.texts.setup then Commands.show_text(ctx, w.texts.setup) end
    if w.texts.ready then Commands.show_text(ctx, w.texts.ready) end
    setVar(ctx, 1)
  end
  H.SPECIALS.WonderTrade = "g2_pc_wonder_trade"

  -- -------------------------------------------------------------------------
  -- THE TRENDY PHRASE (Shamouti Hotel's artist): the naming screen into
  -- wTrendyPhrase, the cartridge's default when left empty
  -- -------------------------------------------------------------------------
  function Commands.g2_pc_trendy_phrase(ctx)
    local game, runner = ctx.game, ctx.runner
    local default = f109(H, ctx, "trendyDefault") or ""
    if not (game and runner) then return end
    require("src.ui.Screens").push(game, "NamingScreen", {
      title = Strings("PHRASE?"), maxLen = 10, kind = "phrase",
      onDone = function(text)
        ctx.save.g2TrendyPhrase = (text and #text > 0) and text or default
        runner:resume()
      end,
    })
    runner:yield()
  end
  H.SPECIALS.SpecialTrendyPhrase = "g2_pc_trendy_phrase"
end

return M
