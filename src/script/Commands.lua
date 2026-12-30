-- Script command implementations.  Each receives the script context.
-- Blocking commands yield the script coroutine and resume when the UI or
-- world event completes.
--
-- Conditionals: check_flag stores its result in ctx.lastCheck;
-- jump_if_true/jump_if_false jump to an absolute row index.

local Collision = require("src.world.Collision")
local Flags = require("src.script.Flags")
local Logger = require("src.core.Logger")
local Screens = require("src.ui.Screens")
local TextBox = require("src.render.TextBox")
local Strings = require("src.core.Strings")

local Commands = {}

-- Gen3ScriptVM rows are dispatched through this shared registry. Keep the
-- wild setup verbs available even when the optional Gen3 module is loaded
-- lazily, as happens during imported FireRed map scripts.
function Commands.g3_set_wild(ctx, species, level, item)
  local G3 = require("src.script.Gen3Commands")
  ctx.g3Wild = { species = G3.speciesId(ctx.game and ctx.game.data, species),
                 level = tonumber(level), item = item }
end

function Commands.g3_wild_battle(ctx)
  local wild = ctx.g3Wild
  if not wild or not wild.species then return end
  Commands.start_battle(ctx, "wild", wild.species, wild.level or 5,
                        wild.item and { heldItem = wild.item } or nil)
end

-- "mod:" keys route to save.modData[owner], the mod-private namespace
-- (09 §4.8); owner comes from the dispatching contribution's source
-- attribution, so an engine-owned script using one is a script error
local function modFieldOwner(ctx)
  local owner = ctx.source and ctx.source.modId
  if not owner then
    error("'mod:' fields need a mod-owned script", 0)
  end
  return owner
end

-- ENGINE_FLASH IS NOT AN ORDINARY EVENT FLAG.
--
-- It is the overworld's own darkness bit: PartyMenu sets `save.flashLit` when
-- FLASH is used, OverworldController reads it to decide whether a dark map
-- draws dark, and ResetFlashIfOutOfCave clears it on a town or route.  Filed
-- in `save.flags` alongside the event flags it would have been a SECOND,
-- disagreeing copy -- a script could set ENGINE_FLASH and leave the cave
-- pitch black, or FLASH could light the cave while `checkflag ENGINE_FLASH`
-- still answered no.
--
-- Prism has both halves of that, which is how it surfaced: Mound Cave's light
-- switch opens with `checkflag ENGINE_FLASH / siftrue jumptext .already_on`
-- and closes with `callasm BlindingFlash`.  One name, one bit.
local FLASH_FLAG = "ENGINE_FLASH"

local function flagValue(ctx, name)
  local rest = type(name) == "string" and name:match("^mod:(.+)$")
  if rest then
    local modData = ctx.save.modData
    local bucket = modData and modData[modFieldOwner(ctx)]
    return (bucket and bucket[rest]) and true or false
  end
  if name == FLASH_FLAG then return ctx.save.flashLit == true end
  return Flags.get(ctx.save, name)
end

-- Parallel-runner move locks (09 §4.6): a background script moving an
-- NPC takes a per-NPC lock; a foreground script requesting the same NPC
-- preempts (kills) the background runner.  The player is never movable
-- from a parallel runner.
local function claimMove(ctx, entity)
  local ow = ctx.overworld
  if not ow then return end
  if ctx.runner.parallel then
    if entity == ow.player then
      error("parallel scripts cannot move the player", 0)
    end
    ow.npcMoveLocks = ow.npcMoveLocks or {}
    ow.npcMoveLocks[entity] = ctx.runner
  else
    local holder = ow.npcMoveLocks and ow.npcMoveLocks[entity]
    if holder and holder ~= ctx.runner and ow.killParallel then
      Logger.warn("script: foreground move preempts a parallel runner")
      ow:killParallel(holder)
      -- the dead runner's queued steps go too; the foreground move owns
      -- the entity now
      for i = #ow.scriptMoves, 1, -1 do
        if ow.scriptMoves[i].entity == entity then
          table.remove(ow.scriptMoves, i)
        end
      end
    end
  end
end

