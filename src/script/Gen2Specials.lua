-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- The rest of the Gen2 SpecialsPointers table.
--
-- Gen2Commands.lua carries the specials the port grew handlers for one at a
-- time -- the phone, the Day-Care, the Bug Contest, the Battle Tower.  This
-- file is the remainder, taken in one pass: every label that Gen2ScriptVM's
-- `L.special` was still falling through to `g2_special` on any of the three
-- cartridges the port imports (Crystal, Gold, Prism).
--
-- Why the fall-through mattered, and not just for the log line: g2_special
-- answers `ctx.lastCheck = false` and leaves `ctx.g2Var` HOLDING WHATEVER THE
-- LAST ROW PUT THERE.  A special standing between a checkevent and its iftrue
-- therefore flipped the branch, and one standing between a `setval` and an
-- `ifequal` let a stale value through.  Roughly half the call sites counted
-- here are the cable club and the mobile adapter, which the port cannot have
-- at all; those now answer a definite 0/false (g2_unavailable) rather than a
-- stale one.
--
-- Loaded for its side effects on the Commands table, like Gen2Commands.

local Commands = require("src.script.Commands")
local Logger = require("src.core.Logger")
local Strings = require("src.core.Strings")

local Gen2Specials = {}

-- wScriptVar plus the `iftrue`/`iffalse` companion the ROM reads off it.
local function answer(ctx, value)
  value = math.floor(value or 0) % 256
  ctx.g2Var = value
  ctx.lastCheck = value ~= 0
  -- Specials answer through wScriptVar, not the Lua return value. The
  -- runner interprets a numeric return as a row jump (zero crashes, one
  -- restarts the script), so even `return answer(...)` must return nil.
end

local function speciesKey(n)
  return string.format("SPECIES_%03d", math.floor(n or 0) % 256)
end

local function speciesNumber(mon)
  if not mon then return 0 end
  if type(mon.species) == "number" then return mon.species end
  return tonumber(tostring(mon.species or ""):match("(%d+)$")) or 0
end

local function speciesName(ctx, species)
  local def = species and (ctx.game.data.pokemon or {})[species]
  return (def and def.name) or tostring(species)
end

local function monName(ctx, mon)
  if not mon then return "POKéMON" end
  return mon.nickname or speciesName(ctx, mon.species)
end

-- A ROM text label if the cartridge actually carries it, otherwise a literal.
-- show_text falls back to printing its argument verbatim when the label
-- misses, so handing it a label the dataset lacks prints the LABEL.
local function line(ctx, label, fallback)
  local text = ctx.game.data and ctx.game.data.text
  if label and text and text[label] then return label end
  return fallback
end

local function say(ctx, label, fallback, subs)
  Commands.show_text(ctx, line(ctx, label, fallback), subs)
end

-- text_ram tokens, filled POSITIONALLY.
--
-- `{RAM:D073}` is wStringBuffer1 -- on CRYSTAL.  Gold's WRAM map is shifted,
-- so the same buffer decodes to a different address and a hard-coded token
-- name matches on one cartridge and silently misses on the other (the
-- Magikarp record sign, which carries two of them, printed the raw token in
-- Gold).  The ROM fills these buffers in the order the line reads them, so
-- filling them in the order they appear is both correct and portable.
local function sayRam(ctx, label, fallback, values)
  local id = line(ctx, label, fallback)
  local text = (ctx.game.data.text or {})[id]
  if type(text) ~= "string" then return Commands.show_text(ctx, id) end
  local index, subs = 0, {}
  for token in text:gmatch("{(RAM:[%w_]+)}") do
    index = index + 1
    if values[index] ~= nil and subs[token] == nil then
      subs[token] = tostring(values[index])
    end
  end
  Commands.show_text(ctx, id, next(subs) and subs or nil)
end

-- opentext/yesorno without the script rows: used by the specials that ask
-- their own question (the tutors, the bank, Buena's prizes).
local function confirm(ctx, label, fallback, subs)
  local runner = ctx.runner
  Commands.show_text(ctx, line(ctx, label, fallback), subs, {
    choice = function(yes) ctx.lastCheck = yes runner:resume() end,
  })
  return ctx.lastCheck
end

-- A blocking list menu.
--
-- Menu:update POPS the menu and only THEN runs the row's onSelect, and it
-- calls opts.onCancel on B alone -- so a script that pushes a Menu and yields
-- has to resume from BOTH paths or it hangs with the menu already gone.  Rows
-- are { label, right, value }; the chosen value comes back, nil for B.
local function menuPick(ctx, rows, opts)
  local runner = ctx.runner
  local chosen, done
  local function finish()
    if done then return end
    done = true
    runner:resume()
  end
  local items = {}
  for index, row in ipairs(rows) do
    items[index] = { label = row.label, right = row.right, onSelect = function()
      chosen = row.value
      finish()
    end }
  end
  opts = opts or {}
  opts.onCancel = finish
  require("src.ui.Screens").push(ctx.game, "Menu", items, opts)
  runner:yield()
  return chosen
end

-- SelectMonFromParty (engine/pokemon/party_menu.asm): the party list in
-- "pick one" mode.  nil means the player backed out with B.
local function pickMon(ctx)
  local game, runner = ctx.game, ctx.runner
  if not (game and runner) then return nil end
  local picked
  require("src.ui.Screens").push(game, "PartyMenu", {
    pickOnly = true,
    onCancel = function() runner:resume() end,
    onSwitch = function(mon) picked = mon runner:resume() end,
  })
  runner:yield()
  return picked
end

-- CheckOwnMonAnywhere (engine/pokemon/search_owned.asm): party OR any box,
-- and the mon has to carry the player's own OT name and ID -- a traded one
-- does not count.  Eggs are skipped: their slot species is the hatchling's.
local function ownsAnywhere(ctx, key)
  local save = ctx.save
  local Party = require("src.pokemon.Party")
  local player = save.player or {}
  local function match(mon)
    if not mon or mon.species ~= key then return false end
    if Party.isEgg(mon) then return false end
    local ownName = mon.ot == nil or mon.ot == player.name
    local ownId = mon.otId == nil or mon.otId == player.id
    return ownName and ownId
  end
  for _, mon in ipairs(save.party or {}) do
    if match(mon) then return true end
  end
  local Boxes = require("src.pokemon.Boxes")
  for _, box in ipairs(Boxes.ensure(save)) do
    for _, mon in ipairs(box) do
      if match(mon) then return true end
    end
  end
  return false
end

-- ---------------------------------------------------------------------------
-- The link cable, the mobile adapter, and Mystery Gift
--
-- Two Game Boys is the one thing a single-player recompilation cannot fake, so
-- every row here is a definite "no".  That is also what the cartridge answers
-- when nothing is plugged in: CheckLinkTimeout_Receptionist, AskMobileOrCable
-- and CheckMobileAdapterStatusSpecial all write 0 to wScriptVar on failure,
-- and the receptionist scripts branch straight back to "please come again".
--
-- 110-odd call sites across Crystal and Gold reach this, so it is by a wide
-- margin the biggest single group in the table.
-- ---------------------------------------------------------------------------

function Commands.g2_unavailable(ctx)
  answer(ctx, 0)
end

-- ---------------------------------------------------------------------------
-- Party and box checks
-- ---------------------------------------------------------------------------

-- CheckFirstMonIsEgg (engine/events/happiness_egg.asm).  Elm's aide and the
-- Day-Care both open with this; unlowered they took the "you're not carrying
-- an EGG" arm even with one in the lead slot.  It also fills the name buffer,
-- which is what the line right after it prints.
function Commands.g2_check_first_mon_egg(ctx)
  local Party = require("src.pokemon.Party")
  local first = (ctx.save.party or {})[1]
  local egg = first ~= nil and Party.isEgg(first)
  ctx.game.stringBuffer = egg and "EGG" or (first and speciesName(ctx, first.species))
  answer(ctx, egg and 1 or 0)
end

-- MonCheck (engine/pokemon/search_owned.asm): does the player own the species
-- in wScriptVar, anywhere, raised themselves?  Seven call sites, all of them
-- NPCs who react to a particular mon.
function Commands.g2_mon_check(ctx)
  answer(ctx, ownsAnywhere(ctx, speciesKey(ctx.g2Var)) and 1 or 0)
end

-- BeastsCheck: Raikou, Entei AND Suicune, all three, same ownership rule.
-- (Eusine in Celadon.)
--
-- ROUND 122: which species (BeastsCheck's three `ld a, species` loads) or,
-- on Polished, which caught bits (the EngineFlags rows on the byte the
-- special reads) come from the import -- field.gen2RomTables.monChecks122
-- (src/import/Gen2Parity122.lua).  With no import the answer is "no".
local function monCheck(ctx, key)
  local t = require("src.import.Gen2RomTables").get(ctx.game, "monChecks122")
  local rule = t and t[key]
  if not rule then
    Logger.warn("g2 %s check: no imported rule (re-import the ROM)", key)
    return answer(ctx, 0)
  end
  if rule.species then
    for _, n in ipairs(rule.species) do
      if not ownsAnywhere(ctx, speciesKey(n)) then return answer(ctx, 0) end
    end
    return answer(ctx, 1)
  end
  local Flags = require("src.script.Gen2Flags")
  for _, idx in ipairs(rule.engineFlags or {}) do
    Commands.check_flag(ctx, Flags.scriptFlag(idx))
    if not ctx.lastCheck then return answer(ctx, 0) end
  end
  return answer(ctx, 1)
end

function Commands.g2_beasts_check(ctx)
  return monCheck(ctx, "beasts")
end

-- ...AND ITS TWO SIBLINGS, which Polished Crystal adds beside it.
--
-- The three are one routine shape over one bitfield.  wPlayerCaught ($DB7B)
-- and a mask, at 12:$4486/$4493/$44A0:
--
--     SpecialBeastsCheck  or $e3 / inc a   -> needs bits 2,3,4
--     SpecialBirdsCheck   or $1f / inc a   -> needs bits 5,6,7
--     SpecialDuoCheck     or $fc / inc a   -> needs bits 0,1
--
-- `or mask / inc a` is nonzero unless every bit the mask does NOT cover is
-- already set, so each answers "all of this group, caught".  Two bits, three
-- bits, three bits -- which is the tower duo, the beasts and the birds, and
-- is how the groups are identified here rather than by guessing at a
-- cartridge-private bit order.
--
-- Answered the same way g2_beasts_check answers: by ownership of the species
-- themselves, which is the question the bitfield exists to record and the one
-- this port can actually see.
--
-- ROUND 122: Polished's own question is the caught BITS, which its scripts
-- set with `setflag` once the mon is caught -- read as those EngineFlags rows
-- (monCheck above), not as ownership of hand-listed species.
function Commands.g2_birds_check(ctx)
  return monCheck(ctx, "birds")
end

function Commands.g2_duo_check(ctx)
  return monCheck(ctx, "duo")
end

-- CheckBattleCaughtResult (12:$44B1): `ld a,[wBattleResult] / and $40 / rlca /
-- rlca` -- bit 6 rotated down to bit 0, so 1 when the last battle ended in a
-- CATCH.  This port already carries that outcome by name.
function Commands.g2_battle_caught(ctx)
  answer(ctx, ctx.lastBattleResult == "caught" and 1 or 0)
end

-- Special_GetOvercastIndex (03:$43AB) hands GetOvercastIndex's answer straight
-- to the script variable, and that routine (03:$522F) returns ZERO for every
-- map group but three -- Azalea/Route 33, Lake of Rage/Route 43 and the
-- stormy beach around Goldenrod -- and only inside those under further flag
-- and time checks.  This port has no overcast model, so 0 is both the honest
-- answer and the one the great majority of the world gives.
function Commands.g2_overcast_index(ctx)
  answer(ctx, 0)
end

-- CheckIfTrendyPhraseIsLucky (03:$43B1) compares the player's six-byte trendy
-- phrase against one fixed phrase and answers 1 only on an exact match.  This
-- port has no trendy phrase to have set, so the match cannot happen and the
-- answer is 0 -- which is what the routine returns for all but one phrase
-- anyway.
function Commands.g2_trendy_phrase_lucky(ctx)
  answer(ctx, 0)
end

-- WarpToSpawnPoint (25:$5707) DOES NOT WARP ANYTHING.
--
-- The whole routine is three instructions:
--
--     ld hl, wStatusFlags2 ($D7E4)
--     res 1, [hl]
--     res 2, [hl]
--
-- It clears two bits and returns -- the warp itself is somebody else's job,
-- and this is the state teardown that has to happen first.  Those two bits
-- are engine-flag rows 17 and 18 on this cartridge (wStatusFlags2 occupies
-- rows 16-23, bits 0-7 in order; see ENGINE_FLAG_NAMES_POLISHED), and row 18
-- is the Bug Contest timer -- which is exactly what a whiteout has to stop.
--
-- Written through the same scriptFlag resolver `setflag` and `clearflag` go
-- through, so the two rows land on the keys a script's own `checkflag` would
-- read back rather than on a name chosen here.
function Commands.g2_warp_to_spawn_point(ctx)
  local Gen2Flags = require("src.script.Gen2Flags")
  Commands.clear_flag(ctx, Gen2Flags.scriptFlag(17))
  Commands.clear_flag(ctx, Gen2Flags.scriptFlag(18))
end

-- FindPartyMonThatSpecies: the party only, and ownership does not matter --
-- the "...YourTrainerID" variant next door is the strict one, and the port
-- already has that as g2_find_party_species_own.
function Commands.g2_find_party_species(ctx)
  local Party = require("src.pokemon.Party")
  local want = speciesKey(ctx.g2Var)
  for _, mon in ipairs(ctx.save.party or {}) do
    if mon.species == want and not Party.isEgg(mon) then return answer(ctx, 1) end
  end
  answer(ctx, 0)
end

-- FindPartyMonAboveLevel / FindPartyMonAtLeastThatHappy: the same shape, and
-- listed here because Prism's scripts reach them under Special_ names.
function Commands.g2_find_party_above_level(ctx)
  local Party = require("src.pokemon.Party")
  local level = ctx.g2Var or 0
  for _, mon in ipairs(ctx.save.party or {}) do
    if not Party.isEgg(mon) and (mon.level or 0) >= level then return answer(ctx, 1) end
  end
  answer(ctx, 0)
end

function Commands.g2_find_party_happy(ctx)
  local Party = require("src.pokemon.Party")
  local want = ctx.g2Var or 0
  for _, mon in ipairs(ctx.save.party or {}) do
    if not Party.isEgg(mon) and (mon.happiness or 0) >= want then return answer(ctx, 1) end
  end
  answer(ctx, 0)
end

-- GameCornerPrizeMonCheckDex (engine/events/specials.asm): the prize corner
-- hands the mon over with `givepoke` and then runs this, which is what shows
-- the "new POKéDEX data" page for a species the player has never met.  The
-- variable is 1-BASED (`dec a` before CheckCaughtMon), and it is read after
-- the mon is already in the party, so the dex marks are the point.
-- Fifteen call sites -- every prize in both game corners.
function Commands.g2_prize_mon_dex(ctx)
  local key = speciesKey(ctx.g2Var)
  local dex = ctx.save.pokedex
  if not dex then return end
  dex.seen, dex.owned = dex.seen or {}, dex.owned or {}
  if dex.owned[key] then return end
  dex.seen[key], dex.owned[key] = true, true
  -- NewPokedexEntry: the entry page, then back to the script.  Pushed rather
  -- than yielded on, exactly like g2_card_flip -- the calling script has
  -- nothing after it but closetext/end.
  require("src.ui.Screens").push(ctx.game, "DexEntryMenu", key)
end

-- HOW FULL IS THE POKEDEX, AGAINST A NUMBER THE SCRIPT NAMED?
--
-- Polished Crystal's CountSeen (09:$64D2) and CountCaught (09:$64B6).  Both
-- farcall Pokedex_CountSeenOwn (10:$5CD9), which fills wTempDexSeen ($D0B2)
-- and wTempDexOwn ($D0B4), and then answer a BOOLEAN rather than the count:
--
--     hl = -hScriptVar        ; $ff85 low, $ff86 high -- a 16-BIT value
--     xor a / ldh [$ff85], a  ; answer 0
--     add hl, bc              ; bc = the count
--     ret nc                  ; count < threshold -> keep 0
--     inc a / ldh [$ff85], a  ; count >= threshold -> 1
--
-- So the script sets the number it cares about and asks "at least this many?".
-- The 16-bit half matters and is not an assumption: Script_setval16
-- (25:$6CC6) is Script_setval followed by a second GetScriptByte into $ff86,
-- and this port's `setval16` already hands the whole word to g2_setvar, so
-- the threshold arrives here intact.
--
-- Unhandled, these left wScriptVar holding the threshold the script had just
-- set -- a nonzero number -- so every `iftrue` after one took the YES arm
-- whatever the player had actually caught.
local function dexCount(ctx, field)
  local dex = ctx.save.pokedex
  local total = 0
  for _ in pairs(dex and dex[field] or {}) do total = total + 1 end
  return total
end

function Commands.g2_dex_seen_at_least(ctx)
  answer(ctx, dexCount(ctx, "seen") >= (ctx.g2Var or 0) and 1 or 0)
end

function Commands.g2_dex_caught_at_least(ctx)
  answer(ctx, dexCount(ctx, "owned") >= (ctx.g2Var or 0) and 1 or 0)
end

-- ---------------------------------------------------------------------------
-- Small state pokes
-- ---------------------------------------------------------------------------

-- GameboyCheck: 0 = DMG, 1 = SGB, 2 = CGB.  The port renders the CGB build,
-- so the honest answer is 2 -- and the scripts that ask are the ones deciding
-- whether to offer colour content at all.
function Commands.g2_gameboy_check(ctx)
  answer(ctx, 2)
end

-- ActivateFishingSwarm stores wScriptVar in wFishingSwarmFlag. Crystal's
-- phone script sets the separate daily flag; this special does not set it.
function Commands.g2_activate_fishing_swarm(ctx)
  ctx.save.g2FishSwarm = ctx.g2Var or 0
end

-- SampleKenjiBreakCountdown (engine/overworld/time.asm): a random 3-6 that
-- decides how many days until the Route 39 trainer takes his break.
function Commands.g2_kenji_countdown(ctx)
  ctx.save.g2KenjiBreak = math.random(3, 6)
end

-- CheckCaughtCelebi: reads the battle-result bit the Celebi encounter sets.
function Commands.g2_check_caught_celebi(ctx)
  answer(ctx, ctx.save.g2CaughtCelebi and 1 or 0)
end

-- ---------------------------------------------------------------------------
-- GiveDratini (engine/events/dratini.asm)
--
-- The Dragon's Den elder's gift.  wScriptVar picks the moveset: 0 is the
-- Extremespeed reward for answering his quiz well, 1 the ordinary level-15
-- set.  It rewrites the LAST Dratini in the party, searching backwards, which
-- matters because the script gives the mon first and calls this after.
-- ---------------------------------------------------------------------------

-- The movesets and the species are read off the player's ROM at import
-- (src/import/Gen2CrystalSpecials -> field.gen2CrystalSpecials.dratini).
local function crystalSpecials(ctx)
  local f = ctx.game and ctx.game.data and ctx.game.data.field
  return f and f.gen2CrystalSpecials or nil
end

function Commands.g2_give_dratini(ctx)
  local cs = crystalSpecials(ctx)
  local d = cs and cs.dratini
  local set = d and d.sets and d.sets[ctx.g2Var or 0]
  if not set then return end
  local moves = ctx.game.data.moves or {}
  for index = #(ctx.save.party or {}), 1, -1 do
    local mon = ctx.save.party[index]
    if mon and speciesNumber(mon) == d.species then
      mon.moves = {}
      for _, id in ipairs(set) do
        local def = moves[id]
        if def then
          mon.moves[#mon.moves + 1] = { id = id, pp = def.pp or 5, ppUps = 0 }
        end
      end
      return
    end
  end
end

-- CheckPartyFullAfterContest is owned by Gen2Commands. Do not overwrite it:
-- that handler restores the held party and clears the contest run before
-- transferring the catch. A second handler here bypassed that cleanup.

-- ---------------------------------------------------------------------------
-- The Magikarp length guru  (engine/events/magikarp.asm)
--
-- CalcMagikarpLength derives the length in millimetres from the mon's DVs and
-- its ORIGINAL TRAINER ID, then converts to feet and inches.  Reproduced
-- byte-for-byte below, INCLUDING the .BCLessThanDE bug: that routine does
-- `cp d / ret c / ret nc`, so it returns on the high byte alone and the low
-- byte is never compared.  Fixing it here would give lengths the cartridge
-- never prints, and the record the player is chasing is the cartridge's.
-- ---------------------------------------------------------------------------

-- MagikarpLengths (`dw threshold, db divisor`), the loop's first index and
-- which .BCLessThanDE the cartridge has come off the ROM (round 117:
-- Gen2RomTables -> field.gen2RomTables.magikarp).  Polished Crystal's
-- comparison is `cp d / ret c / ld a, c / cp e`: a high byte that is NOT
-- smaller still loses to a smaller low byte.
local function magikarpTable(game)
  return require("src.import.Gen2RomTables").get(game, "magikarp")
end

local function rotateRight(byte, count)
  byte = math.floor(byte or 0) % 256
  for _ = 1, count do
    byte = math.floor(byte / 2) + (byte % 2) * 128
  end
  return byte
end

local function magikarpLength(mon, otId, tbl)
  local rows = tbl and tbl.rows
  if not (rows and rows[1]) then return nil end
  local dvs = mon.dvs or {}
  local dv0 = (dvs.attack or 0) * 16 + (dvs.defense or 0)
  local dv1 = (dvs.speed or 0) * 16 + (dvs.special or 0)
  otId = math.floor(otId or 0) % 65536
  -- bc = rrc(dv[0]) ++ rrc(dv[1]) ^ rrc(id), with the dv bytes rotated twice
  local bxor = require("bit").bxor
  local b = bxor(rotateRight(dv0, 2), rotateRight(math.floor(otId / 256), 1))
  local c = bxor(rotateRight(dv1, 2), rotateRight(otId % 256, 1))
  local bc = b * 256 + c
  local mm
  if b == 0 and c < 10 then
    mm = bc + 190
  else
    local index = tbl.start or 2
    for _, row in ipairs(rows) do
      local threshold, divisor = row[1], row[2]
      -- the bug: only the high bytes are compared (Polished: then the low)
      local hi, lo = math.floor(threshold / 256), threshold % 256
      local less = b < hi
      if not less and tbl.less == "low" then less = c < lo end
      if less then
        mm = 100 * index + math.floor((bc - threshold) % 65536 / divisor)
        break
      end
      index = index + 1
    end
    if not mm then
      mm = (bc - rows[#rows][1]) % 65536 + 100 * index
    end
  end
  -- mm -> inches -> feet + inches, by the ROM's own repeated subtraction
  local inches = math.floor(mm * 10 / 254)
  return math.floor(inches / 12), inches % 12
end

local function lengthText(feet, inches)
  return string.format("%d'%02d\"", feet, inches)
end

local function magikarpRecord(save)
  save.g2Magikarp = save.g2Magikarp or { feet = 0, inches = 0, ot = "" }
  return save.g2Magikarp
end

-- 3 beat the record, 2 too short, 1 backed out, 0 not a MAGIKARP.
function Commands.g2_magikarp_length(ctx)
  local picked = pickMon(ctx)
  if not picked then return answer(ctx, 1) end
  if speciesNumber(picked) ~= 129 then return answer(ctx, 0) end
  local feet, inches = magikarpLength(picked,
    picked.otId or (ctx.save.player and ctx.save.player.id) or 0,
    magikarpTable(ctx.game))
  -- no MagikarpLengths on this cartridge: nothing to measure against
  if not feet then return answer(ctx, 2) end
  local shown = lengthText(feet, inches)
  -- the line itself is the ROM's (the label); the fallback only says the size
  sayRam(ctx, "CheckMagikarpLength.MagikarpGuruMeasureText",
      Strings("%s", shown), { shown })
  local record = magikarpRecord(ctx.save)
  if feet * 12 + inches <= record.feet * 12 + record.inches then
    return answer(ctx, 2)
  end
  record.feet, record.inches = feet, inches
  record.ot = (ctx.save.player and ctx.save.player.name) or record.ot
  answer(ctx, 3)
end

-- The sign in the guru's house: the standing record and who set it.
function Commands.g2_magikarp_sign(ctx)
  local record = magikarpRecord(ctx.save)
  local shown = lengthText(record.feet, record.inches)
  sayRam(ctx, "MagikarpHouseSign.KarpGuruRecordText",
      Strings("%s\n%s", shown, record.ot ~= "" and record.ot or "-"),
      { shown, record.ot ~= "" and record.ot or "-" })
end

-- ---------------------------------------------------------------------------
-- Buena's Password  (engine/events/buena.asm)
--
-- The Blue Card game: Buena reads a password out on the radio each evening and
-- the player repeats it back at the studio for a point, which buys prizes.
--
-- DIVERGENCE, stated plainly: the port does not extract Buena's password
-- table, so there is no password for the player to have heard and no honest
-- four-way menu to show.  BuenasPassword therefore answers "correct" (1) and
-- the point is awarded, rather than answering 0 and locking the Blue Card out
-- of the game entirely.  Everything downstream -- the balance, the one point
-- a day, the prize list and its costs -- is real.
-- ---------------------------------------------------------------------------

-- BuenaPrizeItems through Buena_PrizeMenu's own list (item, cost in
-- points), read off the player's ROM at import (src/import/
-- Gen2CrystalSpecials -> field.gen2CrystalSpecials.buena).
local function buenaPrizes(ctx)
  local f = ctx.game and ctx.game.data and ctx.game.data.field
  local cs = f and f.gen2CrystalSpecials
  return cs and cs.buena or {}
end

-- wBlueCardBalance.  The script awards the point itself -- RadioTower2F does
-- `readvar VAR_BLUECARDBALANCE / addval 1 / writevar` -- so this reads the
-- same byte those rows write (see g2_readvar / g2_writevar), it does not keep
-- a second tally of its own.
local function blueCard(save)
  save.g2BlueCard = save.g2BlueCard or 0
  return save.g2BlueCard
end

function Commands.g2_buenas_password(ctx)
  answer(ctx, 1)
end

-- AskRememberPassword: "shall I remind you of today's password?"  With no
-- password table there is nothing to remind them of, so decline politely.
function Commands.g2_ask_remember_password(ctx)
  answer(ctx, 0)
end

function Commands.g2_buena_prize(ctx)
  local save = ctx.save
  local points = blueCard(save)
  say(ctx, "BuenaPrize.BuenaAskWhichPrizeText",
      Strings("Which prize?"))
  local game = ctx.game
  local rows = {}
  for _, prize in ipairs(buenaPrizes(ctx)) do
    local def = (game.data.items or {})[prize.item]
    if def then
      rows[#rows + 1] = { label = def.name or prize.item,
                          right = tostring(prize.cost), value = prize }
    end
  end
  rows[#rows + 1] = { label = Strings("CANCEL") }
  local pick = menuPick(ctx, rows, { tx = 8, ty = 0, tw = 12 })
  if not pick then
    return say(ctx, "BuenaPrize.BuenaComeAgainText",
               Strings("Cancelled."))
  end
  if points < pick.cost then
    return say(ctx, "BuenaPrize.BuenaNotEnoughPointsText",
               Strings("Not enough points.\f"))
  end
  if not require("src.inventory.Bag").add(save, pick.item, 1, game.data) then
    return say(ctx, "BuenaPrize.BuenaNoRoomText",
               Strings("No room.\f"))
  end
  save.g2BlueCard = points - pick.cost
  say(ctx, "BuenaPrize.BuenaHereYouGoText", Strings("Received.\f"))
end

-- ---------------------------------------------------------------------------
-- The Poké Seer  (engine/events/poke_seer.asm)
--
-- Reads a mon's caught data back: where it was met, at what level, at what
-- time of day, and -- for a traded one -- who caught it.  The routine has a
-- documented branch for a mon whose caught-data bytes are ZERO
-- (ReadCaughtData's .error arm): SEERACTION_CANT_TELL_1, "I can't tell".
--
-- The port does not record caught data on a Pokémon, so every mon takes that
-- arm.  That is the cartridge's own answer for a mon it has no record of, not
-- an invention -- a Gen 1 time-capsule import gets exactly this line.
-- ---------------------------------------------------------------------------

function Commands.g2_poke_seer(ctx)
  -- (round 122) the lines are the ROM's (PokeSeer.*Text); the literals are
  -- generic stand-ins for a dataset without them, not the cartridge's words
  say(ctx, "PokeSeer.SeerIntroText", Strings("Let me see a\n#MON."))
  local picked = pickMon(ctx)
  if not picked then
    return say(ctx, "PokeSeer.SeerCancelText", Strings("Goodbye."))
  end
  local Party = require("src.pokemon.Party")
  ctx.game.stringBuffer = monName(ctx, picked)
  if Party.isEgg(picked) then
    return say(ctx, "PokeSeer.SeerEggText", Strings("That is an EGG."))
  end
  say(ctx, "PokeSeer.SeerCantTellText", Strings("No record found."))
end

-- ---------------------------------------------------------------------------
-- The PCs
--
-- PokemonCenterPC (engine/events/pokecenter_pc.asm) is the boot menu, not a
-- storage system of its own: BILL's PC is Bill's PC (BoxMenu), <PLAYER>'s PC
-- is the item store (PlayerPC), PROF.OAK's PC is the dex rating, and HALL OF
-- FAME replays the credits roll.  Which rows appear depends on progress --
-- no Pokédex hides Oak's, no Hall of Fame entry hides the last one -- which
-- is .ChooseWhichPCListToUse, reproduced here.
--
-- PlayersHousePC is the bedroom PC: the item store alone, plus the decoration
-- menu the port does not model.  It answers through wScriptVar (`ld a, c`),
-- and the only value the calling script tests is 0.
-- ---------------------------------------------------------------------------

local function pcRows(ctx, finish)
  local game = ctx.game
  local save = game.save
  local hasDex = require("src.script.Flags").hasPokedex(save)
  local rows = {
    { label = Strings("BILL's PC"), keepOpen = true, onSelect = function()
        require("src.ui.Screens").push(game, "BoxMenu")
      end },
    { label = Strings("%s's PC", (save.player and save.player.name) or "PLAYER"),
      keepOpen = true, onSelect = function()
        require("src.ui.Screens").push(game, "PlayerPC")
      end },
  }
  if hasDex then
    rows[#rows + 1] = { label = Strings("PROF.OAK's PC"), keepOpen = true,
      onSelect = function() Commands.g2_oaks_pc(ctx) end }
  end
  -- (r158: save.hallOfFame is the list of teams -- comparing it with 0 raised;
  -- the row opens the PC's viewer, src/ui/Gen2HallOfFame158.lua)
  local hofN = type(save.hallOfFame) == "table" and #save.hallOfFame or tonumber(save.hallOfFame) or 0
  if hofN > 0 or (tonumber(save.hallOfFameCount) or 0) > 0 then
    rows[#rows + 1] = { label = Strings("HALL OF FAME"), keepOpen = true,
      onSelect = function() require("src.ui.Screens").push(game, "HallOfFame", nil, "pc") end }
  end
  -- TURN OFF is the only row without keepOpen, so it is the one that pops the
  -- menu -- and Menu:update does not call onCancel on that path, which is why
  -- it needs its own resume.
  rows[#rows + 1] = { label = Strings("TURN OFF"), onSelect = finish }
  return rows
end

function Commands.g2_pokemon_center_pc(ctx)
  -- PC_CheckPartyForPokemon: a player with no party gets nothing at all
  if #(ctx.save.party or {}) == 0 then return answer(ctx, 0) end
  local runner = ctx.runner
  local done
  local function finish()
    if done then return end
    done = true
    runner:resume()
  end
  require("src.ui.Screens").push(ctx.game, "Menu", pcRows(ctx, finish), {
    tx = 0, ty = 0, tw = 16, noSound = true, onCancel = finish,
  })
  runner:yield()
  answer(ctx, 0)
end

-- PlayerPC is a Menu of its own, so it closes on its LOG OFF row and on B.
-- Neither reaches this script, so there is nothing to wait on: push it and
-- answer, exactly as g2_card_flip does.
function Commands.g2_players_house_pc(ctx)
  -- r155: the bedroom set of rows (src/ui/Gen2PlayerPC154.lua)
  require("src.ui.Screens").push(ctx.game, "PlayerPC", { house = true })
  answer(ctx, 0)
end

-- ---------------------------------------------------------------------------
-- Teaching moves: the Goldenrod tutor, Prism's Move Relearner, and Prism's
-- happiness tutor.
--
-- All three end in the same place -- LearnMove, with the four-move menu when
-- the mon is full -- which the port already has as MoveLearnMenu.  What
-- differs is the gate in front: the Goldenrod tutor charges 4000 coins and
-- offers one of three fixed moves; the relearner charges a HEART SCALE and
-- offers what the mon could have learnt by level; the happiness tutor is free
-- but wants happiness of at least 200 and teaches a per-species move.
-- ---------------------------------------------------------------------------

local function moveKey(data, name)
  local moves = data.moves or {}
  if moves[name] then return name end
  -- Prism's ROM move list spells a few of pret's names with the underscore
  -- (BUBBLE_BEAM for BUBBLEBEAM); try both shapes before giving up.
  local spaced = name:gsub("BEAM$", "_BEAM"):gsub("BOILED$", "_BOILED")
  if moves[spaced] then return spaced end
  local squashed = name:gsub("_", "")
  for id in pairs(moves) do
    if id:gsub("_", "") == squashed then return id end
  end
  return nil
end

local function knowsMove(mon, id)
  for _, mv in ipairs(mon.moves or {}) do
    if mv.id == id then return true end
  end
  return false
end

local function canLearn(ctx, mon, id)
  local def = (ctx.game.data.pokemon or {})[mon.species]
  for _, m in ipairs((def and def.tmhm) or {}) do
    if m == id then return true end
  end
  return false
end

-- LearnMove: straight in when there is a free slot, otherwise the "which move
-- should be forgotten?" menu.  Returns true when the move was learnt.
local function teachMove(ctx, mon, id)
  local game, runner = ctx.game, ctx.runner
  local def = (game.data.moves or {})[id]
  if not def then return false end
  -- (round 116: the free-slot half was described here but never done --
  -- MoveLearnMenu always asks which move to forget)
  mon.moves = mon.moves or {}
  if #mon.moves < 4 then
    table.insert(mon.moves, { id = id, pp = def.pp or 0, ppUps = 0 })
    say(ctx, nil, Strings("%s: new move\n%s.", monName(ctx, mon), def.name or id))
    return true
  end
  local learned = false
  require("src.ui.Screens").push(game, "MoveLearnMenu", mon, id, function(ok)
    learned = ok and true or false
    runner:resume()
  end)
  runner:yield()
  return learned
end

-- MoveTutor (engine/events/move_tutor.asm).  wScriptVar arrives as
-- MOVETUTOR_FLAMETHROWER / _THUNDERBOLT / _ICE_BEAM (1/2/3) and leaves as
-- FALSE when the move was taught, or -1 ($FF) when the player backed out --
-- which is why the Goldenrod script refunds the coins on $FF and not on 0.
-- The moves are read off the player's ROM at import (GetMoveTutorMove's
-- `cp n / jr z` arms and its fall-through -- src/import/Gen2CrystalSpecials
-- -> field.gen2CrystalSpecials.tutor).
function Commands.g2_move_tutor(ctx)
  local cs = crystalSpecials(ctx)
  local t = cs and cs.tutor
  local id = t and ((t.moves or {})[ctx.g2Var or 0] or t.default)
  if not (id and (ctx.game.data.moves or {})[id]) then return answer(ctx, 0xFF) end
  ctx.game.stringBuffer = (ctx.game.data.moves[id] or {}).name or id
  while true do
    local picked = pickMon(ctx)
    if not picked then return answer(ctx, 0xFF) end
    if not canLearn(ctx, picked, id) then
      require("src.core.Sound").play(ctx.game.data, "Denied")
      say(ctx, nil, Strings("%s can't\nlearn that move!", monName(ctx, picked)))
    elseif knowsMove(picked, id) then
      say(ctx, nil, Strings("%s already\nknows that move.", monName(ctx, picked)))
    else
      -- (round 122) CheckCanLearnMoveTutorMove's ChangeHappiness on a learn,
      -- its reason read off the ROM (Gen2Happiness122 TUTOR)
      if teachMove(ctx, picked, id) then
        require("src.pokemon.Gen2Happiness122").change(picked, "TUTOR", ctx.game)
      end
      return answer(ctx, 0)
    end
  end
end

-- Special_GoldenrodHappinessMoveTutor (Prism): one move per species, gated
-- on happiness.  The move table (indexed by species - 1), the threshold, the
-- egg id and every line the routine prints are read off the player's ROM at
-- import (src/import/Gen2PrismTutor -> field.prismParity.happinessTutor);
-- nothing of the cartridge's is held here.  The flow is the routine's:
-- intro + yes/no, pick a mon, egg / not-a-mon / not happy enough lines, a
-- move it already knows gets the "loves you" line and nothing is taught,
-- otherwise the offer + yes/no, LearnMove, and the closing line either way.
local function happinessTutor(ctx)
  local f = ctx.game and ctx.game.data and ctx.game.data.field
  local p = f and f.prismParity
  return p and p.happinessTutor or nil
end

function Commands.g2_happiness_tutor(ctx)
  local t = happinessTutor(ctx)
  if not (t and t.moves and t.texts) then
    -- a cache imported before round 116 carries no table: nothing to teach
    return say(ctx, nil, Strings("There's nothing I\ncan teach it."))
  end
  local tx = t.texts
  local G = require("src.script.Gen2Commands")
  local function show(key)
    if tx[key] then return say(ctx, nil, tx[key]) end
  end
  if not confirm(ctx, nil, tx.intro or "") then return show("declined") end
  show("which")
  local picked = pickMon(ctx)
  if not picked then return show("declined") end
  local Party = require("src.pokemon.Party")
  if Party.isEgg(picked) then return show("egg") end
  local n = speciesNumber(picked)
  if n % 256 == 0 or n % 256 == 0xFF then return show("invalid") end
  G.setStringBuffer(ctx.game, 3, monName(ctx, picked))
  if (picked.happiness or 0) < (t.threshold or 256) then return show("unhappy") end
  -- `dec a / ld c, a / ld b, 0 / add hl, bc`: a byte index, species 0 wraps
  local number = t.moves[((n - 1) % 256) + 1]
  local data = ctx.game.data
  local order = data.constants and data.constants.moveOrder or {}
  local id = number and number > 0 and (order[number] or string.format("MOVE_%03d", number))
  if not (id and data.moves and data.moves[id]) then return show("invalid") end
  if knowsMove(picked, id) then return show("known") end
  G.setStringBuffer(ctx.game, 2, (data.moves[id] or {}).name or id)
  if not confirm(ctx, nil, tx.offer or "") then return show("declined") end
  teachMove(ctx, picked, id)
  return show("after")
end

-- MoveRelearner (Prism, event/move_relearner.asm): one item per move, and the
-- list is the mon's own learnset up to its current level minus what it
-- already knows.  The item is taken only when a move is actually learnt.
--
-- ROUND 122: the item and every line are the ROM's -- field.gen2RomTables.
-- relearner122 (src/import/Gen2Parity122.lua: `ld a, item / ld [wCurItem],
-- a` and the texts in the order the routine loads them).  The port used to
-- ask for ITEM_093, which on Prism is the Green Apricorn, not the scale the
-- routine checks for, and spoke lines of its own.  The flow is the
-- routine's: no item -> the farewell alone; intro + yes/no; "which mon";
-- party pick; egg / nothing-to-remember lines; then "which move" and the
-- move list until one is learnt (the item tossed, the thanks line) or B.
local RELEARN_ROLES = { "intro", "whichMon", "egg", "invalid", "none", "whichMove", "farewell", "thanks" }

local function relearner(ctx)
  local t = require("src.import.Gen2RomTables").get(ctx.game, "relearner122")
  if not (t and t.item and type(t.texts) == "table" and #t.texts == #RELEARN_ROLES) then return nil end
  local out = { item = string.format("ITEM_%03d", t.item), lines = {} }
  for i, role in ipairs(RELEARN_ROLES) do out.lines[role] = t.texts[i].text end
  return out
end

function Commands.g2_move_relearner(ctx)
  local save, data = ctx.save, ctx.game.data
  local R = relearner(ctx)
  if not R then
    -- a cache imported before round 122: no item to ask for, nothing taught
    Logger.warn("g2_move_relearner: no imported relearner (re-import the ROM)")
    return say(ctx, nil, Strings("Not available."))
  end
  local L = R.lines
  local scale = (data.items or {})[R.item] and R.item
  if not (scale and ((save.inventory or {})[scale] or 0) > 0) then
    return say(ctx, nil, L.farewell)
  end
  if not confirm(ctx, nil, L.intro) then return say(ctx, nil, L.farewell) end
  say(ctx, nil, L.whichMon)
  local picked = pickMon(ctx)
  if not picked then return say(ctx, nil, L.farewell) end
  local Party = require("src.pokemon.Party")
  ctx.game.stringBuffer = monName(ctx, picked)
  if Party.isEgg(picked) then return say(ctx, nil, L.egg) end
  local def = (data.pokemon or {})[picked.species]
  local rows = {}
  for _, entry in ipairs((def and def.learnset) or {}) do
    local id = entry.move or entry[2]
    local level = entry.level or entry[1] or 1
    if id and level <= (picked.level or 1) and not knowsMove(picked, id)
       and not rows[id] then
      rows[id] = true
      rows[#rows + 1] = id
    end
  end
  -- RUN MODES: MOVE RELEARNER (src/runmodes/RunHooks.lua relearnable)
  rows = require("src.runmodes.RunHooks").relearnable(picked, rows, ctx.game)
  if #rows == 0 then return say(ctx, nil, L.none) end
  for _ = 1, 64 do
    say(ctx, nil, L.whichMove)
    local menu = {}
    for _, moveId in ipairs(rows) do
      menu[#menu + 1] = { label = (data.moves[moveId] or {}).name or moveId, value = moveId }
    end
    local id = menuPick(ctx, menu, { tx = 8, ty = 0, tw = 12, maxVisible = 4 })
    if not id then return say(ctx, nil, L.farewell) end
    require("src.script.Gen2Commands").setStringBuffer(ctx.game, 2, (data.moves[id] or {}).name or id)
    if teachMove(ctx, picked, id) then
      require("src.inventory.Bag").remove(save, scale, 1)
      say(ctx, nil, L.thanks)
      return say(ctx, nil, L.farewell)
    end
  end
  return say(ctx, nil, L.farewell)
end

-- ---------------------------------------------------------------------------
-- Prism's three remaining features
-- ---------------------------------------------------------------------------

-- Special_FossilPuzzle (Prism, engine/specials.asm): a sliding-tile picture of
-- the fossil, and wSolvedFossilPuzzle -- which the script reads back -- is the
-- only thing that leaves it.  The port has no tile-puzzle screen; solving it
-- for the player is the one option that does not strand the fossil.
function Commands.g2_fossil_puzzle(ctx)
  Logger.warn("g2_fossil_puzzle: no puzzle screen -- answering solved")
  answer(ctx, 1)
end

-- Special_MemoryGame (Prism, event/memory_game.asm): a Game Corner concentration
-- game.  Like the slots and card flip it checks the coin case first and refuses
-- outright without coins, which is the part the script branches on.
function Commands.g2_memory_game(ctx)
  local save = ctx.save
  if (save.coins or 0) <= 0 then
    require("src.core.Sound").play(ctx.game.data, "Denied")
    say(ctx, nil, Strings("You don't have\nany coins."))
    return answer(ctx, 0)
  end
  require('src.ui.Screens').push(ctx.game,'PrismMemoryGame',function(matches)
    ctx.g2MemoryMatches=matches
    answer(ctx,#matches>0 and matches[1] or 0)
    if ctx.runner then ctx.runner:resume() end
  end)
  if ctx.runner then ctx.runner:yield() end
end

function Commands.g2_memory_reward_next(ctx)
  local match=table.remove(ctx.g2MemoryMatches or {},1)
  local rewards=((ctx.game.data.field or {}).gen2MemoryGame or {}).rewards or {}
  answer(ctx,match and rewards[match] or 0)
end

-- Special_SpurgeMartBank (Prism, event/bank.asm): an ATM.  Deposit, withdraw,
-- and a direct-deposit switch that skims up to 25% of battle winnings into the
-- account.  All three are plain money moves, so all three are real here; the
-- skim itself is applied wherever prize money is paid, off save.g2Bank.
local function bankState(save)
  save.g2Bank = save.g2Bank or { balance = 0, direct = false, opened = false }
  return save.g2Bank
end
Gen2Specials.bankState = bankState

-- ROUND 122: every line the ATM speaks is the ROM's -- field.gen2RomTables.
-- bank122 (src/import/Gen2Parity122.lua: Special_SpurgeMartBank's texts in
-- code order, and EnableOrDisableDirectDepositing's two status words).  The
-- port's menu rows stand in for the cartridge's own pseudo-menu interface.
local BANK_ROLES = { "welcome", "loggingOut", "offer", "created", "whatToDo", "askDirect",
  "cancelled", "completed", "overLimit", "short", "directStatus", "directInfo" }

local function bankLines(ctx)
  local t = require("src.import.Gen2RomTables").get(ctx.game, "bank122")
  if not (t and type(t.texts) == "table" and #t.texts == #BANK_ROLES) then return nil end
  local L = { on = t.on, off = t.off }
  for i, role in ipairs(BANK_ROLES) do L[role] = t.texts[i].text end
  return L
end

function Commands.g2_spurge_bank(ctx)
  local save, game, runner = ctx.save, ctx.game, ctx.runner
  local bank = bankState(save)
  local L = bankLines(ctx)
  if not L then
    -- a cache imported before round 122: no lines to speak
    Logger.warn("g2_spurge_bank: no imported ATM lines (re-import the ROM)")
    return
  end
  -- EnableOrDisableDirectDepositing: YES sets it (and explains), NO clears it
  local function setDirect(on)
    bank.direct = on
    require("src.script.Gen2Commands").setStringBuffer(game, 2, on and (L.on or "") or (L.off or ""))
    say(ctx, nil, L.directStatus)
    if on then say(ctx, nil, L.directInfo) end
  end
  say(ctx, nil, L.welcome)
  if not bank.opened then
    bank.opened = true
    setDirect(confirm(ctx, nil, L.offer) and true or false)
    say(ctx, nil, L.created)
  end
  for _ = 1, 64 do
    say(ctx, nil, L.whatToDo)
    local choice = menuPick(ctx, {
      { label = Strings("DEPOSIT"), value = "in" },
      { label = Strings("WITHDRAW"), value = "out" },
      { label = Strings("BALANCE"), value = "bal" },
      { label = Strings("DIRECT"), value = "dd" },
      { label = Strings("EXIT") },
    }, { tx = 9, ty = 0, tw = 11 })
    if not choice then break end
    if choice == "bal" then
      say(ctx, nil, Strings("$%d", bank.balance))
    elseif choice == "dd" then
      setDirect(confirm(ctx, nil, L.askDirect) and true or false)
    else
      local cap = require("src.script.Gen2Parity123").bankCap(ctx, choice, save, bank) -- r123: the ROM's ceiling
      if cap <= 0 then
        say(ctx, nil, choice == "in" and L.cancelled or L.short)
      else
        local amount
        require("src.ui.Screens").push(game, "MoneyEntry", {
          max = cap, digits = require("src.script.Gen2Parity123").bankDigits(ctx),
          onDone = function(value) amount = value runner:resume() end,
        })
        runner:yield()
        amount = math.max(0, math.min(cap, math.floor(amount or 0)))
        if amount > 0 then
          if choice == "in" then
            save.money = (save.money or 0) - amount
            bank.balance = bank.balance + amount
          else
            save.money = (save.money or 0) + amount
            bank.balance = bank.balance - amount
          end
          say(ctx, nil, L.completed)
        else
          say(ctx, nil, L.cancelled)
        end
      end
    end
  end
  say(ctx, nil, L.loggingOut)
end

return Gen2Specials