-- show_text <textId or literal> [subs]: textId is looked up in generated
-- text (by label like "_PalletTownGirlText" or via the map's TEXT_*
-- pointers).  subs replaces dynamic tokens, e.g. { RAM = "BULBASAUR" }
-- fills {RAM:wNameBuffer}.
--
-- A preceding play_cry row (static-encounter battle text: PowerPlantZapdos-
-- BattleText and friends -- text_far "Gyaoo!@"/"Mew!@" + text_asm PlayCry +
-- WaitForSoundToFinish) leaves ctx.pendingCry set; that text has no <DONE>/
-- <PROMPT> of its own; the box only closes once WaitForSoundToFinish's poll
-- loop sees the cry channel go quiet, so it's a no-button-wait auto text
-- gated on the cry, not a button-wait one -- see TextBox's opts.auto.
-- play_cry's waitForButton form keeps that cry gate but hands the box back
-- to the A/B path once the cry is over -- see TextBox's opts.auto.wait
-- (#247, #251).
-- A GEN 4 LINE CARRIES ITS MARKUP IN BRACES, AND NOTHING READ ANY OF IT.
--
-- Gen 1-3 write `{RAM:wStringBufferN}` and the pass below resolves it.  Gen 4's
-- msgdata has its own escape -- `0xFFFE <type> <argc> <params...>` -- and
-- `Gen4Text.render` spells it `{STRVAR_1 1 0 0}` or `{COLOR 0}`, which matched
-- nothing here and went to the player exactly as written.  Measured over the
-- whole archive: **5,747 of 46,053 strings (12.5%) carry a variable** -- every
-- "<mon> used <move>!", every line that says the player's name -- and another
-- **2,068 (4.5%) carry a formatting marker**, 4,044 of them `{COLOR}`.
--
-- WHICH NUMBER IS THE SLOT is the part worth writing down, because three of the
-- four numbers in a `{STRVAR_1 ...}` are not it.  `StringTemplate_Format`
-- (string_template.c) substitutes an escape only when its TYPE's high byte is
-- 0x100, 0x500 or 0x600, and what it substitutes is
-- `CharCode_FormatArgParam(c, 0)` -- the FIRST PARAMETER, not the type's low
-- byte.  Measured over all 46,053 strings, this cartridge uses exactly four
-- escape families: 0x0100 (8,377 occurrences), 0x0200 (191), 0x0600 (131) and
-- 0xFF00 (4,083).  Only 0x0100 and 0x0600 are template arguments, and their
-- first parameter runs 0..18 -- an argument index -- while the low byte takes
-- 53 distinct values, which is the printer's own formatting.  0x0200 is
-- YESNO/PAUSE/WAIT/CURSOR and 0xFF00 is COLOR/SIZE; substituting either would
-- put a Pokemon's name where a control code belongs.
--
-- `Gen4RowanIntro:fill` had already worked the slot out for two names -- "the
-- middle number is the variable slot" -- and nothing generalised it.  This
-- agrees with it and with the cartridge.
--
-- The slot numbering needs no adjustment: `bufferplayername <slot>` calls
-- `StringTemplate_SetPlayerName(template, slot, ...)`, `Format` reads
-- `args[param0]`, and `g4_buffer` files the value at `stringBuffers[slot + 1]`
-- because Lua counts from one.
--
-- AN UNFILLED SLOT IS DROPPED, and the first version of this left it visible
-- on the theory that a token on screen is a bug report.  It is -- but it is a
-- bug report delivered to the PLAYER, mid-sentence, in a font with no braces:
-- reported from play as `that to my /STRVAR_1 3 1 0/./`.  The report belongs in
-- the log, which is where it goes now, once per slot per session so a scene
-- with a repeated line does not fill it.
--
-- The markers below are DROPPED, not printed.  They are instructions to a text
-- renderer this port does not have -- colour, size, cursor position, alignment
-- -- and one line's worth of braces on screen is worse than losing a colour.
-- `PAUSE` and `WAIT` are the exception worth naming: they are timing, 73
-- occurrences between them, and dropping them makes those lines advance
-- without their beat.  Anything not on this list is left exactly as it is,
-- which is what keeps `{RAM:...}` for the pass below and leaves the decoder's
-- own `{TRUNCATED}` and `{UNKNOWN_xxxx}` diagnostics legible.
local GEN4_DROP = {
  COLOR = true, SIZE = true, CURSOR_X = true, CURSOR_Y = true,
  ALN_CENTER = true, ALN_RIGHT = true, YESNO = true, PAUSE = true,
  WAIT = true,
}

local reportedSlots = {}

local function gen4Markup(text, game)
  if type(text) ~= "string" or not text:find("{", 1, true) then return text end
  local slots = game and game.stringBuffers
  return (text:gsub("{(%u[%u_0-9]*)([^}]*)}", function(name, rest)
    -- HGSS also fills 0x0300, 0x0400 and 0x3400 (MsgArray_ControlCodeIsStrVar,
    -- string_control_code.c): 208 lines, the Groups' names among them
    if name == "STRVAR_1" or name == "STRVAR_6" or name == "STRVAR_3" or name == "STRVAR_4"
       or name == "STRVAR_34" then
      -- `<low> <param0> <param1>`: the middle one.
      local param0 = rest:match("^%s*%d+%s+(%d+)")
      local value = param0 and slots and slots[tonumber(param0) + 1]
      if value ~= nil and value ~= "" then return tostring(value) end
      if param0 and not reportedSlots[param0] then
        reportedSlots[param0] = true
        require("src.core.Logger").warn(
          "gen4 text: string slot %s was never buffered; the line prints with "
          .. "a gap where its name should be", param0)
      end
      -- A malformed token -- no slot number at all -- is left alone, because
      -- that is a decoder fault rather than an unfilled one and silently
      -- swallowing it would hide it.
      return param0 and "" or nil
    end
    if GEN4_DROP[name] then return "" end
    -- BLACK AND WHITE (src/import/Gen5Text): a message's 0xF000 escapes come
    -- through as {VARn} (0x01xx, argument slot n - 1) and {CMD xxxx args}.
    -- 0x0200..0x0208 are NUMBERS from a slot (the first argument) -- "won
    -- {CMD 0203 1} battles in a row"; everything else is formatting and
    -- timing (0xFF00 colour, 0xBDxx alignment, 0xBE02 / 0xBE05 waits, 0xBE09
    -- the speaker's name box) and is dropped. Reported in N's Castle as
    -- "N: {C...": 4,269 strings carried one, printed brace and all, and
    -- VAR4 and up (683 more) had nothing reading them.
    local n = name:match("^VAR(%d+)$")
    if n and rest == "" then
      local value = slots and slots[tonumber(n)]
      return type(value) == "string" and value or (value ~= nil and tostring(value) or "")
    end
    if name == "CMD" then
      local cmd, slot = rest:match("^%s*(%x+)%s*(%d*)")
      local code = cmd and tonumber(cmd, 16)
      if code and code >= 0x0200 and code <= 0x02FF and slot ~= "" then
        local value = slots and slots[tonumber(slot) + 1]
        return value ~= nil and tostring(value) or ""
      end
      return ""
    end
    return nil
  end))
end

-- Published because a Gen 4 MENU row is a message too -- `addmenuentryimm`
-- names an entry in a text bank -- and it is drawn by src/ui/Menu rather than
-- by the text box, so it never passes through show_text.  One spelling of the
-- rule, two callers.
Commands.gen4Markup = gen4Markup

function Commands.show_text(ctx, textId, subs, extraOpts)
  -- RUN MODES: "received CHARMANDER" names the randomized starter
  if type(subs) == "table" and subs.RAM ~= nil and ctx.game and ctx.game.save
     and ctx.game.save.runModes and ctx.game.data.pokemon
     and ctx.game.data.pokemon[subs.RAM] ~= nil then
    local shown = require("src.runmodes.RunHooks").introShown(ctx.game, subs.RAM)
    if shown ~= subs.RAM then
      local copy = {}
      for k, v in pairs(subs) do copy[k] = v end
      copy.RAM = shown
      subs = copy
    end
  end
  -- `msgbox gStringVarN` on a buffer nothing filled (a Frontier function that
  -- is not ported) is no box at all, not an empty one
  if type(textId) == "string" and require("src.core.GameVersion").isGen3() then
    local n = textId:match("^{RAM:wStringBuffer(%d)}$")
    if n then
      local b = ctx.game and ctx.game.stringBuffers and ctx.game.stringBuffers[tonumber(n)]
      if b == nil or b == "" then return end
    end
  end
  -- The ROM has no "text id" at the point a YES/NO or phone prompt opens: the
  -- menu simply rides the box that is already on screen.  Recording the last
  -- id shown lets those prompts reproduce it when the writetext that printed
  -- it lived inside a `scall` and so could not be folded at compile time.
  if textId ~= nil then ctx.g2LastText = textId end
  local text = textId ~= nil and ctx.game.data.text[textId] or nil
  local literal=false
  if not text and ctx.overworld then
    text = ctx.game.data:resolveText(ctx.overworld.map.def.label, textId)
  end
  if not text and type(textId) == "string" and textId:match("^TEXT_B%d+_%d+$") then
    -- A GEN 4 LABEL WITH NO TEXT prints as the label itself; say which, once
    Commands._missingLabels = Commands._missingLabels or {}
    if not Commands._missingLabels[textId] then
      Commands._missingLabels[textId] = true
      require("src.core.Logger").warn("gen4 text: %s has no text (map %s) -- shown as its label", textId,
        tostring(ctx.overworld and ctx.overworld.map and ctx.overworld.map.id))
    end
  end
  if not text then
    -- LITERAL STRING FALLBACK for hand-ported scripts -- and for the map
    -- editor, whose `say` beat lowers to a show_text carrying the line the
    -- author typed rather than a constant.
    --
    -- Laid out on the way through, for the reason TextBox.fromProse gives:
    -- prose has no page breaks, and a page with ten wrapped lines scrolls
    -- past the reader instead of waiting for A. Marked-up text is returned
    -- unchanged, so nothing the extractor produced is re-broken.
    text = textId
    literal=true
  end
  -- Belt and braces: a row that reaches here with no usable id at all used to
  -- throw on the first gsub below, and a throw inside the runner leaves the
  -- open text box on screen with nothing driving it -- a hard freeze, not a
  -- missing line.  Degrade to an empty box instead.
  if type(text) ~= "string" then text = "" end
  if subs then
    for token, value in pairs(subs) do
      -- A mod may transform a gift after the script row was authored.  Keep
      -- that replacement scoped to the immediately following received-mon
      -- message; later script rows (such as the rival's gift) must use their
      -- own explicit RAM value.
      local replacement = value
      if token == "RAM" and ctx.pendingPokemonName then
        replacement = ctx.pendingPokemonName
        ctx.pendingPokemonName = nil
      end
      text = text:gsub("{" .. token .. ":?[%w_]*}", replacement)
    end
  end
  -- text_ram reads wStringBuffer1, which the ROM filled well before the box
  -- opened (GetPartyNickname, GetItemName).  Scripts lowered straight from
  -- the ROM never carry `subs`, so without this they printed the raw token.
  -- Same per-slot rule TextBox.TOKENS.RAM uses: a named wStringBufferN wins
  -- if something wrote that slot, otherwise the single legacy buffer stands
  -- in.  A blanket gsub onto one value is what put a species name into the
  -- phone's landmark lines.  Returning nil from the replacer leaves the token
  -- untouched, which is what the old `and` guard did when nothing was set.
  --
  -- ONLY THE STRING-BUFFER FAMILY IS FILLED HERE.  Named WRAM symbols --
  -- wPlayerName above all, plus wRivalName and wTrendyPhrase -- are left for
  -- TextBox's token registry, which knows the PLAYER'S name.  Filling them
  -- from game.stringBuffer here (the old fallback) is exactly what made
  -- every SCRIPTED Elm and Lyra greeting call the player by the last
  -- received Pokemon or item -- "Elm: Ultra Ball! There you are!", and then
  -- "Chikorita" once Lyra's starter set the buffer.  <PLAYER> is charmap
  -- $4F -> wPlayerName (n-gram pointer, 00:$3c16 -> $d47b), so it decodes to
  -- {RAM:wPlayerName}, and this pass must not touch it.
  text = gen4Markup(text, ctx.game)
  if text:find("{RAM:", 1, true) then
    text = text:gsub("{RAM:([%w_]*)}", function(name)
      if name=='hScriptVar' then return tostring(ctx.g2Var or 0) end
      -- r129: hMoneyTemp from the script context on every Gen 2 cartridge (Gen2MartTypes129 / the maniacs leave it there)
      if name=='hMoneyTemp' and ctx.g2MoneyTemp ~= nil then return tostring(ctx.g2MoneyTemp) end
      local slot = tonumber(name:match("^wStringBuffer(%d)$") or "")
      if slot then
        local slots = ctx.game.stringBuffers
        local value = slots and slots[slot]
        if value == nil then value = ctx.game.stringBuffer end
        return value ~= nil and tostring(value) or nil
      end
      -- the bare legacy buffer token still resolves here
      if name == "wStringBuffer" then
        local value = ctx.game.stringBuffer
        return value ~= nil and tostring(value) or nil
      end
      -- A NUMBER A SCRIPT ROUTINE JUST COMPUTED.
      --
      -- Prism's `deciram wTempNumber, 2, 0` prints a value a callasm left in
      -- WRAM -- the orphanage's "I have put <n> points on your card" is one
      -- -- and there is no string buffer behind it to fill.  A command that
      -- produces such a value records it under the symbol's own name, and
      -- only that name resolves: an empty table leaves every token exactly as
      -- it is today.
      local named = ctx.g2RamValues and ctx.g2RamValues[name]
      if named ~= nil then return tostring(named) end
      -- everything else (wPlayerName, wRivalName, wTrendyPhrase, ...) is
      -- left untouched for TextBox.substitute to resolve
      return nil
    end)
  end
  -- r127: Polished's {NUM:<symbol>} slots from game state (src/script/Gen2NumFill127.lua)
  text = require("src.script.Gen2NumFill127").fill(ctx, text)
  local runner = ctx.runner
  if literal then text=TextBox.fromProse(text) end
  -- Adventure Red's chapter card fades the childhood map to black before it
  -- warps into the five-years-later garden.  The cartridge restores the
  -- garden palette before the first portrait line; the imported script has no
  -- explicit retail `fadescreen 0` at that boundary, so leaving the shared
  -- fade veil in place makes every garden dialogue frame nearly black.  The
  -- map/phase gate keeps this repair local to the verified handoff and leaves
  -- other Adventure Red black-screen scenes untouched.
  local gardenVeil = ctx.overworld and ctx.overworld.fadeOverlay
  if (ctx.g3FadedOut or (gardenVeil and (gardenVeil.alpha or 0) > 0.01))
      and ctx.overworld and ctx.overworld.map
      and ctx.overworld.map.id == "MAP_G04_N05"
      and require("src.core.GameVersion").get() == "adventure_red" then
    ctx.g3FadedOut = nil
    Commands.fade(ctx, "in", 12, "black")
  end
  -- A map's own scene starts, on the cartridge, only when the warp's fade-in is over.  Here a text box on top of a fade
  -- that is still lifting stops it where it stands: Officer Jenny's thanks on Kinkan Island were spoken in a white fog.
  if gardenVeil and gardenVeil.ramp and gardenVeil.ramp.to <= 0 and not gardenVeil.ramp.onDone
      and ctx.game.stack:top() == gardenVeil and require("src.core.GameVersion").isAdventureRed() then
    gardenVeil.ramp.onDone = function() runner:resume() end
    runner:yield()
  end
  local opts
  if ctx.adventureRedTextPalette then
    -- The patched ROM swaps the message-window bank to white ink on a black
    -- bottom panel (native 08750021: ink 7FFF-class, background and shadow
    -- 0000) and alpha-blends it over the field.  Measured on the patched
    -- cartridge: the panel covers
    -- y 112-159 and lets the scene through at ~10/16, so the black overlay is
    -- 6/16 opaque; a chapter card shows only black and ink (239,239,239),
    -- with no light shadow -- the black shadow vanishes into the panel.
    -- No portrait: the cartridge shows this panel bare for inner-voice lines
    -- ("Damn it!! Someone beat me to it!") and the chapter cards.
    local ink = 239 / 255
    opts = {drawFrame=false, fillColor={0,0,0,6/16}, noPortrait=true,
            style={text={ink,ink,ink,1}, shadow={0,0,0,0}}}
  end
  if ctx.pendingCry then
    local species = ctx.pendingCry
    local waitForButton = ctx.pendingCryWait
    ctx.pendingCry, ctx.pendingCryWait = nil, nil
    -- delay 0: WaitForSoundToFinish has no trailing Delay3 of its own
    opts = { auto = { sound = function()
      return require("src.core.Sound").playCry(ctx.game.data, species)
    end, delay = 0, wait = waitForButton } }
  end
  -- text_opts armed the next box: auto = true is the plain no-button-wait
  -- form, overlap folds under auto, everything else passes through
  if ctx.textOpts then
    local armed = ctx.textOpts
    ctx.textOpts = nil
    opts = opts or {}
    for k, v in pairs(armed) do
      if k == "auto" then
        opts.auto = opts.auto or (v == true and {} or v)
      elseif k == "overlap" then
        opts.auto = opts.auto or {}
        opts.auto.overlap = v
      else
        opts[k] = v
      end
    end
  end
  if extraOpts then
    opts = opts or {}
    for k, v in pairs(extraOpts) do
      opts[k] = v
    end
  end
  -- A YES/NO box has to outrank any auto-close armed by an earlier row: the
  -- auto branch pops the box and calls onDone, which resumes the script with
  -- ctx.lastCheck untouched -- the prompt never appears and the script reads
  -- the stale value as the answer.
  if opts and opts.choice then opts.auto = nil end
  ctx.game.stack:push(TextBox.new(ctx.game, text, function()
    runner:resume()
  end, opts))
  runner:yield()
end

function Commands.jump(ctx, target)
  return target
end

-- ask <textId> [subs]: show text, then a YES/NO box; result lands in
-- ctx.lastCheck.  The box rides opts.choice (TextBox.lua), so the YES/NO
-- menu pops up over the still-visible text once it finishes typing, the
-- same as every hand-written prompt (OverworldController, BattleState,
-- OakSpeech) -- not a bare ChoiceBox after the text box has already been
-- cleared with A (DisplayTextID's WaitForTextScrollButtonPress never fires
-- ahead of a YES/NO box in the original; home/text.asm).
function Commands.ask(ctx, textId, subs)
  local runner = ctx.runner
  Commands.show_text(ctx, textId, subs, { choice = function(yes)
    ctx.lastCheck = yes
    runner:resume()
  end })
end

function Commands.face_player(ctx)
  if ctx.npc and ctx.overworld then
    ctx.npc:facePlayer(ctx.overworld.player)
  end
end

-- Gen2 object_events carry an event flag, but pokecrystal's setevent/clearevent
-- only decide what the NEXT LoadMapObjects spawns -- only appear/disappear drop
-- a live sprite.  Syncing on the flag write instead deleted actors mid-scene:
-- MeetMomScript runs `setevent 1735` (mom's own flag) before the daylight
-- saving talk and still walks her back with `applymovement 2` at the end.
-- objectVisible() applies the flag on spawn, and g2_refreshmap re-applies it
-- for the reanchormap/reloadmap/newloadmap that stand in for LoadMapObjects.
-- Defined below, next to toggleObject.
local syncEventFlagObjects

-- Prism's ENGINE_POKEMON_MODE changes WHO THE PLAYER IS -- GetPlayerSprite
-- reads it before it reaches the character table -- so the sheet has to be
-- re-picked the moment a script writes it, not at the next map load.  Every
-- other flag leaves the player alone.
local function refreshPlayerForm(ctx, name)
  if name ~= "ENGINE_POKEMON_MODE" then return end
  local player = ctx.overworld and ctx.overworld.player
  if player and player.refreshForm and ctx.game then
    player:refreshForm(ctx.game.data)
  end
end

-- A FLAG WRITE CAN REVEAL OR HIDE AN OBJECT ON THE MAP YOU ARE STANDING ON.
--
-- Gen 2 object visibility is "flag set => hidden", and `appear`/`disappear`
-- (g2_object) already re-sync the live actor they name.  setevent/clearevent
-- did not -- they wrote the flag and left the world alone -- so an object
-- revealed by a bare `clearevent` only actually appeared on the NEXT map load.
--
-- The Tin Tower sages are the case that showed it: their blocking callback
-- reveals a monk with a bare `clearevent 1894`, not `appear`, and the ROM runs
-- that callback during map setup.  Miss the re-sync and the monk is absent for
-- the whole visit -- the player walks straight past to Suicune -- and is there
-- the second time, which is exactly "on this run the monks DID block me".
-- Bill's Goldenrod reveal (`clearevent EVENT_MET_BILL`) is the same shape.
--
-- Targeted, like g2_object's: only the objects whose own eventFlag is this
-- flag, so no other live actor is re-derived out from under a script.
--- ...AND ONLY WHILE THE MAP IS STILL BEING SET UP, on a Game Boy cartridge.
---
--- The ROM does not re-sync at all: setevent/clearevent decide what the NEXT
--- LoadMapObjects spawns, and the Tin Tower monk appears because his callback
--- runs DURING map setup, before the player has an input frame.  A coord
--- trigger or an NPC's own script is a different thing entirely -- the player
--- is standing there watching -- and re-deriving an actor under one of those
--- swaps a sprite out mid-sentence.
---
--- Mom's Pokegear scene is that bug, and it is worth spelling out because it
--- looks like nothing to do with flags.  PlayersHouse1F carries FOUR Moms: one
--- for the scene (object 1, event 1735) and three time-of-day copies (objects
--- 2-4, event 1736), and the DAY copy stands on the very same tile facing
--- LEFT.  Half way through the conversation the script runs
---
---     setscene 1 / setevent 1735 / clearevent 1736
---     writetext ... / yesorno ...        <- the rest of the scene
---
--- so the Mom who had just turned to face the player was deleted and the
--- day copy spawned in her place, still facing the wall, for the remainder of
--- the dialogue.  Reported as "Mom looks away while talking to me".
---
--- Gated on the generation rather than removed: Gen 3's map scripts reveal
--- actors this way too and its scenes are built around it, and Gen 1 has no
--- such object model.  A Gen 2 script that is not a map callback now does what
--- the cartridge does -- writes the flag, and lets the next map load place the
--- objects.
local function syncFlagObjects(ctx, name)
  -- Adventure Red: `setflag` in a running scene leaves the people standing, `removeobject` takes them away one by one
  -- (Green's fight in Saffron sets the flag of all four fighters first).  The map's own setup scripts still hide.
  if not ctx.mapSetup and Flags.get(ctx.save, name) and require("src.core.GameVersion").get() == "adventure_red" then
    -- ...but those out of sight are gone at once, and the rest when Red walks away from them
    local world = ctx.overworld
    if world and world.dropHeldOutOfSight and world.map and name ~= "FLAG_G3_0020" then
      if not (world.heldFlags and world.heldFlags.mapId == world.map.id) then world.heldFlags = { mapId = world.map.id } end
      world.heldFlags[name] = true
      world:dropHeldOutOfSight()
    end
    return
  end
  local ow = ctx.overworld
  if not (ow and ow.syncObjectVisibility and ow.map and ow.map.def) then return end
  if not ctx.mapCallback and require("src.core.GameVersion").isGen2() then
    return
  end
  -- ...AND ON A SINNOH / JOHTO CARTRIDGE THE SAME, for the same reason.
  -- ScrCmd_SetFlag / ClearFlag write the save's flag array and nothing else;
  -- the live object only goes with HidePerson, comes with ShowPerson, or is
  -- re-derived by the next map load (Field_InitMapObjectsFromZoneEventData).
  -- The map's own ON_TRANSITION / ON_LOAD / ON_RESUME are the exception, as
  -- above: the cartridge runs them before the objects are built, and here
  -- they run after, so Gen4ScriptVM marks them `mapCallback`.
  --
  -- Ilex Forest is the report: the Cut master's HM01 scene ends with eight
  -- SetFlags (FLAG_HIDE_ILEX_CUT_MASTER, _APPRENTICE, both Farfetch'd ...)
  -- and NO HidePerson, so on the cartridge he, the apprentice and both birds
  -- stay on screen for his last line and the player walks away from them.
  -- Synced here, all four vanished mid-scene and he spoke from an empty tile.
  if not ctx.mapCallback and require("src.core.GameVersion").isGen4() then
    return
  end
  local objects = ow.map.def.objects
  if type(objects) ~= "table" then return end
  for _, obj in ipairs(objects) do
    if obj.eventFlag == name then
      pcall(function() ow:syncObjectVisibility(obj) end)
    end
  end
end

-- Adventure Red's shared "starts hidden" flag: cleared, the next map loads with its hidden actors standing
-- (OverworldController reads this); set again, they are hidden as usual.
local function placeholderFlag(ctx, name, shown)
  if name == "FLAG_G3_0020" and require("src.core.GameVersion").get() == "adventure_red" then
    ctx.save.gen3PlaceholderShown = shown
  end
end

function Commands.set_flag(ctx, name)
  placeholderFlag(ctx, name, nil)
  if name == FLASH_FLAG then ctx.save.flashLit = true end
  Flags.set(ctx.save, name)
  refreshPlayerForm(ctx, name)
  syncFlagObjects(ctx, name)
end

function Commands.clear_flag(ctx, name)
  placeholderFlag(ctx, name, true)
  if name == FLASH_FLAG then ctx.save.flashLit = nil end
  Flags.clear(ctx.save, name)
  refreshPlayerForm(ctx, name)
  syncFlagObjects(ctx, name)
end

function Commands.check_flag(ctx, name)
  ctx.lastCheck = flagValue(ctx, name)
end

function Commands.check_item(ctx, itemId)
  ctx.lastCheck = (ctx.save.inventory[itemId] or 0) > 0
end

-- check_dex_owned <n>: lastCheck = the player owns at least n species
-- (the CountSetBits-over-wPokedexOwned gate in Yellow's OaksLabOak1Text)
function Commands.check_dex_owned(ctx, n)
  local owned = 0
  for _ in pairs(ctx.save.pokedex and ctx.save.pokedex.owned or {}) do
    owned = owned + 1
  end
  ctx.lastCheck = owned >= (n or 1)
end

-- dex_rating: DisplayDexRating (engine/events/pokedex_rating.asm) --
-- Oak's seen/owned tally plus the per-decade rating line; blocks until
-- the box closes.  Headless-safe no-op without an overworld.
function Commands.dex_rating(ctx)
  local ow = ctx.overworld
  if not ow then return end
  local runner = ctx.runner
  ow:dexRating(function() runner:resume() end)
  runner:yield()
end

function Commands.jump_if_true(ctx, target)
  if ctx.lastCheck then return target end
end

function Commands.jump_if_false(ctx, target)
  if not ctx.lastCheck then return target end
end

-- give_item <itemId> [count] [gotText]: adds to the bag, plays the gift
-- jingle and shows the "got item!" box.  pokered's GiveItem (home/
-- give.asm) copies the item name to wStringBuffer and every gift script
-- then prints a text ending "<PLAYER> got\n<item>!" with
-- sound_get_item_1/sound_get_key_item.  gotText picks that per-script
-- text (label or literal; {RAM:wStringBuffer} becomes the item name);
-- pass false when the script shows its own received-text row.
function Commands.give_item(ctx, itemId, count, gotText)
  -- RUN MODES: FIELD ITEMS & GIFTS (src/runmodes/RunHooks.lua giftItem)
  itemId = require("src.runmodes.RunHooks").giftItem(ctx.game, itemId)
  -- Every gift, once per item, somewhere that survives the session.  When a
  -- script plays its whole "here you go" sequence and the bag stays empty,
  -- this is the line that says which half is at fault: present means the
  -- script reached the gift and the bag is the problem, absent means the
  -- script never got there and a flag or a branch is.
  require("src.core.Probe").say("item", "give %s x%s",
                                tostring(itemId), tostring(count or 1))
  -- the bag can refuse at its configured capacity (20 in vanilla): halt
  -- the script, so later set_flag rows don't burn the gift -- make
  -- room and talk again, like the original (pokered's `jr nc, .bag_full`
  -- skips the received text entirely when AddItemToInventory refuses)
  if not require("src.inventory.Bag").add(
      ctx.save, itemId, count or 1, ctx.game.data) then
    ctx.lastCheck = false
    Commands.show_text(ctx, ctx.game.data.text
      and ctx.game.data.text._BagFullText or Strings("You can't carry\nany more items!"))
    return math.huge
  end
  -- Gen2's `verbosegiveitem` lowers here and reports through wScriptVar, and
  -- every gift script reads it back with `iffalse .BagFull` on the very next
  -- line.  Leaving lastCheck alone left the *preceding* `checkevent
  -- EVENT_GOT_TM..` result standing -- false, since the player has not got it
  -- yet -- so the branch always fired and skipped the `setevent` behind it.
  -- The TM was handed over and never marked, so the Ilex Forest HEADBUTT guy
  -- and every other TM giver paid out again on each talk.
  ctx.lastCheck = true
  local def = ctx.game.data.items[itemId]
  -- GiveItem -> GetItemName + CopyToStringBuffer: the received texts
  -- read the name back out of wStringBuffer
  ctx.game.stringBuffer = def and def.name or itemId
  -- the jingle rides the box -- Sound.play routes fanfares through
  -- Music.duckForFanfare, like PlaySoundWaitForCurrent
  local Sound = require("src.core.Sound")
  local jingle = (def and def.keyItem) and "Get_Key_Item" or "Get_Item1"
  if gotText ~= false then
    -- the gift texts carry the jingle as a trailing text command
    -- (sound_get_item_1 / sound_get_key_item -> home/text.asm
    -- TextCommand_SOUND), so it only fires once the last page has typed
    -- out, blocks on WaitForSoundToFinish, and AfterDisplayingTextID's
    -- button wait runs after it (#374)
    ctx.textOpts = ctx.textOpts or {}
    ctx.textOpts.auto = {
      sound = function() return Sound.play(ctx.game.data, jingle) end,
      wait = true,
    }
    Commands.show_text(ctx, gotText
      or Strings("{PLAYER} got\n%s!", ctx.game.stringBuffer))
  else
    Sound.play(ctx.game.data, jingle)
  end
end

-- take_item <item> [count]: TAKE ALL OF IT OR NONE OF IT, and say which.
--
-- Script_takeitem (Crystal 25:$6466, and Prism's is the same routine byte for
-- byte) opens `xor a / ldh [hScriptVar], a`, calls TakeItem -- which removes
-- nothing unless the bag holds the whole quantity -- and `ret nc` leaves the
-- variable at zero when it did not.  So the command answers a question as well
-- as changing the bag, and the script after it branches on the answer.
--
-- This used to subtract and clamp at zero, which is wrong twice over: it took
-- four sticks of dynamite off a player who needed five and had four, and it
-- left the script variable holding whatever the row before it had put there.
-- Mound Cave's `takeitem DYNAMITE, 5 / siffalse` is the case that shows it --
-- the "there is still dynamite in the cave" arm was unreachable.
function Commands.take_item(ctx, itemId, count)
  local inv = ctx.save.inventory
  local want = count or 1
  local held = inv[itemId] or 0
  if held < want then
    ctx.lastCheck = false
    return
  end
  inv[itemId] = held - want
  if inv[itemId] == 0 then inv[itemId] = nil end
  ctx.lastCheck = true
end

-- start_battle "wild" species level | start_battle "trainer" OPP_CLASS partyIndex
function Commands.start_battle(ctx, kind, a, b, opts)
  local BattleState = require("src.battle.BattleState")
  local runner = ctx.runner
  local battle

  -- WHAT THIS BATTLE COSTS, for the one script that asks afterwards.
  --
  -- Gabby and Ty's interview remarks on whether your Pokemon was hurt,
  -- fainted, was healed or whether you threw a Ball; the cartridge counts all
  -- four in gBattleResults as the battle runs and this port keeps no such
  -- record, so the party and the bag are noted here and read back below.  Two
  -- small tables per Hoenn battle, and nothing at all outside Hoenn.
  local before = nil
  if require("src.core.GameVersion").isGen3() then
    before = require("src.script.Gen3Commands").battleSnapshot(ctx.save)
  end
  if kind == "wild" then
    -- RUN MODES: a scripted wild battle is a static: never randomized
    battle = require("src.runmodes.RunHooks").static(BattleState.newWild, ctx.game, a, b, opts)
    if a == "SNORLAX" then
      require("src.core.Sound").play(ctx.game and ctx.game.data, "Pokeflute")
    end
    if opts and opts.ghost and not battle.dead then battle:makeGhost() end
    -- BATTLE_TYPE_LEGENDARY, which only the three legendary specials set.
    -- The transition reads it (see OverworldState:pushBattleTransition).
    if opts and opts.legendary then battle.legendary = true end
    -- Platinum's Encounter_NewFatefulVsSpeciesAtLevel: the wild Pokemon
    -- carries the fateful-encounter mark (Shaymin, Darkrai)
    if opts and opts.fateful and battle.enemy and battle.enemy.mon then
      battle.enemy.mon.fatefulEncounter = true
    end
  else
    battle = BattleState.newTrainer(ctx.game, a, b)
    -- the beaten trainer's own line, printed on the battle screen before
    -- MoneyForWinningText rather than by the script afterwards
    battle.endBattleText = opts and opts.endBattleText or nil
    battle.endBattleTextNative = opts and opts.endBattleTextNative or nil
    -- r143: the trainer's loss line (Gen 2 winlosstext; src/script/Gen2LossText143.lua)
    if opts and opts.lossText then battle.lossText = opts.lossText end
    -- IS THIS A DOUBLE BATTLE.
    --
    -- On the cartridge this is a bit in gBattleTypeFlags, and it arrives
    -- from two places at once: CreateNPCTrainerParty does
    -- `gBattleTypeFlags |= gTrainers[n].doubleBattle` at 0389BC -- the byte
    -- IS the flag, BATTLE_TYPE_DOUBLE being 1 -- and
    -- BattleSetup_StartTrainerBattle (0B17E0) sets DOUBLE|TRAINER|
    -- TWO_OPPONENTS when two trainers approached together.  Carried onto
    -- the battle here so there is one place that knows, whichever way it
    -- was decided.
    if opts and opts.double then battle.double = true end
    if opts and opts.canLose then battle.canLose = true end
    -- A TAG BATTLE'S PARTNER (src/battle/AllyAI.lua)
    if opts and opts.ally then battle:setAlly(opts.ally) end
    -- BATTLE_TYPE_FRONTIER: no experience (Emerald's Battle Tower)
    if opts and opts.noExp then battle.noExp = true end
    -- BATTLE_TYPE_PALACE: natures choose the moves (src/battle/Gen3Palace.lua)
    if opts and opts.palace then battle.palace = true end
    -- BATTLE_TYPE_ARENA: three turns, then the referee (src/battle/Gen3Arena.lua)
    if opts and opts.arena then require("src.battle.Gen3Arena").install(battle) end
    -- BATTLE_TYPE_FRONTIER: RUN asks whether to forfeit
    if opts and opts.forfeit then battle.forfeitable = true end
    -- ...and the bag stays shut (BattleScript_ActionSelectionItemsCantBeUsed)
    if opts and opts.noItems then battle.noItems = true end
    -- a Frontier battle: frontier.battlesCount rather than the game stats
    if opts and opts.frontier then battle.gen3Frontier = true end
    if battle.trainer and battle.trainer.doubleBattle then battle.double = true end
    -- AND WHO THE OTHER ONE IS, when two walked up together.  The battle
    -- fills its second opponent slot from this trainer's own party rather
    -- than a second one from the first trainer's.
    if opts and opts.trainerBKey then
      battle:addOpponentTrainer(opts.trainerBKey)
    end
    -- ...AND THEN SEND THE SECOND PAIR OUT.
    --
    -- Last, because `double` is only fully decided by the three lines above
    -- -- the constructor cannot know about `opts` and nothing but the
    -- constructor knows the trainer's own doubleBattle byte.  The battle
    -- used to be left flagged as a double with two of its four slots empty
    -- (see BattleState:sendOutSecondPair), which is a field the turn loop
    -- and the layout both believed and the player never saw.
    --
    -- After addOpponentTrainer, so a two-trainer battle keeps the SECOND
    -- trainer's lead on the right rather than having it replaced by the
    -- first trainer's second Pokemon; the call fills only empty slots.
    if battle.sendOutSecondPair then battle:sendOutSecondPair() end
  end
  battle.onFinish = function(result)
    ctx.lastBattleResult = result
    -- PLATINUM'S ESCORTS: a battle not lost with the partner beside you ends
    -- with the party healed (encounter.c, Party_HealAllMembers)
    if battle.ally and battle.ally.escort and result ~= "lose" then
      require("src.script.Gen4Commands").healParty(ctx.save)
    end
    if before then
      local Gen3 = require("src.script.Gen3Commands")
      ctx.lastBattleFacts = Gen3.battleFacts(ctx.save, before,
                                             ctx.game and ctx.game.data)
    end

    -- A GEN 3 TRAINER IS BEATEN WHEN THEIR OWN FLAG IS SET, and on the
    -- cartridge it is the BATTLE SETUP that sets it -- not the script.
    --
    -- 566 scripts in Hoenn run `trainerbattle` and NOT ONE runs
    -- `settrainerflag`; the four that touch a trainer flag CLEAR one, for a
    -- rematch.  So nothing in this port ever marked a trainer beaten, and
    -- trainerDefeated -- which is the whole test for whether they challenge
    -- you -- answered no forever.  Every trainer in the region fought you
    -- again the moment the battle ended, over and over.
    --
    -- Set here rather than in g3_trainer_battle because the flag depends on
    -- the RESULT, and this is the only place the result arrives.
    if result == "win" and kind ~= "wild" and ctx.g3Trainer then
      require("src.script.Gen3Commands").markTrainerBeaten(ctx, ctx.g3Trainer)
      -- ...AND THE SECOND TRAINER, WHEN TWO OF THEM WALKED UP.
      --
      -- Reported from play: "as soon as i step into this 2 dudes, a double
      -- battle starts and after the double battle, i have to battle the top
      -- guy again."
      --
      -- Two spotters are ONE battle against gTrainerBattleOpponent_A and _B,
      -- and the cartridge closes it with SetBattledTrainersFlags -- PLURAL,
      -- and the only caller of GetTrainerBFlag:
      --
      --     if (gTrainerBattleOpponent_B != 0) FlagSet(GetTrainerBFlag());
      --     FlagSet(GetTrainerAFlag());
      --
      -- This port set A's flag alone, so the partner was never marked beaten
      -- -- and since the sight scan skips a trainer only when their own flag
      -- is set, the one who had just lost stood back up and challenged again.
      --
      -- Only the two-opponent case has a B.  A trainer whose own record is a
      -- double (Amy and Liv: one trainer, one team of two) has no partner and
      -- takes the single flag above, which is the `!= 0` test.
      local partner = ctx.gen3PartnerTrainer
      if partner then
        require("src.script.Gen3Commands").markTrainerBeaten(ctx, partner)
        -- gTrainerBattleOpponent_B is cleared once the battle it configured
        -- is over; leaving it set would hand the next battle in the same
        -- script a partner it never had.
        ctx.gen3PartnerTrainer = nil
      end
      -- ...AND PUT THEM IN THE POKeNAV.  RegisterTrainerInMatchCall runs
      -- off the same win the defeat flag does -- no script asks for it --
      -- which is how a route trainer ends up on the MATCH CALL list.  It
      -- refuses until the player has been given Match Call at all.
      require("src.script.Gen3Commands")
        .registerTrainerInMatchCall(ctx, ctx.g3Trainer)
    end

    -- BATTLETYPE_CANLOSE: the script is allowed to carry on after a loss and
    -- branches on the result itself (the Cherrygrove rival).  Recorded so
    -- `reloadmapafterbattle` can tell that case from a real whiteout.
    ctx.lastBattleCanLose = battle.canLose and true or false
    ctx.lastCheck = result == "win"
    -- ...AND THE OUTCOME IS IN VAR_BATTLE_RESULT (0x4013) before they do:
    -- Encounter_GetResult (encounter.c) writes BATTLE_OUTCOME_* there, and a
    -- map's ON_LOAD reads it -- `StaticWildWonOrCaughtCheck <var>, 1`, which
    -- is how Mahogany hideout B2F's generator Electrodes disappear once beaten
    if ctx.save and require("src.core.GameVersion").isGen4() then
      local OUTCOME = { win = 1, lose = 2, draw = 3, caught = 4, run = 5 }
      require("src.script.Gen4Commands").setVar(ctx.save, 0x4013, OUTCOME[result] or 6)
    end
    -- THE FIELD COMES BACK BEFORE THE SCRIPT CARRIES ON (Gen 4): the map's
    -- ON_LOAD / ON_RESUME scripts run now, as the cartridge's field init does
    if ctx.overworld and ctx.overworld.gen4FieldResumed and not battle.g4FieldResumed then
      battle.g4FieldResumed = true
      pcall(ctx.overworld.gen4FieldResumed, ctx.overworld)
    end
    if ctx.overworld then
      -- A map script often follows a trainer battle with its own text.
      -- Keep a level evolution behind that text: otherwise afterBattle
      -- pushes the evolution screen, then this runner resumes and pushes
      -- the trainer's text on top of it.
      if result == "win" then
        ctx.afterScript = ctx.afterScript or {}
        table.insert(ctx.afterScript, function()
          ctx.overworld:afterBattle(result, battle)
        end)
      else
        ctx.overworld:afterBattle(result, battle)
      end
    end
    -- A LOST BATTLE ENDS THE SCRIPT.  On the cartridge CB2_EndScriptedBattle sends a lost battle (one that is not
    -- BATTLE_TYPE_FIRST_BATTLE / CAN_LOSE) to CB2_WhiteOut, which warps to the heal location and never returns to the
    -- script.  This port resumed the script after the whiteout warp, so the rest of the scene played on in the Pokemon
    -- Center or the player's house.  (Adventure Red only: Gen 2 stops its own with `reloadmapafterbattle`.)
    if result == "lose" and not battle.canLose and ctx.overworld
       and require("src.core.GameVersion").get() == "adventure_red" then
      ctx.scriptAbort = true
      local ok, Gen3 = pcall(require, "src.script.Gen3Commands")
      if ok and Gen3 and Gen3.g3_release then pcall(Gen3.g3_release, ctx)
      elseif ctx.overworld.gen3UnfreezeObjects then pcall(ctx.overworld.gen3UnfreezeObjects, ctx.overworld) end
    end
    runner:resume()
  end
  -- Every battle enters through the transition wipe, script-driven ones
  -- included: BattleTransition (engine/battle/battle_transitions.asm:1) runs
  -- from DoBattleTransitionAndInitBattleVariables for all of them, and
  -- GetBattleTransitionID_WildOrTrainer picks the style from the battle kind.
  -- Pushing the BattleState straight onto the stack skipped the wipe
  -- entirely, so every scripted trainer -- gym leaders, the rival, Giovanni --
  -- and every scripted wild battle simply cut to the battle screen.  The
  -- trainer-sight path already went through pushBattle; this one did not.
  if ctx.overworld and ctx.overworld.pushBattle then
    ctx.overworld:pushBattle(battle)
  else
    ctx.game.stack:push(battle)
  end
  runner:yield()
end

function Commands.warp(ctx, mapId, x, y, facing)
  local runner = ctx.runner
  -- A WARP WITH NO DESTINATION IS SKIPPED, NOT PLAYED.
  --
  -- setMap multiplies the coordinates the moment it is called, so a warp
  -- carrying a nil x is not a wrong warp -- it is `attempt to perform
  -- arithmetic on local 'x'` and the game is over. That is a hard crash
  -- caused by ONE mis-sized script command, and the player meets it in the
  -- middle of a cutscene with no way back.
  --
  -- A script instruction the extractor could not read is a fact about the
  -- import, not a reason to take the game down with it: say so and step over
  -- it, the same way an unreadable wild slot is dropped rather than shipped.
  if type(mapId) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then
    require("src.core.Logger").warn(
      "script warp skipped: map=%s x=%s y=%s -- the instruction did not decode",
      tostring(mapId), tostring(x), tostring(y))
    return
  end
  ctx.overworld:startWarpTo(mapId, x, y, facing, function()
    runner:resume()
  end)
  runner:yield()
end

function Commands.wait(ctx, frames)
  ctx.runner.waitingFrames = frames
  ctx.runner:yield()
end

-- `rate` is the movement action's own speed, as a multiplier on the walker's
-- step duration (bigger is slower).  `scriptMove` has taken one all along and
-- Gen 3 has supplied one all along; Gen 4's table simply did not carry it, so
-- every scripted walk in Sinnoh ran at one pace.  Optional, so the three
-- callers that have no opinion are unchanged.
local function walkEntity(ctx, entity, dir, tiles, rate)
  claimMove(ctx, entity)
  local runner = ctx.runner
  ctx.overworld:scriptMove(entity, dir, tiles or 1, function()
    runner:resume()
  end, nil, rate)
  runner:yield()
end

-- PUBLISHED, because Gen 4's `applymovement` walks an entity this file has no
-- verb for: the object is named by its `localID` rather than by the def index
-- `move_npc` takes, and a movement list is a sequence of steps rather than one
-- of them.  Sharing the function rather than reimplementing it keeps the move
-- lock, the yield and the parallel-runner preemption identical.
Commands.walkEntity = walkEntity

-- ...AND THE LOCK ON ITS OWN, for a caller that queues a movement WITHOUT
-- blocking on it.
--
-- Gen 4's `applymovement` does not wait -- the cartridge starts the animation
-- and runs on to `waitmovement` -- so it cannot go through `walkEntity`, which
-- yields. It still needs the same lock and the same parallel-runner
-- preemption, and the only honest way to share those is to publish them rather
-- than to write a second copy that drifts.
Commands.claimMove = claimMove

function Commands.move_player(ctx, dir, tiles)
  walkEntity(ctx, ctx.overworld.player, dir, tiles)
end

function Commands.move_npc(ctx, objIndex, dir, tiles)
  local ow = ctx.overworld
  if not ow then return end
  local npc = ow:npcByIndex(objIndex)
  if npc then walkEntity(ctx, npc, dir, tiles) end
end

-- Walk an NPC to a target cell along the map's walkable grid (BFS, so
-- scripted walks route around furniture instead of clipping through it).
local DIRS4 = { { 0, -1, "up" }, { 0, 1, "down" },
                { -1, 0, "left" }, { 1, 0, "right" } }

-- entities/mover let the walk route around other entities' cells (the
-- player especially), so a scripted NPC never clips through them; the
-- target cell is exempt so an NPC can still walk up onto its goal
local function bfsPath(map, sx, sy, tx, ty, entities, mover)
  local key = function(x, y) return y * 1000 + x end
  local prev = { [key(sx, sy)] = false }
  local queue = { { sx, sy } }
  local qi = 1
  while queue[qi] do
    local cx, cy = queue[qi][1], queue[qi][2]
    qi = qi + 1
    if cx == tx and cy == ty then
      local path = {}
      local k = key(tx, ty)
      while prev[k] do
        table.insert(path, 1, prev[k][3])
        k = key(prev[k][1], prev[k][2])
      end
      return path
    end
    for _, d in ipairs(DIRS4) do
      local nx, ny = cx + d[1], cy + d[2]
      local nk = key(nx, ny)
      local isTarget = nx == tx and ny == ty
      if prev[nk] == nil and map:inBounds(nx, ny)
         and (map:isWalkableCell(nx, ny) or isTarget)
         and (isTarget or not entities
              or not Collision.occupied(entities, nx, ny, mover)) then
        prev[nk] = { cx, cy, d[3] }
        table.insert(queue, { nx, ny })
      end
    end
  end
  return nil
end

function Commands.move_npc_to(ctx, objIndex, tx, ty)
  local ow = ctx.overworld
  if not ow then return end
  local npc = ow:npcByIndex(objIndex)
  if not npc then return end
  local path = bfsPath(ow.map, npc.cellX, npc.cellY, tx, ty, ow.entities, npc)
  if not path then
    Logger.warn("move_npc_to: no path to (%d,%d)", tx, ty)
    return
  end
  local runner = ctx.runner
  local i = 0
  local function step()
    i = i + 1
    if not path[i] then
      runner:resume()
      return
    end
    ow:scriptMove(npc, path[i], 1, step)
  end
  step()
  runner:yield()
end

function Commands.face(ctx, dir)
  if ctx.npc then ctx.npc.facing = dir end
end

-- face an arbitrary map object (by object_event index)
function Commands.face_object(ctx, objIndex, dir)
  local npc = ctx.overworld and ctx.overworld:npcByIndex(objIndex)
  if npc then npc.facing = dir end
end

-- Instantly relocate an NPC (OaksLabCalcRivalMovementScript / SetSpritePosition1).
-- facing is optional.  Headless-safe no-op without an overworld.
-- GSC's `moveobject` writes the loaded map's object_event coordinates, so the
-- disappear/moveobject/appear idiom (Kurt arriving in Slowpoke Well, most
-- cutscene walk-ons) relocates an object that has no live NPC at all.  Record
-- the cell so toggleObject respawns it there instead of at its map-def tile.
function Commands.place_npc(ctx, objIndex, x, y, facing)
  local ow = ctx.overworld
  if not ow then return end
  local obj = ow.map and ow.map.def and ow.map.def.objects
                and ow.map.def.objects[objIndex]
  local key = obj and require("src.world.OverworldController").objectToggleKey(obj)
  if key then
    ow.npcPlacement = ow.npcPlacement or {}
    ow.npcPlacement[key] = { x = x, y = y, facing = facing }
  end
  local npc = ow:npcByIndex(objIndex)
  if not npc then return end
  npc.cellX, npc.cellY = x, y
  npc.px, npc.py = x * 16, y * 16
  npc.moving = false
  npc.targetX, npc.targetY = nil, nil
  if facing then npc.facing = facing end
end

function Commands.face_npc(ctx)
  -- make the player face the talking NPC
  if ctx.npc and ctx.overworld then
    local p = ctx.overworld.player
    local dx, dy = ctx.npc.cellX - p.cellX, ctx.npc.cellY - p.cellY
    if math.abs(dx) > math.abs(dy) then
      p.facing = dx > 0 and "right" or "left"
    else
      p.facing = dy > 0 and "down" or "up"
    end
  end
end

-- Set the player's facing to an explicit direction.  Cutscene runners that
-- have no ctx.npc (e.g. the HALL_OF_FAME room script queued from onEnter)
-- can't use face_player/face_npc to turn the player toward a fixed object,
-- so this mirrors pokered writing wPlayerMovingDirection directly
-- (scripts/HallOfFame.asm HallOfFameOakCongratulationsScript sets
-- PLAYER_DIR_RIGHT before the Oak speech).
function Commands.face_player_dir(ctx, dir)
  if ctx.overworld then ctx.overworld.player.facing = dir end
end

-- Set a plain field on the save table (used for transient one-shot markers
-- consumed by a map's onEnter, e.g. save.pendingHallOfFame handed from the
-- Champions Room warp to the HALL_OF_FAME room cutscene).  Not a flag: it
-- lives outside the event-flag namespace and is cleared on consumption.
-- "mod:key" routes to the owning mod's save.modData namespace instead of
-- the save root, so mod state stays attributable.
function Commands.set_field(ctx, key, value)
  local rest = type(key) == "string" and key:match("^mod:(.+)$")
  if rest then
    local owner = modFieldOwner(ctx)
    local modData = ctx.save.modData
    if not modData then
      modData = {}
      ctx.save.modData = modData
    end
    local bucket = modData[owner]
    if not bucket then
      bucket = {}
      modData[owner] = bucket
    end
    bucket[rest] = value
    return
  end
  ctx.save[key] = value
end

-- Gen2 appear/disappear and the object's event flag are the same switch in the
-- ROM, and objectVisible() lets the flag win over the toggle.  Keep the two in
-- step here or `disappear 7` right after a `clearevent` on that object (the
-- Elm's Lab officer) would be undone the next time the map respawns.
local function syncToggleFlag(ctx, mapId, objName, visible)
  local maps = ctx.game and ctx.game.data and ctx.game.data.maps
  local def = maps and maps[mapId]
  if type(def) ~= "table" or type(def.objects) ~= "table" then return end
  for _, obj in ipairs(def.objects) do
    if obj.name == objName and obj.eventFlag then
      ctx.save.flags[obj.eventFlag] = not visible
      return
    end
  end
end

local function toggleObject(ctx, mapId, objName, visible, skipFlag)
  local save = ctx.save
  save.objectToggles = save.objectToggles or {}
  save.objectToggles[mapId] = save.objectToggles[mapId] or {}
  save.objectToggles[mapId][objName] = visible
  if not skipFlag then syncToggleFlag(ctx, mapId, objName, visible) end
  -- add/remove in place (a full map respawn would reset scripted NPC
  -- positions mid-cutscene)
  local ow = ctx.overworld
  if not ow or ow.map.id ~= mapId then return end
  ow.npcPool = ow.npcPool or {}
  -- A hide/show driven by an event flag (skipFlag) is NOT the ROM's
  -- appear/disappear: pokecrystal's setevent/clearevent only decide whether
  -- LoadMapObjects spawns the object on the NEXT map load, so re-syncing the
  -- live map must not teleport the object back to its object_event cell.
  -- TeamRocketBaseB2F's boss scene does `setevent`/`clearevent` on Lance's own
  -- flag ($06D6) mid-cutscene, which was snapping him back to (5,13) and made
  -- every following applymovement walk him through the walls.
  ow.npcResumeCell = ow.npcResumeCell or {}
  if visible then
    for _, n in ipairs(ow.npcs) do
      if n.def.name == objName then return end
    end
    for _, obj in ipairs(ow.map.def.objects) do
      if obj.name == objName then
        local NPC = require("src.world.NPC")
        local npc = NPC.new(ctx.game.data, mapId, obj)
        local at = (ow.npcPlacement and ow.npcPlacement[objName])
                   or (skipFlag and ow.npcResumeCell[objName])
        if at then
          npc.cellX, npc.cellY = at.x, at.y
          npc.facing = at.facing or npc.facing
          npc.px, npc.py = at.x * 16, at.y * 16
        end
        table.insert(ow.npcs, npc)
        table.insert(ow.entities, npc)
        ow.npcPool[npc.id] = npc
        return
      end
    end
  else
    for i = #ow.npcs, 1, -1 do
      if ow.npcs[i].def.name == objName then
        local n = ow.npcs[i]
        ow.npcResumeCell[objName] =
          { x = n.cellX, y = n.cellY, facing = n.facing }
        ow.npcPool[n.id] = nil
        table.remove(ow.npcs, i)
      end
    end
    for i = #ow.entities, 1, -1 do
      local e = ow.entities[i]
      if e.def and e.def.name == objName then table.remove(ow.entities, i) end
    end
  end
end

function syncEventFlagObjects(ctx, name)
  local ow = ctx.overworld
  if not ow or not ow.map or not ow.map.def then return end
  local mapId = ow.map.id
  local objects = ow.map.def.objects
  if type(objects) ~= "table" then return end
  local OverworldState = require("src.world.OverworldController")
  for _, obj in ipairs(objects) do
    if obj.eventFlag and (name == nil or obj.eventFlag == name) and obj.name then
      toggleObject(ctx, mapId, obj.name,
                   OverworldState.objectVisible(ctx.save, mapId, obj) and true or false,
                   true)
    end
  end
end

-- What LoadMapObjects does for the flags: re-spawn/despawn every event-flag
-- object on the live map.  Driven by refreshmap/reloadmap, never by setevent.
function Commands.reload_map_objects(ctx)
  syncEventFlagObjects(ctx, nil)
end

function Commands.show_object(ctx, mapId, objName)
  toggleObject(ctx, mapId, objName, true)
end

function Commands.hide_object(ctx, mapId, objName)
  toggleObject(ctx, mapId, objName, false)
end

function Commands.play_sound(ctx, soundId)
  require("src.core.Sound").play(ctx.game.data, soundId)
end

-- play_once <songId>: one-shot jingle (Music_PkmnHealed, etc.); blocks
-- until it finishes so heal-rest scripts (Mom, captain text_asm) match
-- Gen1's wait-on-channel loop.  The map theme resumes when it ends
-- (Music.playOnce / pendingRestore).
function Commands.play_once(ctx, songId)
  local Music = require("src.core.Music")
  if not Music.playOnce(ctx.game.data, songId) then return end
  local runner = ctx.runner
  runner.waitingCheck = function()
    return not Music.oneShotPlaying()
  end
  runner:yield()
end

-- play_cry <species> [waitForButton]: PlayCry (home/audio.asm).  The
-- text_asm bodies that use it run text_far (a no-button-wait "...@" string)
-- -> PlayCry -> WaitForSoundToFinish, all within the same text ID -- the cry
-- only starts once the box has finished typing, and the box then auto-closes
-- (no A press) the instant the cry finishes, rather than firing immediately
-- alongside the typewriter effect. Script rows run strictly in order, so
-- this stashes the species on ctx for the show_text row that always
-- immediately follows it (Power Plant Zapdos, Seafoam Articuno, Victory
-- Road Moltres, Cerulean Cave Mewtwo battle text) to play once its box is
-- done typing (see show_text's opts.auto).  Headless-safe no-op there.
--
-- waitForButton is the pet-NPC form (scripts/PewterNidoranHouse.asm and
-- scripts/ViridianNicknameHouse.asm: the text prints, then PlayCry,
-- WaitForSoundToFinish, TextScriptEnd).  Nothing is queued behind the cry
-- there, so DisplayTextID's trailing WaitForTextScrollButtonPress still
-- runs and the box holds until A/B like any other NPC line instead of
-- popping itself into a static battle (#247, #251).
function Commands.play_cry(ctx, species, waitForButton)
  ctx.pendingCry = species
  ctx.pendingCryWait = waitForButton or nil
end

-- mark_seen <species>: DisplayPokedex (pokedex.asm) records the species as
-- seen before opening its entry. Map scripts use this for NPC-driven
-- Pokédex previews that do not begin a battle or give the player a Pokémon.
function Commands.mark_seen(ctx, species)
  local dex = ctx.save and ctx.save.pokedex
  if dex then
    dex.seen = dex.seen or {}
    dex.seen[species] = true
  end
end

-- check_battle_result <r1> [r2 ...]: lastCheck = the last scripted
-- battle ended with any of the given results
-- ("win"|"lose"|"run"|"caught"), for branches like
-- Route12SnorlaxPostBattleScript's `ld a, [wBattleResult] / cp $2`.
function Commands.check_battle_result(ctx, ...)
  ctx.lastCheck = false
  for _, want in ipairs({ ... }) do
    if ctx.lastBattleResult == want then ctx.lastCheck = true end
  end
end

function Commands.heal_party(ctx)
  local Pokemon = require("src.pokemon.Pokemon")
  for _, mon in ipairs(ctx.save.party) do
    Pokemon.heal(mon)
  end
end

-- AskName (engine/menus/naming_screen.asm): yes/no then NamingScreen.
-- AddPartyMon and SendNewMonToBox both offer this.
-- Preserves ctx.lastCheck so GivePokemon's carry is not clobbered by the
-- yes/no result (scripts jump_if_false on give failure afterwards).
local function askNickname(ctx, mon)
  local runner = ctx.runner
  if not runner then return end
  local success = ctx.lastCheck
  local name = ctx.game.stringBuffer
    or (ctx.game.data.pokemon[mon.species]
        and ctx.game.data.pokemon[mon.species].name)
    or mon.species
  -- Prefer the real text label; fall back to the BattleState wording.
  local textId, subs
  if ctx.game.data.text and ctx.game.data.text._DoYouWantToNicknameText then
    textId, subs = "_DoYouWantToNicknameText", { RAM = name }
  else
    textId = Strings("Do you want to\ngive a nickname\nto %s?", name)
  end
  -- opts.choice (TextBox.lua): the YES/NO box rides over the still-visible
  -- question instead of a bare ChoiceBox popping up after an A press
  -- already cleared it (same fix as Commands.ask).
  Commands.show_text(ctx, textId, subs, { choice = function(yes)
    if not yes then
      ctx.lastCheck = success
      runner:resume()
      return
    end
    Screens.push(ctx.game, "NamingScreen", {
      title = Strings("NICKNAME?"), maxLen = 10,
      onDone = function(nick)
        if nick and #nick > 0 then mon.nickname = nick end
        ctx.lastCheck = success
        runner:resume()
      end,
    })
  end })
end

-- give_pokemon <species> <level>: _GivePokemon (engine/events/
-- give_pokemon.asm) -- party first, then the box.  ctx.lastCheck gets
-- the asm's carry: true when the mon was given, false when both the
-- party and every box are full (that .boxFull path leaves the giver's
-- script able to offer again later, e.g. the Celadon Eevee ball).
-- AskName runs for party (AddPartyMon) and box (SendNewMonToBox) when a
-- script runner is present; mods that pre-set gift.nickname skip it.
-- Box deposits also print SentToBoxText (give_pokemon.asm:36-37).
-- skipNickname suppresses the AskName prompt: Yellow's lab Pikachu is
-- added straight through AddPartyMon (pokeyellow scripts/OaksLab.asm
-- OaksLabPlayerReceivedMonText) -- the starter Pikachu keeps its name.
-- `opts` carries the two things a Gen 3 gift has that a Gen 1 or Gen 2 one
-- does not: a HELD ITEM (`givemon species, level, item`) and whether the gift
-- is an EGG (`giveegg species`).  Both were being passed in the wrong slot --
-- the item went in as `skipNickname`, which quietly suppressed the naming
-- prompt AND dropped the item, and the egg flag went in as a fifth argument
-- this function did not take, so every egg in Hoenn hatched into an ordinary
-- level-5 Pokemon the moment it was handed over.
function Commands.give_pokemon(ctx, species, level, skipNickname, opts)
  -- Native mods can transform a gift before the Pokémon object is created.
  -- This is intentionally an event rather than a special-case starter hook:
  -- mods can use the same seam for story gifts, fossils, or custom scripts.
  -- RUN MODES: a randomized-starters save's first mon (src/runmodes/RunHooks.lua)
  species = require("src.runmodes.RunHooks").giftSpecies(ctx.game, species, opts)
  local gift = { ctx = ctx, species = species, level = level }
  if ctx.game.mods then
    ctx.game.mods.events:emit("pokemon.before_give", gift)
    species, level = gift.species, gift.level
  end
  local Pokemon = require("src.pokemon.Pokemon")
  local Party = require("src.pokemon.Party")
  local Boxes = require("src.pokemon.Boxes")
  local mon = Pokemon.new(ctx.game.data, species, level)
  if gift.nickname then mon.nickname = gift.nickname end
  if opts and opts.heldItem then mon.item = opts.heldItem end
  if opts and opts.egg then
    -- an EGG is not a Pokemon with a flag on it: it does not battle, it is
    -- not named, and it counts down steps rather than experience
    mon.isEgg = true
    mon.eggSteps = require("src.pokemon.DayCare").eggSteps(ctx.game.data, species)
    skipNickname = true
  end
  ctx.game.stringBuffer = ctx.game.data.pokemon[species].name or species
  if require('src.core.GameVersion').isGen2() then
    ctx.game.stringBuffers=ctx.game.stringBuffers or {}
    ctx.game.stringBuffers[1]=ctx.game.stringBuffer
  end
  ctx.pendingPokemonName = species
  -- GIVEN: a gift, a starter or an egg.  An EGG has no met level yet -- the
  -- cartridge writes zero when it HATCHES, and zero is what makes the memo
  -- say "hatched at" instead of "met at" -- so it is left unstamped here and
  -- the hatch fills it in.
  local BattleStateMod = require("src.battle.BattleState")
  BattleStateMod.stampOT(ctx.save, mon, not mon.isEgg and {
    level = mon.level,
    location = BattleStateMod.metHere(ctx.game),
  } or nil)
  require('src.pokemon.Gen4Origin').stamp(ctx.game,mon,mon.isEgg and 'egg' or 'met',
    BattleStateMod.metHere(ctx.game))
  local addedToParty = Party.add(ctx.save.party, mon)
  local boxNum = nil
  if not addedToParty then
    boxNum = Boxes.deposit(ctx.save, mon)
    if not boxNum then
      ctx.lastCheck = false
      return
    end
  end
  local dex = ctx.save.pokedex
  pcall(function() require('src.pokemon.Gen4UnownOrder').record(ctx.game,species,mon) end)
  if dex then
    dex.seen[species] = true
    dex.owned[species] = true
  end
  require('src.pokemon.Gen4Forms').record(ctx.game,species,mon)
  ctx.lastCheck = true
  ctx.addedToParty = addedToParty
  require('src.pokemon.Gen4PoketchState').remember(ctx.game, mon)
  ctx.boxNum = boxNum
  -- AskName: both AddPartyMon and SendNewMonToBox; skip mod-set nicks
  -- and callback-style callers with no script runner to yield on.
  if not gift.nickname and not skipNickname and ctx.runner then
    askNickname(ctx, mon)
  end
  if boxNum then
    local name = mon.nickname
      or (ctx.game.data.pokemon[species] and ctx.game.data.pokemon[species].name)
      or species
    ctx.game.boxMonNicks = name
    ctx.game.stringBuffer = tostring(boxNum)
    if require('src.core.GameVersion').get() == "adventure_red" then
      -- ScrCmd_givemon says nothing: the script reads VAR_RESULT and does its own talking.  This label is Gen 1's, and
      -- the box printed its name ("SentToBoxText") when Cinnabar's machine revived a fossil into the PC.
    elseif ctx.runner then
      Commands.show_text(ctx, "_SentToBoxText")
    else
      local TextBox = require("src.render.TextBox")
      local raw = ctx.game.data.text and ctx.game.data.text._SentToBoxText
      ctx.game.stack:push(TextBox.new(ctx.game, raw or (
        Strings(
          "There's no more\nroom for POKéMON!\v%s was\vsent to POKéMON\vBOX %s on PC!",
          name, boxNum)),
        function() end))
    end
  end
end

function Commands.give_money(ctx, amount)
  ctx.save.money = math.max(0, ctx.save.money + amount)
end

-- Point LAST_MAP exits at an outdoor door (pokered wLastMap).  Keeps the
-- live overworld memory in sync so a scripted home warp from the HoF PC
-- does not leave Red's house mats aimed at Indigo Plateau (#103).
function Commands.remember_outdoor(ctx, mapId, x, y)
  local outdoor = { id = mapId, x = x, y = y }
  ctx.save.lastOutdoor = outdoor
  if ctx.overworld and ctx.overworld.rememberOutdoor then
    ctx.overworld:rememberOutdoor(mapId, x, y)
  elseif ctx.overworld then
    ctx.overworld.lastOutdoor = outdoor
  end
end

-- Hall of Fame: snapshot the winning party (SaveHallOfFameTeams inside
-- AnimateHallOfFame), run the induction showcase and the end credits,
-- autosave while THE END is up, then soft-reset to the title -- the whole
-- predef HallOfFamePC + tail of HallOfFameResetEventsAndSaveScript
-- (engine/movie/hall_of_fame.asm, engine/movie/credits.asm,
-- scripts/HallOfFame.asm).
--
-- Departure from pokered: CONTINUE lands in the NewGameWarp bedroom with
-- a healed party and lastOutdoor on Pallet Town, instead of remaining
-- softlocked in HALL_OF_FAME with LAST_MAP still aimed at Indigo (#103).
function Commands.record_hall_of_fame(ctx)
  ctx.save.hallOfFame = ctx.save.hallOfFame or {}
  local entry = {}
  for _, mon in ipairs(ctx.save.party) do
    -- (r158: the OT ID, DVs and gender the Gen 2 induction prints)
    table.insert(entry, { species = mon.species, level = mon.level, otId = mon.otId, dvs = mon.dvs, gender = mon.gender,
                          nickname = mon.nickname })
  end
  table.insert(ctx.save.hallOfFame, entry)
  local runner = ctx.runner
  local game = ctx.game
  Screens.push(game, "HallOfFame", function()
    -- the end credits roll after the induction (engine/movie/credits.asm)
    Screens.push(game, "Credits", function()
      runner:resume()
    end, function()
      -- THE END is on screen: heal, place the player at post-game home,
      -- retarget LAST_MAP, then SaveGameData.  (E4 room-script/event
      -- resets that precede the save in pokered are the Indigo lobby's
      -- re-entry reset here, data/scripts/story6.lua.)
      local SaveData = require("src.core.SaveData")
      local Pokemon = require("src.pokemon.Pokemon")
      local boot = game.data.field and game.data.field.boot or {}
      for _, mon in ipairs(ctx.save.party or {}) do
        Pokemon.heal(mon)
      end
      SaveData.applyPostGameHome(ctx.save, boot)
      if game.overworld then
        game.overworld.lastOutdoor = ctx.save.lastOutdoor
      end
      local saveAllowed = true
      if game.writeSave then saveAllowed = game:writeSave() ~= false end
      -- writeSave's captureSave re-stamps the live HALL_OF_FAME coords;
      -- re-apply home and persist so CONTINUE resumes in the bedroom.
      SaveData.applyPostGameHome(ctx.save, boot)
      -- A tool session may veto Game:writeSave to keep its in-memory run
      -- isolated from the player's real save.  The relocation write is part
      -- of that same save operation and must honor the same decision.
      if saveAllowed then SaveData.save(ctx.save) end
    end)
  end)
  runner:yield()
  -- after the A/B press on THE END the script does `jp Init`: a soft
  -- reset through the boot sequence -- copyright card + attract movie,
  -- then the title screen (the same path Game:load boots through)
  require("src.core.Music").stop()
  while game.stack:top() do game.stack:pop() end
  local okIntro = pcall(Screens.push, game, "IntroMovie", function()
    if game.makeTitleState then game.stack:push(game:makeTitleState()) end
  end)
  if not okIntro and game.returnToTitle then
    game:returnToTitle()
  end
end

-- The Viridian old man's catch tutorial (scripts/ViridianCity.asm
-- BATTLE_TYPE_OLD_MAN): a demo wild battle where the old man throws
-- one POKé BALL; nothing is kept.
function Commands.old_man_demo(ctx)
  local BattleState = require("src.battle.BattleState")
  local runner = ctx.runner
  local om = ctx.game.data.field.oldManBattle or { species = "WEEDLE", level = 5 }
  local battle = require("src.runmodes.RunHooks").quiet(BattleState.newWild, ctx.game, om.species, om.level)
  battle:makeOldManDemo()
  battle.onFinish = function() runner:resume() end
  -- InitWildBattle calls DoBattleTransitionAndInitBattleVariables
  -- unconditionally (core.asm:6699) -- there is no BATTLE_TYPE_OLD_MAN
  -- special case -- so the catch tutorial gets the wipe like any other
  -- wild battle
  if ctx.overworld and ctx.overworld.pushBattle then
    ctx.overworld:pushBattle(battle)
  else
    ctx.game.stack:push(battle)
  end
  runner:yield()
end

-- Static overworld encounters (Snorlax, the legendary birds, Mewtwo):
-- a wild battle; the object disappears unless the player loses
-- (blackout).  beatFlag, when given, is the EVENT_BEAT_* event set by
-- EndTrainerBattle (home/trainers.asm) on ANY non-blackout end -- win,
-- catch or flee alike -- which is why a fled legendary never returns.
function Commands.static_battle(ctx, species, level, beatFlag)
  Commands.start_battle(ctx, "wild", species, level)
  local result = ctx.lastBattleResult
  if result ~= "lose" then
    if beatFlag then Flags.set(ctx.save, beatFlag) end
    if ctx.npc and ctx.npc.def.name and ctx.overworld then
      toggleObject(ctx, ctx.overworld.map.id, ctx.npc.def.name, false)
    end
  end
end

-- Open a mart by TEXT constant (used by scripts that mix dialogue with
-- shopping, like the Viridian clerk's parcel handout).
function Commands.open_mart(ctx, textConst)
  local ow = ctx.overworld
  local entry = ctx.game.data:textEntry(ow.map.def.label, textConst)
  if not entry or not entry.mart then
    Logger.warn("open_mart: no mart on %s/%s", ow.map.def.label, tostring(textConst))
    return
  end
  local runner = ctx.runner
  Screens.push(ctx.game, "ShopMenu", entry.mart, function()
    runner:resume()
  end)
  runner:yield()
end

-- Rival battles pick the party from the player's starter choice
-- (parties are ordered by the rival's own starter; see parties.asm):
-- player CHARMANDER -> base+0, SQUIRTLE -> base+1, BULBASAUR -> base+2.
-- offsets (flag -> party offset) lets a modded roster remap the pick;
-- field.starterCounterpicks is the data-side default when stamped.
-- Yellow's rival parties key off wRivalStarter (save.rivalStarter,
-- 1 JOLTEON / 2 FLAREON / 3 VAPOREON -- set in oaks_lab_yellow.lua), not
-- the player's starter counterpick.  Keyed by the Red call-site party so
-- the shared story scripts need no version branches:
--   Route 22 #1  RIVAL1 4  -> party 2 (fixed; Route22Script_50ed6), and
--     a win upgrades FLAREON to JOLTEON (Route22Rival1AfterBattleScript)
--   Cerulean     RIVAL1 7  -> party 3 (fixed; CeruleanCity.asm:143)
--   S.S. Anne    RIVAL2 1  -> party 1 (fixed; SSAnne2F.asm:98)
--   Tower 2F     RIVAL2 4  -> 1 + starter (PokemonTower2F.asm:148)
--   Silph 7F     RIVAL2 7  -> 4 + starter (SilphCo7F.asm:185)
--   Route 22 #2  RIVAL2 10 -> 7 + starter (Route22Script_50ee1)
--   Champion     RIVAL3 1  -> 0 + starter (ChampionsRoom.asm:69)
local YELLOW_RIVAL_PARTIES = {
  OPP_RIVAL1 = {
    [4] = { party = 2, upgradeOnWin = { from = 2, to = 1 } },
    [7] = { party = 3 },
  },
  OPP_RIVAL2 = {
    [1] = { party = 1 }, [4] = { base = 1 },
    [7] = { base = 4 }, [10] = { base = 7 },
  },
  OPP_RIVAL3 = { [1] = { base = 0 } },
}

function Commands.rival_battle(ctx, oppClass, baseParty, offsets)
  local GameVersion = require("src.core.GameVersion")
  if GameVersion.isYellow() then
    local spec = YELLOW_RIVAL_PARTIES[oppClass]
      and YELLOW_RIVAL_PARTIES[oppClass][baseParty]
    if spec then
      local starter = ctx.save.rivalStarter or 1
      local party = spec.party or (spec.base + starter)
      Commands.start_battle(ctx, "trainer", oppClass, party)
      if spec.upgradeOnWin and ctx.lastBattleResult == "win"
         and ctx.save.rivalStarter == spec.upgradeOnWin.from then
        ctx.save.rivalStarter = spec.upgradeOnWin.to
      end
      return
    end
  end
  offsets = offsets
    or (ctx.game.data.field and ctx.game.data.field.starterCounterpicks)
  local offset = 0
  if offsets then
    for flag, mapped in pairs(offsets) do
      if Flags.get(ctx.save, flag) then offset = mapped break end
    end
  elseif Flags.get(ctx.save, "EVENT_CHOSE_SQUIRTLE") then
    offset = 1
  elseif Flags.get(ctx.save, "EVENT_CHOSE_BULBASAUR") then
    offset = 2
  end
  Commands.start_battle(ctx, "trainer", oppClass, baseParty + offset)
end

-- In-game trades (engine/events/in_game_trades.asm DoInGameTradeDialogue;
-- table from data/events/trades.asm via field.trades).  The NPC wants
-- trades[index].give and hands over trades[index].get.  doneFlag is this
-- trade's wCompletedInGameTradeFlags bit under a port name (FLAG_TEST
-- before the offer -> after-trade text; FLAG_SET on completion), so each
-- trade happens exactly once.  Each trade's dialogset (1..3) picks the
-- _WannaTrade<N>/_NoTrade<N>/_WrongMon<N>/_Thanks<N>/_AfterTrade<N> text
-- family (TradeTextPointers1/2/3).
function Commands.trade(ctx, tradeIndex, doneFlag)
  local trade = ctx.game.data.field.trades[tradeIndex]
  if not trade then
    Logger.warn("trade: no trade %s", tostring(tradeIndex))
    return
  end
  local data = ctx.game.data
  local wantName = data.pokemon[trade.give] and data.pokemon[trade.give].name or trade.give
  local getName = data.pokemon[trade.get] and data.pokemon[trade.get].name or trade.get
  local dialogset = trade.dialogset or 1 -- older generated data: casual
  -- a trade record may carry explicit text-label overrides (texts.wannaTrade
  -- and friends); the dialogset families stay the defaults
  local texts = trade.texts or {}
  local subs = {
    ["RAM:wInGameTradeGiveMonName"] = wantName,
    ["RAM:wInGameTradeReceiveMonName"] = getName,
  }
  local function say(label)
    Commands.show_text(ctx, label, subs)
  end
  if doneFlag and Flags.get(ctx.save, doneFlag) then
    say(texts.afterTrade or "_AfterTrade" .. dialogset .. "Text")
    return
  end
  Commands.ask(ctx, texts.wannaTrade or "_WannaTrade" .. dialogset .. "Text", subs)
  if not ctx.lastCheck then
    say(texts.noTrade or "_NoTrade" .. dialogset .. "Text")
    return
  end
  -- InGameTrade_DoTrade: DisplayPartyMenu -- the player picks which mon
  -- to hand over; backing out reuses the no-trade text, a mon of the
  -- wrong species gets the wrong-mon text
  local party = ctx.save.party
  local runner = ctx.runner
  local picked
  Screens.push(ctx.game, "PartyMenu", {
    pickOnly = true,
    onCancel = function() runner:resume() end,
    onSwitch = function(mon)
      picked = mon
      runner:resume()
    end,
  })
  runner:yield()
  if not picked then
    say(texts.noTrade or "_NoTrade" .. dialogset .. "Text")
    return
  end
  if picked.species ~= trade.give then
    say(texts.wrongMon or "_WrongMon" .. dialogset .. "Text")
    return
  end
  local slot
  for i, mon in ipairs(party) do
    if mon == picked then slot = i break end
  end
  if not slot then return end -- unreachable: picked came from the party
  if doneFlag then Flags.set(ctx.save, doneFlag) end
  say(texts.connectCable or "_ConnectCableText")
  local Pokemon = require("src.pokemon.Pokemon")
  local sent = party[slot]
  -- the received mon keeps the sent mon's level (wCurEnemyLevel) and,
  -- like RemovePokemon + AddPartyMon, joins at the end of the party
  local newMon = Pokemon.new(data, trade.get, sent.level)
  newMon.nickname = trade.nickname
  newMon.traded = true -- boosted exp + Name Rater refusal (different OT)
  newMon.ot = "TRAINER" -- InGameTrade_TrainerString
  newMon.otId = (love.math and love.math.random or math.random)(0, 65535)
  table.remove(party, slot)
  table.insert(party, newMon)
  local dex = ctx.save.pokedex
  if dex then
    dex.seen[trade.get] = true
    dex.owned[trade.get] = true
  end
  -- InternalClockTradeAnim (engine/movie/trade.asm)
  Screens.push(ctx.game, "TradeAnim", {
    sent = sent, received = newMon,
    enemyName = "TRAINER",
    playerOt = ctx.save.player.name,
    playerOtId = sent.otId or ctx.save.player.id,
    enemyOtId = newMon.otId,
    onDone = function() runner:resume() end,
  })
  runner:yield()
  -- TradedForText (sound_get_key_item) then the dialogset's thanks
  require("src.core.Sound").play(data, "Get_Key_Item")
  say(texts.tradedFor or "_TradedForText")
  say(texts.thanks or "_Thanks" .. dialogset .. "Text")
end

-- ------- script v2 verbs: the promoted raw-Lua cutscene vocabulary

-- label <name>: jump target, pre-scanned by the runner; no-op here
function Commands.label() end

-- emote <target> <bubble> [frames]: the emotion-bubble hold
-- (engine/overworld/emotion_bubbles.asm).  target is "player", an object
-- index, or nil for the talking NPC; bubble names index
-- data.field.emotionBubbles.bubbles; blocks frames (default 60, the
-- trainer-sight hold).
local EMOTE_BUBBLES = { shock = 1, question = 2, happy = 3 }

function Commands.emote(ctx, target, bubble, frames)
  local ow = ctx.overworld
  if not ow then return end
  local entity
  if target == "player" then
    entity = ow.player
  elseif type(target) == "number" then
    entity = ow:npcByIndex(target)
  else
    entity = ctx.npc
  end
  if not entity then return end
  local runner = ctx.runner
  ow.emote = {
    npc = entity, frames = frames or 60,
    bubble = EMOTE_BUBBLES[bubble] or (type(bubble) == "number" and bubble) or 1,
    onDone = function() runner:resume() end,
  }
  runner:yield()
end

-- walk_npc <objIndex|"player"> <dirs> [opts]: chained scriptMove along an
-- explicit direction list; opts.wait = false returns immediately with
-- the movement still running
function Commands.walk_npc(ctx, objIndex, dirs, opts)
  local ow = ctx.overworld
  if not ow then return end
  local entity = objIndex == "player" and ow.player or ow:npcByIndex(objIndex)
  if not entity then return end
  claimMove(ctx, entity)
  local runner = ctx.runner
  local wait = not (opts and opts.wait == false)
  local yielded, finished = false, false
  local i = 0
  local function step()
    i = i + 1
    if not dirs[i] then
      finished = true
      if wait and yielded then runner:resume() end
      return
    end
    ow:scriptMove(entity, dirs[i], 1, step)
  end
  step()
  if wait and not finished then
    yielded = true
    runner:yield()
  end
end

-- march_in_place <objIndex> <on>: toggle the walk-in-place state
-- (NPC_CHANGE_FACING, movement.asm); the overworld re-arms the cycle
-- while the toggle stays set.  Non-blocking, so ambient parallel
-- scripts can leave an NPC fidgeting.
function Commands.march_in_place(ctx, objIndex, on)
  local ow = ctx.overworld
  if not ow then return end
  local npc = ow:npcByIndex(objIndex)
  if not npc then return end
  ow.marchers = ow.marchers or {}
  ow.marchers[npc] = on and true or nil
end

-- play_music <songId> [opts]: switch map music now; opts.keep marks it
-- to survive the next warp (the story files' keepMusic idiom)
function Commands.play_music(ctx, songId, opts)
  require("src.core.Music").play(ctx.game.data, songId)
  if opts and opts.keep and ctx.overworld then
    ctx.overworld.keepMusicOnce = true
  end
end

function Commands.stop_music(ctx)
  require("src.core.Music").stop()
end

-- play_default_music: PlayDefaultMusic -- resume the current map's own
-- theme (data.audio.mapSongs) after a cutscene override, keeping the
-- bike/surf substitution rules.  Headless-safe no-op without an overworld.
function Commands.play_default_music(ctx)
  local ow = ctx.overworld
  if not ow then return end
  require("src.core.Music").playMap(ctx.game.data, ow.map.id,
                                    ctx.save and ctx.save.onBike,
                                    ow.player and ow.player.surfing)
end

-- replace_block <bx> <by> <blockId>: the Cut-tree/card-key-door idiom,
-- on the current map
function Commands.replace_block(ctx, bx, by, blockId)
  if ctx.overworld then ctx.overworld:replaceBlock(bx, by, blockId) end
end

-- set_tile_anim <anim|false>: override the current tileset's animation
-- ("TILEANIM_WATER"; false stops it) until the next map change restores
-- the record (setMap)
function Commands.set_tile_anim(ctx, anim)
  local ow = ctx.overworld
  if not ow then return end
  local tileset = ow.map.tileset
  if not ow.tileAnimOverride then
    ow.tileAnimOverride = { tileset = tileset, animation = tileset.animation }
  end
  tileset.animation = anim or nil
  if ow.map.renderer then ow.map.renderer:rebuild() end
end

-- text_opts <opts>: TextBox options for the NEXT show_text only; auto =
-- true is the plain no-button-wait box, overlap folds under auto
function Commands.text_opts(ctx, opts)
  ctx.textOpts = opts
end

-- push_screen <screenId> [args]: instantiate through the screens
-- registry and block until the screen pops itself
function Commands.push_screen(ctx, screenId, args)
  -- RUN MODES: Oak's StarterDex shows the randomized starter
  if screenId == "DexEntryMenu" and type(args) == "table" and args.forceOwned
     and ctx.game.save and ctx.game.save.runModes then
    local shown = require("src.runmodes.RunHooks").introShown(ctx.game, args.species)
    if shown ~= args.species then
      local copy = {}
      for k, v in pairs(args) do copy[k] = v end
      copy.species = shown
      args = copy
    end
  end
  local screens = ctx.game.data.screens
  local known = screens and screens[screenId] ~= nil
  if not known then
    -- builtin engine screens (src/ui/<id>.lua) resolve through Screens too
    known = pcall(Screens.get, ctx.game, screenId)
  end
  if not known then
    error(("push_screen: unknown screen '%s'"):format(tostring(screenId)), 0)
  end
  local runner = ctx.runner
  local stack = ctx.game.stack
  local state = Screens.push(ctx.game, screenId, args)
  runner.waitingCheck = function()
    for _, live in ipairs(stack.states) do
      if live == state then return false end
    end
    return true
  end
  runner:yield()
end

-- fade "out"|"in" [frames|"white"|"black"] [frames|"white"|"black"]:
-- screen fade without warping (the Transition ramp startWarpTo uses,
-- split in two).  "out" pushes an overlay that stays up; the held state
-- keeps ticking the runner's frame-waits so a script can wait /
-- heal_party / play_once under it.  "in" ramps it away.
-- Color defaults to black (warp-style); "white" matches GBFadeOutToWhite
-- / GBFadeInFromWhite (Mom heal, Silph Co. nurse).  White defaults to
-- 24 frames (3 palettes x 8); black defaults to 12 (Transition).
local FadeOverlay = {}
FadeOverlay.__index = FadeOverlay

function FadeOverlay.new(game, ow, color)
  return setmetatable({
    game = game, ow = ow, alpha = 0, color = color or "black",
  }, FadeOverlay)
end

-- A FADE IS A PALETTE EFFECT, NOT A MODE -- the world keeps running under it.
--
-- The state stack only updates the state on TOP, so while this overlay is up
-- it is the only thing being ticked.  Ticking nothing but the script runner
-- starves the very thing most scripts do behind a fade: MOVE SOMEBODY.  The
-- move queue never steps, `waitmovement` never completes, the map's frame
-- table is never re-asked, and the player is left looking at black with a
-- script that can no longer finish -- which is exactly what Route 101's
-- rescue does (fadescreen, removeobject, setobjectxy, applymovement,
-- waitmovement) three commands after the screen goes dark.
--
-- So pump the field itself.  Only while something is actually driving it: with
-- no script and no queued move there is nothing to advance, and running the
-- field then would hand the player an input frame behind a black screen.
function FadeOverlay:update(dt)
  local ow = self.ow
  if ow then
    local runner = ow.runner
    local busy = (runner and runner.isRunning and runner:isRunning())
      or (ow.scriptMoves and #ow.scriptMoves > 0)
      or (ow.pendingScripts and ow.pendingScripts[1] ~= nil)
      -- -- bwlifts4: ...or Black / White's queued arrival script (0x021,
      -- Gen5PostWarp), which the field starts -- and which brings the
      -- screen back itself (Driftveil's mine lift: 0x1B5 in S0047)
      or (self.bwFade ~= nil and ow.gen5QueuedEntry ~= nil and ow.map ~= nil
          and (ow.map.id ~= ow.gen5QueuedEntry.from or ow.gen5QueuedEntry.sameMap))  -- bwlifts4
    if busy and ow.update then
      ow:update(dt or 1 / 60)
    elseif runner then
      runner:update()
    end
    -- THE WATCHDOG, because a screen stuck at black is the one failure a
    -- player cannot tell from a crash.
    --
    -- A fade is always meant to be undone by something: the script's own
    -- fade back, the `waitstate` that ends the scene, or the runner when the
    -- script finishes.  If all three miss it, the game is still running --
    -- input is even accepted -- behind a fully opaque rectangle, and the only
    -- report anybody can make is "it went black".  Two seconds of full black
    -- with nothing driving the field is not a beat in either cartridge, so
    -- bring the picture back and say why once.
    if not self.ramp and (self.alpha or 0) >= 1 and not busy then
      self.idleFrames = (self.idleFrames or 0) + 1
      -- -- bwlifts4: A BLACK / WHITE SCRIPT FADE (0x1AE, Gen5FadeCommands) LEFT
      -- DOWN when its script ends is the field's to lift: the cartridge's
      -- master brightness holds until something fades it back, and with the
      -- script gone that is the field coming back (a warp's arrival, a screen
      -- returning) -- INFERRED. So the field brings the picture back at once
      -- (after a few ticks, for an arrival's own scripts to queue), at the
      -- fade's own speed, rather than after the two-second watchdog.
      if self.bwFade and self.idleFrames >= (self.bwFade.grace or 4) then  -- bwlifts4
        self.ramp = { from = self.alpha, to = 0, frames = #self.bwFade.levelsIn, t = 0,
                      levels = self.bwFade.levelsIn }
        self.idleFrames = nil
      elseif self.idleFrames >= 120 then
        Logger.warn("the screen has been faded out for two seconds with no "
                      .. "script running -- fading back in; whatever darkened "
                      .. "it never undid it")
        self.ramp = { from = self.alpha, to = 0, frames = 12, t = 0 }
        self.idleFrames = nil
      end
    else
      self.idleFrames = nil
    end
  end
  local ramp = self.ramp
  if not ramp then return end
  ramp.t = ramp.t + 1
  local k = math.min(1, ramp.t / ramp.frames)
  self.alpha = ramp.from + (ramp.to - ramp.from) * k
  -- -- bwlifts4: a ramp with its own levels (a cartridge's stepped fade)
  if ramp.levels then self.alpha = ramp.levels[math.min(ramp.t, #ramp.levels)] or self.alpha end  -- bwlifts4
  if ramp.t >= ramp.frames then
    self.ramp = nil
    if ramp.to <= 0 then
      -- a box may sit above the overlay; remove in place, not pop
      local states = self.game.stack.states
      for i = #states, 1, -1 do
        if states[i] == self then table.remove(states, i) break end
      end
      self:releaseVeil()
      if ow then ow.fadeOverlay = nil end
    end
    if ramp.onDone then ramp.onDone() end
  end
end

-- ...AND ON THE WHOLE SURFACE'S ORIGIN.  A state with no uiSize is centred as
-- Game Boy furniture (Game:draw's classicOffset), which slid the 240x160
-- rectangle 40 right and 8 down and left an unfaded L down the left and top
-- through Mom's heal.
function FadeOverlay:uiSize()
  return require("src.ui.Theme").uiSize()
end

function FadeOverlay:releaseVeil()
  local r = self.game and self.game.renderer
  if self.ownsVeil and r then r.screenVeil = nil end
  self.ownsVeil = nil
end

function FadeOverlay:draw()
  -- A box above the fade keeps its ink, but the world outside the native UI
  -- surface must still fade. Declare a window matte below the UI as well as
  -- the native rectangle; a world override uses the same composition point.
  local r = self.game and self.game.renderer
  if r and self.game.stack:top() == self then
    r.screenVeil = { self.color == "white" and 1 or 0, self.alpha or 0 }
    self.ownsVeil = true
    return
  end
  self:releaseVeil()
  if r and require("src.core.GameVersion").isAdventureRed() then
    r.sceneMatte = { self.color == "white" and 1 or 0, self.alpha or 0 }
  end
  if self.color == "white" then
    love.graphics.setColor(1, 1, 1, self.alpha)
  else
    love.graphics.setColor(0, 0, 0, self.alpha)
  end
  -- THE WHOLE SCREEN, not the Game Boy's.  Fixed at 160x144 this covered the
  -- top-left five eighths of a GBA surface and left an unfaded L down the
  -- right and along the bottom, which is worse than no fade at all.
  local w, h = require("src.ui.Theme").uiSize()
  love.graphics.rectangle("fill", 0, 0, w, h)
  love.graphics.setColor(1, 1, 1, 1)
end

local function parseFadeArgs(a, b)
  local frames, color
  if type(a) == "string" then
    color = a
    if type(b) == "number" then frames = b end
  elseif type(a) == "number" then
    frames = a
    if type(b) == "string" then color = b end
  end
  color = color or "black"
  if not frames then
    frames = (color == "white") and 24 or 12
  end
  return frames, color
end

function Commands.fade(ctx, dir, framesOrColor, colorOrFrames)
  local ow = ctx.overworld
  if not ow then return end
  local runner = ctx.runner
  local frames, color = parseFadeArgs(framesOrColor, colorOrFrames)
  local overlay = ow.fadeOverlay
  -- A STALE OVERLAY: something emptied or rebuilt the stack (a save load, a
  -- relocation) with `fadeOverlay` still naming a state that is no longer on it.
  -- Nothing ticks that overlay, so its ramp never ends and the script waits for
  -- ever (the Fashion Box fade parked this way).  Forget it and start afresh.
  if overlay and require("src.core.GameVersion").isAdventureRed() then
    local live = false
    for _, state in ipairs(ctx.game.stack.states) do
      if state == overlay then live = true break end
    end
    if not live then
      overlay = nil
      ow.fadeOverlay = nil
    end
  end
  if dir == "out" then
    if not overlay then
      overlay = FadeOverlay.new(ctx.game, ow, color)
      ow.fadeOverlay = overlay
      ctx.game.stack:push(overlay)
    else
      overlay.color = color
    end
    overlay.ramp = { from = overlay.alpha, to = 1, frames = frames, t = 0,
                     onDone = function() runner:resume() end }
    runner:yield()
  elseif dir == "in" then
    if not overlay then return end
    overlay.color = color or overlay.color
    overlay.ramp = { from = overlay.alpha, to = 0, frames = frames, t = 0,
                     onDone = function() runner:resume() end }
    runner:yield()
  end
end

-- -- bwlifts4: fadeStart(ctx, dir, color, levels, bw) -- a fade that does NOT
-- wait (Black / White's 0x1AD..0x1B0 start one and 0x1B1 waits for it,
-- src/script/Gen5FadeCommands.lua): `levels` is the overlay's alpha tick by
-- tick; `bw` (kept on the overlay as `bwFade`) carries the fade-in the field
-- uses when the script leaves the screen down. "in" with no overlay up does
-- nothing, as `fade` does. Answers the overlay (nil when there is none).
function Commands.fadeStart(ctx, dir, color, levels, bw)  -- bwlifts4
  local ow = ctx and ctx.overworld
  if not ow then return nil end
  local overlay = ow.fadeOverlay
  if dir == "out" then
    if not overlay then
      overlay = FadeOverlay.new(ctx.game, ow, color)
      ow.fadeOverlay = overlay
      ctx.game.stack:push(overlay)
    end
  elseif not overlay then
    return nil
  end
  overlay.color = color or overlay.color
  overlay.bwFade = bw
  overlay.idleFrames = nil
  local n = math.max(1, #(levels or {}))
  overlay.ramp = { from = overlay.alpha, to = dir == "out" and 1 or 0, frames = n, t = 0, levels = levels }
  return overlay
end
-- fadeBusy(ow): a fade is still running (0x1B1's wait)
function Commands.fadeBusy(ow)  -- bwlifts4
  local overlay = ow and ow.fadeOverlay
  return overlay ~= nil and overlay.ramp ~= nil
end

-- pan_camera <dx> <dy> <frames> | "reset": offset the world camera by
-- cells over frames (blocking); "reset" snaps back to player-centered
function Commands.pan_camera(ctx, dx, dy, frames)
  local ow = ctx.overworld
  if not ow then return end
  if dx == "reset" then
    ow.cameraPan = nil
    return
  end
  local runner = ctx.runner
  local pan = ow.cameraPan or { ox = 0, oy = 0 }
  ow.cameraPan = pan
  pan.fromX, pan.fromY = pan.ox, pan.oy
  pan.toX, pan.toY = pan.ox + dx * 16, pan.oy + dy * 16
  pan.frames, pan.t = math.max(1, frames or 30), 0
  pan.onDone = function() runner:resume() end
  runner:yield()
end

-- wait_flag <flagName> [timeoutFrames]: yield until the flag is set,
-- re-checked once per frame; lastCheck = true on the flag, false on
-- timeout.  The synchronization primitive for parallel scripts.
function Commands.wait_flag(ctx, flagName, timeoutFrames)
  local runner = ctx.runner
  local remaining = timeoutFrames
  runner.waitingCheck = function()
    if flagValue(ctx, flagName) then return true, true end
    if remaining then
      remaining = remaining - 1
      if remaining <= 0 then return true, false end
    end
    return false
  end
  ctx.lastCheck = runner:yield()
end

-- run_parallel <rowsOrRef> [opts]: start a background script in one of
-- the bounded slots and continue immediately.  rowsOrRef is a row array
-- or "MAP_ID/name" naming a map_scripts `scripts` entry.
function Commands.run_parallel(ctx, rowsOrRef, opts)
  local ow = ctx.overworld
  if not ow or not ow.startParallel then return end
  ow:startParallel(rowsOrRef, { source = ctx.source })
end

-- choice <labels> [opts]: N-way menu (src/ui/Menu); lastChoice =
-- { index, label }, lastCheck = (index == 1).  opts.default preselects,
-- opts.cancel is the index B maps to (default: last).
function Commands.choice(ctx, labels, opts)
  local Menu = require("src.ui.Menu")
  local runner = ctx.runner
  local function pick(index)
    ctx.lastChoice = { index = index, label = labels[index] }
    ctx.lastCheck = index == 1
    runner:resume()
  end
  local items = {}
  for i, label in ipairs(labels) do
    items[i] = { label = label, onSelect = function() pick(i) end }
  end
  local menu = Menu.new(ctx.game, items, {
    onCancel = function() pick((opts and opts.cancel) or #labels) end,
  })
  if opts and opts.default then menu.index = opts.default end
  ctx.game.stack:push(menu)
  runner:yield()
end

-- ------- registry plumbing

-- foreground commands push UI states or lock input and are illegal in
-- parallel scripts; blocking commands may yield the coroutine
Commands.meta = {}
for _, verb in ipairs({ "show_text", "ask", "choice", "start_battle", "warp",
    "open_mart", "trade", "push_screen", "record_hall_of_fame",
    "old_man_demo", "static_battle", "rival_battle", "give_item",
    "give_pokemon", "fade", "pan_camera" }) do
  Commands.meta[verb] = { foreground = true }
end
for _, verb in ipairs({ "show_text", "ask", "choice", "start_battle", "warp",
    "open_mart", "trade", "push_screen", "record_hall_of_fame",
    "old_man_demo", "static_battle", "rival_battle", "give_item",
    "give_pokemon", "wait",
    "wait_flag", "move_player", "move_npc", "move_npc_to", "walk_npc",
    "emote", "fade", "pan_camera", "play_once" }) do
  local meta = Commands.meta[verb] or {}
  Commands.meta[verb] = meta
  meta.blocking = true
end

-- module functions that are not script verbs
local NOT_VERBS = { registerInto = true, resolve = true }

-- what the engine handed the registry, so resolve can tell a mod's
-- override from the untouched self-registration
local registered = {}

-- Dispatch resolution: a merged record a mod changed or added
-- (Data.commands differing from the engine snapshot) wins; otherwise the
-- live module table stays the dispatch target -- the D6 "merge into the
-- live Commands table" contract, which also keeps test doubles honest.
-- A record is the bare handler (the whole vanilla set) or { fn = ...,
-- foreground = ..., blocking = ... }.
function Commands.resolve(data, name)
  if NOT_VERBS[name] then return nil end
  local record = data and data.commands and data.commands[name]
  -- A mod-owned registry record must win even for Gen3 verbs. The lazy
  -- Gen3 fallback below exists only when the registry has no override.
  if record ~= nil and record ~= registered[name] then
    if type(record) == "table" then return record.fn, record end
    if type(record) == "function" then return record, Commands.meta[name] end
  end
  if type(name) == "string" and name:sub(1, 3) == "g3_"
      and type(Commands[name]) == "function" then
    return Commands[name], Commands.meta[name]
  end
  record = Commands[name]
  if type(record) == "table" then return record.fn, record end
  if type(record) ~= "function" then return nil end
  return record, Commands.meta[name]
end

-- every verb in this module is the registry's built-in set; a mod adding a
-- verb registers, a mod replacing one has to say override
function Commands.registerInto(registry, _, owner)
  -- BOTH IMPORTED VOCABULARIES ARE LOADED BEFORE ANYTHING IS COUNTED.
  --
  -- Reported from play, booting EMERALD: "commands already registered:
  -- g4_check_two_alive" -- a Sinnoh verb, crashing a Hoenn cartridge at boot.
  --
  -- `Gen3Commands` and `Gen4Commands` both add their verbs to THIS table and
  -- keep their helpers on their own.  Those requires used to sit BELOW the
  -- general loop, so what the loop saw depended entirely on whether anything
  -- had required the modules yet -- and this function runs again every time
  -- `Loader.load` does, which is once at startup and again for every game
  -- booted from the launcher.
  --
  -- Two different faults came out of that, and only one of them crashed:
  --
  --   SINNOH.  First call: not loaded, the loop missed the 155 `g4_` verbs and
  --   the `g4_` pass below registered them.  Second call: loaded, the loop took
  --   them, and the pass registered them a SECOND time into a registry that had
  --   just taken them.  That is the reported crash, and it needed two boots to
  --   appear, which is why it looked like a cartridge problem.
  --
  --   HOENN, silently.  All 109 of `Gen3Commands`' verbs live on `Commands`,
  --   and the `g3_` pass below reads the MODULE table, which has none of them.
  --   So on a first load they reached the registry only if something else had
  --   already required the module: 219 verbs on the first call and 326 on the
  --   second, in the same process.  Dispatch survived it on `resolve`'s lazy
  --   `g3_` fallback -- which is the only reason this was not a second crash --
  --   but nothing could OVERRIDE a Hoenn verb that was not in the registry.
  --
  -- Requiring both here makes every call identical.
  pcall(require, "src.script.Gen3Commands")
  pcall(require, "src.script.Gen4Commands")
  for verb, fn in pairs(Commands) do
    if type(fn) == "function" and not NOT_VERBS[verb] then
      registry:register(verb, fn, owner)
      registered[verb] = fn
    end
  end
  -- THE TWO PASSES BELOW ARE BACKSTOPS NOW, AND THEY SKIP WHAT IS ALREADY
  -- THERE.  The loop above has taken everything on `Commands`; these catch a
  -- verb a module keeps on its OWN table instead, which `Gen3Commands` was
  -- always assumed to do and never did.  The registry check is the part that
  -- matters: a require moving back down the function must not be able to bring
  -- the double registration back, and a guard that asks the registry cannot be
  -- fooled by load order the way a comment can.
  local okThree, Gen3 = pcall(require, "src.script.Gen3Commands")
  if okThree and type(Gen3) == "table" then
    for verb, fn in pairs(Gen3) do
      if type(fn) == "function" and verb:sub(1, 3) == "g3_"
         and registry:get(verb) == nil then
        registry:register(verb, fn, owner)
        registered[verb] = fn
      end
    end
  end
  local okFour, Gen4 = pcall(require, "src.script.Gen4Commands")
  if okFour and type(Gen4) == "table" then
    for verb, fn in pairs(Gen4) do
      if type(fn) == "function" and verb:sub(1, 3) == "g4_"
         and registry:get(verb) == nil then
        registry:register(verb, fn, owner)
        registered[verb] = fn
      end
    end
  end
end

return Commands
