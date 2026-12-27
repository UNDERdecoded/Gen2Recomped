-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- The Gen 4 script lowering.
--
-- Structurally a sibling of src/script/Gen3ScriptVM.lua, and deliberately so:
-- ScriptRunner and Commands.resolve are generation-agnostic, so a fourth
-- generation needs a lowering and a verb set, not a fourth script subsystem.
-- Shared verbs (`jump`, `label`, `show_text`, `ask`, `set_flag`, `wait`,
-- `play_sound`, `play_music`) are emitted as-is; anything Gen 4 does that no
-- earlier generation has gets a `g4_` verb, exactly as Gen 3 uses `g3_`.
--
-- WHAT IS AND IS NOT HERE.  This is the lowering half.  Gen4Script turns
-- cartridge bytes into instructions and this turns instructions into
-- ScriptRunner rows.  The extractor half -- writing a script pool into
-- data/generated and registering a contribution per map through MapScripts --
-- is NOT built yet, so nothing calls this in a running game.  It is written
-- now because the decode is proven and the lowering is what the decode is
-- for, and because a lowering table is far easier to check against the
-- cartridge than against a half-built extractor.
--
-- WHY THESE COMMANDS, AND WHERE IT GOT TO.  Gen4Script's coverage measurement
-- picked them, not taste.  Measured against the whole cartridge -- 4,079
-- scripts, 50,843 instructions -- this table lowers 97.8% of instructions and
-- leaves 85.7% of scripts with nothing unimplemented in them at all.
--
-- It got there in three passes, and the shape of those passes is the useful
-- part.  The conversation set alone reached 87.8% of instructions but only
-- 52.7% of whole scripts, because a script is only as lowered as its worst
-- command.  Adding EIGHT more -- the four generated trainer-battle commands
-- that occur exactly 928 times each, once per trainer in trdata.narc, and the
-- four that drive a signpost -- took it to 97.3% and 82.4%.  The third pass
-- added ten commands that occur twenty-odd times each and are load bearing
-- anyway: `warp`, without which the player cannot leave a map;
-- `starttrainerbattle`, without which the trainer preamble runs and nothing
-- happens; `pokemartcommon`, without which the clerk says hello and sells
-- nothing.
--
-- Frequency is a good guide to what to lower FIRST and a poor guide to what
-- to stop at.  What remains unlowered is a flat tail of side systems -- TV
-- interviews, the journal, the Battle Tower, Turnback Cave, the Poketch --
-- at a few dozen occurrences each, and those are left as explicit
-- `g4_unimplemented` rows rather than dropped.
--
-- TWO GEN 4 SHAPES THAT ARE NOT GEN 3 SHAPES.
--
-- Conditions are a COMPARISON REGISTER, as in Gen 3, but the comparison and
-- the branch are separate commands: `comparevartovalue` sets the register and
-- `gotoif` / `callif` carry a one-byte condition selecting less / equal /
-- greater / less-or-equal / greater-or-equal / not-equal.  That is the single
-- commonest pair in the game -- 8,058 comparisons and 9,400 conditional
-- branches -- so collapsing the six conditions to a boolean would invert or
-- drop a branch in most scripts in Sinnoh.
--
-- `call` is a real subroutine call with a return stack, and `callcommonscript`
-- calls into a SHARED script archive rather than the current file.  Gen 3's
-- `callstd` is the nearest relative.  Common scripts are left as a `g4_common`
-- row rather than inlined: 345 call sites reach them, they are not in the
-- map's own member, and inlining would need the whole common archive resolved
-- before a single map could lower.

local Gen4ScriptVM = {}

-- ---------------------------------------------------------------------------
-- lowering table: one decoded instruction -> zero or more ScriptRunner rows
-- ---------------------------------------------------------------------------

local L = {}
Gen4ScriptVM.LOWERING = L

local function emit(s, row) s.out[#s.out + 1] = row end

-- A decoded jump carries `target`, an absolute position inside the member.
-- The pool keys scripts by that position, so the label is derived from it in
-- one place rather than in every branch entry.
-- A BRANCH TARGET'S LABEL MUST CARRY ITS MEMBER, and for the whole Gen 4
-- effort it did not.
--
-- The pool is keyed by `Gen4ScriptVM.label(member, at)` -- "M0427/S00C0" --
-- because a script file is one member of scr_seq and an offset means nothing
-- without one.  This built "S00C0".  So `s.has(label)` was false for EVERY
-- branch in the cartridge, `branch` answered nil, and `goto`, `gotoif`, `call`
-- and `callif` each emitted NOTHING AT ALL.
--
-- MEASURED over all 8,567 blocks, compiling each one before and after:
--
--                     rows      jump/call rows   labels
--     before        63,629           6,385            0
--     after        590,965         169,017       66,258
--
-- ZERO LABELS IS THE TELL.  Not one branch target was emitted anywhere in
-- Platinum, and the 6,385 surviving "jump" rows are all `jump end` -- the one
-- control-flow lowering that does not go through here, because it uses the
-- literal label "end".  The only control flow the game had was "stop".
--
-- WHAT IT COST, which is every play report on the opening at once: Route 201's
-- scene is `message` then four `comparevartovalue` rows then `end`, so the
-- briefcase, the starter and Barry-as-follower are all behind branches that
-- were never emitted; Twinleaf's guitarist keeps his approach and loses the
-- eight branches that decide where he walks; and Rowan and the counterpart are
-- revealed by a `clearflag`/`addobject` pair inside a branch block.
--
-- INVISIBLE TO ALL SEVEN CHECKS, and that is the lesson rather than the bug.
-- `g4_jump_if` resolves to a handler, its arity matches, its operands are in
-- the right order and its width agrees with pret -- every one of those asks
-- about a row that was never emitted.  Coverage counted the INSTRUCTION as
-- lowered, which it was.  tools/gen4_branch_check.lua is the eighth check and
-- it asks the one question the others cannot: does every jump land somewhere.
--
-- The member comes off the block being lowered -- `state.member`, parsed from
-- its own label -- and a Gen 4 branch operand is always an offset within the
-- SAME member, which is what makes that the right source.
local function labelFor(instruction, member)
  local t = instruction.target
  if type(t) ~= "number" then return nil end
  if member then return Gen4ScriptVM.label(member, t) end
  return ("S%04X"):format(t)
end
Gen4ScriptVM.labelFor = labelFor

local function branch(s, instruction)
  local label = labelFor(instruction, s and s.member)
  if not label then return nil end
  if s.has and not s.has(label) then return nil end
  if s.want then s.want(label) end
  return label
end

-- control flow -------------------------------------------------------------

L["end"] = function(_, s) emit(s, { "jump", "end" }) end
L["return"] = function(_, s) emit(s, { "g4_return" }) end

L["goto"] = function(ins, s)
  local to = branch(s, ins)
  if to then emit(s, { "jump", to }) end
end

L.call = function(ins, s)
  local to = branch(s, ins)
  if not to then return end
  local ret = s.newLabel()
  emit(s, { "g4_call", ret })
  emit(s, { "jump", to })
  emit(s, { "label", ret })
end

-- The condition byte is the FIRST operand and the target the second.
L.gotoif = function(ins, s)
  local to = branch(s, ins)
  if to then emit(s, { "g4_jump_if", ins.args[1], to }) end
end

-- BW: a stack expression the link could not turn into compare/goto chains,
-- evaluated whole; the jump is taken when it is FALSE (0x1F 0xFF)
L.bwevalgoto = function(ins, s)
  local to = branch(s, ins)
  if not to then return end
  local row = { "g4_bw_eval" }
  for _, v in ipairs(ins.args or {}) do row[#row + 1] = v end
  emit(s, row)
  emit(s, { "g4_jump_if", 0, to })
end

L.callif = function(ins, s)
  local to = branch(s, ins)
  if not to then return end
  local ret = s.newLabel()
  emit(s, { "g4_call_if", ins.args[1], ret })
  emit(s, { "jump", to })
  emit(s, { "label", ret })
end

-- A REAL CALL, into the shared script file the id names.
--
-- This used to emit `g4_common <id>` and stop, on the reading that common
-- scripts "are not in the map's own member, and inlining would need the whole
-- common archive resolved before a single map could lower".  Both halves of
-- that turned out to be already done: `extractScripts` decodes EVERY member of
-- scr_seq -- member 211, `scripts_common`, has 231 blocks in the pool -- and
-- the extractor now writes each band's entry-point list beside them.  So the
-- id resolves to a label in the same table `goto` and `call` already jump
-- into, and this becomes the ordinary call it always was.
--
-- 668 sites in this cartridge: 652 into `common_scripts`, 14 into
-- `pokedex_ratings`, 2 into `pokemon_center_2f_common`.  Falls back to the old
-- unexecutable row when the pool has no band table, which is what a cache
-- imported before this looks like.
L.callcommonscript = function(ins, s)
  local label = s.bandLabel and s.bandLabel(ins.args[1])
  if not label then emit(s, { "g4_common", ins.args[1] }) return end
  if s.want then s.want(label) end
  local ret = s.newLabel()
  emit(s, { "g4_call", ret })
  emit(s, { "jump", label })
  emit(s, { "label", ret })
end
L.returncommonscript = function(_, s) emit(s, { "g4_return" }) end

-- comparisons --------------------------------------------------------------

L.comparevartovalue = function(ins, s)
  emit(s, { "g4_compare_var_value", ins.args[1], ins.args[2] })
end
L.comparevartovar = function(ins, s)
  emit(s, { "g4_compare_var_var", ins.args[1], ins.args[2] })
end

-- variables and flags ------------------------------------------------------

L.setvarfromvalue = function(ins, s) emit(s, { "g4_set_var", ins.args[1], ins.args[2] }) end
L.setvarfromvar = function(ins, s) emit(s, { "g4_copy_var", ins.args[1], ins.args[2] }) end
L.addvar = function(ins, s) emit(s, { "g4_add_var", ins.args[1], ins.args[2] }) end
L.subvar = function(ins, s) emit(s, { "g4_sub_var", ins.args[1], ins.args[2] }) end

-- Flags are named the way Gen 3's are, so the save format and the debug
-- screens do not need a fourth spelling.
local function flagName(n) return ("FLAG_G4_%04X"):format(tonumber(n) or 0) end
Gen4ScriptVM.flagName = flagName

L.setflag = function(ins, s) emit(s, { "set_flag", flagName(ins.args[1]) }) end
L.clearflag = function(ins, s) emit(s, { "clear_flag", flagName(ins.args[1]) }) end
-- BLACK / WHITE's set / clear take a var as readily as a flag: the hidden
-- items' common script sets "the flag in 0x8002" (900 + the item's index),
-- which read literally set flag 0x8002 and left every hidden item to be
-- picked up again (flags stop below 0x4000; vars start there)
do
  local set0, clear0 = L.setflag, L.clearflag
  local function bw() return require("src.core.GameVersion").isGen5() end
  L.setflag = function(ins, s)
    local n = tonumber(ins.args[1])
    if n and n >= 0x4000 and bw() then return emit(s, { "g4_set_flag_var", n }) end
    return set0(ins, s)
  end
  L.clearflag = function(ins, s)
    local n = tonumber(ins.args[1])
    if n and n >= 0x4000 and bw() then return emit(s, { "g4_clear_flag_var", n }) end
    return clear0(ins, s)
  end
end
L.checkflag = function(ins, s) emit(s, { "g4_check_flag", flagName(ins.args[1]) }) end
L.checkflagfromvar = function(ins,s) emit(s, {'g4_check_flag_var',ins.args[1],ins.args[2]}) end
-- (Black / White: a checkflag on a var reads the flag the var names)
do
  local check0 = L.checkflag
  L.checkflag = function(ins, s)
    local n = tonumber(ins.args[1])
    if n and n >= 0x4000 and require("src.core.GameVersion").isGen5() then
      return emit(s, { "g4_bw_check_flag_var", n })
    end
    return check0(ins, s)
  end
end
L.setflagfromvar = function(ins,s) emit(s, {'g4_set_flag_var',ins.args[1]}) end
-- HeartGold / SoulSilver's ClearFlagVar <var>: the flag the var names, cleared
L.clearflagvar = function(ins,s) emit(s, {'g4_clear_flag_var',ins.args[1]}) end
L.openbag = function(ins,s) emit(s,{'g4_open_bag',ins.args[1]}) end
L.getselecteditem = function(ins,s) emit(s,{'g4_selected_item',ins.args[1]}) end
L.checkpockethasitems = function(ins,s) emit(s,{'g4_pocket_has_items',ins.args[1],ins.args[2]}) end
L.bufferberryname = function(ins,s) emit(s,{'g4_buffer',ins.args[1],'item',ins.args[2]}) end
for _, name in ipairs({'getberrygrowthstage','getberryitemid','getberrymulchtype',
  'getberrymoisture','getberryyield','setberrymulch','plantberry','setberrywateringstate','harvestberry'}) do
  local operation = name
  L[operation]=function(ins,s) emit(s,{'g4_berry',operation,ins.args[1]}) end
end
L.settrainerflag = function(ins, s) emit(s, { "g4_set_trainer_flag", ins.args[1] }) end
L.cleartrainerflag = function(ins, s) emit(s, { "g4_clear_trainer_flag", ins.args[1] }) end
L.checktrainerflag = function(ins, s) emit(s, { "g4_check_trainer_flag", ins.args[1] }) end

-- the conversation ---------------------------------------------------------

-- `message` names an entry in the map's own text bank, which the map header's
-- msgArchiveID selects -- so the row carries the entry and the runner
-- resolves the bank.  Carrying a resolved string here instead would bake one
-- language into the lowering.
-- A GEN 4 `message` NAMES AN ENTRY, AND THE BANK IS THE MAP'S.
--
-- This used to lower straight to `show_text`, on the reading that "the row
-- carries the entry and the runner resolves the bank".  Nothing resolved it:
-- `Commands.show_text` looks its argument up in `data.text`, which the Gen 4
-- extractor keys `TEXT_Bnnnn_nnnnn`, so a bare index found nothing and the box
-- came up EMPTY.  `g4_message` is that join -- the map def's own `messages`
-- bank plus this entry -- and it has to be a separate verb because a Gen 1-3
-- `show_text` takes a whole id and a Gen 4 one takes half of one.
-- ...AND FROM WHICHEVER BANK THE BLOCK'S OWN FILE READS.
--
-- `ScriptContext_Load` takes a script file AND a text bank together, so a
-- block that lives in a shared file does NOT read the current map's message
-- archive -- it reads its band's.  A common script's `message 3` is entry 3 of
-- TEXT_BANK_COMMON_STRINGS wherever the player happens to be standing, and
-- resolving it against the town's bank would print some other map's line.
-- One place, because four commands print a line and three of them are signs.
local function message(entry, s)
  local bank = s.bankFor and s.bankFor(s.member)
  if bank then
    emit(s, { "g4_message_bank", bank, entry })
  else
    emit(s, { "g4_message", entry })
  end
end

L.message = function(ins, s) message(ins.args[1], s) end
-- FOUR MORE SPELLINGS OF THE SAME COMMAND, and `message2` -- which this used
-- to alias -- IS NOT ONE OF THEM.  Checked against the decoder's own table:
-- there is no opcode named `message2`, so that line lowered nothing.  The
-- real siblings are 0x2B, 0x2E and 0x2F, which differ only in how the box
-- animates, and 0x2D, which takes the entry out of a VAR instead of a byte.
L.messageinstant = L.message
L.messagenoskip = L.message
L.messagesynchronized = L.message
-- HEARTGOLD / SOULSILVER's `GenderMsgBox <male> <female>`: one of two entries
-- of the script's own bank by the player's gender (ScrCmd_GenderMsgBox reads
-- PlayerProfile_GetTrainerGender; anything not male takes the second).
L.gendermsgbox = function(ins, s)
  emit(s, { "g4_gender_message", ins.args[1], ins.args[2], s.bankFor and s.bankFor(s.member) })
end
-- ...and `GetStdMsgNaix <index> <destVar>`, which hands a script one of four
-- shared banks to print from with MsgBoxExtern (scrcmd_message.c,
-- ov01_022067C8): the day-of-week siblings 752, field moves 211, Cameron the
-- photographer 30, the shops 435; anything past the table is 0.
L.getstdmsgnaix = function(ins, s)
  emit(s, { "g4_std_msg_bank", ins.args[1], ins.args[2] })
end
L.messagevar = function(ins, s)
  emit(s, { "g4_message_var", ins.args[1], s.bankFor and s.bankFor(s.member) })
end

-- `messagefrombank <bank> <entry>` -- an explicit bank rather than the map's,
-- and otherwise the same operation, so it shares the row. The `instant` twin
-- differs only in not waiting for the printer, which `show_text` does for both
-- anyway (the same reason `g4_wait_button` is a no-op).
--
-- Nine uses over three bands -- tv_broadcast (6), mystery_gift_deliveryman (2)
-- and tv_reporter_interviews (1) -- and the latter two have 13 and 12 objects
-- behind them, which is how the band-reach invariant found them.
L.messagefrombank = function(ins, s)
  emit(s, { "g4_message_bank", ins.args[1], ins.args[2] })
end
L.messagefrombankinstant = L.messagefrombank
-- BW 0x0CC <dest>: the bank this script prints from, resolved at lowering
-- (the script's own member's bank), into a var
L.bwstorecurrentbank = function(ins, s)
  emit(s, { "g4_set_var", ins.args[1], (s.bankFor and s.bankFor(s.member)) or 0 })
end

-- `messagefromtrainertype` -- NO OPERANDS, and the entry comes off the object:
--
--     u8 trainerType = MapObject_GetTrainerType(*mapObj);
--     ScriptMessage_Show(ctx, ctx->loader, trainerType, TRUE, NULL);
--
-- `ctx->loader` is the loader the block was loaded WITH, so the bank is the
-- band's own -- the same resolution `message` does -- and only the entry is
-- unusual: it is the target object's trainer type, which a Gen 4 object record
-- already carries (`Gen4Events` reads it at offset 6).  So the bank is baked in
-- at lowering time, as it is for `message`, and the entry is read at run time
-- from `ctx.npc`.
L.messagefromtrainertype = function(_, s)
  emit(s, { "g4_message_trainer_type", s.bankFor and s.bankFor(s.member) })
end

-- `choosecustommessageword <unused> <resultVar> <destVar>` -- two destinations
-- and a literal 0 the macro emits for an operand pokeplatinum itself calls
-- unused. See the handler for why it answers "cancelled" rather than nothing.
L.choosecustommessageword = function(ins, s)
  emit(s, { "g4_choose_message_word", ins.args[1], ins.args[2], ins.args[3] })
end
-- `openmessage` -- AND ITS ABSENCE IS WHY `closemessage` WAS LOWERED ALONE.
-- The cartridge opens the field text window explicitly before printing into
-- it and closes it explicitly afterwards; we had the close and not the open,
-- so the pair was asymmetric in the one direction nothing complains about.
-- Ten sites, nine of them in `scripts_battles.s`, which is every trainer.
L.openmessage = function(_, s) emit(s, { "g4_open_message" }) end
-- `choosetwocustommessagewords <unused> <result> <dest1> <dest2>` (scrcmd.c
-- 3516): Jubilife TV's interview, two words; both 0xFFFF until chosen
L.choosetwocustommessagewords = function(ins, s)
  emit(s, { "g4_choose_two_message_words", ins.args[2], ins.args[3], ins.args[4] })
end
-- `getpartymonconteststat <slot> <type> <dest>` (scrcmd_party.c 331):
-- MON_DATA_COOL + type -- Pastoria's scarf man asks for 200
L.getpartymonconteststat = function(ins, s)
  emit(s, { "g4_party_contest_stat", ins.args[1], ins.args[2], ins.args[3] })
end
-- `checkheapmemory <assert>` (scrcmd.c 7025): records or asserts the field
-- heaps' free sizes -- a debugging probe with nothing to hand back
L.checkheapmemory = function() end
L.closemessage = function(_, s) emit(s, { "g4_close_message" }) end
L.closemessagewithouterasing = L.closemessage
L.waitbutton = function(_, s) emit(s, { "g4_wait_button" }) end
-- `showyesnomenu <destVar>` PUTS THE ANSWER SOMEWHERE, and this dropped it.
-- The row asked the question and the script then compared a var nothing had
-- written, so every yes/no in Sinnoh branched on stale state.
L.showyesnomenu = function(ins, s)
  emit(s, { "ask" })
  emit(s, { "g4_from_yesno", ins.args[1] })
end

L.lockall = function(_, s) emit(s, { "g4_lock_all" }) end
L.releaseall = function(_, s) emit(s, { "g4_release_all" }) end
-- LockLastTalked (0x2B4; HGSS 0x245) is LockAll's talked-to branch on its own
L.locklasttalked = function(_, s) emit(s, { "g4_lock_all" }) end
-- `lockobject` / `releaseobject`, which is what the decoder calls 0x62 and
-- 0x63.  These were written as `lock` and `release`, which are not opcode
-- names, so neither ever fired.
L.lockobject = function(ins, s) emit(s, { "g4_lock", ins.args[1] }) end
L.releaseobject = function(ins, s) emit(s, { "g4_release", ins.args[1] }) end
L.faceplayer = function(_, s) emit(s, { "g4_face_player" }) end

L.bufferplayername = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "player" }) end
-- `bufferpokemonname` is not an opcode either; the cartridge has one buffer
-- for a party member's SPECIES and another for its NICKNAME, plus move,
-- number and the counterpart's name.  All six are byte-slot-then-word.
-- ...and bufferpartymonspecies's second operand is a PARTY SLOT
-- (ScriptContext_GetVar -> Party_GetPokemonBySlotIndex), not a species.
L.bufferpartymonspecies = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "partyspecies", ins.args[2] })
end
L.bufferpartymonnickname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "nickname", ins.args[2] })
end
L.buffermovename = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "move", ins.args[2] })
end
L.buffernumber = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "number", ins.args[2] })
end
L.buffercounterpartname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "rival" })
end
L.bufferitemname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "item", ins.args[2] })
end

-- movement, sound and screen ----------------------------------------------

-- THE STEPS, not the offset.  `ins.movement` is the list the extractor
-- decoded out of the same member the instruction lives in (Gen4Movement); the
-- raw displacement it used to pass was meaningless to the runner, which is why
-- `g4_move` could do nothing with it but turn the object round.
--
-- A row with no list still turns the object to face the player, which is what
-- this did before and is better than a character talking to a wall.
L.applymovement = function(ins, s)
  emit(s, { "g4_move", ins.args[1], ins.movement })
end
L.waitmovement = function(_, s) emit(s, { "g4_wait_move" }) end
L.playse = function(ins, s) emit(s, { "g4_play_sound", ins.args[1] }) end
L.waitse = function(ins, s) emit(s, { "g4_wait_sound", ins.args[1] }) end
L.playcry = function(ins, s) emit(s, { "g4_play_cry", ins.args[1] }) end
L.playfanfare = function(ins, s) emit(s, { "g4_fanfare", ins.args[1] }) end
L.waitfanfare = function(_, s) emit(s, { "g4_wait_fanfare" }) end
-- `fadescreen <steps> <framesPerStep> <type> <colour>` -- FOUR operands, and the
-- DIRECTION IS THE THIRD. This passed the first two and the command read the
-- first, which is a constant 6 at all 736 reached sites; see `g4_fade` for the
-- measurement and for why the parity is the opposite of Hoenn's.
L.fadescreen = function(ins, s)
  emit(s, { "g4_fade", ins.args[3], ins.args[1], ins.args[2], ins.args[4] })
end
L.waitfadescreen = function(_, s) emit(s, { "g4_wait_fade" }) end
-- -- gen45wait1: FIELD FRAMES, not engine ticks -- the cartridge's script VM steps
-- 30 times a second (Gen4Commands.g4_wait_frames has the trace and the switch)
L.waittime = function(ins, s) emit(s, { "g4_wait_frames", ins.args[1] }) end

L.addobject = function(ins, s) emit(s, { "g4_show_object", ins.args[1] }) end
L.removeobject = function(ins, s) emit(s, { "g4_hide_object", ins.args[1] }) end

-- items --------------------------------------------------------------------

-- ALL FOUR ARE `(item, count, destVar)` -- `scrcmd_item.c` -- and all four
-- write whether they succeeded into that var, which the script then compares.
-- This used to name two of them `giveitem` and `takeitem`, which are not
-- opcodes (the decoder calls them `additem` and `removeitem`, after the
-- cartridge), so NO GIFT IN SINNOH WAS LOWERED AT ALL; and it dropped the
-- destination on the other two, so `checkitem` branched on a stale register.
L.additem = function(ins, s)
  emit(s, { "g4_give_item", ins.args[1], ins.args[2], ins.args[3] })
end
L.removeitem = function(ins, s)
  emit(s, { "g4_take_item", ins.args[1], ins.args[2], ins.args[3] })
end
L.checkitem = function(ins, s)
  emit(s, { "g4_check_item", ins.args[1], ins.args[2], ins.args[3] })
end
L.canfititem = function(ins, s)
  emit(s, { "g4_can_fit_item", ins.args[1], ins.args[2], ins.args[3] })
end

-- the trainer-battle preamble ---------------------------------------------

-- These four are generated, not hand-written: every trainer in the game gets
-- the same opening, which is why each occurs exactly 928 times -- once per
-- trainer in trdata.narc.  Lowering them is worth more than their share of
-- the listing suggests, because a script that stops at one stops before the
-- battle it exists to start.
L.gettrainerid = function(ins, s) emit(s, { "g4_get_trainer_id", ins.args[1] }) end
L.getapproachingtrainerid = function(ins, s)
  emit(s, { "g4_get_approaching_trainer_id", ins.args[1], ins.args[2] })
end
L.checkistrainerdoublebattle = function(ins, s)
  emit(s, { "g4_check_trainer_double", ins.args[1] })
end
L.checkhastwoalivemons = function(ins, s) emit(s, { "g4_check_two_alive", ins.args[1] }) end
L.getmovementtype = function(ins, s)
  emit(s, { "g4_get_movement_type", ins.args[1], ins.args[2] })
end
-- `trainerbattle` used to sit here and is not an opcode; the cartridge's own
-- name is `starttrainerbattle`, which is lowered further down with its two
-- operands.
-- `getrematchtrainerid <trainer> <destVar>` -- operand order is value then
-- DESTINATION, which is the reverse of `getmovementtype` two lines up, and the
-- C is the only place that says so: `trainerID = ScriptContext_GetVar(ctx)`
-- comes first, `destVar = ScriptContext_GetVarPointer(ctx)` second.  One use,
-- reached every time the player talks to a trainer they have already beaten.
-- THE APPROACH TRIO.  `startapproachingtrainertask <approachNum>`,
-- `checkisapproachingtrainertaskdone <approachNum> <destVar>` and
-- `getapproachingtrainertype <destVar>` are the "a trainer notices you and
-- walks over" sequence, and they are lowered DESPITE being unreachable here
-- today -- our overworld spots the player itself and then runs the trainer's
-- own script, so `Battles_ApproachingTrainer` is never entered.
--
-- They are lowered anyway because of what the script does with the middle one:
--
--     Battles_WaitTrainerSinglesTaskDone:
--       CheckIsApproachingTrainerTaskDone 0, VAR_RESULT
--       GoToIfEq VAR_RESULT, FALSE, Battles_WaitTrainerSinglesTaskDone
--
-- which is a jump to itself gated on a var the unlowered command never wrote.
-- The moment anything does dispatch that entry -- a map whose trainer uses the
-- approach band, a mod, the harness -- a stale FALSE in VAR_RESULT is not a
-- missing animation, it is a HANG.  Lowering it to the cartridge's own
-- degenerate answer (see the handler: no task means done) makes the loop
-- terminate on its first pass, which is exactly what the C does when there is
-- no task to wait for.
L.startapproachingtrainertask = function(ins, s)
  emit(s, { "g4_start_approach", ins.args[1] })
end
L.checkisapproachingtrainertaskdone = function(ins, s)
  emit(s, { "g4_approach_done", ins.args[1], ins.args[2] })
end
L.getapproachingtrainertype = function(ins, s)
  emit(s, { "g4_approach_type", ins.args[1] })
end
L.getrematchtrainerid = function(ins, s)
  emit(s, { "g4_get_rematch_trainer_id", ins.args[1], ins.args[2] })
end
-- `setmovecodeforfacingdirection` takes no operands and is answered by doing
-- nothing; see the handler for why that is a decision and not a stub.
L.setmovecodeforfacingdirection = function(_, s)
  emit(s, { "g4_set_move_code_facing" })
end
-- `StartVsSeeker <destVar>` (Platinum 0x20A): src/world/Gen4VsSeeker.lua
L.startvsseeker = function(ins, s)
  emit(s, { "g4_start_vs_seeker", ins.args[1] })
end
L.checkwonbattle = function(ins, s) emit(s, { "g4_check_won_battle", ins.args[1] }) end
-- Its twin, and NOT the negation of it: `CheckPlayerLostBattle` reads a
-- different bit of the same result mask, so a battle that ended some third way
-- (a draw, a fled wild) answers no to both.  One site in the cartridge.
L.checklostbattle = function(ins, s)
  emit(s, { "g4_check_lost_battle", ins.args[1] })
end

-- WHAT THE TRAINER SAYS, which until now was nothing at all.
--
-- `gettrainermessagetypes <preVar> <postVar> <notEnoughVar>` writes THREE
-- message-type numbers into three vars, and the operands are VAR IDS rather
-- than var-or-literals: the C takes them with `ScriptContext_GetVarPointer`,
-- not `ScriptContext_GetVar`.  Resolving them as values first -- which is what
-- most of this file does, and what a copy of a neighbouring lowering would do
-- -- would read the three destinations and then write to wherever their
-- CONTENTS pointed, which on a fresh save is var 0 three times.
--
-- The rematch twin differs only in the table it picks from, so both go through
-- one row with a flag; see `Gen4TrainerMessages.SCRIPT_TYPES` for the four
-- rows and for the literal zeroes that are the cartridge's own.
L.gettrainermessagetypes = function(ins, s)
  emit(s, { "g4_trainer_message_types",
            ins.args[1], ins.args[2], ins.args[3] })
end
L.gettrainerrematchmessagetypes = function(ins, s)
  emit(s, { "g4_trainer_message_types",
            ins.args[1], ins.args[2], ins.args[3], "rematch" })
end

-- `printtrainerdialogue <trainer> <messageType>` -- and THESE two ARE
-- var-or-literal (`ScriptContext_GetVar` both), which is the opposite of the
-- command above it.  The cartridge writes the string into the script message
-- buffer and prints it into the window `openmessage` opened, then waits for
-- the printer; the handler does the same through `show_text`.
L.printtrainerdialogue = function(ins, s)
  emit(s, { "g4_print_trainer_dialogue", ins.args[1], ins.args[2] })
end

-- signposts ---------------------------------------------------------------

-- Gen 4's sign boxes are a small state machine rather than one command:
-- draw, set what the box does, poll the player's choice, wait for it to
-- finish.  All four have to lower together or a sign opens and never closes.
-- A SIGN'S FIRST OPERAND IS ITS TEXT, and all three of these lowered it as if
-- it were part of the box.  `ScrCmd_DrawSignpostInstantMessage` (scrcmd.c)
-- reads `(messageID, signpostType, narcMember, unused)` and then does
-- `MessageLoader_GetString(ctx->loader, messageID, ...)` -- it draws the
-- wooden frame AND prints the line.  The frame is cosmetic; the line is the
-- sign.  159 of these in the cartridge, plus 26 scrolling ones, every one of
-- them silent.
--
-- The box itself stays the engine's own, which is why nothing here asks for
-- `signpostType` or the member: this port has one message box and it is
-- already the cartridge's art.
L.drawsignpostinstantmessage = function(ins, s)
  message(ins.args[1], s)
end
-- `drawsignposttextbox <type> <member>` draws an EMPTY frame -- there is no
-- message operand at all -- and whatever fills it comes later.  The engine
-- opens its box when something is printed into it, so this is genuinely
-- nothing to do rather than something skipped.
L.setsignpostcommand = function(_, s) emit(s, { "g4_signpost_command" }) end
-- `getsignpostinput <destVar>` is which line of a multi-choice sign was
-- picked.  Answering 0 -- the first -- is not the same as asking, and it is
-- said here rather than left as a stale register for the branch below it.
L.getsignpostinput = function(ins, s) emit(s, { "g4_signpost_input", ins.args[1] }) end
L.waitforsignpostdone = function(_, s) emit(s, { "g4_signpost_wait" }) end

-- odds and ends that the corpus actually reaches --------------------------

L.getplayermappos = function(ins, s) emit(s, { "g4_player_pos", ins.args[1], ins.args[2] }) end
L.getplayergender = function(ins, s) emit(s, { "g4_player_gender", ins.args[1] }) end
L.bufferrivalname = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "rival" }) end
L.waitcry = function(_, s) emit(s, { "g4_wait_cry" }) end
-- WHERE AN OBJECT STANDS, WHICH WAY IT FACES, AND HOW IT BEHAVES -- the three
-- rows a map's entry script uses to arrange its actors before you see them.
-- Twinleaf's player house calls all three (`setobjecteventpos 0, 2, 4 /
-- setobjecteventdir 0, 0 / setobjecteventmovementtype 0, 14`) and only the
-- first was lowered.
-- THE THREE ROWS THE NEW-GAME SCRIPT ENDS WITH, which are bookkeeping rather
-- than anything on screen: the size-contest record, Jubilife's lottery number
-- and the daily random level.  Named as no-ops so they stop going through the
-- unknown-command path -- a log line saying nothing is worse than one saying
-- which feature is absent.
-- Route 222's size contest (size_contest.c); the record is VAR_SIZE_CONTEST_RECORD
L.initsizecontestrecord = function(_, s) emit(s, { "g4_size_contest_init" }) end
L.buffersizecontestrecord = function(ins, s)
  emit(s, { "g4_size_contest_buffer", ins.args[1], ins.args[2], ins.args[3], "record" })
end
L.bufferpartypokemonsize = function(ins, s)
  emit(s, { "g4_size_contest_buffer", ins.args[1], ins.args[2], ins.args[3], "party" })
end
L.calcsizecontestresult = function(ins, s) emit(s, { "g4_size_contest_result", ins.args[1], ins.args[2] }) end
L.updatesizecontestrecord = function(ins, s) emit(s, { "g4_size_contest_update", ins.args[1] }) end
-- Jubilife's lottery number and the daily level are kept now
-- (Gen4Commands.g4_lottery_randomize / g4_daily_level_init)
L.randomizejubilifelottery = function(_, s) emit(s, { "g4_lottery_randomize" }) end
L.initdailyrandomlevel = function(_, s) emit(s, { "g4_daily_level_init" }) end

L.setobjecteventdir = function(ins, s)
  emit(s, { "g4_set_object_dir", ins.args[1], ins.args[2] })
end
L.setobjecteventmovementtype = function(ins, s)
  emit(s, { "g4_set_object_movement", ins.args[1], ins.args[2] })
end
-- ...AND ITS LIVE TWIN, WHICH IS A SEPARATE OPCODE AND WAS NEVER LOWERED.
--
-- `setobjecteventmovementtype` (above, 90 sites) rewrites the map's stored
-- TEMPLATE -- `MapHeaderData_SetObjectEventMovementType`.  `setmovementtype`
-- (30 sites) rewrites the LIVE actor -- `MapObject_SwitchMovementType`.  They
-- are adjacent in the command table and one letter apart in the name, and only
-- the template one was here, so all thirty live rows went through the
-- unknown-command path.
--
-- Eight of those thirty set `MOVEMENT_TYPE_FOLLOW_PLAYER`, and those eight are
-- the entire partner system: Barry out of Twinleaf, Cheryl, Riley, Marley,
-- Mira, Buck, and Amity Square's pet.  Without them Verity Lakefront's arrival
-- scene addresses `LOCALID_FOLLOWER`, finds nobody, and holds the input gate
-- for ever.
L.setmovementtype = function(ins, s)
  emit(s, { "g4_switch_movement", ins.args[1], ins.args[2] })
end
-- MAP_OBJ_STATUS_PERSISTENT -- the bit that decides whether an object survives
-- a map change (`sub_0206184C` deletes every object whose header id is not the
-- new map's unless it is set).  Five script sites, all of them on a partner.
L.setobjectflagispersistent = function(ins, s)
  emit(s, { "g4_set_object_persistent", ins.args[1], ins.args[2] })
end
-- FLAG_HAS_PARTNER (0x961), the save's own memory of an escort.  `sethaspartner`
-- 16 sites, `clearhaspartner` 22, `checkhaspartner` 2 -- and the clear is the
-- one that matters most, because at several sites it is the ONLY thing that
-- ends the escort (Lake Verity Low Water clears it and never touches the
-- movement type).
L.sethaspartner = function(_, s) emit(s, { "g4_set_partner", true }) end
L.clearhaspartner = function(_, s) emit(s, { "g4_set_partner", false }) end
L.checkhaspartner = function(ins, s)
  emit(s, { "g4_check_partner", ins.args[1] })
end
-- `setposition <localID> <x> <y> <z> <dir>`, and the GROUND coordinates are x
-- and z -- `MapObject_SetPosDirFromCoords(obj, x, y, z, dir)`, where y is
-- HEIGHT.  Reading them as x and y would put every placed actor on the wrong
-- tile, so the order is rearranged here rather than at the far end.
L.setposition = function(ins, s)
  emit(s, { "g4_place_object", ins.args[1], ins.args[2], ins.args[4],
            ins.args[5], ins.args[3] })
end

L.setobjecteventpos = function(ins, s)
  emit(s, { "g4_set_object_pos", ins.args[1], ins.args[2], ins.args[3] })
end

-- ...AND THE OTHER TWO THINGS A SCRIPT CAN PICK UP AND MOVE.
--
-- `ScrCmd_SetWarpEventPos` and `ScrCmd_SetBgEventPos` are the same shape as
-- the object one -- `(index, x, z)`, all three through `ScriptContext_GetVar`
-- so any of them may be a var -- and they move a WARP or a SIGN rather than a
-- character.  Both speak the matrix's coordinates, like every other coordinate
-- in a Gen 4 script, so both go through the same conversion.
L.setwarpeventpos = function(ins, s)
  emit(s, { "g4_set_warp_pos", ins.args[1], ins.args[2], ins.args[3] })
end
L.setbgeventpos = function(ins, s)
  emit(s, { "g4_set_bg_pos", ins.args[1], ins.args[2], ins.args[3] })
end
-- A SCRIPTED MENU IS THREE COMMANDS, AND ONLY THE MIDDLE ONE WAS LOWERED.
--
-- The cartridge builds one in three beats (scrcmd.c):
--
--     init(global|local)textmenu  anchorX anchorY cursor canExitWithB destVar
--     addmenuentryimm            entryStringID entryIndex     (once per line)
--     showmenu                                                 -- blocks
--
-- and `ResumeOnMenuSelection` waits for `destVar` to stop being
-- LIST_MENU_NO_SELECTION_YET.  The port lowered only `addmenuentryimm` and
-- `showmenu`, so the DESTINATION VAR -- the entire output of the menu -- was
-- dropped on the floor, and every script that then branched on it read
-- whatever the last command had left there.  161 of the 186 menus in this
-- cartridge write var 0x800C, which is the same register `showyesnomenu` uses,
-- so the stale value was usually the previous yes/no answer.
--
-- The init also decides WHICH TEXT BANK the entry ids name, and the two
-- spellings differ: `local` passes the script's own loader, `global` passes
-- NULL and the menu manager opens TEXT_BANK_MENU_ENTRIES instead.  90 of 151
-- are global.  See Gen4ScriptBands.MENU_ENTRIES_BANK.
local function menuInit(ins, s, bank)
  -- anchorX/anchorY are dropped on purpose: they are DS tile coordinates on a
  -- 256x192 screen (anchorX is 1 in 126 of 186 cases, 31 or 30 -- the
  -- right-hand edge -- in 56 more), and this port's menu places itself by its
  -- own rules on a screen of a different size.  Passing a foreign coordinate
  -- through would put the box off the edge; the cursor row and the B rule are
  -- real behaviour and are kept.
  -- ...but carried along, last, for the family whose menu does sit there
  -- (HGSS: ov01_021EDF78 / EDC84, the window's top-left at (x, y))
  emit(s, { "g4_menu_init", ins.args[5], ins.args[4], ins.args[3], bank, ins.args[1], ins.args[2] })
end

L.initglobaltextmenu = function(ins, s)
  menuInit(ins, s, require("src.import.Gen4ScriptBands").MENU_ENTRIES_BANK)
end
L.initglobaltextlistmenu = L.initglobaltextmenu
L.initlocaltextmenu = function(ins, s)
  menuInit(ins, s, s.bankFor and s.bankFor(s.member) or nil)
end
L.initlocaltextlistmenu = L.initlocaltextmenu

-- `addmenuentryimm <entryStringID> <entryIndex>` is TWO bytes, not three; the
-- third operand this used to pass was always nil.
L.addmenuentryimm = function(ins, s)
  emit(s, { "g4_menu_entry", ins.args[1], ins.args[2] })
end
-- The same row with both operands out of vars (`addmenuentry`, 0x29D), and the
-- list-menu form, whose middle operand is a SECOND COLUMN of text this port has
-- no place to draw -- `FieldMenuManager_AddListMenuEntry(entry, altText,
-- index)`.  The line and the value it stands for are what the script branches
-- on, so those are carried and the alt column is not.
L.addmenuentry = function(ins, s)
  emit(s, { "g4_menu_entry_var", ins.args[1], ins.args[2] })
end
L.addlistmenuentry = function(ins, s)
  emit(s, { "g4_menu_entry_var", ins.args[1], ins.args[3] })
end

L.showmenu = function(_, s) emit(s, { "g4_menu_show" }) end
L.showlistmenu = L.showmenu
-- One site in the whole cartridge, and its column count is a layout decision
-- this port does not take, so it opens as the single column everything else
-- uses.
L.showmenumulticolumn = L.showmenu
-- (`closemenu` was here and is not an opcode; the menu closes with the
-- script.)

-- a few that matter far more than their count --------------------------------

-- Each of these occurs only twenty-odd times and every one of them is load
-- bearing: without `warp` the player cannot leave a map, without
-- `starttrainerbattle` the trainer preamble above runs and then nothing
-- happens, and without `pokemartcommon` the clerk that motivated this file
-- says hello and sells nothing.  Frequency is a good guide to what to lower
-- first and a poor guide to what to stop at.
-- `warp` IS FIVE OPERANDS, NOT THREE, and the second is not one of the
-- useful ones.  `ScrCmd_Warp` (scrcmd.c:3566) reads
-- `(mapHeaderID, unused, x, z, direction)`, so passing args 1..3 handed the
-- runner the header, the padding and the X coordinate as if they were map,
-- x and y.  Every scripted warp in Sinnoh went to the wrong place or nowhere.
L.warp = function(ins, s)
  emit(s, { "g4_warp", ins.args[1], ins.args[3], ins.args[4], ins.args[5] })
end
L.starttrainerbattle = function(ins, s)
  emit(s, { "g4_start_battle", ins.args[1], ins.args[2] })
end
L.pokemartcommon = function(ins, s) emit(s, { "g4_pokemart", ins.args[1] }) end
L.pokemartspecialties = function(ins, s) emit(s, { "g4_pokemart", ins.args[1], "specialty" }) end
L.checkbadgeacquired = function(ins, s) emit(s, { "g4_check_badge", ins.args[1], ins.args[2] }) end
L.getplayerdir = function(ins, s) emit(s, { "g4_player_dir", ins.args[1] }) end
L.returntofield = function(_, s) emit(s, { "g4_return_to_field" }) end
L.waitforanimation = function(ins, s)
  emit(s, { "g4_wait_animation", ins.args[1] })
end
L.drawsignposttextbox = function(_, s) emit(s, { "g4_signpost_command" }) end
-- `drawsignpostscrollingmessage <messageID> <destVar>` prints its line into
-- the sign's window and then waits for the player, leaving what they pressed
-- in the var.  The line is the part that matters.
L.drawsignpostscrollingmessage = function(ins, s)
  message(ins.args[1], s)
  emit(s, { "g4_signpost_input", ins.args[2] })
end

-- ---------------------------------------------------------------------------

function Gen4ScriptVM.lowered(name) return L[name] ~= nil end

-- ---------------------------------------------------------------------------
-- the pool, and attaching it to maps
-- ---------------------------------------------------------------------------

local MapScripts = require("src.script.MapScripts")
local Logger = require("src.core.Logger")

local compiled = setmetatable({}, { __mode = "k" })

-- The `source` check is the same guard Gen3ScriptVM uses, and for the same
-- reason: a cache built by a different generation's extractor has a pool of
-- the same NAME and an entirely different shape, and attaching it would
-- produce maps whose scripts are another game's.
local function store(data)
  local pool = data and data.map_scripts
  if pool and pool.source == "RomExtractorGen4" then return pool end
  return nil
end
Gen4ScriptVM.store = store

-- Compile one label into ScriptRunner rows, following branches into the
-- labels they reach.  Memoised per pool, because a common script is reached
-- from hundreds of call sites and lowering it hundreds of times would be the
-- slowest thing in a boot.
function Gen4ScriptVM.compile(data, entry)
  local pool = store(data)
  local scripts = pool and pool.scripts
  if not (scripts and type(entry) == "string" and scripts[entry]) then return nil end

  compiled[scripts] = compiled[scripts] or {}
  local hit = compiled[scripts][entry]
  if hit ~= nil then return hit or nil end

  -- The band tables, resolved once per compile rather than per row: 668 call
  -- sites across the cartridge and a common script is reached from hundreds of
  -- them.  `memberBank` is the inverse -- which text bank a block's own member
  -- reads from -- and it is nil for the 1,094 members that are a map's own.
  local bands = pool.bands
  local memberBank = {}
  if bands then
    for _, band in pairs(bands) do
      if band.member and band.textBank then memberBank[band.member] = band.textBank end
    end
  end

  local out, queued, order, counter = {}, { [entry] = true }, { entry }, 0
  local state = {
    out = out,
    -- Which block a band id names: the highest threshold it clears picks the
    -- file, and the remainder indexes that file's entry points -- the same
    -- arithmetic `Gen4ScriptBands.classify` does for an object's script id.
    bandLabel = function(id)
      if not bands then return nil end
      local Bands = require("src.import.Gen4ScriptBands")
      local kind, name, index = Bands.classify(id)
      if kind ~= "band" then return nil end
      local band = bands[name]
      local label = band and band.entries and band.entries[index + 1]
      if label and scripts[label] then return label end
      return nil
    end,
    bankFor = function(member) return member and memberBank[member] or nil end,
    has = function(label) return type(label) == "string" and scripts[label] ~= nil end,
    want = function(label)
      if type(label) == "string" and scripts[label] and not queued[label] then
        queued[label] = true
        order[#order + 1] = label
      end
    end,
    newLabel = function()
      counter = counter + 1
      return ("%s_r%d"):format(entry, counter)
    end,
  }

  local index = 1
  while index <= #order do
    local label = order[index]
    index = index + 1
    -- EVERY block needs its label emitted before its rows, INCLUDING THE
    -- FIRST.  This used to skip the entry on the reading that execution starts
    -- there anyway -- true, and beside the point: a script that LOOPS BACK to
    -- its own first block jumps to a label `ScriptRunner.scanLabels` cannot
    -- find, because the only thing that makes a row a jump target is a `label`
    -- row.  878 sites in the cartridge jump to their own entry.  A `label` row
    -- costs nothing to execute (the runner skips it) and one row of storage.
    emit(state, { "label", label })
    -- WHICH MEMBER THIS BLOCK LIVES IN, which decides its text bank.  The
    -- label carries it -- "M0211/S0017" -- so there is nothing to look up.
    state.member = tonumber(label:match("^M(%d+)/"))
    local block = scripts[label]
    Gen4ScriptVM.lower(block and block.instructions, state)
  end

  compiled[scripts][entry] = out
  return out
end

-- A label's branches are resolved against the member it lives in, so a label
-- carries its member: "M0123/S0017".  One place that spelling is built, so a
-- change of key format does not have to be chased through the extractor and
-- the VM separately.
function Gen4ScriptVM.label(member, at)
  return ("M%04d/S%04X"):format(member, at)
end

-- A map's entry scripts are QUEUED, not run: `setMap -> onEnter` can happen
-- mid-warp while the warp command's own runner is still suspended-alive, and
-- starting a second runner there trips `ScriptRunner:run`'s assert.  The
-- overworld drains the queue once the world is idle.  Same helper, same
-- reasoning, as Gen3ScriptVM's.
local function queue(overworld, rows, ctx)
  if overworld and overworld.queueScript then
    overworld:queueScript(rows, ctx)
    return true
  end
  if overworld and overworld.runner then
    overworld.runner:run(rows, ctx)
    return true
  end
  return false
end

local PHASE_KEYS = {
  talk = { talk = true },
  scenes = { onEnter = true, onStep = true, onFrame = true, onResume = true },
}

-- What a map contributes.  Gen 4 has no TEXT constant the way Gen 2 and Gen 3
-- do -- an object event carries a SCRIPT ID and nothing else -- so the key
-- `talk` is indexed by is the script's own label, and the extractor writes
-- that same label into each object's `text` field.  Both halves derive it
-- from Gen4ScriptVM.label, so they cannot drift apart.
-- A BAND-CLASSIFIED EVENT'S BLOCK, WHICH IS HALF OF SINNOH.
--
-- `RomExtractorGen4.linkScripts` binds an object whose script id names a block
-- in the MAP'S OWN member straight to that label, and files every other one
-- under `entry.shared` as `{ id, band, entry, file, kind }` -- the
-- CLASSIFICATION, not the answer.  Nothing above the extractor ever read that
-- table, so those events had no script at all: measured over the cache,
--
--     objects  3,555   1,485 bound to a map-local label   1,821 shared   202 no script   47 sentinel
--     signs      682     402 bound                          280 shared
--
-- and the shared column is every trainer in the region (417), every item ball
-- (329), every hidden item (262), every berry tree (118), all 688 field-move
-- obstacles, both Pokemon Center upper floors (54 each) and the 92 objects on
-- `common_scripts`.  2,100 events, 49.6% of the 4,237 on the maps, and pressing
-- A on any of them did nothing whatsoever.
--
-- NOT ONE TRAINER IN PLATINUM COULD BE FOUGHT.  The 417 carry a resolved
-- `trainer = { id, class, className, party }` from the band, and nothing read
-- that either, so they could not be started by talking; `checkTrainerSight`
-- keys on `sightRange`, which the Gen 4 extractor does not write, so they could
-- not be started by being spotted.  Both halves are dead and this is the first.
--
-- THE RESOLUTION IS THE ARITHMETIC THIS FILE ALREADY DOES.  `state.bandLabel`
-- in `compile` and `Gen4ScriptBands.classify` both say it: the band names the
-- file, the remainder indexes that file's entry points, and the pool's own
-- `bands` table carries both.  So NOTHING NEEDS RE-EXTRACTING -- 2,100 of the
-- 2,101 shared records resolve out of a cache already on disk, to 382 distinct
-- blocks totalling 96,642 compiled rows, with none compiling to nothing.
--
-- The one that does not resolve has no band: that is the link stage's OTHER
-- reason for filing a record here, a map-local id that found no block, and
-- exactly one event in the cartridge is it.  It has no label to offer and must
-- not read as a band failure, which is why the test below is the label rather
-- than the record.
local function sharedLabel(pool, record)
  if type(record) ~= "table" then return nil end
  local bands = pool and pool.bands
  local band = record.band and bands and bands[record.band]
  local label = band and band.entries and band.entries[(record.entry or 0) + 1]
  if type(label) == "string" and pool.scripts and pool.scripts[label] then
    return label
  end
  return nil
end

local function contributionFor(data, mapId, entry)
  local pool = store(data)
  local contribution = {}
  local talk = {}
  local function add(label)
    if type(label) ~= "string" or talk[label] then return end
    local rows = Gen4ScriptVM.compile(data, label)
    if rows then talk[label] = rows end
  end
  for _, label in pairs(entry.objects or {}) do add(label) end
  for _, label in pairs(entry.signs or {}) do add(label) end
  -- ...AND THE SHARED HALF, through the same resolver `bindObjects` stamps with.
  -- Both sides are needed and neither is enough: the label goes on the object so
  -- `talkTo` has something to ask for, and the rows go in the view so the ask
  -- finds them.  One without the other is a press of A that reaches nothing,
  -- which is indistinguishable from the bug being fixed here.
  --
  -- `add` memoises inside the map, and `compile` memoises across them, so the
  -- 2,100 events cost 382 compiles rather than 2,100 -- which matters because
  -- the berry-tree block alone is 2,904 rows and 118 objects point at it.
  for _, record in pairs((entry.shared or {}).objects or {}) do
    add(sharedLabel(pool, record))
  end
  for _, record in pairs((entry.shared or {}).signs or {}) do
    add(sharedLabel(pool, record))
  end
  if next(talk) then contribution.talk = talk end

  -- THE MAP'S OWN ENTRY CONDITIONS.
  --
  -- `entry.callbacks` and `entry.tables` are the init-script member the link
  -- stage now reads -- see Gen4InitScripts for the format, and for why three
  -- separate reports from play ("a woman blocking the door", "mom does
  -- nothing as i come down stairs", "my rival doesnt talk to me") were all
  -- this one gap.  The shapes are deliberately the ones `Gen3ScriptVM` already
  -- produces, because `MapScripts` declares `onEnter` and `onFrame` for Gen 3
  -- and the overworld already asks for both every frame; nothing above this
  -- file needs to learn a fourth generation's spelling.
  local onEnter, onResume = {}, {}
  local transitions = {}
  -- ...BUT BY KIND, NOT BY TABLE ROW, on Platinum / HGSS: ON_TRANSITION runs
  -- in the warp task (field_warp_tasks.c TryStartMapScriptByType
  -- INIT_SCRIPT_ON_TRANSITION), ON_LOAD then ON_RESUME later from the field's
  -- own init (fieldmap.c), and GetMapLoadScriptId finds each by its type
  -- wherever it sits in the header. The Whirl Islands' B2F (D40R0104) lists
  -- its ON_RESUME (the sage stands aside when VAR_TEMP_x4003 is 111) before
  -- the ON_TRANSITION that sets 111: read front to back, the sage never moved
  -- and blocked the way to Lugia for good.
  local callbacks = entry.callbacks or {}
  if not require("src.core.GameVersion").isGen5() then
    local RANK = { [2] = 1, [4] = 2, [3] = 3 }
    local sorted = {}
    for i, callback in ipairs(callbacks) do sorted[i] = { callback, i } end
    table.sort(sorted, function(a, b)
      local ra, rb = RANK[a[1].type] or 4, RANK[b[1].type] or 4
      if ra ~= rb then return ra < rb end
      return a[2] < b[2]
    end)
    callbacks = {}
    for i, pair in ipairs(sorted) do callbacks[i] = pair[1] end
  end
  for _, callback in ipairs(callbacks) do
    -- ...AND ON_LOAD / ON_RESUME AGAIN EVERY TIME THE FIELD COMES BACK
    -- (fieldmap.c runs both from the field's init, which a battle's end
    -- rebuilds): the Lake of Rage's ON_LOAD shows Lance after the red
    -- Gyarados while the talk script that started the battle is suspended
    if callback.type == 3 or callback.type == 4 then
      local rows = Gen4ScriptVM.compile(data, callback.script)
      if rows then onResume[#onResume + 1] = rows end
    end
    -- ON_LOAD, ON_TRANSITION and ON_RESUME all run once as the map comes up.
    -- The cartridge distinguishes them by how far through the load it is --
    -- ON_LOAD while the map is being built, ON_RESUME on coming back to the
    -- field from a menu or a battle -- and this engine has one seam at the
    -- point all three have passed.  Running them in the order they appear is
    -- the cartridge's order too, because the table is read front to back.
    local rows = Gen4ScriptVM.compile(data, callback.script)
    if rows then
      onEnter[#onEnter + 1] = rows
      -- remembered per entry: a CONTINUE does not run this one (see onEnter)
      if callback.type == 2 then transitions[#onEnter] = true end
    end
  end

  local onFrame = {}
  for _, tbl in ipairs(entry.tables or {}) do
    for _, row in ipairs(tbl.rows or {}) do
      local rows = Gen4ScriptVM.compile(data, row.script)
      if rows then onFrame[#onFrame + 1] = { a = row.a, b = row.b, rows = rows } end
    end
  end

  if #onResume > 0 then
    -- RUN AT ONCE, not queued: the script that started the battle is waiting
    -- to carry on, and on the cartridge these finish before it does
    contribution.onResume = function(game, overworld)
      local Runner = require("src.script.ScriptRunner")
      for _, rows in ipairs(onResume) do
        local r = Runner.new(game, overworld)
        -- a map callback: its SetFlag / ClearFlag may move live objects
        -- (Commands' syncFlagObjects)
        local ok, err = pcall(r.run, r, rows, { mapId = mapId, mapCallback = true })
        if not ok then require("src.core.Logger").warn("gen4 map resume script: %s", tostring(err)) end
      end
    end
  end
  if #onEnter > 0 or #onFrame > 0 then
    contribution.onEnter = function(_, overworld)
      -- A fresh visit re-arms the frame table, for the reason Gen3ScriptVM
      -- gives: these closures outlive the map, and a save loaded back into the
      -- same map has to be asked again.
      for _, g in ipairs(onFrame) do g.armed = nil end
      -- A CONTINUE IS NOT A WALK IN.  FieldTask_ContinueGame_Normal
      -- (field_warp_tasks.c) restores the objects from the save and never
      -- reaches sub_02053038, which is where ClearTempFieldEventData and
      -- ON_TRANSITION live: the save already holds what the last transition
      -- and everything after it left.  Running it again on a load rewound
      -- whatever the map had moved on since -- Ilex Forest's resets every
      -- Farfetch'd stick var and both blind spots, so a game saved mid-chase
      -- came back with the birds where they had run to but the sticks armed
      -- for where they started.
      --
      -- So it is NOT RUN at all.  What the cartridge stands up instead comes
      -- from the save: a gym's state is the save's Gymmick (HGSS) or
      -- PersistedMapFeatures (Platinum), which Save_Gymmick_Clear /
      -- PersistedMapFeatures_Init -- also only on a walk in -- left alone, and
      -- the field's own init (Gymmick_Init / DynamicMapFeatures_Init) builds
      -- the room from it.  setMap does that half (Gen4Commands.restoreOnContinue).
      -- (Black / White's continue skips its type-2 script the same way: ov20
      -- 0x2183DE4, see OverworldController's gen5Continuing)
      local continuing = overworld and (overworld.gen4Continuing or overworld.gen5Continuing)
      for i, rows in ipairs(onEnter) do
        if continuing and transitions[i] then
          -- skipped: FieldTask_ContinueGame_Normal / FieldTask_LoadSavedGameMap
        else
          -- a map callback: its SetFlag / ClearFlag may move live objects
          -- (Commands' syncFlagObjects)
          queue(overworld, rows, { mapId = mapId, mapCallback = true })
        end
      end
    end
  end

  -- ASKED EVERY IDLE FIELD FRAME, which is what the cartridge does:
  -- `field_control.c` calls `FieldSystem_RunInitScript(ON_FRAME_TABLE)` from
  -- three places in the input loop, and the FIRST matching row wins.
  --
  -- BOTH SIDES ARE RESOLVED, not just the left one.  `FieldSystem_TryGetVar`
  -- answers a var's value when the id names one and THE ID ITSELF when it does
  -- not, so `0x40A4 vs 0x0000` is "var 0x40A4 equals zero" while a row with
  -- two var ids is a var-to-var comparison.  Reading the right-hand side as a
  -- literal always would be right for this cartridge's 207 rows and wrong in
  -- principle; `valueOf` is the rule itself.
  --
  -- A row that has fired is not asked again until its two sides stop matching.
  -- On the cartridge nothing stops a row re-firing, because a scene all but
  -- always rewrites the var it is gated on -- Twinleaf's `setvarfromvalue
  -- 0x40A4, 1` is exactly that -- but one that does not would otherwise run
  -- every frame, which is a hang rather than a glitch.
  if #onFrame > 0 then
    contribution.onFrame = function(game, overworld)
      local Gen4Commands = require("src.script.Gen4Commands")
      local ctx = { save = game.save, game = game, overworld = overworld }
      for _, g in ipairs(onFrame) do
        local matched = Gen4Commands.valueOf(ctx, g.a) == Gen4Commands.valueOf(ctx, g.b)
        if not matched then
          g.armed = true
        elseif g.armed ~= false then
          g.armed = false
          overworld.runner:run(g.rows, { mapId = mapId })
          return true
        end
      end
      return false
    end
  end

  -- THE COORDINATE TRIGGERS, joined back to where they are.
  --
  -- The link stage resolved each one's script to a label and filed it under
  -- the event's position in the map's own list; the maps stage put the
  -- localised rectangle on `def.coordEvents` under the same index.  Joining
  -- here rather than duplicating either half is the same split `bindObjects`
  -- makes, and for the same reason: the map defs are written before a single
  -- script has been decoded.
  local coords = {}
  local def = data and data.maps and data.maps[mapId]
  for index, label in pairs(entry.coords or {}) do
    local where = def and def.coordEvents and def.coordEvents[index]
    local rows = where and Gen4ScriptVM.compile(data, label)
    if rows then
      coords[#coords + 1] = {
        x = where.x, y = where.y,
        -- A Gen 4 trigger covers a RECTANGLE.  114 of the cartridge's 186 are
        -- one cell, and the other 72 are not -- a doorway four tiles wide, a
        -- corridor six deep -- so the extent is honoured rather than the
        -- corner taken as the whole of it.  Missing or zero reads as one,
        -- which is what a cell with no extent is.
        width = math.max(tonumber(where.width) or 1, 1),
        height = math.max(tonumber(where.height) or 1, 1),
        var = where.var, value = where.value, rows = rows,
        -- (the event itself, whose cell is read at the step: Victory Road's
        -- gate trigger is moved into the grid when its map is entered,
        -- src/world/Gen5VictoryRoad.lua)
        where = where,
      }
    end
  end

  if #coords > 0 then
    -- WHICH ROWS HAVE FIRED WHERE THE PLAYER IS STANDING.
    --
    -- The memory and its two-part key are Gen3ScriptVM's, and the reasoning
    -- there applies here unchanged: a trigger is gated on a var, so the same
    -- cell can be asked again with a different answer, but one ROW must not
    -- run twice for one visit -- and "somewhere else" cannot mean "asked about
    -- a different cell", because a script that walks the player back off the
    -- trigger does not report a step.  `overworld.cellSerial` counts cell
    -- changes however they happen, which is the question this wants to ask.
    local firedAt, fired = nil, {}
    contribution.onStep = function(game, overworld, x, y)
      if overworld.runner:isRunning() then return false end
      local here = ("%s|%d,%d"):format(tostring(overworld.cellSerial or 0), x, y)
      if firedAt ~= here then firedAt, fired = here, {} end
      local Gen4Commands = require("src.script.Gen4Commands")
      local ctx = { save = game.save, game = game, overworld = overworld }
      -- BLACK / WHITE'S QUICKSAND (behaviour 0x7C, Gen5Quicksand): on a sand
      -- cell only a pit's own rule runs its event -- the centre, or a player
      -- standing still
      local Quicksand = require("src.world.Gen5Quicksand")
      local sand = Quicksand.onSand(overworld, x, y)
      for i, coord in ipairs(coords) do
        local cx, cy = coord.where.x or coord.x, coord.where.y or coord.y
        local inside = x >= cx and x < cx + coord.width
                       and y >= cy and y < cy + coord.height
        if inside and sand and not Quicksand.pitFires(overworld, coord, x, y) then inside = false end
        -- ONLY THE VAR SIDE IS RESOLVED.  `sub_0203CC14` is
        -- `TryGetVar(e.var) == e.value` -- the value is compared RAW, unlike
        -- the init frame table two functions up, where BOTH sides go through
        -- `TryGetVar`.  They look like the same test and they are not, and
        -- resolving the value as well would turn any trigger that wants a
        -- number at or above 0x4000 into a comparison against a var.
        if not fired[i] and inside
           and Gen4Commands.valueOf(ctx, coord.var) == (tonumber(coord.value) or 0) then
          fired[i] = true
          Logger.debug("gen4 coord: %s (%d,%d) row %d fired (var %s == %s)",
                       mapId, x, y, i, tostring(coord.var), tostring(coord.value))
          overworld.runner:run(coord.rows, { mapId = mapId })
          return true
        end
      end
      -- WHY A TRIGGER THE PLAYER IS STANDING ON DID NOT FIRE.  The two ways it
      -- can decline look identical from inside the game -- the row already ran
      -- this visit, or the var does not hold the value it wants yet -- and a
      -- scene that needs both halves of a sequence to land in order is exactly
      -- where that matters.  Silent unless the player is on a trigger.
      for i, coord in ipairs(coords) do
        local cx, cy = coord.where.x or coord.x, coord.where.y or coord.y
        local inside = x >= cx and x < cx + coord.width
                       and y >= cy and y < cy + coord.height
        if inside then
          local got = Gen4Commands.valueOf(ctx, coord.var)
          Logger.debug("gen4 coord: %s (%d,%d) row %d declined -- %s",
                       mapId, x, y, i,
                       fired[i] and "already ran this visit"
                         or ("var %s is %s, wants %s"):format(
                              tostring(coord.var), tostring(got),
                              tostring(coord.value)))
        end
      end
      return false
    end
  end

  return next(contribution) and contribution or nil
end

-- WHAT AN OBJECT SAYS WHEN YOU PRESS A ON IT.
--
-- Every earlier generation puts a TEXT constant in the object's own record
-- and `OverworldState:talkTo` reads it as `npc.def.text`.  A Gen 4 object has
-- no such thing: it carries a SCRIPT ID, which is an index into its map's own
-- entry-point list, and the list only exists once the scripts have been
-- decoded.  So the cache's map objects have no `text` and pressing A on an
-- NPC in Sinnoh reached `showMapText(nil)` -- "no text for Twinleaf Town/nil"
-- in the log, and nothing at all on screen.
--
-- The join already exists: the link stage resolved every object's script id
-- to a label and filed it under the object's localId.  This stamps that label
-- back onto the object record, which is where the engine looks, so the two
-- halves stay one fact.  It is done HERE rather than in the extractor because
-- the maps table is written before a single script has been decoded, and a
-- nine-megabyte rewrite to add one string per object would be the wrong
-- trade.
--
-- Signs are the same shape and are keyed by their index in the map's own
-- list, which is what the extractor filed them under.
function Gen4ScriptVM.resolveTalk(data,mapId,index,textConst)
  local pool=store(data)
  local entry=pool and pool.maps and pool.maps[mapId]
  local label=entry and entry.objects and index and entry.objects[index]
  if not label and entry and entry.shared and index then
    label=sharedLabel(pool,(entry.shared.objects or {})[index])
  end
  if not label and type(textConst)=='string' then label=textConst end
  return label and Gen4ScriptVM.compile(data,label) or nil
end

function Gen4ScriptVM.bindObjects(data)
  local pool = store(data)
  if not (pool and pool.maps and data and data.maps) then return 0 end
  local stamped = 0
  for mapId, entry in pairs(pool.maps) do
    local def = data.maps[mapId]
    if type(def) == "table" then
      for i, object in ipairs(def.objects or {}) do
        -- `index`, not `localId`: a map can carry the same localId twice and
        -- the link stage keys by position for exactly that reason.
        local key = object.index or i
        local label = entry.objects and entry.objects[key]
        -- The map's own member first, then the band's block.  The two are
        -- disjoint by construction -- `place` files a record under `shared`
        -- only when the local lookup already failed -- so the order is a
        -- statement of precedence rather than a guard against a clash.
        if label == nil and entry.shared then
          label = sharedLabel(pool, entry.shared.objects
                                    and entry.shared.objects[key])
        end
        if label and object.text == nil then
          object.text = label
          stamped = stamped + 1
        end
      end
      for i, sign in ipairs(def.signs or {}) do
        local key = sign.index or i
        local label = entry.signs and entry.signs[key]
        if label == nil and entry.shared then
          label = sharedLabel(pool, entry.shared.signs
                                    and entry.shared.signs[key])
        end
        if label and sign.text == nil then
          sign.text = label
          stamped = stamped + 1
        end
      end
    end
  end
  return stamped
end

function Gen4ScriptVM.register(data, phase)
  local keep = PHASE_KEYS[phase]
  local pool = store(data)
  if not (pool and pool.maps) then return 0 end
  -- The labels have to be on the objects before the first press of A, and
  -- `talk` is the phase that owns them.
  if phase == "talk" or phase == nil then
    local stamped = Gen4ScriptVM.bindObjects(data)
    Logger.info("gen4 script vm: %d object(s) and sign(s) carry their script "
                .. "label", stamped)
  end
  local attached = 0
  for mapId, entry in pairs(pool.maps) do
    local ok, contribution = pcall(contributionFor, data, mapId, entry)
    if ok and contribution and keep then
      local filtered = {}
      for key, value in pairs(contribution) do
        if keep[key] then filtered[key] = value end
      end
      contribution = next(filtered) and filtered or nil
    end
    if ok and contribution then
      MapScripts.attachBase(mapId, contribution)
      attached = attached + 1
    elseif not ok then
      Logger.warn("gen4 script vm: %s failed to compile (%s)", mapId, tostring(contribution))
    end
  end
  Logger.info("gen4 script vm: %d maps attached (%s)", attached, tostring(phase or "all"))
  return attached
end

-- Lower one decoded script.  Anything without an entry becomes an explicit
-- `g4_unimplemented` row rather than nothing: a silently dropped command is a
-- script that runs and quietly does the wrong thing, which is far harder to
-- find than one that reports what it could not do.
-- THE NEXT LAYER DOWN, by how often the cartridge actually asks ------------
--
-- An unlowered command is not a stall -- it emits `g4_unimplemented` and the
-- block carries on -- so these were inert rather than blocking.  That is also
-- why they are easy to leave: nothing ever breaks loudly.  Taken in frequency
-- order across all 8,567 decoded blocks, which is the only honest priority.
--
-- Every one below is read from its own `ScrCmd_*` in pret rather than from its
-- name.  The names mislead in both directions: `getpartymonspecies` takes the
-- SLOT IN A VAR and writes the species to a second var, and `checkmoney`
-- writes a BOOLEAN rather than the amount.

-- `ScriptContext_Pause(ctx, ScriptContext_CheckABPress)` -- the same wait
-- `waitbutton` performs, and it already has a verb.
L.waitabpress = function(_, s) emit(s, { "g4_wait_button" }) end

-- `*mapID = ctx->fieldSystem->location->mapHeaderID` -- the HEADER id, which
-- is the number the map def carries as `header`, not the engine's map key.
L.getcurrentmapid = function(ins, s) emit(s, { "g4_get_map_id", ins.args[1] }) end

-- `*destVar = LCRNG_Next() % upperBound`, and the bound is read THROUGH
-- `ScriptContext_GetVar`, so it may itself be a var.
L.getrandom = function(ins, s)
  emit(s, { "g4_get_random", ins.args[1], ins.args[2] })
end

L.getrandom2 = function(ins,s)
  emit(s, {'g4_get_random',ins.args[1],ins.args[2]})
  emit(s, {'wait',1})
end
L.buffervaluepaddingdigits = function(ins,s)
  emit(s, {'g4_buffer_padded_number',ins.args[1],ins.args[2],ins.args[3],ins.args[4]})
end

-- `Party_HealAllMembers`.  The engine already has this verb for four other
-- cartridges and it means the same thing on all five.
L.healparty = function(_, s) emit(s, { "heal_party" }) end

-- `*destVar = currentMoney < value ? FALSE : TRUE` -- a yes/no, NOT the
-- balance, and `value` is a literal WORD rather than a var.
L.checkmoney = function(ins, s)
  emit(s, { "g4_check_money", ins.args[1], ins.args[2] })
end
L.removemoney = function(ins, s) emit(s, { "g4_remove_money", ins.args[1] }) end

-- THE MONEY WINDOW.  These said "a HUD this port does not draw ... a noop
-- here is the truth: there is nothing to show or hide", which was true and is
-- the second claim of its kind this week to stop being so: there is a window
-- now (`src/ui/Gen4MoneyWindow.lua`), drawn the same way the save panel and
-- FireRed's lift window are.
--
-- 109 invocations over the decoded corpus, second only to the doors, and NOT
-- the shop's balance -- this is the standalone window a field script puts up
-- while you decide: the Game Corner, the Day-Care's fee, the Ribbon
-- Syndicate, Floaroma's flower seller, the Pastoria gates, the cafe.
--
-- `showmoney <left> <top>` -- BOTH var-or-literal, and in THAT order.  pret's
-- middle layer swaps the parameter names twice so they cancel
-- (`ScrCmd_ShowMoney` reads left then top, `FieldMenu_CreateMoneyWindow`
-- declares them the other way round, and `Window_Add` takes left then top
-- again); the call sites settle it -- `ShowMoney 20, 2` puts a ten-tile window
-- in the top right of a 32-tile screen.
L.showmoney = function(ins, s)
  emit(s, { "g4_money_window", "show", ins.args[1], ins.args[2] })
end
L.hidemoney = function(_, s) emit(s, { "g4_money_window", "hide" }) end

-- `u16 *partySlot = GetVarPointer; u16 *destVar = GetVarPointer` -- BOTH are
-- var ids, and the slot is the VALUE HELD IN THE FIRST.  An egg reads as
-- SPECIES_NONE rather than as the species inside it.
L.getpartymonspecies = function(ins, s)
  emit(s, { "g4_party_species", ins.args[1], ins.args[2] })
end

-- `destVar = GetVarPointer; species = GetVar` -- so the species may be a var,
-- and eggs are skipped here too.
L.checkpartyhasspecies = function(ins, s)
  emit(s, { "g4_party_has_species", ins.args[1], ins.args[2] })
end

-- `SystemVars_GetPlayerStarter` -- which starter the player chose, kept in the
-- system vars rather than derived from the party, because the party can lose
-- it.
L.getplayerstarterspecies = function(ins, s)
  emit(s, { "g4_starter_species", ins.args[1] })
end
-- HEARTGOLD / SOULSILVER'S STARTER. `ChooseStarter` (ScrCmd_ChooseStarter ->
-- LaunchStarterChoiceScene, choose_starter.c) runs Elm's turntable and then
-- ADDS THE CHOICE TO THE PARTY ITSELF -- Chikorita, Cyndaquil or Totodile at
-- level 5 -- so the lab script follows it with `GetPartyMonSpecies 0` rather
-- than a give. `SetStarterChoice <var>` stores the species in the save's
-- starter field and `GetStarterChoice <var>` reads it back.
L.choosestarter = function(_, s) emit(s, { "g4_hgss_choose_starter" }) end
L.setstarterchoice = function(ins, s) emit(s, { "g4_set_starter_choice", ins.args[1] }) end
L.getstarterchoice = function(ins, s) emit(s, { "g4_starter_species", ins.args[1] }) end
L.placestarterballsinelmslab = function(_, s) emit(s, { "g4_place_starter_balls" }) end
-- `GetFriendSprite <var>`: the other hero's overworld sprite -- Ethan's for
-- a girl, Lyra's for a boy -- into the object-graphics var the friend wears.
L.getfriendsprite = function(ins, s) emit(s, { "g4_friend_sprite", ins.args[1] }) end
-- `CatchingTutorial`: the friend catches a Rattata on Route 29
L.catchingtutorial = function(_, s) emit(s, { "g4_hgss_catching_tutorial" }) end
-- `NameRival <var>`: the naming screen for the rival, var = 1 when nothing
-- was entered (the lab script asks again until something is)
L.namerival = function(ins, s) emit(s, { "g4_name_rival", ins.args[1] }) end
-- THE POKEGEAR AND MOM'S SAVINGS (HGSS), save state only: which cards and
-- phone numbers are registered, how far the map is unlocked, and the balance.
L.registerpokegearcard = function(ins, s) emit(s, { "g4_pokegear_card", ins.args[1] }) end
L.registergearnumber = function(ins, s) emit(s, { "g4_pokegear_number", ins.args[1] }) end
L.checkregisteredphonenumber = function(ins, s) emit(s, { "g4_pokegear_has_number", ins.args[1], ins.args[2] }) end
L.scrcmd_804 = function(ins, s) emit(s, { "g4_pokegear_map_level", ins.args[1] }) end
-- HGSS's points box (overlay_22.c ScrCmd_116-118, ov01_021EEC00): one
-- 10 x 2 window for coins (0), Battle Points (1) or athlete points (2)
L.scrcmd_116 = function(ins, s) emit(s, { "g4_points_window", "show", ins.args[1], ins.args[2], ins.args[3] }) end
L.scrcmd_117 = function(_, s) emit(s, { "g4_points_window", "hide" }) end
-- HGSS's CheckGiveCoins <destVar> <amount> is Platinum's checkcanaddcoins
L.checkgivecoins = function(ins, s) L.checkcanaddcoins(ins, s) end
-- HGSS commands that are Platinum's under another name or operand order
-- (pokeheartgold scrcmd_c.c / scrcmd_party.c / field/scrcmd_pokemon_misc.c):
-- ScrCmd_517 Party_HasMon <species, destVar>; ScrCmd_518 sets every party
-- Deoxys to <form> (the Route 3 meteorite) as ChangeDeoxysForm does;
-- CheckMonSeen <species, destVar>; GiveRibbon <slot, ribbon>; MonHasRibbon
-- <destVar, slot, ribbon>; MonAddFriendship <value, slot>; WaitButtonOrDelay
-- <frames> (A or B ends it early)
L.scrcmd_517 = function(ins, s) emit(s, { "g4_party_has_species2", ins.args[1], ins.args[2] }) end
L.scrcmd_518 = function(ins, s) emit(s, { "g4_deoxys_form", ins.args[1] }) end
L.checkmonseen = function(ins, s) emit(s, { "g4_bw_dex_seen", ins.args[1], ins.args[2] }) end
L.giveribbon = function(ins, s) emit(s, { "g4_set_mon_ribbon", ins.args[1], ins.args[2] }) end
L.monhasribbon = function(ins, s) emit(s, { "g4_get_mon_ribbon", ins.args[1], ins.args[2], ins.args[3] }) end
L.monaddfriendship = function(ins, s) emit(s, { "g4_increase_friendship", ins.args[1], ins.args[2] }) end
L.waitbuttonordelay = function(ins, s) emit(s, { "g4_wait_ab_press_time", ins.args[1] }) end
-- ScrCmd_374 is MapObject_SetVisible FALSE, MakeObjectVisible's other half --
-- and pret's name for that bit reads backwards: MAPOBJECTFLAG_VISIBLE (1 << 9)
-- is Platinum's MAP_OBJ_STATUS_HIDE. ScrCmd_102 sets it on the camera-focus
-- object it creates, the follower gets it while you cycle or surf, Vermilion
-- Gym's and the Goldenrod Tunnel's SPRITE_STOP blockers get it from their
-- map's resume script (invisible, still solid), and D24R0203 sets it on the
-- player on arrival and clears it with ScrCmd_374 as they drop in. So 374
-- SHOWS the object again and MakeObjectVisible (lowered as `showobject`,
-- below) HIDES it -- the drawing only, never the event flag or the collision
-- (HgssModelObjects.setInvisible). Lowered the other way round, every
-- blocker stood on screen and the player who fell into D24R0203 vanished.
-- ScrCmd_446 is the current map id; ScrCmd_545 the Unown forms seen
L.scrcmd_374 = function(ins, s) emit(s, { "g4_object_invisible", ins.args[1], false }) end
L.scrcmd_446 = function(ins, s) emit(s, { "g4_get_map_id", ins.args[1] }) end
L.scrcmd_545 = function(ins, s) emit(s, { "g4_unown_forms_seen", ins.args[1] }) end
-- FollowerPokeIsEventTrigger <event, slot, destVar> (scrcmd_c.c 4379): 1 only
-- for a distributed event Pokemon whose met data MonMetadataMatchesEvent
-- accepts (Spiky-eared Pichu, the Arceus / Sinjoh events, the Celebi ones);
-- a Pokemon from the Mystery Gift carries the fateful-encounter mark
-- (src/pokemon/Gen4MysteryGift.lua) and answers 1; anything caught in play 0
L.followerpokeiseventtrigger = function(ins, s)
  emit(s, { "g4_follower_event_trigger", ins.args[1], ins.args[2], ins.args[3] })
end
-- GetPartySlotWithFatefulEncounter <dest, species> (scrcmd_party.c 733):
-- Platinum's findpartyslotwithfatefulencounterspecies by another name
L.givespikyearpichu = function(ins, s) emit(s, { "g4_give_spiky_ear_pichu" }) end
-- SINJOH RUINS (D51R0201, the Arceus event): the cutscene tasks pokeheartgold
-- runs there -- ScrCmd_Cinematic <scene>, ScrCmd_UnownCircle (the Unown
-- carrying the player), ScrCmd_817 <legend> (the egg forming), ScrCmd_820
-- <legend> (the chosen legend's model), ScrCmd_819 (freeze the models),
-- ScrCmd_815 <n> and MystriStageGymmickInit -- are pictures; what the event
-- GIVES is ordinary commands after them. Stood in for by pauses so the event
-- plays to its reward; the cutscenes themselves are not ported.
L.cinematic = function(ins, s)
  -- the cinematic is its own program: the field is torn down and rebuilt
  -- behind it, so a legendary cutscene's camera ends there (sub_02097BE0)
  emit(s, { "g4_legend", "fieldrebuild" })
  emit(s, { "wait", 60 })
end
L.unowncircle = function(ins, s) emit(s, { "wait", 90 }) end
L.scrcmd_817 = function(ins, s) emit(s, { "wait", 90 }) end
L.scrcmd_820 = function(ins, s) emit(s, { "wait", 30 }) end
L.scrcmd_819 = function() end
L.scrcmd_815 = function() end
L.mystristagegymmickinit = function() end
-- ScrCmd_810: FieldSystem_BeginCelebiTimeTravelCutsceneTask -- the screen
-- whiting out as Celebi carries the player back; the script goes on after
-- (the cutscene's own effects are not ported: a short pause stands in)
L.scrcmd_810 = function(ins, s) emit(s, { "wait", 60 }) end
-- THE KIMONO GIRLS' DANCE (pokeheartgold legend_cutscene_camera.c, ported in
-- src/world/HgssLegendCutscene.lua): one command per ScrCmd, the halfword
-- argument carried where the cartridge reads one
for name, op in pairs({
  legendcutsceneclearbellanimbegin = "begin", legendcutsceneclearbellanimend = "finish",
  legendcutsceneclearbellrisefrombag = "rise", legendcutsceneclearbellshimmer = "shimmer",
  legendcutscenelugiaeyeglimmereffect = "glimmer", legendcutscenemovecamerato = "move",
  legendcutscenepancamerato = "pan", legendcutscenewaitcamerapan = "waitpan",
  legendcutscenebirdfinalapproach = "bird", legendcutscenewavesorleaveseffectbegin = "fxbegin",
  legendcutscenewavesorleaveseffectend = "fxend", legendcutscenelugiaarriveseffectbegin = "lugiabegin",
  legendcutscenelugiaarriveseffectend = "lugiaend", legendcutscenelugiaarriveseffectcamerapan = "lugiapan",
}) do
  L[name] = function(ins, s) emit(s, { "g4_legend", op, ins.args[1] }) end
end
-- HGSS's names for queries Platinum already has (pokeheartgold scrcmd_*.c):
-- GetFossilPokemon <dest, fossil> (scrcmd_fossils.c), GetSealQuantity <seal,
-- dest> and GetPartyMonForm2 <slot, dest> (scrcmd_pokemon_misc.c / _party.c),
-- BufferSealNamePlural <slot, seal> (msg_0016 by id), ScrCmd_420 <stat>
-- (GameStats_Inc), SubMoneyVar <amount var>, CheckNationalDexComplete <dest>
-- (Pokedex_NationalDexIsComplete: 493 less HGSS's nine mythicals) and
-- CheckSeenAllLetterUnown <dest> (all 26 letters, ! and ? not counted)
L.getfossilpokemon = function(ins, s) emit(s, { "g4_species_from_fossil", ins.args[1], ins.args[2] }) end
L.getsealquantity = function(ins, s) emit(s, { "g4_count_seal", ins.args[1], ins.args[2] }) end
L.getpartymonform2 = function(ins, s) emit(s, { "g4_party_mon_form", ins.args[1], ins.args[2] }) end
L.buffersealnameplural = function(ins, s) emit(s, { "g4_buffer_bank_line", ins.args[1], 16, ins.args[2] }) end
L.scrcmd_420 = function(ins, s) emit(s, { "g4_add_game_record", ins.args[1], 1, true }) end
L.submoneyvar = function(ins, s) emit(s, { "g4_sub_money_var", ins.args[1] }) end
L.checknationaldexcomplete = function(ins, s) emit(s, { "g4_hgss_national_complete", ins.args[1] }) end
L.checkseenallletterunown = function(ins, s) emit(s, { "g4_seen_all_letter_unown", ins.args[1] }) end
-- THE SAFARI ZONE (HGSS; src/world/HgssSafariZone.lua). SafariZoneAction
-- <action, set> starts (0) or ends (1) a game; NatDexFlagAction <action, dest>
-- sets (1) or reads (2) the National Dex; UpdateSafariZoneIGT marks the play
-- time for the zone's timed upgrades; CheckSafariZoneChallengeCompleted <n,
-- dest> is Baoba's two challenges; ScrCmd_247 is a dummy
L.safarizoneaction = function(ins, s) emit(s, { "g4_hgss_safari", ins.args[1], ins.args[2] }) end
L.natdexflagaction = function(ins, s) emit(s, { "g4_natdex_flag", ins.args[1], ins.args[2] }) end
L.updatesafarizoneigt = function(ins, s) emit(s, { "g4_hgss_safari_igt" }) end
L.checksafarizonechallengecompleted = function(ins, s)
  emit(s, { "g4_hgss_safari_challenge", ins.args[1], ins.args[2] })
end
L.scrcmd_247 = function() end
-- PLATINUM'S SMALL QUERIES (pokeplatinum scrcmd.c / scrcmd_party.c /
-- scrcmd_jubilife_lottery.c / easy_chat_words.c), operands in the order the
-- handlers read them
local function rows(name, n)
  return function(ins, s)
    local row = { name }
    for i = 1, n do row[#row + 1] = ins.args[i] end
    emit(s, row)
  end
end
L.getpartymonlevel = rows("g4_party_mon_level", 2)
-- StartFatefulEncounter <species, level>: Shaymin at Flower Paradise
L.startfatefulencounter = rows("g4_fateful_encounter", 2)
-- Jubilife TV 3F's wallpaper password and Mystery Gift phrase, the
-- Battleground's daily trainers, Veilstone's massage girl (scrcmd.c)
L.getwallpaperfromcustommessagewords = rows("g4_wallpaper_password", 5)
L.checkismysterygiftphrase = rows("g4_mystery_gift_phrase", 5)
L.getrandombattlegroundtrainers = rows("g4_battleground_trainers", 4)
L.trygetrandommassagegirlaccessory = rows("g4_massage_accessory", 1)
-- smaller Platinum queries (scrcmd.c / scrcmd_party.c)
L.countpartymonsbelowlevelthreshold = rows("g4_party_below_level", 2)
L.getplayer3dpos = rows("g4_player_3d_pos", 3)
L.checkbackdrop = rows("g4_check_backdrop", 2)
L.getcapturedflagcount = rows("g4_captured_flag_count", 1)
L.checkistodayplayerbirthday = rows("g4_is_birthday", 1)
L.getpartymonfootprinttype = rows("g4_footprint_type", 3)
L.pokemartdecor = rows("g4_decor_mart", 1)
L.drawpokemonpreviewfrompartyslot = rows("g4_pokemon_preview_party", 1)
-- GiveBag: SystemFlag_SetBagAcquired, FLAG_BAG_ACQUIRED (0x960) -- the start
-- menu's BAG row is not gated on it here (saves from before this lowering
-- never set it), but an exported save carries it
L.givebag = function(_, s) emit(s, { "set_flag", flagName(0x960) }) end
-- UndergroundNPCMessage <entry>: TEXT_BANK_UNDERGROUND_NPCS (636) whatever
-- the map, closed by its own command
L.undergroundnpcmessage = function(ins, s) emit(s, { "g4_message_bank", 636, ins.args[1] }) end
L.closeundergroundnpcmessage = function(_, s) emit(s, { "g4_close_message" }) end
-- no Wi-Fi list, no link partner, no recorded Chatot
L.checkhaswifilistvalidlogin = function(ins, s) emit(s, { "g4_no_feature", ins.args[1], "Wi-Fi" }) end
L.getwiflistvalidfriendscount = function(ins, s) emit(s, { "g4_no_feature", ins.args[1], "Wi-Fi" }) end
L.checknowifiplazacooldown = function(ins, s) emit(s, { "g4_no_feature", ins.args[1], "Wi-Fi Plaza" }) end
L.checkrecordedchatotcryisplayable = function(ins, s) emit(s, { "g4_no_feature", ins.args[1], "Chatot's recorded cry" }) end
L.iscommgamecodeplatinum = function(ins, s) emit(s, { "g4_set_var", ins.args[1], 1 }) end
-- DrawPokemonPreview <species, gender> / RemovePokemonPreview: Cresselia's
-- picture on Fullmoon Island, the species marked seen
L.drawpokemonpreview = rows("g4_pokemon_preview", 2)
L.removepokemonpreview = rows("g4_pokemon_preview_remove", 0)
-- ShakeObject <id, times, speed, x, z> / FlickerObject <id, times, delay>:
-- MapObject_Shake / _Flicker -- held for as long as the cartridge's task
-- runs (times x speed / times x delay frames)
-- -- g45wait2: + which task (their lengths differ) and the object id
L.shakeobject = function(ins, s) emit(s, { "g4_object_effect_wait", ins.args[2], ins.args[3], "shake", ins.args[1] }) end
L.flickerobject = function(ins, s) emit(s, { "g4_object_effect_wait", ins.args[2], ins.args[3], "flicker", ins.args[1] }) end
L.getpartymonnature = rows("g4_party_mon_nature", 2)
L.buffernaturename = rows("g4_buffer_nature_name", 2)
L.buffermonnicknamefrompc = rows("g4_buffer_pc_nickname", 2)
L.checkhasseenspecies = rows("g4_has_seen_species", 2)
L.countrepeatedspeciesinparty = rows("g4_count_repeated_species", 2)
L.checkhasalllegendarytitansinparty = rows("g4_has_all_titans", 1)
L.getrotomformsinsave = rows("g4_rotom_forms_in_save", 5)
L.setrotomform = rows("g4_set_rotom_form", 4)
L.countpartyribbons = rows("g4_count_party_ribbons", 1)
L.checkpartycombeegendercount = rows("g4_combee_genders", 1)
L.checkshouldshowghost = rows("g4_should_show_ghost", 2)
L.getdailyrandomlevel = rows("g4_daily_level", 1)
L.checkispartymonoutsider = rows("g4_party_mon_outsider", 2)
L.turnonpokedexlanguagedetection = rows("g4_dex_language_detection", 0)
L.judgestats = rows("g4_judge_stats", 4)
L.getcurrentbgm = rows("g4_current_bgm", 1)
L.checkabpress = rows("g4_ab_held", 1)
L.getgbacartridgeversion = rows("g4_gba_cartridge", 1)
L.setfavoritemon = rows("g4_set_favorite_mon", 0)
L.buffertrainername = rows("g4_buffer_trainer_name", 2)
L.getjubilifelotterytrainerid = rows("g4_lottery_id", 1)
L.checkforjubilifelotterywinner = rows("g4_lottery_winner", 4)
L.checkalltoughwordsunlocked = rows("g4_all_tough_words", 1)
L.trybufferandunlockrandomtoughword = rows("g4_unlock_tough_word", 2)
-- ProcessSoundplate: restarts the tile-region ambient sounds (waterfall,
-- wind, sea -- field_control.c), which this port does not have yet
L.processsoundplate = function() end
L.getpartyslotwithfatefulencounter = function(ins, s)
  emit(s, { "g4_fateful_slot", ins.args[1], ins.args[2] })
end
-- MysteryGift <stage> [dest] (pokeheartgold scrcmd_mystery_gift.c): SCR_MG_BEGIN
-- .. SCR_MG_END2 are Platinum's MYSTERY_GIFT_LOAD .. UNLOAD_RECEIVED in the
-- same order, so the marts' deliveryman runs on Platinum's handler
L.mysterygift = function(ins, s) return L.mysterygiftgive(ins, s) end
-- MomGiftCheck <destVar> (scrcmd_12.c): whether Mom's gift queue (filled when
-- she shops with the player's savings, PhoneCallPersistentState) has an item
-- for the mart's deliveryman; the queue is save.hgssMomGifts, filled after
-- battles by src/world/HgssMomSavings.lua
L.momgiftcheck = function(ins, s) emit(s, { "g4_mom_gift_check", ins.args[1] }) end
-- ScrCmd_840 <mapId, destVar> (scrcmd_c.c 2247): 1 for a Pokemon Center
-- (map_header.c sPokemonCenterMaps), 2 for the League's entrance (300)
L.scrcmd_840 = function(ins, s) emit(s, { "g4_hgss_map_kind", ins.args[1], ins.args[2] }) end
-- THE LAKE OF RAGE'S MAGIKARP RECORD (scrcmd_size_record.c, src/pokemon/
-- HgssSizeRecord.lua): SizeRecordCompare <destVar, slot>, SizeRecordUpdate
-- <slot>, BufferMonSize <inches, tenths, slot>, BufferRecordSize <inches,
-- tenths, species>
L.sizerecordcompare = function(ins, s) emit(s, { "g4_size_record", "compare", ins.args[1], ins.args[2] }) end
L.sizerecordupdate = function(ins, s) emit(s, { "g4_size_record", "update", ins.args[1] }) end
L.buffermonsize = function(ins, s) emit(s, { "g4_size_record", "mon", ins.args[1], ins.args[2], ins.args[3] }) end
L.bufferrecordsize = function(ins, s) emit(s, { "g4_size_record", "record", ins.args[1], ins.args[2], ins.args[3] }) end
-- BufferSealName <slot, sealId> (scrcmd_strbuf.c 375 -> message_format.c
-- BufferSealName): HGSS reads the seal's name straight out of msg_0015 by id
L.buffersealname = function(ins, s) emit(s, { "g4_buffer_bank_line", ins.args[1], 15, ins.args[2] }) end
-- GetBuenasPassword <msgVar, indexVar> (scrcmd_pokemon_misc.c 1251): today's
-- category line and which of its three passwords, out of VAR_BUENAS_PASSWORD_SET
L.getbuenaspassword = function(ins, s) emit(s, { "g4_buenas_password", ins.args[1], ins.args[2] }) end
L.scrcmd_118 = function(ins, s) emit(s, { "g4_points_window", "update", ins.args[1] }) end
L.checkbankbalance = function(ins, s) emit(s, { "g4_bank_balance_at_least", ins.args[1], ins.args[2] }) end
L.bankorwalletisfull = function(ins, s) emit(s, { "g4_bank_or_wallet_full", ins.args[1], ins.args[2] }) end
L.banktransaction = function(ins, s) emit(s, { "g4_bank_transaction", ins.args[1], ins.args[2] }) end
-- `GetPersonCoords <object> <xVar> <zVar>` (HGSS): where an object stands
L.getpersoncoords = function(ins, s) emit(s, { "g4_object_coords", ins.args[1], ins.args[2], ins.args[3] }) end
-- `UnlockMysteryGift` (Platinum) / ScrCmd_573 (HGSS, after Oak's Pokedex):
-- the title menu's MYSTERY GIFT entry turns on -- a save flag here
L.unlockmysterygift = function(_, s) emit(s, { "g4_unlock_mystery_gift" }) end
-- CAMERON THE PHOTOGRAPHER (HGSS): CameronPhoto <n> takes photo n into the
-- album (the script fades around it), CountSavedPhotos / PhotoAlbumIsFull
-- read it back; 36 photos (photo_album.h PHOTO_ALBUM_MAX)
L.cameronphoto = function(ins, s) emit(s, { "g4_take_photo", ins.args[1] }) end
L.countsavedphotos = function(ins, s) emit(s, { "g4_count_photos", ins.args[1] }) end
L.photoalbumisfull = function(ins, s) emit(s, { "g4_photo_album_full", ins.args[1] }) end
-- `GiveTogepiEgg` (HGSS): the Mystery Egg's Togepi, as an Egg that knows
-- Extrasensory
L.givetogepiegg = function(_, s) emit(s, { "g4_give_togepi_egg" }) end
-- FALKNER'S GYM (HGSS): the lift. VioletGymInit runs from the gym's entry
-- script; VioletGymElevator carries the player up or down
L.violetgyminit = function(_, s) emit(s, { "g4_violet_gym_init" }) end
L.violetgymelevator = function(_, s) emit(s, { "g4_violet_gym_elevator" }) end
-- BUGSY'S GYM (HGSS): the Spinarak carts and their two switches
L.azaleagyminit = function(_, s) emit(s, { "g4_azalea_gym_init" }) end
L.azaleagymspinarak = function(ins, s) emit(s, { "g4_azalea_gym_spinarak", ins.args[1] }) end
L.azaleagymswitch = function(ins, s) emit(s, { "g4_azalea_gym_switch", ins.args[1] }) end
-- THE HEADBUTT TUTOR in Ilex Forest (HGSS), on Platinum's tutor commands:
-- `PartySelectUI` is the plain party pick GetPartySelection reads;
-- `ScrCmd_656 slot, dest` is GetLearnableTutorMoves(mon, NPC 3) > 0;
-- `PokemonSummaryScreen 1, slot, move` / `GetMoveSelection 1, dest` the
-- forget-a-move pick (4 keeps them); `SetMonMove slot, moveSlot, move`
-- PartyMonSetMoveInSlot. `MonHasMove` and `CountMonMoves` are Platinum's
-- checkpartymonhasmove / getpartymonmovecount, operands in the same order.
-- APRICORNS (HGSS): the trees' shared script (scr_seq_0150) and Kurt's
-- (T23R0501) -- scrcmd_apricorn.c and scrcmd_pokemon_misc.c
L.animapricorntree = function(ins, s) emit(s, { "g4_apricorn_tree_shake", ins.args[1] }) end
L.apricorntreegetapricorn = function(ins, s) emit(s, { "g4_apricorn_tree_colour", ins.args[1] }) end
L.giveapricornfromtree = function(ins, s)
  emit(s, { "g4_apricorn_give", ins.args[1], ins.args[2], ins.args[3] })
end
L.bufferapricornname = function(ins, s) emit(s, { "g4_buffer_apricorn", ins.args[1], ins.args[2] }) end
L.scrcmd_735 = function(ins, s) emit(s, { "g4_kurt_quantity", ins.args[1] }) end
L.clearkurtapricorn = function(_, s) emit(s, { "g4_kurt_clear" }) end
L.scrcmd_737 = function(ins, s) emit(s, { "g4_kurt_ball", ins.args[1] }) end
L.gettotalapricorncount = function(ins, s) emit(s, { "g4_apricorn_total", ins.args[1] }) end
L.scrcmd_739 = function(_, s) emit(s, { "g4_apricorn_box_for_kurt" }) end
-- GOLDENROD AND ROUTES 34-36 (HGSS): small ones, each a Platinum command
-- or a few lines (scrcmd_c.c, scrcmd_party.c, scrcmd_battle.c, scrcmd_8.c)
L.scrcmd_522 = function(ins, s) emit(s, { "g4_get_hour", ins.args[1] }) end
L.getstaticencounteroutcome = function(ins, s) emit(s, { "g4_static_outcome", ins.args[1] }) end
L.staticwildwonorcaughtcheck = function(ins, s) emit(s, { "g4_static_not_won", ins.args[1], ins.args[2] }) end
L.countalivemons = function(ins, s) emit(s, { "g4_party_alive_except", ins.args[1], ins.args[2] }) end
L.partycountnotegg = function(ins, s) emit(s, { "g4_party_non_eggs", ins.args[1] }) end
L.checkdaycareegg = function(ins, s) emit(s, { "g4_daycare_has_egg", ins.args[1] }) end
L.getitemquantity = function(ins, s) emit(s, { "g4_item_quantity", ins.args[1], ins.args[2] }) end
L.addmoney = function(ins, s) emit(s, { "g4_add_money", ins.args[1] }) end
L.setobjectmovementtype = function(ins, s) emit(s, { "g4_set_object_movement", ins.args[1], ins.args[2] }) end
L.scrcmd_582 = function(ins, s) emit(s, { "g4_special_spawn", ins.args[1], ins.args[2], ins.args[3] }) end
-- GOLDENROD DEPT. STORE'S LIFT: the floor name is msg_0191 (BufferDeptStore-
-- FloorNo: 0 is B1F, entry 122; n is entry 116 + n - 1); the floor window and
-- the car's rocking are drawn by Platinum's lift as nothing, here likewise
L.bufferdeptstorefloorno = function(ins, s)
  local floor = tonumber(ins.args[2]) or 1
  emit(s, { "g4_buffer", ins.args[1], "bank:191", floor == 0 and 122 or (115 + floor) })
end
L.elevatorcurfloorbox = function(_, s) emit(s, { "g4_noop", "the lift's current-floor window" }) end
L.elevatoranim = function(_, s) emit(s, { "g4_noop", "the elevator animation" }) end
-- THE BURNED TOWER (HGSS): `CreateRoamer n` is Platinum's release on HGSS's
-- four slots (Gen4Roamers / HgssRoamers); `ScrCmd_523 obj, count, step,
-- ampX, ampZ` rattles an object in place (the beasts rearing)
L.createroamer = function(ins, s) emit(s, { "g4_release_roamer", ins.args[1] }) end
L.scrcmd_523 = function(ins, s)
  emit(s, { "g4_object_shake", ins.args[1], ins.args[2], ins.args[3], ins.args[4], ins.args[5] })
end
-- THE ROCKET DISGUISE (HGSS, Radio Tower): SetAvatarBits is Platinum's
-- setplayerstate (the bits), UpdateAvatarState its latch;
-- RocketCostumeFlagAction / Check the save's costume flag
L.setavatarbits = function(ins, s) emit(s, { "g4_player_state", ins.args[1] }) end
L.updateavatarstate = function(_, s) emit(s, { "g4_noop", "the player-state latch (applied when set)" }) end
L.rocketcostumeflagaction = function(ins, s) emit(s, { "g4_rocket_costume_flag", ins.args[1] }) end
L.rocketcostumeflagcheck = function(ins, s) emit(s, { "g4_rocket_costume_check", ins.args[1] }) end
L.scrcmd_436 = function(_, s) emit(s, { "g4_noop", "leaving the overworld for an app" }) end
-- THE ROCKET HIDEOUT (HGSS, Mahogany): the floor traps are wild battles
-- (ScrCmd_RocketTrapBattle: SetupAndStartWildBattle with the species and
-- level); MovePerson is Platinum's setobjecteventpos (the template's x, y);
-- MultiBattle <partner> <foe 1> <foe 2> <byte> is the tag battle beside Lance
-- in Platinum's operand order; ScrCmd_530 <n> <on> writes sys_vars.c's
-- _020FE4A8[n] (or 0) into var 0x4036 + n. ScrCmd_708 (the trap's flash),
-- 709 (the Persian statues' alarm) and 710 (the B3F generators' prop
-- animations) are src/script/Gen4FieldScenes.lua.
L.rockettrapbattle = function(ins, s) emit(s, { "g4_start_wild_battle", ins.args[1], ins.args[2] }) end
L.moveperson = function(ins, s) emit(s, { "g4_set_object_pos", ins.args[1], ins.args[2], ins.args[3] }) end
L.multibattle = function(ins, s)
  emit(s, { "g4_start_tag_battle", ins.args[1], ins.args[2], ins.args[3] })
end
L.scrcmd_530 = function(ins, s)
  local magic = { [0] = 0x6208, 0xF229, 0x0382, 0x1228 }
  local n = tonumber(ins.args[1]) or 0
  emit(s, { "g4_set_var_literal", 0x4036 + n, (tonumber(ins.args[2]) or 0) ~= 0 and (magic[n] or 0) or 0 })
end
-- LOAN POKEMON (HGSS): Shuckie in Cianwood, Kenya on Route 35
L.giveloanmon = function(ins, s) emit(s, { "g4_give_loan_mon", ins.args[1], ins.args[2], ins.args[3] }) end
L.checkreturnloanmon = function(ins, s)
  emit(s, { "g4_check_return_loan_mon", ins.args[1], ins.args[2], ins.args[3] })
end
L.returnloanmon = function(ins, s) emit(s, { "g4_return_loan_mon", ins.args[1] }) end
L.kenyacheckpartyormailbox = function(ins, s) emit(s, { "g4_kenya_mail", ins.args[1] }) end
-- LAKE OF RAGE (HGSS): Lance and Dragonite fly off
L.scrcmd_775 = function(ins, s) emit(s, { "g4_fly_off_pair", ins.args[1], ins.args[2] }) end
-- CHUCK'S GYM (HGSS): the winch that stops the waterfall
L.cianwoodgyminit = function(_, s) emit(s, { "g4_cianwood_gym_init" }) end
L.cianwoodgymturnwinch = function(ins, s) emit(s, { "g4_cianwood_turn_winch", ins.args[1] }) end
-- BLACKTHORN'S MOVE RELEARNER AND TUTORS (HGSS; scrcmd_move_relearner.c):
-- MoveRelearnerInit <slot> is Platinum's move reminder, MoveTutorInit <slot>
-- <move> its one-move tutor (Draco Meteor and friends), and
-- MoveRelearnerGetResult answers 0 learned / 255 not, as checklearned* does
L.moverelearnerinit = function(ins, s) emit(s, { "g4_open_move_reminder_menu", ins.args[1] }) end
L.movetutorinit = function(ins, s) emit(s, { "g4_open_move_tutor_menu", ins.args[1], ins.args[2] }) end
L.moverelearnergetresult = function(ins, s) emit(s, { "g4_learned_move", ins.args[1] }) end
-- KANTO'S GYMS (HGSS): Lt. Surge's cans, Janine's and Blue's gymmicks
L.vermiliongyminit = function(_, s) emit(s, { "g4_vermilion_gym_init" }) end
L.vermiliongymcancheck = function(ins, s) emit(s, { "g4_vermilion_can_check", ins.args[1], ins.args[2] }) end
L.vermiliongymlockaction = function(ins, s) emit(s, { "g4_vermilion_lock_action", ins.args[1], ins.args[2] }) end
L.resamplevermiliongymcans = function(_, s) emit(s, { "g4_vermilion_resample" }) end
L.fuchsiagyminit = function(_, s) emit(s, { "g4_kanto_gym_init", "fuchsia" }) end
L.viridiangyminit = function(_, s) emit(s, { "g4_kanto_gym_init", "viridian" }) end
-- SetBikeStateLock <on> (Cycling Road): Platinum's forcebicycling
L.setbikestatelock = function(ins, s) emit(s, { "g4_force_bike", ins.args[1] }) end
L.scrcmd_452 = function(ins, s) emit(s, { "g4_show_mon_pic", ins.args[1], ins.args[2] }) end
L.scrcmd_453 = function(_, s) emit(s, { "g4_close_mon_pic" }) end
-- CLAIR'S GYM (HGSS): the platforms over the magma (HgssBlackthornGym)
L.blackthorngyminit = function(_, s) emit(s, { "g4_blackthorn_gym_init" }) end
-- MORTY'S GYM (HGSS): the fog and the mediums' candles
L.ecruteakgyminit = function(_, s) emit(s, { "g4_ecruteak_gym_init" }) end
L.extinguishecruteakgymcandle = function(_, s) emit(s, { "g4_ecruteak_candle_out" }) end
-- the following Pokemon's commands: none walks behind the player here, so
-- "is it in the way" answers 0 and waiting for it is immediate
-- HGSS'S WALKING POKEMON (src/world/HgssFollowMon.lua; scrcmd_c.c 4422-4577,
-- 4799, 4863-4906, 5238): 596 too tall?, 600 recall into the ball, 601 face
-- the player, 602 pause / unpause, 604 movement type (56 = hidden tracking),
-- 606 out again on the next step, 607 onto the player, 609 reset, 711 talk,
-- 727 the lead's slot, 729 / 730 active / not, 732 mood, 783 inhibit
L.scrcmd_596 = function(ins, s) emit(s, { "g4_follow", "tall", ins.args[1] }) end
L.scrcmd_600 = function(_, s) emit(s, { "g4_follow", "recall" }) end
L.followmonfaceplayer = function(_, s) emit(s, { "g4_follow", "faceplayer" }) end
L.togglefollowingpokemonmovement = function(ins, s) emit(s, { "g4_follow", "pause", ins.args[1] }) end
L.followingpokemonmovement = function(ins, s) emit(s, { "g4_follow", "movement", ins.args[1] }) end
L.scrcmd_606 = function(_, s) emit(s, { "g4_follow", "release" }) end
L.scrcmd_607 = function(_, s) emit(s, { "g4_follow", "snap" }) end
L.scrcmd_609 = function(_, s) emit(s, { "g4_follow", "reset" }) end
L.followmoninteract = function(_, s) emit(s, { "g4_follow", "talk" }) end
L.getfollowpokepartyindex = function(ins, s) emit(s, { "g4_follow", "slot", ins.args[1] }) end
L.scrcmd_729 = function(ins, s) emit(s, { "g4_follow", "active", ins.args[1] }) end
L.scrcmd_730 = function(ins, s) emit(s, { "g4_follow", "inactive", ins.args[1] }) end
L.scrcmd_732 = function(ins, s) emit(s, { "g4_follow", "mood", ins.args[1] }) end
-- HEARTGOLD / SOULSILVER'S FIELD-MOVE SCRIPT (scr_seq_0146: Cut, Rock Smash,
-- Strength, Whirlpool, Headbutt...), scrcmd_c.c:
--   183 <slot>     the "<MON> used CUT!" cut-in (ov02_02249458) -- Platinum's
--                  playhmcutin
--   560 <kind,var> the obstacle's animation; its task writes the var when it
--                  ends, and the script spins `Wait 1` until it is nonzero --
--                  so skipping it hung the script whenever the follower's slot
--                  (left in that var just before) was 0
--   598 <mode>     the follower and the player hand the move over (motion only)
--   733 <n,var> / 734 <n>  the follower's reaction check and emote
-- GetPartySlotWithMove is Platinum's FindPartySlotWithMove (first non-egg
-- knowing it, else 6), GetPlayerState PlayerAvatar_GetState (0 walking,
-- 1 cycling, 2 surfing).
L.scrcmd_183 = function(ins, s) emit(s, { "g4_hm_cut_in", ins.args[1] }) end
L.scrcmd_560 = function(ins, s) emit(s, { "g4_destroy_obstacle_anim", ins.args[1], ins.args[2] }) end
L.scrcmd_598 = function() end
L.scrcmd_733 = function(ins, s) emit(s, { "g4_set_var", ins.args[2], 0 }) end
L.scrcmd_734 = function() end
L.getpartyslotwithmove = function(ins, s) emit(s, { "g4_find_slot_with_move", ins.args[1], ins.args[2] }) end
L.getplayerstate = function(ins, s) emit(s, { "g4_get_player_state", ins.args[1] }) end
-- HGSS small queries (scrcmd_c.c / field/scrcmd_pokemon_misc.c /
-- scrcmd_strbuf.c): the item with its article is msg_0223 (Platinum's 393);
-- SetObjectFacing is Field_SetEventDefaultDirection, Platinum's
-- SetObjectEventDir
L.bufferitemnameindef = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "bank:223", ins.args[2] }) end
L.countalivemonsandpc = function(ins, s) emit(s, { "g4_count_alive_and_pc", ins.args[1] }) end
L.partycountegg = function(ins, s) emit(s, { "g4_party_egg_count", ins.args[1] }) end
L.counttranformedrotomsinparty = function(ins, s) emit(s, { "g4_count_rotom_forms", ins.args[1], ins.args[2] }) end
L.setobjectfacing = function(ins, s) emit(s, { "g4_set_object_dir", ins.args[1], ins.args[2] }) end
L.monaddcontestvalue = function(ins, s) emit(s, { "g4_add_contest_value", ins.args[1], ins.args[2], ins.args[3] }) end
-- HGSS small commands, second batch (scrcmd_party.c / scrcmd_strbuf.c /
-- scrcmd_c.c / overlay_22.c / field/scrcmd_pokemon_misc.c):
--   GetMonTypes <type1Var, type2Var, slot> is Platinum's GetPartyMonType;
--   PartyLegalCheck <var>: TRUE only for an egg whose checksum failed, which
--   this port's eggs cannot be -- always FALSE;
--   BufferTrainerClassNameIndef <slot, class>: the class with its article;
--   ShowCertificate <id>: the Johto / National diploma, the Shiny Leaf sheet;
--   Give/Take/CheckAthletePoints: the Pokeathlon's points (save.hgssAthletePoints,
--   the number the points box already shows);
--   ScrCmd_724 <which, var> reads one Pokeathlon record (capped at 0xFFFF),
--   ScrCmd_725 <add|sub, n> moves record 11 (unk70);
--   ScrCmd_712 <app>: the Pokeathlon record viewers (course / medals /
--   event / trophies) -- a no-op here, replaced by
--   src/script/HgssPokeathlonCommands.lua's install below
L.getmontypes = function(ins, s) emit(s, { "g4_mon_types", ins.args[1], ins.args[2], ins.args[3] }) end
L.partylegalcheck = function(ins, s) emit(s, { "g4_set_var", ins.args[1], 0 }) end
L.buffertrainerclassnameindef = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "trainerClass", ins.args[2] }) end
L.showcertificate = function(ins, s) emit(s, { "g4_hgss_certificate", ins.args[1] }) end
L.giveathletepoints = function(ins, s) emit(s, { "g4_athlete_points", "give", ins.args[1] }) end
L.takeathletepoints = function(ins, s) emit(s, { "g4_athlete_points", "take", ins.args[1] }) end
L.checkathletepoints = function(ins, s) emit(s, { "g4_athlete_points", "check", ins.args[2], ins.args[1] }) end
L.scrcmd_724 = function(ins, s) emit(s, { "g4_athlon_record", "get", ins.args[1], ins.args[2] }) end
L.scrcmd_725 = function(ins, s) emit(s, { "g4_athlon_record", "move", ins.args[1], ins.args[2] }) end
L.scrcmd_712 = function(ins, s) emit(s, { "g4_noop", "the Pokeathlon record viewer" }) end
-- THE GOLDENROD UNDERGROUND (scr_seq_0094_D37R0102 / 0095_D37R0103,
-- scrcmd_c.c, overlay_02_02251E74.c):
--   ScrCmd_553 <limit, var>: TRUE when LCRandom() % 101 <= limit (limit
--   capped at 100) -- the accessory man's 5% / 95% rolls;
--   ScrCmd_622 <object, var>: that object's facing (DIR_NORTH when absent);
--   ScrCmd_830 <var>: TRUE when none of the lottery's 39 Accessories fits in
--   the Fashion Case any more; 831 <var> draws one of the 39; 832 <var>: TRUE
--   when all 14 backdrops are owned; 833 <var> draws one not owned yet;
--   ScrCmd_404 <id, n, var> is Platinum's CanFitAccessory;
--   ScrCmd_154 <slot, var, kind> dresses a Pokemon up for a portrait
--   (overlay 41) and 255 / 155 look up / show a saved portrait -- the
--   dress-up studio is not ported, so no portrait is ever saved: 154 answers
--   "cancelled" (0), 255 "nothing in that frame" (0) and 155 "no data" (1)
L.scrcmd_553 = function(ins, s) emit(s, { "g4_percent_roll", ins.args[1], ins.args[2] }) end
L.scrcmd_622 = function(ins, s) emit(s, { "g4_object_facing", ins.args[1], ins.args[2] }) end
L.scrcmd_830 = function(ins, s) emit(s, { "g4_hgss_accessory_lottery", "soldOut", ins.args[1] }) end
L.scrcmd_831 = function(ins, s) emit(s, { "g4_hgss_accessory_lottery", "draw", ins.args[1] }) end
L.scrcmd_832 = function(ins, s) emit(s, { "g4_hgss_accessory_lottery", "allBackdrops", ins.args[1] }) end
L.scrcmd_833 = function(ins, s) emit(s, { "g4_hgss_accessory_lottery", "drawBackdrop", ins.args[1] }) end
L.scrcmd_404 = function(ins, s) emit(s, { "g4_can_fit_accessory", ins.args[1], ins.args[2], ins.args[3] }) end
-- ...and the rest of the Fashion Case row, which the std give-scripts call
-- (scr_seq_0003 std_receive_accessory / std_receive_background):
--   403 <id, n> FashionCase_GiveFashionItem; 405 <id, n, var> TRUE when n <=
--   the count held; 406 <id> FashionCase_GiveContestBackground; 407 <id, var>
--   has that backdrop
-- THE ROUTE 34 DAY CARE (std_daycare, scr_seq_0265; pokeheartgold
-- scrcmd_daycare.c over get_egg.c): Platinum's Solaceon handlers under
-- HGSS's names, the same buffer slots and returns --
--   BufferDaycareMonNicks: 0 / 1 the two names, 2 the first one's OT;
--   RetrieveDaycareMon <var, slot>; BufferDaycareWithdrawCost <var, slot>
--   (0 name, 1 price); BufferDaycareMonGrowth <var, slot> (0 name, 1 levels);
--   GetTailDaycareMonSpeciesAndNick <var>: the later of the two (buffer 0);
--   PutMonInDaycare <slot>; BufferDaycareMonStats <nick, level, gender, slot>;
--   DaycareSanitizeMon <slot, var> is Platinum's TryRevertPokemonForm (the
--   Griseous Orb back to the bag, 0xFF when it will not fit; Giratina / Rotom
--   / Shaymin to form 0); 551 <mode> / 552 <slotVar, summaryVar> are the
--   party menu and its answer; UpdateDaycareMonObjects puts the two outside
--   in the yard -- not drawn here
-- THE BATTLE FRONTIER'S MOVE TUTORS (std scr_seq_0002; pokeheartgold
-- field/scrcmd_move_tutor.c), Battle Points for moves out of sTutorMoves
-- (src/import/Gen4MoveTutor.lua's HGSS rows: move, BP cost, tutor 0..3):
--   ScrCmd_652 <slot, tutor, var>: pages needed -- 0 none, 1 for up to seven,
--   else n / 6 + 1;
--   MoveTutorChooseMove <slot, tutor, page, var>: the menu -- seven to a page
--   when they fit, else six and NEXT (0xFFFD), then CANCEL (0xFFFE);
--   TutorMoveGetPrice <move, var>; TutorMoveTeachInSlot <slot, moveSlot, move>;
--   ScrCmd_556 <bp> spends the Battle Points
-- PROFESSOR OAK'S POKEDEX RATING AND THE DEX COUNTS (HGSS scrcmd_c.c,
-- pokedex.c, unk_0205BB1C.s GetOak*DexRating; std scr_seq_0148):
--   CountJohtoDexSeen / Owned, CountNationalDexSeen / Owned <var>;
--   CheckJohtoDexComplete <var>: Johto owned, less Mew and Celebi, >= 254;
--   GetDexEvalResult <national, msgVar, fanfareVar>: the rating line out of
--   msg_0666 and SEQ_ME_HYOUKA1, or HYOUKA6 and the "complete" line
-- ...and the rest of std_flash (scr_seq_0146): FlashAction <0 clear | 1 set |
-- 2 check, var> is Platinum's flash flag; FlashEffect turns the cave's
-- weather to WEATHER_FLASH_2 (12); SurvivePoisoning <var, slot> is
-- Platinum's survivepoison
L.countjohtodexseen = function(ins, s) emit(s, { "g4_hgss_dex_count", "johto", "seen", ins.args[1] }) end
L.countjohtodexowned = function(ins, s) emit(s, { "g4_hgss_dex_count", "johto", "owned", ins.args[1] }) end
L.countnationaldexseen = function(ins, s) emit(s, { "g4_hgss_dex_count", "national", "seen", ins.args[1] }) end
L.countnationaldexowned = function(ins, s) emit(s, { "g4_hgss_dex_count", "national", "owned", ins.args[1] }) end
L.checkjohtodexcomplete = function(ins, s) emit(s, { "g4_hgss_johto_complete", ins.args[1] }) end
L.getdexevalresult = function(ins, s) emit(s, { "g4_hgss_dex_eval", ins.args[1], ins.args[2], ins.args[3] }) end
L.flashaction = function(ins, s) emit(s, { "g4_field_move_flag", "flash", ins.args[1], ins.args[2] }) end
L.flasheffect = function(_, s) emit(s, { "g4_hgss_flash_effect" }) end
L.survivepoisoning = function(ins, s) emit(s, { "g4_survive_poison", ins.args[1], ins.args[2] }) end
L.scrcmd_652 = function(ins, s) emit(s, { "g4_hgss_tutor_pages", ins.args[1], ins.args[2], ins.args[3] }) end
L.movetutorchoosemove = function(ins, s)
  emit(s, { "g4_hgss_tutor_menu", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.tutormovegetprice = function(ins, s) emit(s, { "g4_hgss_tutor_price", ins.args[1], ins.args[2] }) end
L.tutormoveteachinslot = function(ins, s) emit(s, { "g4_tutor_set_move", ins.args[1], ins.args[3], ins.args[2] }) end
L.scrcmd_556 = function(ins, s) emit(s, { "g4_remove_bp", ins.args[1] }) end
L.bufferdaycaremonnicks = function(_, s) emit(s, { "g4_daycare_names" }) end
L.resetdaycareegg = function(_, s) emit(s, { "g4_daycare_reset_egg" }) end
L.givedaycareegg = function(_, s) emit(s, { "g4_daycare_give_egg" }) end
L.retrievedaycaremon = function(ins, s) emit(s, { "g4_daycare_withdraw", ins.args[1], ins.args[2] }) end
L.bufferdaycarewithdrawcost = function(ins, s) emit(s, { "g4_daycare_price", ins.args[1], ins.args[2] }) end
L.bufferdaycaremongrowth = function(ins, s) emit(s, { "g4_daycare_gained", ins.args[1], ins.args[2] }) end
L.gettaildaycaremonspeciesandnick = function(ins, s) emit(s, { "g4_daycare_tail", ins.args[1] }) end
-- HGSS ScrCmd_465 <mode, ...>: the GROUPS (std_group, scr_seq_0143)
L.scrcmd_465 = function(ins, s) emit(s, { "g4_hgss_group", ins.args[1], ins.args[2], ins.args[3] }) end
-- HGSS ScrCmd_494 <slot, word>: BufferECWord, an Easy Chat word to a buffer
L.scrcmd_494 = function(ins, s) emit(s, { "g4_buffer_message_word", ins.args[1], ins.args[2] }) end
-- ScrCmd_706 / 642 <dest>: a Hall of Fame record loads / the extra save
-- chunks exist -- both "the Hall of Fame has a team" here
L.scrcmd_706 = function(ins, s) emit(s, { "g4_hof_exists", ins.args[1] }) end
-- HGSS 722 / 723 (scrcmd_c.c: sub_020977CC / sub_020979A8, asm only): the
-- travel cut-ins, read as (u8 direction, u8, u16 map header, u16 x, u16 z).
-- 723 is the S.S. Aqua (Olivine and Vermilion docks -> ship 1F 307 at
-- 24,19), 722 the Magnet Train (T11R0603 / T25R0503). Both end in the warp
-- to that header and cell; the ride itself is not drawn.
-- HGSS 445 (scrcmd_c.c): LocalFieldData_GetPreviousPosition's mapId into the
-- var -- the same answer as Platinum's `getpreviousmapid` (the Olivine port
-- seaman faces south when the player came off the dock, map 330).
L.scrcmd_445 = function(ins, s) emit(s, { "g4_previous_map", ins.args[1] }) end
-- HGSS 814: SetFlag99A -- system flag 0x99A, set as Cerulean Gym loads.
L.scrcmd_814 = function(_, s) emit(s, { "set_flag", flagName(0x99A) }) end
-- HGSS mass outbreaks (src/world/HgssOutbreaks.lua)
L.enablemassoutbreaks = function(_, s) emit(s, { "g4_hgss_enable_outbreaks" }) end
L.scrcmd_211 = function(ins, s) emit(s, { "g4_hgss_outbreak_info", ins.args[1], ins.args[2] }) end
L.scrcmd_722 = function(ins, s) emit(s, { "g4_warp", ins.args[3], ins.args[4], ins.args[5] }) end
L.scrcmd_723 = function(ins, s) emit(s, { "g4_warp", ins.args[3], ins.args[4], ins.args[5] }) end
L.scrcmd_642 = function(ins, s) emit(s, { "g4_hof_exists", ins.args[1] }) end
-- ScrCmd_164: HallOfFameShowcase_LaunchApp, the PC's record browser
L.scrcmd_164 = function(_, s) emit(s, { "g4_open_hall_of_fame" }) end
-- ScrCmd_289 <choice>: PlayerProfile_SetAvatar (the Union Room look)
L.scrcmd_289 = function(ins, s) emit(s, { "g4_hgss_set_avatar", ins.args[1] }) end
L.putmonindaycare = function(ins, s) emit(s, { "g4_daycare_store", ins.args[1] }) end
L.bufferdaycaremonstats = function(ins, s)
  emit(s, { "g4_daycare_name_level_gender", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.getdaycarecompatibility = function(ins, s) emit(s, { "g4_daycare_compatibility", ins.args[1] }) end
L.daycaresanitizemon = function(ins, s) emit(s, { "g4_try_revert_form", ins.args[1], ins.args[2] }) end
L.scrcmd_551 = function(_, s) emit(s, { "g4_daycare_party_menu" }) end
L.scrcmd_552 = function(ins, s) emit(s, { "g4_daycare_party_result", ins.args[1], ins.args[2] }) end
L.updatedaycaremonobjects = function(_, s) emit(s, { "g4_noop", "the Day Care's Pokemon in the yard" }) end
L.scrcmd_403 = function(ins, s) emit(s, { "g4_add_accessory", ins.args[1], ins.args[2] }) end
L.scrcmd_405 = function(ins, s) emit(s, { "g4_has_accessories", ins.args[1], ins.args[2], ins.args[3] }) end
L.scrcmd_406 = function(ins, s) emit(s, { "g4_add_backdrop", ins.args[1] }) end
L.scrcmd_407 = function(ins, s) emit(s, { "g4_check_backdrop", ins.args[1], ins.args[2] }) end
-- (ScrCmd_154 / 155 / 255 / 256, the photo studio: src/script/Gen4PhotoCommands.lua)
-- the rest of HGSS's field-move script (scr_seq_0146): Surf / Waterfall /
-- RockClimb are Platinum's tasks; Whirlpool carries the player across the
-- whirlpool's run (TILE_BEHAVIOR_WHIRLPOOL 0x11) the same way;
-- StrengthFlagAction is Platinum's (0 clear, 1 set, 2 check -> var);
-- CheckEscortMode is "never true in HGSS" (field_control.c); 728 / 731 are
-- the follower's own animations and 829 asks whether it does the Headbutt
-- (0: the player does it); Capitalize upper-cases a buffer's first letter;
-- TryHeadbuttEncounter / RockSmashItemCheck roll the tree / the rock
L.surf = function(ins, s) emit(s, { "g4_use_surf", ins.args[1] }) end
L.waterfall = function(ins, s) emit(s, { "g4_use_waterfall", ins.args[1] }) end
L.rockclimb = function(ins, s) emit(s, { "g4_use_rock_climb", ins.args[1] }) end
L.whirlpool = function(ins, s) emit(s, { "g4_use_whirlpool", ins.args[1] }) end
L.strengthflagaction = function(ins, s) emit(s, { "g4_field_move_flag", "strength", ins.args[1], ins.args[2] }) end
L.checkescortmode = function(ins, s) emit(s, { "g4_set_var", ins.args[1], 0 }) end
L.scrcmd_728 = function() end
L.scrcmd_731 = function() end
L.scrcmd_829 = function(ins, s) emit(s, { "g4_set_var", ins.args[1], 0 }) end
L.capitalize = function(ins, s) emit(s, { "g4_capitalize", ins.args[1] }) end
L.tryheadbuttencounter = function(ins, s) emit(s, { "g4_hgss_headbutt", ins.args[1] }) end
L.rocksmashitemcheck = function(ins, s) emit(s, { "g4_hgss_rock_smash", ins.args[1], ins.args[2], ins.args[3] }) end
-- AlphPuzzle <n>: the Ruins of Alph sliding puzzle (src/ui/HgssAlphPuzzle.lua)
L.alphpuzzle = function(ins, s) emit(s, { "g4_alph_puzzle", ins.args[1] }) end
L.setfollowmoninhibitstate = function(ins, s) emit(s, { "g4_follow", "inhibit", ins.args[1] }) end
-- `ScreenShake ampX, ampY, count, period` (HGSS): the look-at target shakes
L.screenshake = function(ins, s)
  emit(s, { "g4_screen_shake", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.partyselectui = function(_, s) emit(s, { "g4_select_tutor_mon" }) end
L.scrcmd_656 = function(ins, s) emit(s, { "g4_tutor_has_moves", ins.args[1], 3, ins.args[2] }) end
L.monhasmove = function(ins, s) emit(s, { "g4_mon_has_move", ins.args[1], ins.args[2], ins.args[3] }) end
L.countmonmoves = function(ins, s) emit(s, { "g4_mon_move_count", ins.args[1], ins.args[2] }) end
L.pokemonsummaryscreen = function(ins, s) emit(s, { "g4_tutor_forget_menu", ins.args[2], ins.args[3] }) end
L.getmoveselection = function(ins, s) emit(s, { "g4_tutor_forget_slot", ins.args[2] }) end
L.setmonmove = function(ins, s) emit(s, { "g4_tutor_set_move", ins.args[1], ins.args[3], ins.args[2] }) end

-- THE FIVE ROWS THAT HAND OVER THE FIRST POKEMON, and three of them were
-- unlowered.  Route 201's briefcase scene, in full:
--
--     startchoosestarterscene          <- opens the app, PAUSES the script
--     savechosenstarter                <- writes VAR_PLAYER_STARTER
--     returntofield
--     getplayerstarterspecies 0x8000
--     givepokemon 0x8000, 5, 0, 0x800C
--
-- `src/ui/Gen4StarterSelect` -- the briefcase, built from the cartridge's own
-- `psel_all` model and its 41-frame animation -- had no callers anywhere in
-- the tree.  This is the line that opens it.
L.startchoosestarterscene = function(_, s) emit(s, { "g4_choose_starter" }) end
L.savechosenstarter = function(_, s) emit(s, { "g4_save_starter" }) end
-- Black / White's gift box (Gen5ScriptLink 0x153): answers 0..2 into a var
L.bwchoosestarter = function(ins, s) emit(s, { "g4_bw_choose_starter", ins.args[1] }) end
-- 0x101 <dest, slot>: is that Pokemon at full HP (or an Egg)
L.bwmonhpfull = function(ins, s) emit(s, { "g4_mon_hp_full", ins.args[1], ins.args[2] }) end
-- 0x110 <dest, slot, u16>: does that Pokemon carry a nickname
L.bwmonhasnickname = function(ins, s) emit(s, { "g4_mon_has_nickname", ins.args[1], ins.args[2] }) end
-- 0x17D: Juniper's catching demonstration on Route 1
L.bwcatchingtutorial = function(_, s) emit(s, { "g4_bw_catching_tutorial" }) end
-- 0x0D0 / 0x0D4 <month var, day var>: today, and the DS profile's birthday
L.bwgetdate = function(ins, s) emit(s, { "g4_bw_date", ins.args[1], ins.args[2] }) end
L.bwgetbirthday = function(ins, s) emit(s, { "g4_bw_birthday", ins.args[1], ins.args[2] }) end
-- 0x0E0 <var>: the version id (21 Black, 20 White)
L.bwgetversion = function(ins, s) emit(s, { "g4_bw_version", ins.args[1] }) end
-- BW 0x220 <species, 0, slotVar, resultVar>: a fateful Pokemon of that
-- species in the party (src/import/Gen5ScriptLink.lua)
L.bwpartyhaseventmon = function(ins, s)
  emit(s, { "g4_bw_event_mon", ins.args[1], ins.args[3], ins.args[4] })
end
-- 0x025 <flag, dest>: a flag's state into a var
L.bwflagtovar = function(ins, s) emit(s, { "g4_bw_flag_to_var", ins.args[1], ins.args[2] }) end
-- the shared trainer script: beaten?, healer / prize, object movement type
L.bwtrainerbeaten = function(ins, s) emit(s, { "g4_bw_trainer_beaten", ins.args[1], ins.args[2] }) end
L.bwtrainerafter = function(ins, s) emit(s, { "g4_bw_trainer_after", ins.args[1], ins.args[2] }) end
L.bwobjectmovement = function(ins, s) emit(s, { "g4_bw_object_movement", ins.args[1], ins.args[2] }) end
-- BLACK / WHITE 0x07B: an object placed, its facing left as it is (99
-- names no direction)
L.bwplaceobject = function(ins, s)
  emit(s, { "g4_place_object", ins.args[1], ins.args[2], ins.args[4], 99, ins.args[3] })
end
-- BLACK / WHITE 0x195: a gated rail ride (Icirrus Gym)
L.bwrailride = function(ins, s) emit(s, { "g4_bw_rail_ride", ins.args[1] }) end
-- BLACK / WHITE 0x0DF: has a species been seen
L.bwdexseen = function(ins, s) emit(s, { "g4_bw_dex_seen", ins.args[1], ins.args[2] }) end
-- BLACK / WHITE: Driftveil Gym's lifts
L.bwliftmove = function(ins, s) emit(s, { "g4_bw_lift_move", ins.args[1] }) end
-- BLACK / WHITE 0x021: the script the next warp's destination runs
L.bwqueueentry = function(ins, s) emit(s, { "g4_bw_queue_entry", ins.args[1] }) end
-- BLACK / WHITE: Opelucid Gym's dragons (Gen5DragonGym)
L.bwdragoninit = function(_, s) emit(s, { "g4_bw_dragon_init" }) end
-- BLACK / WHITE 0x1A2: an Elite Four room's lift
L.bwe4lift = function(ins, s) emit(s, { "g4_bw_e4_lift", ins.args[1] }) end
L.bwdragonflip = function(ins, s) emit(s, { "g4_bw_dragon_flip", ins.args[1], ins.args[2] }) end
L.bwdragonsettle = function(ins, s) emit(s, { "g4_bw_dragon_settle", ins.args[1] }) end
-- BLACK / WHITE 0x0D8: var = whether condition n of the field's table holds
L.bwcondition = function(ins, s) emit(s, { "g4_bw_condition", ins.args[1], ins.args[2] }) end
L.bwpartyable = function(ins, s) emit(s, { "g4_bw_party_able", ins.args[1] }) end
-- BLACK / WHITE 0x1C0 / 0x1C1: the Poke Transfer Lab's transfer and its outcome
L.bw_1C0 = function(_, s) require("src.script.Gen5PokeTransferCommands"); emit(s, { "g4_bw_poke_transfer" }) end
L.bw_1C1 = function(_, s) require("src.script.Gen5PokeTransferCommands"); emit(s, { "g4_bw_poke_transfer_result" }) end
L.bwbattleok = function(ins, s) emit(s, { "g4_bw_battle_ok", ins.args[1] }) end
-- BLACK / WHITE 0x0DA / 0x0D9 / 0x0E4 (src/script/Gen5StorySwaps.lua)
L.bwstoryswap = function(ins, s)
  require("src.script.Gen5StorySwaps")
  emit(s, { "g5_story_swap", ins.args[1], ins.args[2], ins.args[3] })
end
L.bwwarpid = function(ins, s) require("src.script.Gen5StorySwaps"); emit(s, { "g5_warp_id", ins.args[1] }) end
L.bwclearbits = function(ins, s) require("src.script.Gen5StorySwaps"); emit(s, { "g5_clear_bits", ins.args[1] }) end
L.bwgameclear = function(ins, s)
  emit(s, { "g4_bw_game_clear", ins.args[1] })
  -- ...and the clear's task then runs script 9601 (ov10 0x0215F734 step 10
  -- -> 0x02158A20, literal 0x2581, both kinds): member 866 S02DF, which on
  -- the first clear sets flag 0x960 and lays out the post-game (S0444),
  -- then heals the party. Called like `callcommonscript 9601`
  local label = s.bandLabel and s.bandLabel(9601)
  if not label then return end
  if s.want then s.want(label) end
  local ret = s.newLabel()
  emit(s, { "g4_call", ret })
  emit(s, { "jump", label })
  emit(s, { "label", ret })
end
L.bwlegend = function(ins, s) emit(s, { "g4_bw_legend", ins.args[1], ins.args[2] }) end
-- BLACK / WHITE: Nimbasa Gym's coaster switch
L.bwcoasterswitch = function(ins, s) emit(s, { "g4_bw_coaster_switch", ins.args[1] }) end
-- BLACK / WHITE: the season, var *= value, and the park visitor's table
L.bwseason = function(ins, s) emit(s, { "g4_bw_season", ins.args[1] }) end
L.bwmulvar = function(ins, s) emit(s, { "g4_bw_mul_var", ins.args[1], ins.args[2] }) end
L.bwparkvisitor = function(ins, s) emit(s, { "g4_bw_park_visitor", ins.args[1], ins.args[2] }) end
-- BLACK / WHITE MENUS AND ELEVATORS (Gen5ScriptLink 0xB2, 0x1CB..0x1CD, 0xA7)
L.bwmenuopen = function(ins, s)
  emit(s, { "g4_menu_init", ins.args[5], ins.args[4], ins.args[3], s.bankFor and s.bankFor(s.member) or nil })
end
L.bwelevator = function(ins, s) emit(s, { "g4_bw_elevator", ins.floors or {} }) end
L.bwelevatorfloors = function(_, s) emit(s, { "g4_bw_elevator_floors" }) end
L.bwelevatorpick = function(ins, s) emit(s, { "g4_bw_elevator_pick", ins.args[1] }) end
L.bwelevatorwarp = function(_, s) emit(s, { "g4_bw_elevator_warp" }) end
-- BLACK / WHITE 0x049: one of two entries of the script's bank by version
L.bwversionmsgbox = function(ins, s)
  emit(s, { "g4_bw_version_message", ins.args[1], ins.args[2], s.bankFor and s.bankFor(s.member) })
end
-- BLACK / WHITE 0x1BB: the League's statue, once the four are beaten (Z137's
-- plaque, M0274 S007A). Its handler (ov21 0x21CC544) starts the event at
-- ov10 0x216C204: the platform's sound (SE 0x7A1) and camera, then a warp
-- (0x21854B0) to zone 0x8A -- 138, the stair to the Champion -- at that
-- zone's own standing spot (its header's +0x24 / +0x2C: 30, 83). Stepped
-- over, the plaque did nothing and the League ended at the Elite Four.
L.bw_1BB = function(_, s) emit(s, { "g4_warp", 138, 30, 83 }) end
L.bwspawnobject = function(ins, s)
  emit(s, { "g4_bw_spawn_object", ins.args[1], ins.args[2], ins.args[3], ins.args[4], ins.args[5], ins.args[6] })
end
-- `givepokemon <species> <level> <heldItem> <destVar>` -- the first three are
-- var-or-literal, which matters because the starter arrives as a var.
L.givepokemon = function(ins, s)
  emit(s, { "g4_give_pokemon", ins.args[1], ins.args[2], ins.args[3],
            ins.args[4] })
end
-- The rival's and the counterpart's starters are DERIVED from yours rather
-- than stored -- `SystemVars_GetRivalStarter` and
-- `SystemVars_GetPlayerCounterpartStarter` are two `if` ladders over
-- VAR_PLAYER_STARTER and no state at all.
L.bufferrivalstarterspeciesname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "rivalStarter" })
end
L.bufferplayerstarterspeciesname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "playerStarter" })
end

-- `openpokemonnamingscreen <slotVar> <destVar>` -- THE NICKNAME PROMPT, and it
-- was unlowered at every one of its five sites: SANDGEM TOWN, Eterna City's
-- Name Rater, the Mining Museum's fossil, Hearthome and Veilstone.  Sandgem is
-- the SECOND TOWN, so this is main-path from the first hour.
--
-- THE OPERAND ORDER IS SLOT THEN DESTINATION, and both are read that way by
-- ScrCmd_OpenPokemonNamingScreen -- `ScriptContext_GetVar` first, then
-- `ScriptContext_GetVarPointer`.  The call sites agree without being asked to:
-- three of the five compute the slot as `getpartycount` then `subvar 1` (the
-- member just handed over) and pass it in 0x4000, then compare 0x800C after.
L.openpokemonnamingscreen = function(ins, s)
  emit(s, { "g4_name_pokemon", ins.args[1], ins.args[2] })
end

-- THE FOUR PEOPLE WHO WILL SWAP A POKEMON WITH YOU, and all five of their
-- commands were unlowered on all four maps.  OREBURGH CITY IS ONE OF THEM --
-- the third town -- which is how tools/gen4_map_reach.lua found this at all:
-- `finishnpctrade` occurs eleven times (far down a list ranked by occurrence)
-- and sits on four maps (near the top of one ranked by reach).
--
-- THE SCRIPT IS ONE SHAPE ON ALL FOUR, and reading it is what says what each
-- command has to do:
--
--     initnpctrade <id>                   0 Oreburgh, 1 Eterna,
--                                         2 Snowpoint, 3 Route 226
--     setvarfromvar 0x8004, 0x800C        <- the slot the party menu returned
--     getpartymonspecies 0x8004, 0x8005
--     getnpctraderequestedspecies 0x800C
--     comparevartovar 0x8005, 0x800C
--     gotoif NE <"that is not what I asked for">
--     startnpctrade 0x8004
--     finishnpctrade
--     setflag <this trade's>
--
-- So the ONLY thing that decides whether the swap happens is a comparison of
-- two species numbers -- which means `getnpctraderequestedspecies` leaving its
-- var unwritten does not merely fail to ask, it makes the branch read whatever
-- the last comparison left. An unlowered var-writing command is the dangerous
-- kind, and this is the fifth time that sentence has been written in this file.
L.initnpctrade = function(ins, s) emit(s, { "g4_trade_init", ins.args[1] }) end
L.getnpctraderequestedspecies = function(ins, s)
  emit(s, { "g4_trade_requested", ins.args[1] })
end
-- DOES NOT OCCUR IN THE CORPUS -- the four scripts buffer the offered species
-- another way -- and is lowered anyway because it is one line off the same
-- record, and an opcode left unlowered for no reason is a trap for whoever
-- writes the fifth trade.
L.getnpctradespecies = function(ins, s)
  emit(s, { "g4_trade_species", ins.args[1] })
end
L.startnpctrade = function(ins, s) emit(s, { "g4_trade_start", ins.args[1] }) end
L.finishnpctrade = function(_, s) emit(s, { "g4_trade_finish" }) end
-- `openpartymenufortrade` -- FieldSystem_OpenPartyMenu_SelectForTrade, then
-- ScriptContext_Pause. The slot comes back through `getselectedpartyslot`,
-- which until now was a stub answering CANCELLED because nothing in front of
-- it was built. This is the thing in front of it.
L.openpartymenufortrade = function(_, s) emit(s, { "g4_open_party_for_trade" }) end

-- SMALL STATE THE OPENING READS.  Each is two or three lines on the cartridge,
-- and the ones that write a var were the dangerous kind to leave unlowered:
-- the branch after them reads whatever the last comparison left in the
-- register, so an unlowered `countbadgesacquired` does not merely fail to
-- count badges, it makes the next `gotoif` decide at random.
L.giverunningshoes = function(_, s) emit(s, { "g4_running_shoes" }) end
L.gettimeofday = function(ins, s) emit(s, { "g4_time_of_day", ins.args[1] }) end
L.countbadgesacquired = function(ins, s)
  -- BLACK / WHITE: a cache linked before gen5-script-link-v20 names op 0x0E1
  -- this, and 0x0E1 is the player's GENDER (ov10 0x0215AC1C reads MyStatus
  -- +0x1D; see Gen5ScriptLink). BW's own count is 0x0D7, `bwcountbadges`
  if require("src.core.GameVersion").isGen5() then
    return emit(s, { "g4_player_gender", ins.args[1] })
  end
  emit(s, { "g4_count_badges", ins.args[1] })
end
L.bwcountbadges = function(ins, s) emit(s, { "g4_count_badges", ins.args[1] }) end
-- `ScrCmd_CheckRunningShoesAcquired`: `*destVar = PlayerData_HasRunningShoes()`.
--
-- 0x159 was in the opcode table and had no lowering, which for a command that
-- writes a var is the bad case described above: the `gotoif` after it read
-- whatever the last comparison left behind, so a script asking whether the
-- player has the shoes got an answer with nothing to do with the shoes.
L.checkrunningshoesacquired = function(ins, s)
  emit(s, { "g4_has_running_shoes", ins.args[1] })
end
L.checkpoketchappregistered = function(ins, s)
  emit(s, { "g4_poketch_registered", ins.args[1], ins.args[2] })
end
L.getsetnationaldexenabled = function(ins, s)
  emit(s, { "g4_national_dex", ins.args[1], ins.args[2] })
end
-- `Sound_PlayBGM(ScriptContext_ReadHalfWord(ctx))` and
-- `Sound_PlayBGM(FieldBGM_GetForMapHeader(...))`.  Both verbs already exist on
-- this engine and neither was reaching them.
L.playmusic = function(ins, s) emit(s, { "play_music", ins.args[1] }) end
-- THE SCRIPTED CAMERA.  `ApplyFreeCameraMovement` is not an opcode -- the
-- macro expands to `ApplyMovement LOCALID_CAMERA` -- so these four are the
-- whole feature, and the pan itself rides the movement path that already
-- exists.  13 `addfreecamera` sites, 14 `restorecamera`.
L.addfreecamera = function(ins, s)
  emit(s, { "g4_add_free_camera", ins.args[1], ins.args[2] })
end
L.restorecamera = function(_, s) emit(s, { "g4_restore_camera" }) end
L.addcameraoverrideobject = function(ins, s)
  emit(s, { "g4_camera_override", ins.args[1], ins.args[2] })
end
L.removecameraoverrideobject = function(_, s)
  emit(s, { "g4_restore_camera" })
end

-- DOORS.  A Gen 4 door is an NSBCA animation on the door's own NSBMD map prop,
-- played on a tagged one-shot slot WITH A SOUND EFFECT:
-- `DoorAnimation_FindDoorAndLoad` searches the loaded props for one of twenty
-- named door models at the given tile, then
-- `MapPropOneShotAnimationManager_PlayAnimationWithSoundEffect`.
--
-- THESE WERE A NO-OP, AND THE REASON GIVEN FOR IT HAD EXPIRED.  It read "this
-- port reads NSBMD but not NSBCA, bakes the ground's props into a flat canvas,
-- and has no SE bank for Gen 4 yet -- three separate stages, none of them
-- close."  The first two are still true.  The third is not: `audio.lua` carries
-- 2,030 sound effects keyed by the cartridge's own SSEQ symbols, and
-- `g4_play_sound` has been using them all along.
--
-- Measured over the decoded corpus, these are **194 invocations** -- the
-- largest declined subject in the port -- so every door in Sinnoh opened in
-- silence for want of a claim nobody re-checked.  `src/world/Gen4Doors.lua`
-- has the three cartridge tables and the hitbox search; the sound plays now
-- and the animation is still absent, which is said in one place rather than
-- five.
--
-- `loaddooranimation mapX mapZ tileX tileZ tag` -- the first two are matrix
-- cells read as raw halfwords, the next two are var-or-literal tiles within
-- that chunk, and the tag is the one-shot slot.  The tag is what `open` and
-- `close` name later, and it OUTLIVES the script that loaded it: there are 52
-- loads against 142 plays, because a map loads its door once and opens it
-- every time somebody walks through.
L.loaddooranimation = function(ins, s)
  emit(s, { "g4_door_anim", "load", ins.args[1], ins.args[2],
            ins.args[3], ins.args[4], ins.args[5] })
end
L.playdooropenanimation = function(ins, s)
  emit(s, { "g4_door_anim", "open", ins.args[1] })
end
L.playdoorcloseanimation = function(ins, s)
  emit(s, { "g4_door_anim", "close", ins.args[1] })
end
-- The slot is released and the wait is still a no-op: with nothing animating
-- there is nothing to wait for, and holding the script would be a frozen pause
-- rather than a door opening.  `unloadanimation` drops the remembered model so
-- a tag reused for something else cannot play a door's sound.
L.unloadanimation = function(ins, s)
  emit(s, { "g4_door_anim", "unload", ins.args[1] })
end
-- `waitforanimation <tag>` IS LOWERED ABOVE, with its operand.
--
-- This row used to be a second `L.waitforanimation`, onto `g4_noop`, and
-- being later in the file it silently OVERWROTE the real one -- so the
-- handler was unreachable and the declined-subject census filed all 48 sites
-- under "the door animation's wait".  Two spellings of one command in one
-- table, which is this port's recurring bug with both copies in the same
-- file.
--
-- Left as a comment rather than deleted, because the no-op's REASONING was
-- right and is still the contract: a tag that is not running is finished, so
-- a wait on a door this port could not identify steps over instead of
-- freezing.  `Gen4PropOneShot.finished` answers exactly that.

-- `FieldMenuManager_SetHorizontalAnchor` / `SetVerticalAnchor` -- which corner
-- the NEXT script menu is drawn from.  This engine's menu places itself, so
-- the anchor has nowhere to land; it is cosmetic either way.
L.setmenuxoriginside = function(_, s) emit(s, { "g4_noop", "menu anchor side" }) end
L.setmenuyoriginside = function(_, s) emit(s, { "g4_noop", "menu anchor side" }) end

-- `TVInterview_IsEligible`.  Lowered rather than skipped for the reason every
-- var-writing command has to be: an unlowered one leaves the comparison
-- register holding the LAST command's answer, so the `gotoif` behind it
-- branches on something unrelated.  Answering "no" is both honest -- this port
-- has no TV broadcast system -- and the answer that keeps the scripts quiet.
L.checktvintervieweligible = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "the TV broadcast system" })
end

-- CHAPTER TWO, measured the same way the opening was: walking every script
-- block reachable from Sandgem through Jubilife to the Oreburgh gym (327
-- blocks) left 16 unlowered rows, and only ONE of them stopped anything --
-- `givebadge`, in the gym leader's own script.
L.givebadge = function(ins, s) emit(s, { "g4_give_badge", ins.args[1] }) end
-- The trainer's own class, which the cartridge derives from their APPEARANCE
-- (`Appearance_CalculateFromTrainerInfo` -> `Appearance_GetData`).  This port
-- has no appearance system, so the class comes back as zero and the buffer
-- behind it falls back rather than printing a wrong one.
L.loadtrainerappearances = function(_, s)
  emit(s, { "g4_noop", "trainer appearance variants" })
end
L.gettrainerinfotrainerclass = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "the trainer appearance system" })
end
L.buffertrainerclassfromappearance = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "trainerClass", 0 })
end
-- ...and the one that takes a class DIRECTLY, which is real: every trainer row
-- carries `class` and `className`, so the name map is already in the cache.
L.buffertrainerclassnamewitharticle = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "trainerClass", ins.args[2] })
end
L.capitalizefirstletter = function(ins, s)
  emit(s, { "g4_capitalize", ins.args[1] })
end
-- `GameRecords_IncrementTrainerScore` -- the trainer-card score counters,
-- which this port keeps none of.
-- `checkmetfurniturerequirements <furniture + 1> <destVar>`: the Villa's
-- seven pieces that need something done first (Gen4GameRecords.villa)
L.checkmetfurniturerequirements = function(ins, s)
  emit(s, { "g4_villa_requirements", ins.args[1], ins.args[2] })
end
L.incrementtrainerscore = function(ins, s) emit(s, { "g4_trainer_score", ins.args[1] }) end
L.incrementtrainerscore2 = function(ins, s) emit(s, { "g4_trainer_score", ins.args[1] }) end
-- `ScrCmd_Dummy1F9` reads a var and returns.  It is a no-op ON THE CARTRIDGE,
-- so this is not a stand-in for anything.
L.dummy1f9 = function(_, s) emit(s, { "g4_noop", "a cartridge no-op (dummy1f9)" }) end
L.playdefaultmusic = function(_, s) emit(s, { "play_default_music" }) end
L.stopmusic = function(_, s) emit(s, { "stop_music" }) end

-- THE JOURNAL: src/pokemon/Gen4Journal.lua. `createjournalevent` reads five
-- vars (type, parameter, three unused).
L.givejournal = function(_, s) emit(s, { "g4_give_journal" }) end
L.createjournalevent = function(ins, s) emit(s, { "g4_journal_event", ins.args[1], ins.args[2] }) end

-- THE BATTLE TOWER AND BATTLE POINTS: src/script/Gen4BattleTowerCommands.lua.
-- `callbattletowerfunction <fn> <arg> <dest>` is one row; behind
-- BT_FUNC_UPDATE_GAME_RECORDS_AND_JOURNAL (38) the frontier battle room's
-- Battle Points follow, which the field room's script (Diamond and Pearl's)
-- never had.
L.initbattletower = function(ins, s) emit(s, { "g4_bt_init", ins.args[1], ins.args[2] }) end
L.setbattletowernull = function(_, s) emit(s, { "g4_bt_null" }) end
L.freebattletower = function(_, s) emit(s, { "g4_bt_free" }) end
L.callbattletowerfunction = function(ins, s)
  emit(s, { "g4_bt_call", ins.args[1], ins.args[2], ins.args[3] })
  if tonumber(ins.args[1]) == 38 then emit(s, { "g4_bt_reward" }) end
end
L.printbattletowerintromessage = function(ins, s) emit(s, { "g4_bt_intro", ins.args[1] }) end
-- HEARTGOLD / SOULSILVER'S SPELLINGS OF THE SAME FIVE (pokeheartgold
-- scrcmd_9.c): 409 null, 410 <resume, mode> init, 411 free, 412 <fn, arg,
-- dest> the function call -- whose ids are Diamond and Pearl's
-- BattleTowerFunction enum in both games (1 party check, 32 duplicates, 43
-- mode, 45 Palmer, 50 / 51 partner, 100 is-null ...) -- and 413 the partner's
-- species and move. 101 uses of 412 in the Battle Frontier's scripts did
-- nothing before this.
L.scrcmd_409 = L.setbattletowernull
L.scrcmd_410 = L.initbattletower
L.scrcmd_411 = L.freebattletower
L.scrcmd_412 = L.callbattletowerfunction
L.getbattletowerpartnerspeciesandmove = function(ins, s)
  emit(s, { "g4_bt_partner_species_move", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.scrcmd_413 = L.getbattletowerpartnerspeciesandmove
-- HEARTGOLD / SOULSILVER 226 / 227 <commType, a, b, dest> (scrcmd_c.c): the
-- wireless club's leader / join search, waited on until its retCode is set
-- (communication_club.c). With nobody to link to, the player backs out of the
-- list: 1, the B-press code, which every caller treats as "cancelled".
L.scrcmd_226 = function(ins, s) emit(s, { "g4_set_var", ins.args[4], 1 }) end
L.scrcmd_227 = L.scrcmd_226
-- HEARTGOLD / SOULSILVER 627 <scene> (ScrCmd_627 -> gOverlayTemplate_Frontier
-- with unk20 = scene): Platinum's launchbattlefrontierscene, the same scene
-- numbers (src/ui/Gen4FrontierScene.lua's HGSS_SCENES)
L.scrcmd_627 = function(ins, s) emit(s, { "g4_frontier_scene", ins.args[1] }) end
-- HEARTGOLD / SOULSILVER 520 / 521 (SetFlag975 / ClearFlag975): FLAG_UNK_975,
-- raised while a frontier challenge is under way
L.scrcmd_520 = function(_, s) emit(s, { "set_flag", flagName(0x975) }) end
L.scrcmd_521 = function(_, s) emit(s, { "clear_flag", flagName(0x975) }) end
-- `bufferspeciesnamewitharticle <slot> <var> ...`: bank 413, "a TURTWIG"
L.bufferspeciesnamewitharticle = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "speciesArticle", ins.args[2] })
end
-- `getcurnetid <var>`: the link player number; alone, always player 0
L.getcurnetid = function(ins, s) emit(s, { "g4_set_var", ins.args[1], 0 }) end
-- `movecamera <x> <y> <z>` (ScrCmd_MoveCamera): the hidden player's sprite
-- and the camera nudged by x/y/z world units -- 8 is half a tile, centring
-- the multi rooms between their two doors.  Within a tile of the same view.
L.movecamera = function(_, s) emit(s, { "g4_noop", "half-tile camera nudge" }) end
-- `clearreceivedtempdataallplayers`: link-play bookkeeping, nothing alone
L.clearreceivedtempdataallplayers = function(_, s) emit(s, { "g4_noop", "link play" }) end
-- THE BATTLE HALL'S LOBBY: src/script/Gen4BattleHallLobby.lua
L.callbattlehalllobbyfunction = function(ins, s)
  emit(s, { "g4_hall_lobby", ins.args[1], ins.args[2], ins.args[3] })
end
L.getbattlehallselectedslots = function(ins, s) emit(s, { "g4_hall_selected_slots", ins.args[1], ins.args[2] }) end
L.deleteactivebattlehallstreak = function(ins, s) emit(s, { "g4_hall_delete_streak", ins.args[1] }) end
L.checkifbattlehallstreakis50 = function(ins, s) emit(s, { "g4_hall_streak50", ins.args[1] }) end
L.getnumspecieswithbattlehallrecords = function(ins, s) emit(s, { "g4_hall_num_species", ins.args[1] }) end
L.getbattlehalltotalsinglesrecord = function(ins, s) emit(s, { "g4_hall_total_singles", ins.args[1] }) end
L.getbattlehallrecordkeeperstats = function(ins, s)
  emit(s, { "g4_hall_record_keeper", ins.args[1], ins.args[2], ins.args[3], ins.args[4], ins.args[5], ins.args[6] })
end
-- THE BATTLE FACTORY'S LOBBY: the one command of its own
L.deleteactivebattlefactorystreak = function(ins, s)
  emit(s, { "g4_bf_delete_streak", ins.args[1], ins.args[2] })
end
-- the multi challenge's species check with the link partner: alone, nobody to differ from
L.checkbattlehallpartnerusesdifferentspecies = function(ins, s) emit(s, { "g4_set_var", ins.args[2], 0 }) end
-- THE BATTLE CASTLE'S LOBBY: src/script/Gen4BattleHallLobby.lua
L.callbattlecastlelobbyfunction = function(ins, s)
  emit(s, { "g4_castle_lobby", ins.args[1], ins.args[2], ins.args[3] })
end
L.getbattlecastleselectedslots = function(ins, s)
  emit(s, { "g4_castle_selected_slots", ins.args[1], ins.args[2], ins.args[3] })
end
L.deleteactivebattlecastlestreak = function(ins, s) emit(s, { "g4_castle_delete_streak", ins.args[1] }) end
L.checkbattlecastlepartnerusesdifferentspecies = function(ins, s) emit(s, { "g4_set_var", ins.args[3], 0 }) end
-- THE BATTLE ARCADE'S LOBBY: the Castle's party pick, its own records
L.callbattlearcadelobbyfunction = function(ins, s)
  emit(s, { "g4_arcade_lobby", ins.args[1], ins.args[2], ins.args[3] })
end
L.getbattlearcadeselectedslots = L.getbattlecastleselectedslots
L.deleteactivebattlearcadestreak = function(ins, s) emit(s, { "g4_arcade_delete_streak", ins.args[1] }) end
L.checkbattlearcadepartnerusesdifferentspecies = L.checkbattlecastlepartnerusesdifferentspecies
L.messageseenbanlistspecies = function(ins, s) emit(s, { "g4_bt_banlist_message", ins.args[1], ins.args[2] }) end
-- HEARTGOLD / SOULSILVER'S FRONTIER LOBBIES: Platinum's commands under
-- unnamed numbers (pokeheartgold scrcmd_20.c / scrcmd_battle_castle.c /
-- scrcmd_battle_arcade.c / scrcmd_c.c), the same operands and enums.
-- 444 <base> <count> <a> <b> is the banlist line from the MAP'S OWN bank
-- (field_scrcmd_message.c, ov01_021EF5C8), base + legendaries seen.
L.scrcmd_444 = function(ins, s) emit(s, { "g4_bt_banlist_message", ins.args[1], ins.args[2], "map" }) end
L.scrcmd_628 = function(ins, s) return L.deleteactivebattlefactorystreak(ins, s) end
L.scrcmd_633 = function(ins, s) return L.callbattlehalllobbyfunction(ins, s) end
L.scrcmd_634 = function(ins, s) return L.checkbattlehallpartnerusesdifferentspecies(ins, s) end
L.scrcmd_635 = function(ins, s) return L.getbattlehallselectedslots(ins, s) end
L.scrcmd_636 = function(ins, s) return L.deleteactivebattlehallstreak(ins, s) end
L.scrcmd_637 = function(ins, s) return L.callbattlecastlelobbyfunction(ins, s) end
L.scrcmd_638 = function(ins, s) return L.checkbattlecastlepartnerusesdifferentspecies(ins, s) end
L.scrcmd_639 = function(ins, s) return L.getbattlecastleselectedslots(ins, s) end
L.scrcmd_640 = function(ins, s) return L.deleteactivebattlecastlestreak(ins, s) end
L.scrcmd_643 = function(ins, s) return L.callbattlearcadelobbyfunction(ins, s) end
L.scrcmd_644 = function(ins, s) return L.checkbattlearcadepartnerusesdifferentspecies(ins, s) end
L.scrcmd_645 = function(ins, s) return L.getbattlearcadeselectedslots(ins, s) end
L.scrcmd_646 = function(ins, s) return L.deleteactivebattlearcadestreak(ins, s) end
-- 682 <0|1>: a debug check that the field heaps came back the same size
L.scrcmd_682 = function() end
-- the record keeper's three, named in pokeheartgold (scrcmd_20.c)
L.battlehallcountusedspecies = function(ins, s) return L.getnumspecieswithbattlehallrecords(ins, s) end
L.battlehallgettotalstreak = function(ins, s) return L.getbattlehalltotalsinglesrecord(ins, s) end
L.bufferbattlehallstreak = function(ins, s) return L.getbattlehallrecordkeeperstats(ins, s) end
-- AddSpecialGameStat2 <stat>: GameStats_AddScore, Platinum's incrementtrainerscore2
L.addspecialgamestat2 = function(ins, s) emit(s, { "g4_trainer_score", ins.args[1] }) end
L["1df"] = function(ins, s) emit(s, { "g4_bt_trophy", ins.args[1] }) end
L["1e0"] = function(ins, s) emit(s, { "g4_bt_teala", ins.args[1] }) end
L.launchbattlefrontierscene = function(ins, s) emit(s, { "g4_frontier_scene", ins.args[1] }) end
L.showbattlepoints = function(ins, s) emit(s, { "g4_bp_window", "show", ins.args[1], ins.args[2] }) end
L.hidebattlepoints = function(_, s) emit(s, { "g4_bp_window", "hide" }) end
L.updatebpdisplay = function(_, s) emit(s, { "g4_bp_window", "update" }) end
L.getbattlepoints = function(ins, s) emit(s, { "g4_get_bp", ins.args[1] }) end
L.givebattlepoints = function(ins, s) emit(s, { "g4_give_bp", ins.args[1] }) end
L.removebattlepoints = function(ins, s) emit(s, { "g4_remove_bp", ins.args[1] }) end
L.checkbattlepoints = function(ins, s) emit(s, { "g4_check_bp", ins.args[1], ins.args[2] }) end
L.pokemartfrontier = function(ins, s) emit(s, { "g4_pokemart_frontier", ins.args[1] }) end
L.getexchangeservicecorneritemandcost = function(ins, s)
  emit(s, { "g4_exchange_item", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end


-- ---------------------------------------------------------------------------
-- CHAPTER THREE -- the Oreburgh gate to Gardenia's gym
-- ---------------------------------------------------------------------------
--
-- The reachable set again, from the Oreburgh gate through Jubilife, Route 204,
-- Floaroma, the Valley Windworks, Eterna Forest and Eterna City to the gym:
-- 191 entry points, 610 blocks, 5,230 instructions, 176 unlowered rows across
-- 42 commands.  These are the ones that change what a player sees; contests,
-- accessories and the TV are the tail and are left named.

-- THE BLACKOUT IS ALREADY DONE BY THE TIME THIS ROW RUNS.
--
-- `BlackOutFromBattle / ReleaseAll / End` is the same three rows at all eight
-- sites: the cartridge hands a LOST scripted battle back to the script and
-- lets the script order the blackout.  This port does not -- `OverworldState:
-- afterBattle` heals the party, halves the money and warps to the heal point
-- the moment a battle is lost, exactly as it does for Gen 1-3, so by the time
-- the script resumes the player is already standing in the Pokemon Centre.
--
-- So this is a no-op because the work HAS BEEN DONE, not because it is
-- missing; implementing it for real would halve the money a second time.
--
-- ...BUT IT DOES NOT RETURN. The blackout task takes the field away, so
-- nothing after the row runs on the cartridge. Platinum and HGSS follow it
-- with `ReleaseAll / End` anyway; Black and White's trainer scripts do not --
-- `8D var; if (var != 1) goto L; 8E; goto M; L: 8C; M: <the win's lines>` --
-- so a lost gym battle fell through 0x8C into the leader's defeat speech and
-- handed over the badge and the TM in the Pokemon Center. So the row is
-- ReleaseAll + End here, which is what all eight Sinnoh / Johto sites say next.
L.blackoutfrombattle = function(_, s)
  emit(s, { "g4_noop", "the scripted blackout (the battle teardown has already done it)" })
  emit(s, { "g4_release_all" })
  emit(s, { "jump", "end" })
end
-- 0x14B IS THE SAME FUNCTION AS 0x14A IN THE CARTRIDGE -- byte for byte, both
-- a single `FieldTask_StartBlackOutFromBattle(ctx->task)` -- AND IT STILL MUST
-- NOT SHARE THE ROW ABOVE. That is the interesting part.
--
-- The row above is a no-op, and its reasoning is a claim about the CALLER:
-- "the battle teardown has already done it". 0x14A's only use is
-- `CommonScript_LostHoneyTreeBattle`, which is reached after losing a battle,
-- so the claim holds. 0x14B's only use is `CommonScript_PoisonWhiteout`, where
-- NO BATTLE HAPPENED -- so the same no-op would leave the player walking around
-- with a wiped party.
--
-- Two identical cartridge functions, and our substitute for one of them is
-- valid for its caller and not for the other's. A shared row would have been
-- defensible from the C alone and wrong.
--
-- Declared rather than implemented, because the path is UNREACHABLE under the
-- rule the same pass put in: `Pokemon_DoPoisonDamage` is `if (hp > 1) hp--`, so
-- field poison cannot take a Pokemon below 1 HP, so `CountAliveMonsExcept`
-- cannot reach 0 from poison, so this script entry cannot be reached from it.
-- Implementing it would add a third copy of the engine's whiteout sequence for
-- a caller that never runs.
L.blackoutfrombattle2 = function(_, s)
  emit(s, { "g4_blackout_from_battle_2" })
end
L.setblackoutwarpid = function(ins, s)
  emit(s, { "g4_set_blackout_warp", ins.args[1] })
end

-- THE ITEM-PICKUP LINE, which is 96 of the 176 rows on its own and every one
-- of them in `scripts_common` -- so this is not a Floaroma fix, it is every
-- item in the region.  `getitempocket` is the dangerous kind of gap: a
-- var-writer left unlowered leaves the comparison register holding the
-- previous command's answer, and the pocket name printed after it is then
-- whatever that happened to be.
L.getitempocket = function(ins, s)
  emit(s, { "g4_item_pocket", ins.args[1], ins.args[2] })
end
L.bufferpocketname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "pocket", ins.args[2] })
end
L.bufferitemnameplural = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "itemPlural", ins.args[2] })
end
L.checkitemisplate = function(ins, s)
  emit(s, { "g4_item_is_plate", ins.args[1], ins.args[2] })
end

-- THE ITEM BANDS. `scripts_visible_items.s` (329 objects) and
-- `scripts_hidden_items.s` (262) are shared bands, and both finish a pickup
-- with `IsItemTMHM` followed by two `GoToIfEq`s. Unlowered, the var neither
-- jump tested was ever written, so neither was taken and the script fell into
-- `End` -- 591 pickups that added the item and said nothing. See the handler.
L.isitemtmhm = function(ins, s)
  emit(s, { "g4_item_is_tmhm", ins.args[1], ins.args[2] })
end
-- One operand, no destination: a flag the cartridge sets and never reads.
L.trysetunusedcollectedorbflag = function(ins, s)
  emit(s, { "g4_try_set_collected_orb_flag", ins.args[1] })
end
-- A TV segment with nowhere to go; lowered so the row stops warning on all 262
-- hidden items.
L.savetvsegmenthiddenitem = function(ins, s)
  emit(s, { "g4_save_tv_segment", "hidden_item", ins.args[1] })
end

L.getpartycount = function(ins, s) emit(s, { "g4_party_count", ins.args[1] }) end
L.countalivemonsexcept = function(ins,s)
  emit(s, {'g4_party_alive_except',ins.args[1],ins.args[2]})
end
-- `survivepoison <destVar> <slot>` -- `Pokemon_TrySurvivePoison`, and the
-- script calls it ONCE PER PARTY SLOT in a loop:
--
--     CommonScript_TrySurvivePoison:
--       SurvivePoison VAR_RESULT, VAR_0x8005
--       GoToIfEq VAR_RESULT, FALSE, CommonScript_FaintedFromPoison
--       BufferPartyMonNickname 0, VAR_0x8005
--       Message CommonStrings_Text_PokemonSurvivedThePoisoning
--     CommonScript_FaintedFromPoison:
--       AddVar VAR_0x8005, 1
--       GoToIfNe VAR_0x8004, VAR_0x8005, CommonScript_TrySurvivePoison
--
-- Destination first, slot second -- `GetVarPointer` then `GetVar`, the same
-- order as `getmovementtype` and the reverse of `getrematchtrainerid`. The loop
-- terminates on the slot counter either way, so an unlowered row did not hang
-- it; it printed the survived line for every mon or for none.
L.survivepoison = function(ins, s)
  emit(s, { "g4_survive_poison", ins.args[1], ins.args[2] })
end
-- `hatchegg` -- no operands. `FieldSystem_HatchEgg` is `Party_GetFirstEgg`
-- plus the hatch scene; the common script around it does the "Oh?" and the
-- fades, so this row is only the hatch.
L.hatchegg = function(_, s) emit(s, { "g4_hatch_egg" }) end
L.countalivemonsandboxmons = function(ins,s)
  emit(s, {'g4_party_alive_and_boxes',ins.args[1]})
end
L.countpartynoneggs = function(ins, s)
  emit(s, { "g4_party_non_eggs", ins.args[1] })
end

-- THE POKETCH, whose registration this port could already READ and had never
-- once WRITTEN: `checkpoketchappregistered` has been lowered since the small-
-- state pass and answers from `save.poketch.registered`, which nothing filled.
-- Every app was therefore unregistered for ever, and the Jubilife scene that
-- hands the watch over is four of the five sites.
L.enablepoketch = function(_, s) emit(s, { "g4_enable_poketch" }) end
L.registerpoketchapp = function(ins, s)
  emit(s, { "g4_register_poketch_app", ins.args[1] })
end
L.bufferpoketchappname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "poketchApp", ins.args[2] })
end

-- THE AVATAR.  `setplayerstate` is a BITMASK (see the command), and only two
-- values are ever passed: WALKING, which is a dismount, and HEALING, which is
-- the nurse's pose this port draws no differently.  `changeplayerstate` is the
-- latch that applies the requested bit -- this port applies it in the setter,
-- so the latch has nothing left to do.
L.setplayerstate = function(ins, s) emit(s, { "g4_player_state", ins.args[1] }) end
L.changeplayerstate = function(_, s)
  emit(s, { "g4_noop", "the player-state latch (the state is applied when it is set)" })
end
L.setplayerbike = function(ins, s) emit(s, { "g4_player_bike", ins.args[1] }) end

-- MUSIC.  `playmusic` lowers to the shared `play_music`, and `setbgm` to the
-- same verb: the cartridge distinguishes "play now" from "play on this map from
-- now on", and this port re-cues the map theme on its own. Platinum's music
-- plays from the cartridge's SDAT (src/audio/NitroAudio.lua); the fades, the
-- field-player volume and the trainer eyes-meet themes are real -- see
-- `g4_fade_out_bgm`, `g4_set_player_volume` and `g4_trainer_encounter_bgm`.
L.setbgm = function(ins, s) emit(s, { "play_music", ins.args[1] }) end
L.fadeoutbgm = function(ins, s) emit(s, { "g4_fade_out_bgm", ins.args[1], ins.args[2] }) end
-- `waitfortransition` is `FieldTransition_FinishMap`: it flags the field map as
-- no longer running and hands the task to `FieldTask_WaitUntilMapFinished`.
-- It appears once, in `CommonScript_PoisonWhiteout`, between the screen fade
-- and `BlackOutFromBattle2`:
--
--     FadeScreenOut / WaitFadeScreen / WaitForTransition / BlackOutFromBattle2
--
-- In this engine the map teardown is not a thing a script can be between.
-- `BlackOutFromBattle2` lowers onto `warpToHealPoint(nil, { whiteout = true })`,
-- which heals the party, takes the money and loads the heal point as one
-- operation -- so the wait has nothing to wait for and the row is a no-op with
-- its reason written down rather than an unlowered hole that stops the walk.
L.waitfortransition = function(_, s)
  emit(s, { "g4_noop", "the field map teardown, which the warp owns here" })
end
-- `playtrainerencounterbgm <trainer>`: the class's eyes-meet theme
-- (src/import/Gen4TrainerMusic.lua), the first row of the common
-- trainer-encounter script.
L.playtrainerencounterbgm = function(ins, s)
  emit(s, { "g4_trainer_encounter_bgm", ins.args[1] })
end

L.getdayofweek = function(ins, s) emit(s, { "g4_day_of_week", ins.args[1] }) end

-- THE ETERNA GYM FLOWER CLOCK, and the reason this is a noop rather than a
-- blocker is MEASURED rather than assumed.
--
-- On the cartridge the clock's two hands are walkways: advancing the clock
-- rotates them and that is how you cross the gym.  The obstruction is not in
-- the map at all -- it lives in `PersistedMapFeatures` and the gym_features
-- overlay.  Dumping the gym's own permission grid (header 67, matrix 220,
-- chunk 294) shows 775 cells of behaviour NONE, one warp, and NOT ONE blocked
-- or dynamic-collision cell: the floor is a single open disc.
--
-- So in this port the puzzle is ABSENT, not impassable -- Gardenia is reachable
-- by walking straight at her.  And the five `advanceeternagymclock` rows are
-- all AFTER a trainer is beaten and none of them gates a branch (the script
-- counts its own progress in VAR_ETERNA_GYM_TRAINERS_BEATEN), so nothing reads
-- a state this port does not keep.  The fidelity gap is real and is recorded in
-- the tracker; the stall is not.
-- ...AND THE CLOCK STATE IS AN HONEST NO, which was worth establishing rather
-- than assuming, because `advanceeternagymclock` writes a VAR and a var is
-- the one kind of state a script can branch on.  All 1,124 members of
-- scr_seq were scanned for VAR_ETERNA_GYM_FLOWER_CLOCK_STATE (0x404B) and
-- NONE mentions it: the var exists so that
-- `EternaGym_DynamicMapFeaturesInit` can pose the hands on a later entry, and
-- nothing else reads it.  So the floor stays open and no branch anywhere
-- takes a wrong arm -- the state is advanced because it is cheap and because
-- the cap at DEFEATED_GYM_LEADER is what stops it walking past the end of
-- `sEternaGymClockTimes`.
L.advanceeternagymclock = function(_, s)
  emit(s, { "g4_eterna_clock_advance" })
end
L.initpersistedmapfeaturesforeternagym = function(_, s)
  emit(s, { "g4_map_feature_init", "eterna" })
end

-- THE JUBILIFE TAG BATTLE, which is on the critical path and whose absence is
-- worse than a skipped fight: the scene reads `CheckWonBattle` on the next row
-- and branches to its own blackout on FALSE, so an unlowered battle blacks the
-- player out mid-cutscene.  What this port fields, and what it does not, is
-- written out on the command.
L.starttagbattle = function(ins, s)
  emit(s, { "g4_start_tag_battle", ins.args[1], ins.args[2], ins.args[3] })
end

-- `removemoney2 <amount>`: ScrCmd_RemoveMoney2 reads the amount through
-- ScriptContext_GetVar -- a var OR a value. Lowered onto the literal
-- g4_remove_money it took the var's NUMBER: the Day Care's `removemoney2
-- 0x8037` (the price in a var) charged 32,823 and emptied the wallet
L.removemoney2 = function(ins, s) emit(s, { "g4_sub_money_var", ins.args[1] }) end
-- `FieldMenu_PrintMoneyToWindow` again, on the window `showmoney` made: the
-- script calls this after taking or giving money so the balance on screen is
-- the one in the save.  Nothing is redrawn here -- the window reads the save
-- every frame -- but the row still has to REBUILD the panel, because the
-- amount is a cartridge string with the number spliced into it and that
-- splice happened when the panel was built.
L.updatemoneydisplay = function(_, s)
  emit(s, { "g4_money_window", "update" })
end
L.playpokecenterhealinganimation = function(ins, s)
  emit(s, { "g4_heal_animation", ins.args[1] })
end
-- `ScrCmd_Dummy` -- a no-op on the cartridge too, like `dummy1f9`.
L.dummy = function(_, s) emit(s, { "g4_noop", "a cartridge no-op (dummy)" }) end
-- One site, in `scripts_common`.  The port HAS a start menu, but the one it
-- would push is Gen 1/2's, and opening Kanto's menu in Sinnoh is worse than
-- not opening one: a Gen 4 start menu is its own task and is on the tracker.
L.showstartmenu = function(_, s)
  emit(s, { "g4_noop", "the scripted start-menu prompt" })
end

-- VAR-WRITERS WHOSE FEATURE DOES NOT EXIST HERE, which must still write a zero
-- so the comparison behind them is not reading the previous command's answer.
L.gettrainercardlevel = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the trainer card" })
end
L.checkpartypokerus = function(ins, s)
  emit(s, { "g4_party_pokerus", ins.args[1] })
end
-- SystemVars_CheckDistributionEvent: the event var against its magic number,
-- which a Mystery Gift's handler sets (src/pokemon/Gen4MysteryGift.lua)
L.checkdistributionevent = function(ins, s)
  emit(s, { "g4_check_distribution_event", ins.args[1], ins.args[2] })
end
-- `mysterygiftgive <stage> [dest] [dest2]` (ScrCmd_MysteryGiftGive): the
-- deliveryman, and every mart's OnTransition that shows him only while a
-- gift is waiting
L.mysterygiftgive = function(ins, s)
  local a = ins.args or {}
  emit(s, { "g4_mystery_gift", a[1], a[2], a[3] })
end


L.buffertmhmmovename = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "tmhmMove", ins.args[2] })
end
L.giveegg = function(ins, s)
  emit(s, { "g4_give_egg", ins.args[1], ins.args[2] })
end
L.startlegendarybattle = function(ins, s)
  emit(s, { "g4_legendary_battle", ins.args[1], ins.args[2] })
end
-- Event-distributed Pokemon, which cannot exist in a save this port wrote.
-- !! AND THE SAME MISTAKE HERE, WITH A WORSE RESULT.
-- pret reads `GetVarPointer` then `GetVar`: operand 1 is the destination and
-- operand 2 is the species. Passing args[2] as the destination meant the port
-- wrote its zero into a var id taken from the SPECIES operand -- clobbering an
-- unrelated var rather than merely failing to write one.
--
-- Both of these are the "destination comes first" shape that `scrcmd_party.c`'s
-- four party queries already demonstrated, written up two sections above, and
-- then walked into twice anyway -- on the two commands whose names both contain
-- "fatefulencounter". Reading carefully is not a substitute for a check.
L.findpartyslotwithfatefulencounterspecies = function(ins, s)
  emit(s, { "g4_fateful_slot", ins.args[1], ins.args[2] })
end

-- FIVE COMMANDS PRET HAS NOT NAMED, and all five turn out to be safe.  Read
-- one at a time rather than lumped together, because "unnamed" is not a
-- category: `ScrCmd_2CD` starts a weather task; `32D`, `32E`, `331` and `332`
-- walk the map-object list turning a status flag on or off (the Eterna City
-- and Galactic-building cutscenes hiding and showing their cast).  NOT ONE OF
-- THEM WRITES A VAR, which is the only thing that would make a noop dangerous.
L["2cd"] = function(_, s) emit(s, { "g4_noop", "a weather task (scrcmd 2CD)" }) end
L["32d"] = function(_, s) emit(s, { "g4_noop", "an object status flag (scrcmd 32D)" }) end
L["32e"] = function(_, s) emit(s, { "g4_noop", "an object status flag (scrcmd 32E)" }) end
L["331"] = function(_, s) emit(s, { "g4_noop", "an object status flag (scrcmd 331)" }) end
L["332"] = function(_, s) emit(s, { "g4_noop", "an object status flag (scrcmd 332)" }) end


L.startfirstbattle = function(ins, s)
  emit(s, { "g4_start_first_battle", ins.args[1] })
end
-- Route 202 parks the field script until the catching demonstration ends.
L.startcatchingtutorial = function(_, s)
  emit(s, { "g4_catching_tutorial" })
end
L.givepokedex = function(_, s) emit(s, { "g4_give_pokedex" }) end
L.getlocaldexseencount = function(ins, s)
  emit(s, { "g4_dex_seen_count", ins.args[1] })
end
L.checklocaldexcompleted = function(ins, s)
  emit(s, { "g4_dex_complete", ins.args[1], false })
end
L.setstepflag = function(_, s)
  emit(s, { "g4_noop", "the step-counter freeze (a script already holds the gate)" })
end
L.clearstepflag = function(_, s)
  emit(s, { "g4_noop", "the step-counter freeze (a script already holds the gate)" })
end
L.incrementgamerecord = function(ins, s)
  emit(s, { "g4_add_game_record", ins.args[1], 1, true })
end
L.setinitialvolumeforsequence = function(_, s)
  emit(s, { "g4_noop", "a sequence volume (there is no Gen 4 sequence bank)" })
end

-- The counterpart's starter, with its article, at Rowan's lab.  The species is
-- DERIVED (see `counterpartStarter`) and the article comes from bank 413.
L.bufferplayercounterpartstarterspeciesnamewitharticle = function(ins, s)
  emit(s, { "g4_buffer_counterpart_starter_article", ins.args[1] })
end


L.startdestroyobstacleanimation = function(ins, s)
  emit(s, { "g4_destroy_obstacle_anim", ins.args[1], ins.args[2] })
end

-- THE OTHER SHARED SCRIPT.  `scripts_field_moves.s` is to HMs what
-- `scripts_battles.s` is to trainers: one file, seventeen entries, and every
-- use of Cut, Rock Smash, Strength, Rock Climb, Surf, Waterfall, Defog and
-- Flash in Sinnoh goes through it -- twice over, because each has a "talk to
-- the obstacle" path and a "use it from the party menu" path.  Nine of its
-- commands were unlowered, 23 uses.

-- `playhmcutin <slot>` -- the "<MON> used CUT!" splash, which the cartridge
-- blocks on (`ScriptContext_Pause(ctx, ScriptContext_WaitForHMCutInFinished)`).
-- Nine uses: once in every HM path there is.
L.playhmcutin = function(ins, s) emit(s, { "g4_hm_cut_in", ins.args[1] }) end

-- `initturnbackcave <varPillarsSeen> <varRoomsVisited>` -- the maze itself.
--
-- 20 uses, one in the init script of every room of Turnback Cave, and the most
-- widely reached unlowered command in the cartridge when counted by MAPS
-- rather than by occurrences. Every room ships with all four exits pointing at
-- the entrance; this is what repoints them, so without it Giratina has no
-- route to it. See `Commands.g4_init_turnback_cave`.
L.initturnbackcave = function(ins, s)
  emit(s, { "g4_init_turnback_cave", ins.args[1], ins.args[2] })
end

-- The three that actually move the player.  Each takes the party slot of the
-- Pokemon doing it, and each starts a field task the cartridge does not wait
-- for -- the script ends and the task finishes the motion.
L.usesurf = function(ins, s) emit(s, { "g4_use_surf", ins.args[1] }) end
L.usewaterfall = function(ins, s) emit(s, { "g4_use_waterfall", ins.args[1] }) end
L.userockclimb = function(ins, s) emit(s, { "g4_use_rock_climb", ins.args[1] }) end

-- 0x0C3 AND 0x0C4 ARE THE SAME FUNCTION, BYTE FOR BYTE.  pokeplatinum leaves
-- both numbered because there is nothing to tell them apart:
--
--     FieldOverworldState_SetWeather(fieldState, OVERWORLD_WEATHER_CLEAR);
--     ov5_021D5F7C(..., FieldOverworldState_GetWeather(fieldState));
--
-- in both.  The script uses 0x0C3 after Flash and 0x0C4 after Defog, which is
-- the only thing that distinguishes them and is not a difference in behaviour.
--
-- THAT PLATINUM CLEARS *WEATHER* FOR FLASH IS THE INTERESTING PART: a dark
-- cave and a foggy route are the same mechanism on this cartridge -- an
-- overworld weather state -- so lighting a cave and blowing away fog are one
-- operation. Gen 2 bakes darkness into the palette instead (see the Gen 2
-- notes on FLASH), which is why nothing in this engine was looking for a
-- weather write here.
--
-- Both lower to ONE row. Two rows doing the same thing is how a port ends up
-- fixing one and not the other.
L["0c3"] = function(_, s) emit(s, { "g4_clear_overworld_weather" }) end
L["0c4"] = L["0c3"]

-- `dostrengthfunc` / `doflashfunc` / `dodefogfunc` -- one opcode each, and all
-- three are VARIABLE LENGTH: a sub-function byte, plus a destination word only
-- when that byte is FIELD_MOVE_FUNC_CHECK_ACTIVE.  `Gen4ScriptOps.VARIABLE_SPEC`
-- now decodes that rule, which is what makes these reachable at all -- the
-- decoder used to stop the walk here and four scripts ended early.
--
-- All six uses in the cartridge are in this one file: SET_ACTIVE twice for
-- Strength and once each for Flash and Defog, CHECK_ACTIVE twice for Strength.
-- CLEAR_ACTIVE is never used from a script -- the C clears them -- but it is a
-- sub-function the opcode defines, so the handler answers it.
local function fieldMoveFlag(which)
  return function(ins, s)
    emit(s, { "g4_field_move_flag", which, ins.args[1], ins.args[2] })
  end
end
L.dostrengthfunc = fieldMoveFlag("strength")
L.doflashfunc = fieldMoveFlag("flash")
L.dodefogfunc = fieldMoveFlag("defog")

-- ---------------------------------------------------------------------------
-- SAVING
-- ---------------------------------------------------------------------------
--
-- `scripts_common.s` holds the whole save dialogue, and twelve of its
-- commands had no row here, so every one of the eighteen `callcommonscript
-- 2006` sites in Sinnoh ran into an unlowered command -- and so did the START
-- menu's SAVE and the Underground descent, which reach the same file from C
-- (`start_menu.c:1327` and `field_map_change.c:1175` both start
-- `SCRIPT_ID(COMMON_SCRIPTS, 5)`).
--
-- They are lowered as a group because they only make sense as one: the two
-- `checksavetype` calls decide which of the five save messages the player
-- reads, and a handler that answered any of them wrongly would put the wrong
-- text on screen without failing anything.  `src/script/Gen4Save.lua` holds
-- the model and says why each answer is what it is.
--
-- `checksavetype <destVar>` -- 0 overwrite-blocked, 1 first save, 2 full,
-- 3 quick.  Called twice: once before the "would you like to save?" prompt to
-- catch the blocked case, once after to pick the message.
L.checksavetype = function(ins, s) emit(s, { "g4_check_save_type", ins.args[1] }) end
-- HEARTGOLD / SOULSILVER's `GetSaveFileState` (ScrCmd 253) is the same four
-- answers in the same order -- 0 not this player's file, 1 no file, 2 many
-- boxes changed (a full save), 3 a quick one. Unlowered, its var kept 0 and
-- every save offered by a script -- the Battle Frontier's before a challenge
-- -- said "There is already a saved game file. It is impossible to save."
L.getsavefilestate = L.checksavetype

-- `trysavegame <destVar>` -- the write.  `ScrCmd_TrySaveGame` is
-- `FieldSystem_Save`, which stamps the player's position and sends the Poketch
-- its SAVE event before `SaveData_Save`, and answers 1 for SAVE_RESULT_OK and
-- 0 for anything else.  `CommonScript_SaveComplete` branches on that zero
-- straight into `CommonScript_SaveError`.
L.trysavegame = function(ins, s) emit(s, { "g4_try_save_game", ins.args[1] }) end

-- `storesaveresult <var>` -- the only way the CALLER learns what happened.
-- `ScrCmd_StoreSaveResult` writes the var through a pointer the script was
-- started with, and both C callers pass one: the START menu reads it to decide
-- whether to show its "saved" state, and the Underground descent reads it to
-- decide whether to descend at all.  A script started without one ignores the
-- write, which is why the handler tolerates no destination.
L.storesaveresult = function(ins, s) emit(s, { "g4_store_save_result", ins.args[1] }) end

-- `showsavingicon` / `hidesavingicon` -- `Window_AddWaitDial`, the spinner in
-- the corner of the message box while the write runs.  A pair, so both halves
-- are stated: pass 169's lesson was that a `close` with no `open` cannot be
-- made truthful after the fact.
L.showsavingicon = function(_, s) emit(s, { "g4_saving_icon", 1 }) end
L.hidesavingicon = function(_, s) emit(s, { "g4_saving_icon", 0 }) end

-- `waitabpresstime <frames>` -- wait for A or B, but no longer than N frames.
-- `CommonScript_SaveComplete` uses it for the 30-frame hold on "<player> saved
-- the game." after the jingle, so the line is readable whether or not the
-- player presses anything.
L.waitabpresstime = function(ins, s) emit(s, { "g4_wait_ab_press_time", ins.args[1] }) end

-- `opensaveinfo` / `closesaveinfo` -- the panel above the message box with the
-- location, the player's name, the badges, the Pokedex count and the clock.
-- Three `closesaveinfo` uses and one `opensaveinfo`, because the panel is
-- opened once and closed on each of the three ways out (saved, cancelled,
-- errored).
--
-- `ScrCmd_OpenSaveInfo` draws nothing when `SaveData_OverwriteCheck` holds,
-- which is the case this port does not have; see Gen4Save.overwriteBlocked.
L.opensaveinfo = function(_, s) emit(s, { "g4_save_info", 1 }) end
L.closesaveinfo = function(_, s) emit(s, { "g4_save_info", 0 }) end

-- 0x258 / 0x259 -- UNNAMED IN POKEPLATINUM AND NOT A MYSTERY.  `ScrCmd_258` is
-- `ov5_021E1000`, which is `ov5_021E0F54(fieldSystem, PLAYER_TRANSITION_SAVE)`:
-- it puts the player avatar into the save pose and keeps it there as a task.
-- `ScrCmd_259` is `ov5_021E100C`, which ends the task and requests the walking
-- state back.  `CommonScript_StartSave` brackets the write with them.
--
-- Note the guard in the C: `ov5_021E0F54` returns NULL unless the player is
-- PLAYER_AVATAR_WALKING, so saving from a bike or from the water poses nothing
-- -- and `ov5_021E0FC0` returns immediately on a NULL task, so the close is a
-- no-op in exactly the same cases.  The handler keeps that pairing.
L["258"] = function(_, s) emit(s, { "g4_save_pose", 1 }) end
L["259"] = function(_, s) emit(s, { "g4_save_pose", 0 }) end

-- `saveextradata` / `checkismiscsaveinit` -- the Frontier-records and
-- battle-video sectors.  `CommonScript_SaveExtraBlock` calls the first behind
-- `FLAG_MAP_LOCAL_SAVE_EXTRA_BLOCK` and `CommonScript_QuickSaveCheckMiscFlag`
-- reads the second to turn the first quick save into a full one.  Gen4Save
-- says what survives the port and what does not.
L.saveextradata = function(_, s) emit(s, { "g4_save_extra_data" }) end
L.checkismiscsaveinit = function(ins, s)
  emit(s, { "g4_misc_save_init", ins.args[1] })
end

-- ---------------------------------------------------------------------------
-- THE PC
-- ---------------------------------------------------------------------------
--
-- `CommonScript_PC` is reached from the tile behaviour rather than from any
-- object or bg event (`Field_TileBehaviorToScript` -> COMMON_SCRIPTS 18), and
-- this port had no Gen 4 arm for that dispatch at all -- see
-- src/world/Gen4TileScripts.lua.  With the dispatch in place these six are
-- what the script runs into.
--
-- `loadpcanimation` / `playpcbootupanimation` / `playpcshutdownanimation`:
-- the PC's screen lighting up and going dark.  `FieldSystem_LoadPCAnimation`
-- (overlay006/pc_animation.c) finds the loaded MAP PROP whose model is one of
-- four PC models -- `pokecenter_pc_nsbmd` and the three desk laptops -- and
-- hands its prop animations to the one-shot manager under a tag; the other two
-- play animation 0 and animation 1 of that tag.
--
-- THIS IS THE DOOR ANIMATION AGAIN, ALMOST: a one-shot on a map prop, loaded
-- by the same `MapPropOneShotAnimationManager_LoadPropAnimations` against a
-- four-model list of its own.  These used to be the named no-op "prop
-- animations"; they now play the PC's `pc_moni_on` / `pc_moni_off` flipbook
-- (bm_anime 41/42, HGSS 102/103) on a Gen4PropOneShot slot under the tag --
-- see src/script/Gen4PcAnimation.lua, which also lowers HGSS's unnamed
-- ScrCmd_500/501/502 (the same three commands in its PC script).
--
-- THE THIRD STAGE IS WHERE THEY PART, and this comment used to get it wrong.
-- It read "and has no Gen 4 SE bank", which was the same stale claim the door
-- rows carried: `audio.lua` has 2,030 effects and the doors are audible now
-- (see `src/world/Gen4Doors.lua`).  It makes no difference HERE, and the
-- reason is worth stating rather than deleting: the PC plays
-- `MapPropOneShotAnimationManager_PlayAnimation`, with no sound argument at
-- all, where a door plays `..._PlayAnimationWithSoundEffect`.  There is no PC
-- sound to be missing.  The beep the script plays either side of these is a
-- separate `playse` and is already lowered.
require("src.script.Gen4PcAnimation").install(L)

-- `savetvsegmentpokemonstoragebulletin` -- files a TV segment about the
-- player's party after a visit to the storage system.  Same answer as
-- `savetvsegmenthiddenitem` and now the same ROW: there is no TV broadcast
-- system in this engine, so the segment is recorded nowhere and nothing would
-- read it if it were.  One statement of that, not two.
L.savetvsegmentpokemonstoragebulletin = function(_, s)
  emit(s, { "g4_save_tv_segment", "pokemon_storage_bulletin" })
end

-- `checkismiscsaveinit`'s neighbour in spirit: `checkishalloffamecorrupted
-- <destVar>` answers whether the Hall of Fame block failed its checksum.
L.checkishalloffamecorrupted = function(ins, s)
  emit(s, { "g4_hall_of_fame_corrupted", ins.args[1] })
end

-- `openpchalloffamescreen` -- the post-game record browser.
L.openpchalloffamescreen = function(_, s) emit(s, { "g4_open_hall_of_fame" }) end
L.buffermapname = function(ins, s)
  emit(s, { "g4_buffer_map_name", ins.args[1], ins.args[2] })
end
-- `bufferspeciesnamefromvar <slot> <var> <?> <?>`: the species is the SECOND
-- operand and the last two select a form/gender the port does not draw into a
-- name, so only the first two are read.
L.bufferspeciesnamefromvar = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "species", ins.args[2] })
end
-- THE TRAINER CARD'S APPEARANCE, which is what the cartridge derives a
-- trainer's CLASS from (`Appearance_CalculateFromTrainerInfo`).  This port has
-- no appearance system -- see `loadtrainerappearances` above, which is already
-- a noop for the same reason -- so the calculation writes the zero its reader
-- then falls back on, and the setter has nothing to set.
L.calculatetrainerinfoappearance = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "trainer appearance variants" })
end
L.settrainerinfoappearance = function(_, s)
  emit(s, { "g4_noop", "trainer appearance variants" })
end
-- SWARMS: the daily roaming-species table, which needs a daily-reset system
-- this port does not run for Gen 4.  `getswarmmapandspecies` writes TWO vars
-- and both must be written, or the comparison behind either reads the last
-- command's answer.
-- DAILY SWARMS -- see src/world/Gen4Swarms.lua.
L.enableswarms = function(_, s) emit(s, { "g4_enable_swarms" }) end
-- THE TROPHY GARDEN -- see src/world/Gen4DailySlots.lua.
L.addtrophygardenmon = function(_, s) emit(s, { "g4_add_trophy_garden_mon" }) end
L.gettrophygardenslot1species = function(ins, s)
  emit(s, { "g4_trophy_garden_slot1", ins.args[1] })
end
L.getswarmmapandspecies = function(ins, s)
  emit(s, { "g4_swarm_map_species", ins.args[1], ins.args[2] })
end
-- ...AND THE ROAMERS ARE NOT SWARMS, though they sit next to them in the
-- opcode table and in `special_encounter.h`.
--
-- `activateroamingpokemon <slot>` -- one BYTE, and it is the command that
-- RELEASES one. Eight sites over three maps: ETERNA CITY'S SOUTH HOUSE (slots
-- 3, 4, 5 -- Moltres, Zapdos, Articuno, twice each), FULLMOON ISLAND (slot 1,
-- Cresselia) and VERITY CAVERN (slot 0, MESPRIT -- which is main-path, the
-- moment you look into Lake Verity's water).
--
-- Unlowered, the release did nothing and every rule behind it had nothing to
-- act on: no roamer, no movement, no encounter, nothing on the Marking Map.
-- Slot 2 is DARKRAI and no script activates it -- that is the Member's Card.
--
-- The rules are Platinum's own and they are NOT Gen 2's or Gen 3's with
-- different numbers; src/world/Gen4Roamers.lua has the comparison table and
-- the two things I got wrong reading it from memory.
L.activateroamingpokemon = function(ins, s)
  emit(s, { "g4_release_roamer", ins.args[1] })
end


-- ---------------------------------------------------------------------------
-- CHAPTER FOUR -- Eterna to Veilstone (271 roots, 835 blocks)
-- ---------------------------------------------------------------------------

-- THE CYCLING ROAD, which is the only thing in this chapter that could stop a
-- player leaving Eterna.  See `g4_check_on_bike` for the gate's own script.
L.checkplayeronbike = function(ins, s)
  emit(s, { "g4_check_on_bike", ins.args[1] })
end
L.forcebicycling = function(ins, s) emit(s, { "g4_force_bike", ins.args[1] }) end
-- ScrCmd_SetCyclingBGM (pokeplatinum scrcmd.c): the gate plays SEQ_BICYCLE
L.setcyclingbgm = function(_, s)
  emit(s, { "g4_cycling_bgm" })
end
L.getpreviousmapid = function(ins, s)
  emit(s, { "g4_previous_map", ins.args[1] })
end

-- PARTY QUERIES, AND THE DESTINATION IS THE FIRST OPERAND ON THREE OF THEM --
-- the opposite of the way they read aloud.  `getpartymonfriendship` is 143
-- sites across the cartridge, the third commonest unlowered command there was.
L.getpartymonfriendship = function(ins, s)
  emit(s, { "g4_mon_friendship", ins.args[1], ins.args[2] })
end
L.getpartymontype = function(ins, s)
  emit(s, { "g4_mon_types", ins.args[1], ins.args[2], ins.args[3] })
end
L.checkpartymonhasmove = function(ins, s)
  emit(s, { "g4_mon_has_move", ins.args[1], ins.args[2], ins.args[3] })
end
L.getfirstnonegginparty = function(ins, s)
  emit(s, { "g4_first_non_egg", ins.args[1] })
end
-- ...and this one puts the destination SECOND, which is why they are lowered
-- one at a time against `scrcmd_party.c` rather than by pattern.
L.checkpartyhasspecies2 = function(ins, s)
  emit(s, { "g4_party_has_species2", ins.args[1], ins.args[2] })
end

L.startwildbattle = function(ins, s)
  emit(s, { "g4_start_wild_battle", ins.args[1], ins.args[2] })
end
L.getnationaldexseencount = function(ins, s)
  emit(s, { "g4_national_dex_seen", ins.args[1] })
end
L.getselectedpartyslot = function(ins, s)
  emit(s, { "g4_selected_party_slot", ins.args[1] })
end

-- `bufferitemnamewitharticle` -- bank 393, the item names with their articles
-- already attached, exactly like the species bank 413 above.
L.bufferitemnamewitharticle = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:393", ins.args[2] })
end

-- EVERY SINNOH GYM PUZZLE IS A RUNTIME OVERLAY, NOT MAP COLLISION.
--
-- Measured on three gyms now, not assumed from one.  Dumping each gym's own
-- permission grid gives behaviour NONE everywhere plus its warps and NOT ONE
-- blocked or dynamic-collision cell:
--
--     Eterna    header 67  matrix 220  chunk 294   775 open, 1 warp
--     Hearthome header 88  matrix 222  chunk 230   (entrance + trainer rooms)
--     Veilstone header 133 matrix 115  chunk 235
--     2,504 open cells across the three, 3 warp entrances, 1 warp panel
--
-- Gardenia's rotating flower clock, Fantina's quiz doors and Maylene's
-- punching bags all live in `PersistedMapFeatures` and the gym_features
-- overlay, which this port does not have.  So the puzzles are ABSENT, not
-- impassable: every one of these gyms can be crossed by walking at the leader.
-- That is a fidelity gap on the tracker and it is NOT a stall, and only the
-- measurement tells the two apart.
L.initpersistedmapfeaturesforhearthomegym = function(_, s)
  emit(s, { "g4_map_feature_init", "hearthome" })
end
L.initpersistedmapfeaturesforveilstonegym = function(_, s)
  emit(s, { "g4_map_feature_init", "veilstone" })
end

-- ---------------------------------------------------------------------------
-- SIDE SYSTEMS THIS PORT DOES NOT HAVE
-- ---------------------------------------------------------------------------
--
-- Grouped by the feature they belong to rather than by opcode, because that is
-- how they will be built: each block below is one absent system, and every
-- var-writer in them still writes, because an unlowered one leaves the
-- comparison register holding the previous command's answer.

-- THE UNDERGROUND'S GOODS PC -- A THIRD INVENTORY, and `g4_no_feature` was
-- giving it the WRONG ANSWER rather than no answer.
--
-- `g4_no_feature` writes 0, and for `checkhasroomforgoodsinpc` 0 means "no
-- room": sixteen of its seventeen uses were telling the player their goods PC
-- was full on a save where it holds nothing.  A fresh Underground has 200 free
-- slots, so the truthful answer is 1 -- and that is the difference between an
-- absent feature and a lie about a present one.
--
-- Same shape as the traps and the spheres pass 176 built, which is why it
-- extends `Gen4Underground` rather than starting a module:
-- `Underground_TryAddGoodPC` walks a 200-slot array for `UG_GOOD_NONE` and
-- answers whether it fitted; `Underground_IsRoomForGoodsInPC` returns TRUE the
-- moment it finds one free slot and ignores its own second operand, which pret
-- names `unused`.
--
-- Both are `(var, var, destVarPointer)`, and both middle operands are read and
-- dropped by the cartridge -- so they are carried to the handler anyway, for
-- the reason `givetrap`'s is: one row shape for the whole family.
L.checkhasroomforgoodsinpc = function(ins, s)
  emit(s, { "g4_underground_room", "goodsPC",
            ins.args[1], ins.args[2], ins.args[3] })
end
L.sendgoodtopc = function(ins, s)
  emit(s, { "g4_underground_give", "goodPC",
            ins.args[1], ins.args[2], ins.args[3] })
end
L.getundergroundfossilsunearthed = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the Underground" })
end
L.getundergrounditemsgivenaway = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the Underground" })
end
L.getundergroundtrapsset = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the Underground" })
end
L.getundergroundtalkcounter = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the Underground" })
end
-- The names ARE in the cache even though the system is not: bank 626 plain,
-- 627 with articles (checked, because the line-number rule puts 627 on the
-- WITH_ARTICLES row and it was worth confirming which way round they sit).
L.bufferundergroundgoodsname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:626", ins.args[2] })
end
L.bufferundergroundgoodsnamewitharticle = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:627", ins.args[2] })
end
-- ...AND SO ARE THE TRAPS AND THE SPHERES.  `StringTemplate_SetUndergroundTrapName`
-- reads TEXT_BANK_UNDERGROUND_TRAPS and `...ItemName` reads
-- TEXT_BANK_UNDERGROUND_ITEMS, which the line-number rule puts at 630 and 628.
--
-- Three things agree on those two numbers, which is why they are not a guess:
-- 626 and 627 above sit either side of them and were already confirmed; bank
-- 634 is the Underground menu's own labels (#198) and lands on
-- UNDERGROUND_QUESTIONS; and the CONTENT agrees item for item -- bank 630
-- entry 1 is "Move Trap UP" and `generated/traps.txt` line 2 is TRAP_MOVE_UP,
-- so **the trap id is its own bank index**, and the same holds for the five
-- sphere types in 628.  The entries carry {COLOR n} markup, which is the
-- reason `bufferKind` now runs every branch through `gen4Markup`.
L.bufferundergroundtrapname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:630", ins.args[2] })
end
L.bufferundergrounditemname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:628", ins.args[2] })
end

-- THE TWO THAT WRITE REAL STATE.  `GiveTrap` and `GiveSphere` both end in a
-- destination var holding whether the item fitted, and the `gotoif` after them
-- tests it -- so unlowered they did not merely fail to add a trap, they branched
-- on whatever the previous comparison had left behind.
--
-- One row for both, because they are one operation on two inventories: the
-- cartridge's own `TryAddTrap`/`TryAddSphere` differ only in which 40-slot
-- array they search and whether a second operand is carried.  `givetrap`'s
-- middle operand is read and never used (`u16 unused`), which is why it is
-- passed anyway -- the handler needs the same shape from both.
L.givetrap = function(ins, s)
  emit(s, { "g4_underground_give", "trap",
            ins.args[1], ins.args[2], ins.args[3] })
end
L.givesphere = function(ins, s)
  emit(s, { "g4_underground_give", "sphere",
            ins.args[1], ins.args[2], ins.args[3] })
end

-- THE SEAL CASE. Seal counts live in save.gen4Seals (src/import/Gen4Seals.lua);
-- no capsules are modelled, so a seal on a capsule never exists and the case
-- count is the whole count.  `OpenSealCapsuleEditor` is a whole screen
-- (`CapsuleMenu_StartFieldTask`) and stays `pending`.
L.countuniquesealsinsealcase = function(ins, s)
  emit(s, { "g4_count_unique_seals", ins.args[1] })
end
-- ...and the seals themselves (src/import/Gen4Seals.lua).
L.findpartyslotwithspecies = function(ins, s)
  emit(s, { "g4_party_slot_with_species", ins.args[1], ins.args[2] })
end
L.getpartymonform = function(ins, s) emit(s, { "g4_party_mon_form", ins.args[1], ins.args[2] }) end
-- THE ROUTE 224 TABLET and its two sound dips (field-player volume and a
-- BGM fade-in, which join `fadeoutbgm` as declared fades).
L.openshaymintabletnamingscreen = function(ins, s) emit(s, { "g4_tablet_naming", ins.args[1] }) end
L.buffertabletname = function(ins, s) emit(s, { "g4_buffer_tablet_name", ins.args[1] }) end
L.setplayervolume = function(ins, s) emit(s, { "g4_set_player_volume", ins.args[1] }) end
L.fadeinbgm = function(ins, s) emit(s, { "g4_fade_in_bgm", ins.args[1] }) end
-- `135 <syncNo>` is CommTiming_StartSync, which resumes at once when fewer than
-- two players are connected -- always, here. A no-op is the cartridge's own
-- single-player answer, not a gap.
L["135"] = function(_, s) end
L.giveortakeseal = function(ins, s) emit(s, { "g4_give_or_take_seal", ins.args[1], ins.args[2] }) end
L.countsealoccurence = function(ins, s) emit(s, { "g4_count_seal", ins.args[1], ins.args[2] }) end
L.bufferballsealname = function(ins, s) emit(s, { "g4_buffer_seal_name", ins.args[1], ins.args[2] }) end
L.bufferballsealnameplural = function(ins, s)
  emit(s, { "g4_buffer_seal_name", ins.args[1], ins.args[2], true })
end
L.opensealcapsuleeditor = function(_, s)
  emit(s, { "g4_open_seal_capsule_editor" })
end

-- THE MAILBOX.  `Mailbox_CountMail(mailbox, MAIL_CONTEXT_MAILBOX)` counts the
-- valid mail in the PC's mailbox, and a Gen 4 save in this port has no mailbox
-- -- the Gen 3 player PC has the menu for one, the Gen 4 storage does not.
-- Zero, written to the var, which is also what a mailbox nobody has posted to
-- would answer.
L.countmailinmailbox = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the mailbox" })
end

-- CONTESTS, which is also all that is left in chapters two and three.
-- AddContestBackdrop <id> / CheckBackdrop <id, dest>: the Fashion Case's
-- backdrops, kept as a set in save.gen4Backdrops
L.addcontestbackdrop = function(ins, s) emit(s, { "g4_add_backdrop", ins.args[1] }) end
-- The backdrop NAMES are a bank the same way the accessory names above are:
-- `StringTemplate_SetContestBackdropName` reads
-- TEXT_BANK_CONTEST_BACKDROP_NAMES, line 389, so bank 388.  Two uses, and both
-- of them print a line that would otherwise come up with the token in it --
-- which is worth lowering even while `addcontestbackdrop` is a no-op, because a
-- sentence with a hole in it reads as a bug and a backdrop nobody can wear
-- does not.
L.buffercontestbackdropname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:388", ins.args[2] })
end
-- `buffercontestantmonname` is deliberately LEFT UNLOWERED: a contestant is a
-- live entrant, not a table row, so there is no bank to read and filling the
-- slot with a blank would hide an absent system instead of reporting it.
L.contestphotohasdata = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "contest photos" })
end
-- Jubilife TV's dress-up photo frames (M0015): DressUpPhotoHasData <slot,
-- dest> is ImageClipsSlotHasData, and nothing in this port saves a dress-up
-- photo (Gen4ContestDressUp keeps no image clip), so the answer is no and the
-- frame says it is empty; ShowDressUpPhoto / 0x0A8 <slot, dest> report 1, the
-- cartridge's "no data" (sub_02041DC8 returned NULL)
L.dressupphotohasdata = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "dress-up photos" })
end
L.showdressupphoto = function(ins, s) emit(s, { "g4_set_var", ins.args[2], 1 }) end
L["0a8"] = L["0a8"] or function(ins, s) emit(s, { "g4_set_var", ins.args[2], 1 }) end
L.checkhasemptypoffincaseslot = function(ins, s)
  emit(s, { "g4_poffin_case_has_room", ins.args[1] })
end
-- THE POFFIN HOUSE (src/pokemon/Gen4Poffin.lua, src/ui/Gen4PoffinCooking.lua)
L.getemptypoffincaseslotcount = function(ins, s) emit(s, { "g4_poffin_case_empty_slots", ins.args[1] }) end
L.checkcancookpoffin = function(ins, s) emit(s, { "g4_can_cook_poffin", ins.args[1] }) end
L.openpoffincooking = function(ins, s) emit(s, { "g4_open_poffin_cooking", ins.args[1] }) end
-- `startbattleserver / startbattleclient <mode> 0 0 <dest>` (the Wireless
-- Club, COMM_CLUB_RET_*) and `endcommunication`: there is no DS link here.
-- Mode 6 is the Poffin House's group cooking, which the port gathers locally
-- (Commands.g4_link_club); every other mode answers COMM_CLUB_RET_ERROR, the
-- path each script already has for a link that could not start.
L.startbattleserver = function(ins, s) emit(s, { "g4_link_club", ins.args[1], ins.args[4], 1 }) end
L.startbattleclient = function(ins, s) emit(s, { "g4_link_club", ins.args[1], ins.args[4], 0 }) end
L.endcommunication = function(_, s) emit(s, { "g4_end_communication" }) end
L.givepoffin = function(ins, s)
  local a = ins.args or {}
  emit(s, { "g4_give_poffin", a[1], a[2], a[3], a[4], a[5], a[6], a[7] })
end

-- ACCESSORIES (the contest dress-up items).
L.addaccessory = function(ins, s) emit(s, { "g4_add_accessory", ins.args[1], ins.args[2] }) end
L.canfitaccessory = function(ins, s)
  emit(s, { "g4_can_fit_accessory", ins.args[1], ins.args[2], ins.args[3] })
end
L.bufferaccessoryname = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:386", ins.args[2] })
end
L.bufferaccessorynamewitharticle = function(ins, s)
  emit(s, { "g4_buffer", ins.args[1], "bank:387", ins.args[2] })
end
-- ...and HeartGold / SoulSilver's own three (message_format.c): an
-- Accessory's name is msg_0216 (BufferFashionName), with its article msg_0217
-- (BufferFashionNameIndef), a backdrop's msg_0218 (BufferBackgroundName).
-- std_receive_accessory / std_receive_background print them -- the Goldenrod
-- Underground's lottery said "You win!" over an empty name before.
L.bufferfashionname = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "bank:216", ins.args[2] }) end
L.bufferfashionnameindef = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "bank:217", ins.args[2] }) end
L.bufferbackgroundname = function(ins, s) emit(s, { "g4_buffer", ins.args[1], "bank:218", ins.args[2] }) end

-- THE MOVE TUTOR at Grandma Wilma's house on Route 210.
L.openmovetutormenu = function(ins, s)
  emit(s, { "g4_open_move_tutor_menu", ins.args[1], ins.args[2] })
end
-- ...and the SHARD tutors' party pick (src/import/Gen4MoveTutor.lua).
L.selectmovetutorpokemon = function(_, s)
  emit(s, { "g4_select_tutor_mon" })
end
L.checklearnedtutormove = function(ins, s)
  emit(s, { "g4_learned_move", ins.args[1] })
end
-- THE MOVE REMINDER (Pastoria) and THE MOVE DELETER (Canalave) --
-- scrcmd_party_mon_moves.c; the commands sit with the teach screen in
-- Gen4Commands.
L.checkhaslearnableremindermoves = function(ins, s)
  emit(s, { "g4_has_reminder_moves", ins.args[1], ins.args[2] })
end
L.openmoveremindermenu = function(ins, s)
  emit(s, { "g4_open_move_reminder_menu", ins.args[1] })
end
L.checklearnedremindermove = function(ins, s)
  emit(s, { "g4_learned_move", ins.args[1] })
end
L.selectpartymonmove = function(ins, s)
  emit(s, { "g4_select_party_mon_move", ins.args[1] })
end
L.getselectedpartymonmove = function(ins, s)
  emit(s, { "g4_selected_party_mon_move", ins.args[1] })
end
L.clearpartymonmoveslot = function(ins, s)
  emit(s, { "g4_clear_move_slot", ins.args[1], ins.args[2] })
end
L.bufferpartymovename = function(ins, s)
  emit(s, { "g4_buffer_party_move", ins.args[1], ins.args[2], ins.args[3] })
end

-- AMITY SQUARE's berry-and-accessory man.
-- `VAR_AMITY_SQUARE_STEP_COUNT`, counted on every step (capped at 10,000)
-- and read by the man who hands out berries and accessories. Both commands
-- were stubs, so his gifts never came.
L.clearamitysquarestepcount = function(_, s)
  emit(s, { "g4_clear_amity_steps" })
end
L.getamitysquarestepcount = function(ins, s)
  emit(s, { "g4_get_amity_steps", ins.args[1] })
end
L.calcamitysquarefoundaccessory = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "Amity Square accessories" })
end
L.calcamitysquareberryandaccessorymanoptionid = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "Amity Square accessories" })
end
L.checkamitysquaremangiftisaccessory = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "Amity Square accessories" })
end
L.getamitysquareberryoraccessoryidfromman = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "Amity Square accessories" })
end

-- THE POKEMON NEWS PRESS at Solaceon.  One block in band 1083, reached four
-- ways: pick a species the player has SEEN and that has a Sinnoh dex number,
-- store it in VAR_POKEMON_NEWS_PRESS_REQUESTED_POKEMON (0x40E5, which the
-- script names itself with `setvarfromvar`), and set a deadline in days.
L.getrandomseenspecies = function(ins, s)
  emit(s, { "g4_news_press_species", ins.args[1] })
end
L.setnewspressdeadline = function(ins, s)
  emit(s, { "g4_news_press_deadline", "set", ins.args[1] })
end
L.getnewspressdeadline = function(ins, s)
  emit(s, { "g4_news_press_deadline", "get", ins.args[1] })
end

-- ODDS AND ENDS, each read on its own.
-- `ScrCmd_ChangeDeoxysForm`: the form is a var; every Deoxys in the party
-- takes it -- the Veilstone meteorites.
L.changedeoxysform = function(ins, s) emit(s, { "g4_deoxys_form", ins.args[1] }) end
L.addtogamerecord = function(ins, s)
  emit(s, { "g4_add_game_record", ins.args[1], ins.args[2], false })
end
L.addtogamerecordbigvalue = function(ins, s)
  emit(s, { "g4_add_game_record", ins.args[1], ins.args[2], true })
end
-- SMALL FIELD QUERIES, ribbons, fossils, ratings and the Regi ruins.
L.buffercustommessageword = function(ins, s) emit(s, { "g4_buffer_message_word", ins.args[1], ins.args[2] }) end
L.bufferribbonname = function(ins, s) emit(s, { "g4_buffer_ribbon_name", ins.args[1], ins.args[2] }) end
L.getfossilcount = function(ins, s) emit(s, { "g4_fossil_count", ins.args[1] }) end
L.getspeciesfromfossil = function(ins, s) emit(s, { "g4_species_from_fossil", ins.args[1], ins.args[2] }) end
L.findfossilatthreshold = function(ins, s)
  emit(s, { "g4_fossil_at_threshold", ins.args[1], ins.args[2], ins.args[3] })
end
L.getpartyrotomcountandfirst = function(ins, s)
  emit(s, { "g4_party_rotom_forms", ins.args[1], ins.args[2] })
end
L.loadpokedexrating = function(ins, s) emit(s, { "g4_dex_rating", ins.args[1], ins.args[2] }) end
L.gethour = function(ins, s) emit(s, { "g4_get_hour", ins.args[1] }) end
L.countpartyeggs = function(ins, s) emit(s, { "g4_count_party_eggs", ins.args[1] }) end
L.tryrevertpartypokemonforms = function(ins, s) emit(s, { "g4_try_revert_party_forms", ins.args[1] }) end
L.findpartyslotwithnature = function(ins, s)
  emit(s, { "g4_party_slot_with_nature", ins.args[1], ins.args[2] })
end
-- `messageunown` prints in FONT_UNOWN; this port has the line, not the font.
L.messageunown = L.message
L.activateregiruinsdot = function(ins, s)
  emit(s, { "g4_regi_dot", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end

-- THE SUPER CONTEST (scrcmd_contests.c) -- src/pokemon/Gen4Contest.lua.
L.openpartymenuforcontest = function(ins, s)
  emit(s, { "g4_contest_party_menu", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.getcontestpartymenuresult = function(ins, s) emit(s, { "g4_contest_party_result", ins.args[1], ins.args[2] }) end
L.newcontest = function(ins, s)
  emit(s, { "g4_new_contest", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.runcontestapplication = function(_, s) emit(s, { "g4_run_contest" }) end
L.endcontest = function(_, s) emit(s, { "g4_end_contest" }) end
L.getcontestinfo = function(ins, s)
  emit(s, { "g4_contest_info", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.bufferjudgename = function(ins, s) emit(s, { "g4_contest_buffer", "judge", ins.args[1], ins.args[2] }) end
L.buffercontestanttrainername = function(ins, s) emit(s, { "g4_contest_buffer", "trainer", ins.args[1], ins.args[2] }) end
L.buffercontestantmonname = function(ins, s) emit(s, { "g4_contest_buffer", "mon", ins.args[1], ins.args[2] }) end
L.buffercontestregistrationentrynumber = function(ins, s)
  emit(s, { "g4_contest_buffer", "entry", ins.args[1], ins.args[2] })
end
L.buffercontestrank = function(ins, s) emit(s, { "g4_contest_buffer", "rank", ins.args[1] }) end
L.buffercontesttype = function(ins, s) emit(s, { "g4_contest_buffer", "type", ins.args[1] }) end
L.bufferwinningcontestanttrainername = function(ins, s) emit(s, { "g4_contest_buffer", "winTrainer", ins.args[1] }) end
L.bufferwinningcontestantmonname = function(ins, s) emit(s, { "g4_contest_buffer", "winMon", ins.args[1] }) end
L.setribbonname = function(ins, s) emit(s, { "g4_contest_buffer", "ribbon", ins.args[1] }) end
L.settrue = function(ins, s) emit(s, { "g4_contest_query", "true", ins.args[1] }) end
L.getplayercontestplacement = function(ins, s) emit(s, { "g4_contest_query", "placement", ins.args[1] }) end
L.getwinningcontestantentrynum = function(ins, s) emit(s, { "g4_contest_query", "winner", ins.args[1] }) end
L.getcontestregistrationentrynum = function(ins, s) emit(s, { "g4_contest_query", "entry", ins.args[1] }) end
L.getcontestantobjeventgfx = function(ins, s) emit(s, { "g4_contest_query", "gfx", ins.args[1], ins.args[2] }) end
L.getcontestantmoncontestfame = function(ins, s) emit(s, { "g4_contest_query", "fame", ins.args[1], ins.args[2] }) end
L.getcontestmode = function(ins, s) emit(s, { "g4_contest_query", "mode", ins.args[1] }) end
L.checkplayermonhasribbon = function(ins, s) emit(s, { "g4_contest_query", "ribbon", ins.args[1] }) end
L.getfirsttimevictoryaccessory = function(ins, s) emit(s, { "g4_contest_query", "firstWin", ins.args[1] }) end
L.getshouldskipawardceremony = function(ins, s) emit(s, { "g4_contest_query", "skipCeremony", ins.args[1] }) end
-- The link half resumes at once without a link (Contest_IsSyncState answers
-- TRUE when the contest is not a link contest), and the text-speed locks, the
-- HBlank toggles, the network icon and the comm teardown (2B0, 2BB) have
-- nothing to act on here: these lower to nothing, which is the cartridge's own
-- single-player behaviour.
L.startcontestcommsync = function(_, s) end
L.waitforcommsyncstate = function(_, s) end
L.lockautoscrollforlinkcontests = function(_, s) end
L.locktextspeed = function(_, s) end
L.starthblank = function(_, s) end
L.stophblank = function(_, s) end
L.destroynetworkicon = function(_, s) end
L["2b0"] = function(_, s) end
L["2bb"] = function(_, s) end
-- The camera flashes on the stage and the change into contest attire are
-- presentation this port does not draw: declared, so the census keeps them.
L.startcontestcameraflashtask = function(_, s) emit(s, { "g4_noop", "contest camera flashes" }) end
L.waitforcontestcameraflashtask = function(_, s) emit(s, { "g4_noop", "contest camera flashes" }) end
L.changeintocontestattire = function(_, s) emit(s, { "g4_noop", "contest attire" }) end
L.hidepoketch = function(_, s) emit(s, { "g4_poketch_hidden", true }) end
L.showpoketch = function(_, s) emit(s, { "g4_poketch_hidden", false }) end

-- THE VEILSTONE GAME CORNER (scrcmd_coins.c) -- Gen4GameCorner.
L.showcoins = function(ins, s) emit(s, { "g4_coin_window", "show", ins.args[1], ins.args[2] }) end
L.hidecoins = function(_, s) emit(s, { "g4_coin_window", "hide" }) end
L.updatecoindisplay = function(_, s) emit(s, { "g4_coin_window", "update" }) end
L.getcoinsamount = function(ins, s) emit(s, { "g4_get_coins", ins.args[1] }) end
L.addcoins = function(ins, s) emit(s, { "g4_add_coins", ins.args[1] }) end
L.subtractcoinsfromvalue = function(ins, s) emit(s, { "g4_subtract_coins", ins.args[1] }) end
L.subtractcoinsfromvar = L.subtractcoinsfromvalue
L.hascoinsfromvalue = function(ins, s) emit(s, { "g4_has_coins", ins.args[1], ins.args[2] }) end
L.hascoinsfromvar = L.hascoinsfromvalue
L.checkcanaddcoins = function(ins, s) emit(s, { "g4_can_add_coins", ins.args[1], ins.args[2] }) end
L.getgamecornerprizedata = function(ins, s)
  emit(s, { "g4_prize_data", ins.args[1], ins.args[2], ins.args[3] })
end
L.checkbonusroundstreak = function(ins, s) emit(s, { "g4_bonus_streak", ins.args[1] }) end
-- `267 <machine>` is the slot machine (overlay 101), not built: a named gap.
L["267"] = function(_, s) emit(s, { "g4_noop", "the slot machine" }) end
L.showlistmenuremembercursor = function(ins, s)
  emit(s, { "g4_menu_show_remember", ins.args[1], ins.args[2] })
end
L.buffervarpaddingdigits = function(ins, s)
  emit(s, { "g4_buffer_padded_var", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.buffertypename = function(ins, s) emit(s, { "g4_buffer_type_name", ins.args[1], ins.args[2] }) end
L.calchiddenpowertype = function(ins, s)
  emit(s, { "g4_hidden_power_type", ins.args[1], ins.args[2] })
end

-- THE SOLACEON DAY CARE (scrcmd_daycare.c) -- src/pokemon/Gen4DayCare.lua.
L.bufferdaycaremonnicknames = function(_, s) emit(s, { "g4_daycare_names" }) end
L.getdaycarestate = function(ins, s) emit(s, { "g4_daycare_state", ins.args[1] }) end
L.resetdaycarepersonalityandstepcounter = function(_, s) emit(s, { "g4_daycare_reset_egg" }) end
L.giveeggfromdaycare = function(_, s) emit(s, { "g4_daycare_give_egg" }) end
L.movemontopartyfromdaycareslot = function(ins, s)
  emit(s, { "g4_daycare_withdraw", ins.args[1], ins.args[2] })
end
L.bufferdaycarepricebyslot = function(ins, s)
  emit(s, { "g4_daycare_price", ins.args[1], ins.args[2] })
end
L.bufferdaycaregainedlevelsbyslot = function(ins, s)
  emit(s, { "g4_daycare_gained", ins.args[1], ins.args[2] })
end
L.bufferpartymonnicknamereturnspecies = function(ins, s)
  emit(s, { "g4_buffer_nickname_species", ins.args[2], ins.args[3] })
end
L.storepartymonintodaycare = function(ins, s) emit(s, { "g4_daycare_store", ins.args[1] }) end
L.bufferdaycarenicknamelevelgender = function(ins, s)
  emit(s, { "g4_daycare_name_level_gender", ins.args[1], ins.args[2], ins.args[3], ins.args[4] })
end
L.getdaycarecompatibilitylevel = function(ins, s)
  emit(s, { "g4_daycare_compatibility", ins.args[1] })
end
L.checkmoney2 = function(ins, s) emit(s, { "g4_check_money_var", ins.args[1], ins.args[2] }) end
L.openpartymenufordaycare = function(_, s) emit(s, { "g4_daycare_party_menu" }) end
L.getdaycarepartymenuresult = function(ins, s)
  emit(s, { "g4_daycare_party_result", ins.args[1], ins.args[2] })
end
L.setmonsummary = function(ins, s) emit(s, { "g4_set_mon_summary", ins.args[1] }) end
L.getmonpartyslot = function(ins, s) emit(s, { "g4_get_mon_party_slot", ins.args[1] }) end
L.tryrevertpokemonform = function(ins, s)
  emit(s, { "g4_try_revert_form", ins.args[1], ins.args[2] })
end
L.checkpoketchenabled = function(ins, s) emit(s, { "g4_poketch_enabled", ins.args[1] }) end
L.checkpartyhasbadegg = function(ins, s) emit(s, { "g4_party_has_bad_egg", ins.args[1] }) end
L.increasepartymonfriendship = function(ins, s)
  emit(s, { "g4_increase_friendship", ins.args[1], ins.args[2] })
end
L.checkdaycarehasegg = function(ins, s)
  emit(s, { "g4_daycare_has_egg", ins.args[1] })
end
L.clearspiritombcounter = function(_, s)
  emit(s, { "g4_noop", "the Spiritomb counter (it needs the Underground)" })
end
L.getspiritombcounter = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[1], "the Spiritomb counter" })
end
-- FOUR MORE UNNAMED OPCODES, read one at a time as before.  `0A8` and `27C`
-- belong to the contest photo path (`0A8` writes a var, so it must); `338` and
-- `339` walk the map-object list in Amity Square and write nothing.
L["0a8"] = function(ins, s)
  emit(s, { "g4_no_feature", ins.args[2], "contest photos (scrcmd 0A8)" })
end
L["338"] = function(_, s) emit(s, { "g4_noop", "an object query (scrcmd 338)" }) end
L["339"] = function(_, s) emit(s, { "g4_noop", "an object query (scrcmd 339)" }) end


-- ---------------------------------------------------------------------------
-- CHAPTERS FIVE AND SIX -- Veilstone to Pastoria; Lake Valor to Canalave
-- ---------------------------------------------------------------------------

L.getoverworldweather = function(ins, s)
  emit(s, { "g4_overworld_weather", ins.args[1] })
end
L.getpartymonmove = function(ins, s)
  emit(s, { "g4_mon_move", ins.args[1], ins.args[2], ins.args[3] })
end
L.getpartymonmovecount = function(ins, s)
  emit(s, { "g4_mon_move_count", ins.args[1], ins.args[2] })
end
L.findpartyslotwithmove = function(ins, s)
  emit(s, { "g4_find_slot_with_move", ins.args[1], ins.args[2] })
end
L.openpokemonstorage = function(ins, s)
  emit(s, { "g4_storage", ins.args[1] })
end
L.slatherhoneytree=function(_,s) emit(s,{'g4_honey_slather'}) end
L.gethoneytreestatus=function(ins,s) emit(s,{'g4_honey_status',ins.args[1]}) end
L.starthoneytreebattle=function(_,s) emit(s,{'g4_honey_battle'}) end
L.stophoneytreeshaking=function(_,s) emit(s,{'g4_honey_stop'}) end
L.getpcboxesfreeslotcount = function(ins, s)
  emit(s, { "g4_pc_free_slots", ins.args[1] })
end
-- HEARTGOLD / SOULSILVER's spelling of the same count (ScrCmd_CountPCEmptySpace,
-- the Bug-Catching Contest's registration asks it)
L.countpcemptyspace = L.getpcboxesfreeslotcount
-- PAL PARK'S CATCHING SHOW, both families (src/script/Gen4PalParkCommands.lua)
local function palPark() require("src.script.Gen4PalParkCommands") end
L.setclearincatchingshowflag = function(ins, s) palPark(); emit(s, { "g4_catching_show", ins.args[1], "platinum" }) end
L.palparkaction = function(ins, s) palPark(); emit(s, { "g4_catching_show", ins.args[1], "hgss" }) end
L.checkhasenoughmonforcatchingshow = function(ins, s) palPark(); emit(s, { "g4_catching_show_ready", ins.args[1] }) end
L.scrcmd_509 = L.checkhasenoughmonforcatchingshow
L.movecatchingshowmonstopcboxes = function(_, s) palPark(); emit(s, { "g4_catching_show_box" }) end
L.scrcmd_510 = L.movecatchingshowmonstopcboxes
L.calccatchingshowpoints = function(ins, s) palPark(); emit(s, { "g4_catching_show_points", ins.args[1], ins.args[2] }) end
L.palparkscoreget = L.calccatchingshowpoints
-- HEARTGOLD / SOULSILVER scrcmd 780 `CasinoGame <machine, city>`: a Game
-- Corner machine is Voltorb Flip (src/ui/HgssVoltorbFlip.lua); the machine
-- and city only fed a luck value the app ignores
L.casinogame = function(ins, s) emit(s, { "g4_casino_game", ins.args[1], ins.args[2] }) end
-- HEARTGOLD / SOULSILVER'S BUG-CATCHING CONTEST (src/world/HgssBugContest.lua),
-- scrcmds 784..790; 784 only loads the contest's overlay
L.scriptoverlaycmd = function() end
L.bugcontestaction = function(ins, s) emit(s, { "g4_bug_contest_action", ins.args[1], ins.args[2] }) end
L.bufferbugcontestwinner = function(ins, s) emit(s, { "g4_bug_contest_winner", ins.args[1] }) end
L.judgebugcontest = function(ins, s)
  emit(s, { "g4_bug_contest_judge", ins.args[1], ins.args[2], ins.args[3] })
end
L.bufferbugcontestmonnick = function(ins, s) emit(s, { "g4_bug_contest_mon_nick", ins.args[1], ins.args[2] }) end
L.bugcontestgettimeleft = function(ins, s) emit(s, { "g4_bug_contest_time_left", ins.args[1] }) end
L.isbugcontestantregistered = function(ins, s)
  emit(s, { "g4_bug_contest_registered", ins.args[1], ins.args[2] })
end
L.checkdidnotcapture = function(ins, s)
  emit(s, { "g4_did_not_capture", ins.args[1] })
end

-- ---------------------------------------------------------------------------
-- A CORRECTION: "every Sinnoh gym puzzle is a runtime overlay" WAS TOO STRONG
-- ---------------------------------------------------------------------------
--
-- That claim was made from three gyms (Eterna, Hearthome, Veilstone), all of
-- which measure as one open floor. Measuring the rest shows it is false for
-- three others, and the behaviour that makes the difference has a name:
--
--   behaviour 0x59 DYNAMIC_HEIGHT_COLLISION -- "ask the height system"
--
-- Censused over all 666 land chunks and 346,819 non-void cells:
--
--   942 cells, in 6 chunks, 0.272% of the world -- and NOWHERE ELSE:
--     chunk 225           C02GYM0101  Canalave gym        293 cells
--     chunks 223, 224     C06GYM0101  Pastoria gym        356 cells
--                                     + 10 H_GROUND, 6 M_GROUND, 10 L_GROUND
--     chunks 296, 297, 298  C08GYM0101/2/3  Sunyshore gym 293 cells
--
-- So: Eterna, Hearthome and Veilstone keep their whole puzzle in the
-- gym_features overlay, and Canalave, Pastoria and Sunyshore put PART of
-- theirs in the map -- Pastoria's three water levels even have behaviours of
-- their own.
--
-- WHAT THIS PORT DOES WITH IT: `Gen4Maps.mapDef` turns every non-void cell
-- into collision 0, so a DYNAMIC_HEIGHT_COLLISION cell is ordinary floor. The
-- gyms stay crossable -- still no stall -- but the player walks over water in
-- Pastoria and across the gaps in Canalave and Sunyshore instead of solving
-- them.
--
-- The blast radius is exactly those three gyms. The behaviour never appears on
-- a route, in a cave or in a building, so treating it as floor cannot let a
-- player walk off a cliff anywhere else -- which is the question worth asking
-- before leaving it alone, and the census is what answers it.
-- ...AND THE STATE BEHIND BOTH IS NOW WRITTEN, which is pass 189 and is a
-- smaller claim than it sounds.  The gyms still do not block -- the cells
-- still read as floor -- but the persisted slot the cartridge keeps for them
-- exists, is saved, and holds the cartridge's own initial values: Pastoria at
-- GREEN (the MIDDLE water level, NOT the zero value of the enum, which is
-- ORANGE) and Canalave's 24-platform bitfield with ten platforms starting in
-- position B.  See src/world/Gen4DynamicMapFeatures.lua, which also has the
-- measurement saying why the resolvers are a height problem rather than a
-- behaviour one -- and why blocking the 0x59 cells would leave Pastoria with
-- 57 reachable cells and not one of its ten buttons in reach.
L.initpersistedmapfeaturesforpastoriagym = function(_, s)
  emit(s, { "g4_map_feature_init", "pastoria" })
end
L.initpersistedmapfeaturesforcanalavegym = function(_, s)
  emit(s, { "g4_map_feature_init", "canalave" })
end
L.presspastoriagymbutton = function(_, s)
  emit(s, { "g4_pastoria_button" })
end

-- ---------------------------------------------------------------------------
-- THE SIX ROWS THE CENSUS COULD NOT SEE
-- ---------------------------------------------------------------------------
--
-- Pass 189.  Walking the cartridge for the whole persisted-map-feature family
-- finds 82 sites across nineteen commands.  The census ranked the subject at
-- 53, and the 29-site gap is not an arithmetic slip -- it is 24 sites across
-- SIX COMMANDS THAT HAD NO LOWERING AT ALL, plus the rows it merged
-- elsewhere:
--
--     setplayerheightcalculationenabled           12
--     checkgreatmarshtramlocation                  6
--     movegreatmarshtram                           2
--     movehearthomegymdplift                       2
--     initgreatmarshtram                           1
--     initpersistedmapfeaturesforvilla             1
--
-- The census reads its subjects out of the PROSE in `g4_noop` and
-- `g4_no_feature` rows.  A command with no lowering emits neither, names no
-- subject, and is therefore invisible to the ranking: the tool built to stop
-- a subject hiding has a blind spot shaped exactly like the worst case, since
-- an unlowered command is strictly worse than a declared one.  Recorded in
-- claude/check_design_lessons.md.
--
-- AND ONE OF THE SIX WAS A LIE.  `checkgreatmarshtramlocation` writes the
-- answer into a var and all six sites branch on it:
--
--     checkgreatmarshtramlocation 0, 0x8004
--     setvarfromvalue             0x8005, 0
--     comparevartovalue           0x8004, 6
--     callif                      1, +0x464      --> movegreatmarshtram 0x8005, 3
--
-- GREAT_MARSH_TRAM_AT_LOCATION is **5** and NOT_AT_LOCATION is **6**, not 1
-- and 0, and the script compares against the literal 6.  Unlowered, 0x8004
-- keeps whatever the previous script left in it, so whether the tram is
-- fetched is decided by the last unrelated command to touch that var.  A port
-- that wrote a boolean would have been wrong at all six sites in the same
-- direction -- the compare would never match, the tram would never be called,
-- and a player would stand at a stop that never answers.
--
-- The three tram commands and the villa constructor now go through the
-- persisted slot.  `GreatMarshTram_MoveToLocation` is transcribed as its three
-- arms with their else-branches rather than as "go to the destination",
-- because they are not the same function: from area 1-2 the destination is
-- honoured only when it is 3-4, so asking to go from 1-2 to 1-2 moves the
-- tram to 5-6.
L.initgreatmarshtram = function(_, s)
  emit(s, { "g4_marsh_tram", "init" })
end
L.movegreatmarshtram = function(ins, s)
  emit(s, { "g4_marsh_tram", "move", ins.args[1], ins.args[2] })
end
L.checkgreatmarshtramlocation = function(ins, s)
  emit(s, { "g4_marsh_tram", "check", ins.args[1], ins.args[2] })
end
L.initpersistedmapfeaturesforvilla = function(_, s)
  emit(s, { "g4_map_feature_init", "villa" })
end

-- THE TWELVE-SITE ONE IS A REAL NO-OP, and naming it is the whole fix.
--
-- `setplayerheightcalculationenabled <0|1>` calls
-- `PlayerAvatar_SetHeightCalculationEnabled`, which clears the flag
-- `MapObject_RecalculatePositionHeightEx` tests before it will take a height
-- from the DYNAMIC plate rather than the static BDHC: with it off, the player
-- keeps the floor's height while something underneath them moves.
--
-- ALL TWELVE SITES ARE IN ONE SCRIPT MEMBER -- 497, the Great Marsh tram's
-- common script, which is also where all six `checkgreatmarshtramlocation`
-- rows and both `movegreatmarshtram` rows live.  Twelve sites sounded like a
-- system; it is one script bracketing six rides so the player is not dragged
-- up and down by the tram prop's own plate.  Counting WHERE the sites are,
-- not just how many, is what turned the largest unlowered command in the
-- family into its smallest subject.
--
-- This port gives the player no height at all, so there is nothing to
-- disable; the row is a no-op for the same reason the resolvers are absent
-- rather than wrong.  It is named here so it stops going through the
-- unknown-command path -- a log line saying which feature is missing beats
-- one saying only that a number was not understood, and twelve sites were
-- producing the latter.
L.setplayerheightcalculationenabled = function(_, s)
  emit(s, { "g4_noop", "the player's dynamic height calculation (this port has none)" })
end

-- HEARTHOME'S LIFT IS DIAMOND AND PEARL'S GYM, not Platinum's.
--
-- `movehearthomegymdplift` reaches `HearthomeGym_MoveLift`, whose two task
-- functions are `HearthomeGymDP_RaiseLift` and `HearthomeGymDP_LowerLift` --
-- the DP suffix is the cartridge's own.  Platinum rebuilt that gym as
-- Fantina's quiz doors and left the lift code in the overlay with two script
-- sites still calling it.  Hearthome is also the one gym of the five whose
-- persisted feature has NO collision function in
-- `sCheckCollisionFuncs`, which is the same fact from the other side: there is
-- no lift to collide with any more.
--
-- Named rather than implemented, and named as what it is.
L.movehearthomegymdplift = function(_, s)
  emit(s, { "g4_noop", "the Hearthome Gym lift, which is Diamond and Pearl's gym" })
end

-- THE GREAT MARSH / SAFARI GAME -- see `Commands.g4_safari_game`.
-- `startendsafarigame <state>` -- one BYTE: 0 starts a game, 1 ends it.
L.startendsafarigame = function(ins, s) emit(s, { "g4_safari_game", ins.args[1] }) end
-- the observatory's binoculars (src/world/Gen4MarshLookout.lua)
L.startgreatmarshlookout = function(_, s)
  emit(s, { "g4_marsh_lookout" })
end
L.getcurrentsafarigamecaughtnum = function(ins, s)
  emit(s, { "g4_safari_caught", ins.args[1] })
end
-- !! `setspeciallocation` IS THE LIFT, AND THIS USED TO THROW IT AWAY.
--
-- The comment here read "it stamps the MET LOCATION on what you catch in the
-- marsh" and the row lowered to a noop. The slot has four readers in the
-- cartridge and the met location is not one of them; the one that matters is
-- `field_control.c` 1011, where a warp with destHeaderID 0xfff and destWarpID
-- 0x100 takes its destination FROM THIS SLOT. Six warps carry that pair and
-- all six are lift cars, so the lift scripts were writing a floor into a
-- command that discarded it: EVERY LIFT IN SINNOH WAS A DEAD END, for two
-- lines of comment. See src/import/Gen4Elevators.lua for the whole of it.
--
-- `setspeciallocation <mapHeaderID> <warpId> <x> <z> <faceDirection>` -- the
-- five fields of a `Location`, in that order, all var-or-literal, writing no
-- var. OPERAND 2 IS A WARP INDEX, not an x: `setspeciallocation 14 1 18 2 1`
-- is header 14, warp 1, (18, 2), facing south, and the Veilstone store's
-- middle floors say warp 2 where its ends say warp 1. The coordinates are
-- overwritten from that warp whenever it is not WARP_ID_NONE.
L.setspeciallocation = function(ins, s)
  emit(s, { "g4_special_location", ins.args[1], ins.args[2], ins.args[3],
            ins.args[4], ins.args[5] })
end
-- `getfloorsabove <destVar>` -- `FieldMenu_GetFloorsAbove(specialLocation)`, so
-- it answers about the floor you GOT ON AT and not the car you are standing
-- in. A var-writer, and the panel branches on it six ways.
L.getfloorsabove = function(ins, s)
  emit(s, { "g4_floors_above", ins.args[1] })
end
-- `bufferfloornumber <slot> <floor>` -- `StringTemplate_SetFloorNumber`, both
-- operands BYTES, and the second is an index where ZERO IS THE BASEMENT.
L.bufferfloornumber = function(ins, s)
  emit(s, { "g4_buffer_floor", ins.args[1], ins.args[2] })
end
-- `checkisdepartmentstoreregular <destVar>` -- the buy counter against five.
L.checkisdepartmentstoreregular = function(ins, s)
  emit(s, { "g4_store_regular", ins.args[1] })
end
-- `showcurrentfloor <left> <top> <var> <unused>` is the little "Current Floor
-- / 3F" window in the corner of the panel, and THE VAR IS AN INPUT even though
-- the operand is a var POINTER: the window's own task watches it and closes
-- when it turns 0xFFFF, which is what the lift's `setvar VAR_ELEVATOR_..., -1`
-- three lines later is for. So this is the one var-pointer operand in the file
-- that must NOT be written -- `g4_no_feature` would zero the floor count the
-- panel is about to branch on.
--
-- The window itself is a HUD this port does not draw, the same call this file
-- already makes for the money box. Nothing is lost by it: the window's two
-- lines are bank 361 entries 15 "Current Floor" and 16 "{STRVAR_1}", and the
-- string it interpolates is filled by `bufferfloornumber` above whether or not
-- anything draws it.
L.showcurrentfloor = function(_, s)
  emit(s, { "g4_noop", "the lift's current-floor window" })
end
-- `playelevatoranimation <direction> <loops>` -- the car rocking, with
-- `direction` an ELEVATOR_DIR_UP/DOWN out of a var. There is no elevator
-- cutscene in this port and one is not faked; the lift still takes you to the
-- floor, it just arrives without the ride.
L.playelevatoranimation = function(_, s)
  emit(s, { "g4_noop", "the elevator animation" })
end

-- THE SHARD MOVE TUTORS (Route 212, the Survival Area, Snowpoint City) --
-- scrcmd_move_tutor.c, data in src/import/Gen4MoveTutor.lua.
-- `checkcanaffordmove <move> <destVar>`
L.checkcanaffordmove = function(ins, s)
  emit(s, { "g4_tutor_can_afford", ins.args[1], ins.args[2] })
end
-- `checkhaslearnabletutormoves <partySlot> <location> <destVar>`
L.checkhaslearnabletutormoves = function(ins, s)
  emit(s, { "g4_tutor_has_moves", ins.args[1], ins.args[2], ins.args[3] })
end
-- `opensummaryscreenteachmove <partySlot> <move>` -- which move to forget;
-- `getsummaryselectedmoveslot <destVar>` reads the answer (0..3, 4 = keep)
L.opensummaryscreenteachmove = function(ins, s)
  emit(s, { "g4_tutor_forget_menu", ins.args[1], ins.args[2] })
end
L.getsummaryselectedmoveslot = function(ins, s)
  emit(s, { "g4_tutor_forget_slot", ins.args[1] })
end
-- `showmovetutormoveselectionmenu <partySlot> <location> <destVar>` -- the
-- choice is the MOVE ID, or 65534 (MENU_CANCEL) for EXIT / B
L.showmovetutormoveselectionmenu = function(ins, s)
  emit(s, { "g4_tutor_menu", ins.args[1], ins.args[2], ins.args[3] })
end
-- `resetmoveslot <partySlot> <move> <moveSlot>` / `payshardcost <move>`
L.resetmoveslot = function(ins, s)
  emit(s, { "g4_tutor_set_move", ins.args[1], ins.args[2], ins.args[3] })
end
L.payshardcost = function(ins, s) emit(s, { "g4_tutor_pay", ins.args[1] }) end

-- THE DEX MILESTONES, none of which this port tracks per-region or per-form.
L.getunownformsseencount = function(ins, s)
  emit(s, { "g4_unown_forms_seen", ins.args[1] })
end
L.checknationaldexcompleted = function(ins, s)
  emit(s, { "g4_dex_complete", ins.args[1], true })
end
L.getnationaldexcaughtcount=function(ins,s) emit(s,{'g4_dex_caught_count',ins.args[1],true}) end
L.getlocaldexcaughtcount_unused=function(ins,s) emit(s,{'g4_dex_caught_count',ins.args[1],false}) end
L.checkgamecompleted = function(ins, s)
  emit(s, { "g4_game_completed", ins.args[1] })
end
L.setgamecompleted = function(_, s) emit(s, { "g4_set_game_completed" }) end
L.turnonpokedexformdetection = function(_, s)
  emit(s, { "g4_enable_dex_form_detection" })
end
L.showdiplomasinnoh = function(_, s) emit(s, { "g4_noop", "the Sinnoh diploma" }) end
L.showdiplomanationaldex = function(_, s)
  emit(s, { "g4_noop", "the National Dex diploma" })
end

-- PRESENTATION, and the reason each is a no-op is its own.
L.stopse = function(ins, s) emit(s, { "g4_stop_sound", ins.args[1] }) end
-- Canalave's library television and the boat cutscene are both scripted
-- set-pieces with their own screens; the scripts around them continue.
-- (startlibrarytv: src/script/Gen4FieldScenes.lua)
L.playboatcutscene = function(_, s) emit(s, { "g4_noop", "the boat cutscene" }) end
-- `2b5 <map> <x> <z>` is `FieldOverworldState_SetExitLocation` -- where a
-- dungeon puts you back out. It writes no var; the port's own `lastOutdoor`
-- already answers the same question for the warps it handles.
L["2b5"] = function(_, s) emit(s, { "g4_noop", "the stored exit location (scrcmd 2B5)" }) end
-- `29f` reads one var and returns without writing anything.
L["29f"] = function(_, s) emit(s, { "g4_noop", "a cartridge no-op (scrcmd 29F)" }) end


-- ---------------------------------------------------------------------------
-- CHAPTERS SEVEN AND EIGHT -- and the end of the game
-- ---------------------------------------------------------------------------

-- THE HALL OF FAME. `cleargame` is `ClearGame(task)`: the induction, the
-- credits, the autosave and the return to the title. The port has had that
-- whole flow since Gen 1 as `record_hall_of_fame` -- Gen 2 lowers its own
-- `HallOfFame` special to the same verb -- so the last three rows of the
-- Sinnoh story are one line.
-- Platinum's own ClearGame (Gen4Commands.g4_clear_game): its Hall of Fame,
-- the save, its credits and the reset -- and, this port's addition, one
-- Mystery Gift per induction, delivered by the cartridge's own deliveryman
L.cleargame = function(_, s)
  emit(s, { "g4_clear_game" })
end
-- HEARTGOLD / SOULSILVER: `HOFCredits <vsTrainerRed>` is that ClearGame
-- (CallTask_GameClear); `HallOfFameAnim <count>` the machine's balls lighting
-- one per Pokemon (ov02_0224CDB0 on prop 0x26), Platinum's healing
-- animation, likewise a picture
L.hofcredits = function(ins, s) emit(s, { "g4_clear_game", ins.args[1] }) end
L.halloffameanim = function(_, s) emit(s, { "g4_noop", "the Hall of Fame machine's balls" }) end
-- (playhalloffamehealinganimation: src/script/Gen4FieldScenes.lua)

-- !! CORRECTED. These two were briefly lowered to the port's `g4_show_object`
-- and `g4_hide_object` on the reading that `DistWorld_AddMapObjectWithLocalID`
-- merely spawns an object the map already carries. IT DOES NOT, and the check
-- that settled it was to look at the map:
--
--   Distortion World 1F  (header 573, events member 524):  0 objects
--   Distortion World B1F (header 574, events member 0):    0 objects
--
-- The map's event table is EMPTY. `AddMapObjectWithLocalID` walks
-- `sMapObjectEvents`, a table inside OVERLAY 9, and the 42 ids it holds start
-- at DIST_WORLD_MAP_OBJECT_BASE_LOCAL_ID = 128 and are named CYNTHIA_PORTAL,
-- CYNTHIA_ELEVATOR, MESPRIT, CYRUS, UXIE, AZELF and the boulder-pit triggers.
--
-- So these are the Distortion World's CAST, not its platforms, and they live
-- in an overlay this port does not extract. Pointing them at show/hide asks
-- the overworld for local id 128 on a map whose object list is empty: it finds
-- nothing and says so, once per id. A no-op is the honest lowering until
-- `sMapObjectEvents` is extracted, which is the real fix and is on the tracker.
-- ...AND NOW IT IS: `gen4_distortion_world.cast` is the overlay's table, and
-- src/world/Gen4DistPlatforms.lua places and removes its members by local id.
L.adddistortionworldmapobject = function(ins, s)
  emit(s, { "g4_dw_cast_add", ins.args[1] })
end
L.deletedistortionworldmapobject = function(ins, s)
  emit(s, { "g4_dw_cast_delete", ins.args[1] })
end
L.initpersistedmapfeaturesfordistortionworld = function(_, s)
  emit(s, { "g4_map_feature_init", "distortion" })
end
L.finishdistortionworldgiratinashadowevent = function(_, s)
  emit(s, { "g4_dw_shadow_finish" })
end
-- FieldSystem_StartDWWarp: the swirl into the Distortion World (its own
-- application on the cartridge), played over the faded-out screen
L.dodwwarp = function(_, s) emit(s, { "g4_dw_warp" }) end
-- `ScrCmd_SetPartyGiratinaForm`: non-zero forces Origin Forme on every
-- Giratina in the party (the Distortion World), zero puts each back by its
-- held item. Both register the form in the Pokedex.
L.setpartygiratinaform = function(ins, s)
  emit(s, { "g4_giratina_form", ins.args[1] })
end

L.getbattleresult = function(ins, s)
  emit(s, { "g4_get_battle_result", ins.args[1] })
end
L.checkpartyhashelditem = function(ins, s)
  emit(s, { "g4_party_has_held_item", ins.args[1], ins.args[2] })
end
L.setspeciesseen = function(ins, s)
  emit(s, { "g4_set_species_seen", ins.args[1] })
end
-- `waitabpadpress` pauses until A or B. Gen 3 lowers its own `waitbuttonpress`
-- to nothing for the reason that applies here too: this port's text boxes
-- already wait for the button themselves, so a second wait with no box on
-- screen is a hang rather than a pause.
-- (Platinum's ScrCmd_WaitABPadPress is the same ScriptContext_CheckABPress
-- wait as WaitABPress, so it shares that row: show_text has already held
-- the Distortion World's "Message / WaitABPadPress / CloseMessage" lines
-- for A, and under a framed picture the press is still waited for.)
L.waitabpadpress = function(_, s) emit(s, { "g4_wait_button" }) end

-- THE PLATFORM LIFTS, and why they are NOT a blocker even though they first
-- looked like one.
--
-- IRON ISLAND FIRST. B1F-right, B2F-left and B3F each split into two connected
-- components, which reads like a wing the player cannot reach. It is not:
-- dumping B3F cell by cell, component 2 is the ROOM -- 150 CAVE_FLOOR cells and
-- its three warps, east, west and north -- and component 1 is 606 cells of
-- behaviour NONE, the map's unused surround. The room is entered and left by
-- warp and is walkable throughout.
--
-- `PlatformLift_Trigger` moves a platform between two FLOOR HEIGHTS in the
-- same room; it is a height feature, and this port walks without height. So
-- the lift is scenery here, not a gate.
--
-- A COMPONENT COUNT IS NOT A MEASUREMENT. What the components CONTAIN is --
-- which is the difference between this no-op and the Distortion World above.
--
-- !! AND THAT ARGUED THREE OF THE NINE. There are SIX MORE in the POKEMON
-- LEAGUE -- the four Elite Four elevators, Cynthia's elevator and the
-- Champion's room -- and this no-op has covered them since the day it was
-- written without one of them being looked at. That is the department-store
-- lifts' mistake exactly: a note that is right about what it examined and
-- silent about the rest of what it decides.
--
-- MEASURED, in the permission grid, for all six: each room is a SHAFT with a
-- warp in the wall at the top (behaviour 0x6E) and a warp on the floor at the
-- bottom, and THE COLUMN BETWEEN THEM IS OPEN FLOOR END TO END -- 13/13, 13/13,
-- 13/13, 13/13, 21/21 and 16/16 tiles of behaviour 0 with no collision bit. The
-- Elite Four are reachable in order without the lift, and Cynthia's room ends
-- in an explicit `Warp` to the Hall of Fame hallway rather than in the
-- platform. See src/import/Gen4PlatformLifts.lua.
-- ...AND SINCE THE HEIGHT RULE (src/world/Gen4HeightRule.lua) THEY ARE NOT:
-- the top floor is a wall from the bottom one, as on the cartridge, and the
-- lift is ridden (src/world/Gen4PlatformLiftRide.lua).
L.triggerplatformlift = function(_, s)
  emit(s, { "g4_platform_lift_ride" })
end
L.initpersistedmapfeaturesforplatformlift = function(_, s)
  emit(s, { "g4_map_feature_init", "platformlift" })
end
-- ...BUT THE QUESTION THE SLOT IS ASKED IS ANSWERABLE, and an unlowered
-- var-writer is the dangerous kind -- this is the fifth time that sentence has
-- been needed. `checkplatformliftnotusedwhenenteredmap <destVar>` has five
-- sites, all five League elevator rooms, and the `gotoif` behind it gates the
-- room's own coord event through VAR_MAP_LOCAL_0x00.
--
-- The answer is DID YOU COME IN AT THE BOTTOM:
-- `PersistedMapFeatures_InitForPlatformLift` sets the flag TRUE and clears it
-- only in the six League cases, only when the arrival z is not the room's
-- bottom-floor warp z. Iron Island never clears it.
--
-- SAID PLAINLY: nothing a player sees changes today, because the trigger this
-- gates is the no-op above. What changes is that the slot is truthful for the
-- height work and the var stops holding the previous comparison.
L.checkplatformliftnotusedwhenenteredmap = function(ins, s)
  emit(s, { "g4_platform_lift_bottom", ins.args[1] })
end

-- SUNYSHORE'S GEAR GYM, which is one of the three that carry
-- DYNAMIC_HEIGHT_COLLISION cells (293 of them, chunks 296-298) -- so like
-- Canalave and Pastoria its floor reads as ordinary ground here and the puzzle
-- is absent rather than impassable.
L.presssunyshoregymbutton = function(ins, s)
  emit(s, { "g4_sunyshore_gear_button", ins.args[1] })
end
-- THE ROOM ID IS AN OPERAND AND IT IS NOT THE WHOLE INITIALISATION.
-- `PersistedMapFeatures_InitForSunyshoreGym(fieldSystem, roomID)` sets the
-- rotation from a per-room table (2, 1, 0 -- descending) and then forces it
-- back to 0 if the player's own z equals that room's entrance z (14, 21, 25).
-- So the same room initialises two different ways depending on which side you
-- walked in from, and the command needs the player's position as well as its
-- operand.
L.initpersistedmapfeaturesforsunyshoregym = function(ins, s)
  emit(s, { "g4_map_feature_init", "sunyshore", ins.args[1] })
end

-- `pokemartseal <martID>` -- `SunyshoreMarketDailyStocks[martID]` with
-- MART_TYPE_SEAL. THE SAME SHAPE AS `pokemartspecialties` AND REFUSED FOR THE
-- SAME REASON: it indexes a second stock table that is not extracted, and
-- seals are a ball-decoration system this port does not have. 35 sites, all of
-- them Sunyshore. Opening a common mart in its place would sell Potions under
-- a seal sign.
L.pokemartseal = function(ins, s) emit(s, { "g4_pokemart", ins.args[1], "seal" }) end

-- THE LAKE GUARDIAN CONTAINMENT UNITS in the Galactic HQ control room, the
-- Spear Pillar set-pieces, and the rest -- each read on its own.
-- (init / deactivatelakeguardiancontainmentunits: src/script/Gen4FieldScenes.lua)
-- `ScrCmd_SetHiddenLocation`: a location (var or literal) and an on/off byte.
-- Was a no-op, so no hidden location could ever be unlocked -- Spring Path,
-- Seabreak Path and the two moon islands. See Gen4HiddenPaths.
L.sethiddenlocation = function(ins, s)
  emit(s, { "g4_set_hidden_location", ins.args[1], ins.args[2] })
end
-- !! THE DESTINATION IS OPERAND 1, AND THIS PASSED OPERAND 2.
-- `checkpartyhasfatefulencounterregigigas` takes ONE operand and pret reads it
-- with `GetVarPointer` -- it is the destination. Passing args[2] handed the
-- command NIL, so nothing was written at any of its 9 sites and the `gotoif`
-- behind each one branched on the previous command's answer. Caught by comparing
-- pret's operand KINDS against the arg indices this file passes.
L.checkpartyhasfatefulencounterregigigas = function(ins, s)
  emit(s, { "g4_fateful_regigigas", ins.args[1] })
end
-- `noop` is named that on the cartridge too.
L.noop = function(_, s) emit(s, { "g4_noop", "a cartridge no-op" }) end
-- FOUR MORE UNNAMED COMMANDS, and reading them one at a time paid for itself:
-- THREE ARE NO-OPS AND ONE WRITES A VAR.
--
--   18C  GetVar localID, GetVar dir        -- writes nothing
--   2B6  GetVar localID, ReadByte          -- writes nothing
--   2FB  no operands at all                -- writes nothing
--   20D  ReadByte, then GetVarPointer      -- WRITES A VAR
--
-- A first pass had all four as no-ops on the strength of "they are set-piece
-- effects". The grep that produced that had landed on a NEIGHBOURING function
-- for two of them -- `ScrCmd_2FB` reads nothing, but the lines under it belong
-- to `ScrCmd_CheckABPress`, which does. Matching each definition exactly is
-- what separated them, and 20D would have left its five Spear Pillar sites
-- branching on the previous command's answer.
-- ...AND THREE OF THE FOUR WERE NAMED AFTER THE MAP THEY APPEAR ON RATHER
-- THAN WHAT THEY DO, which is how two ordinary object operations and a hang
-- sat in the backlog looking like unimplementable set-pieces.
--
-- 18C is `MapObject_TryFace` -- turn an object to face a direction, fifteen
-- sites, and a function this port already calls under another name.
-- 20D is a ten-mode overlay-6 effect switch whose modes 1 and 6 are
-- completion polls, and the scripts poll them in a backwards jump: writing 0
-- there is an INFINITE LOOP, not a missing feature.  See
-- `Commands.g4_field_effect` for the derivation.
L["18c"] = function(ins, s)
  emit(s, { "g4_face_dir", ins.args[1], ins.args[2] })
end
L["20d"] = function(ins, s)
  emit(s, { "g4_field_effect", ins.args[1], ins.args[2] })
end
-- THE TWO THAT STAY NO-OPS, with the reason rather than the map name.
--
-- 2B6 is `sub_02062D80`, which sets or clears MAP_OBJ_STATUS_18 -- the flag
-- `sub_02063F00` checks when deciding whether another object blocks a tile,
-- so it is "this object is solid to other objects".  Both of its two sites
-- (band 329, local id 4) pass 1, which sets the flag OFF, which is solid --
-- the default, and nothing in the game ever clears it.  So the cartridge
-- restores a default here and a no-op reaches the same state.  Argued, not
-- deferred.
L["2b6"] = function(_, s)
  emit(s, { "g4_noop", "object-vs-object solidity (scrcmd 2B6)" })
end
-- 2FB fades the screen out and starts overlay 100 as a child application,
-- handed the options and the player gender.  One site, band 236, right after
-- the 20D mode-1 poll.  That is a whole screen this port does not have.
L["2fb"] = function(_, s)
  emit(s, { "g4_noop", "a full-screen child application (scrcmd 2FB)" })
end


L.getgameversion = function(ins, s) emit(s, { "g4_game_version", ins.args[1] }) end
L.getleaguevictories = function(ins, s)
  emit(s, { "g4_league_victories", ins.args[1] })
end
L.getpartymonevtotal = function(ins, s)
  emit(s, { "g4_mon_ev_total", ins.args[1], ins.args[2] })
end
L.getpartymonribbon = function(ins, s)
  emit(s, { "g4_get_mon_ribbon", ins.args[1], ins.args[2], ins.args[3] })
end
L.setpartymonribbon = function(ins, s)
  emit(s, { "g4_set_mon_ribbon", ins.args[1], ins.args[2] })
end
-- `showobject` / `hideobject` are the OTHER pair -- `MapObjMan_LocalMapObjByIndex`
-- then a visibility flag, where `addobject`/`removeobject` add and delete. The
-- port's show and hide do exactly this, and the add/delete pair was already
-- pointed at them; these two were simply never lowered.
L.showobject = function(ins, s)
  -- HGSS's MakeObjectVisible arrives under this name (Gen4HgssScriptAliases)
  -- and HIDES the object's picture -- see ScrCmd_374 above
  if ins.hgssName == "makeobjectvisible" then
    emit(s, { "g4_object_invisible", ins.args[1], true })
    return
  end
  emit(s, { "g4_show_object", ins.args[1] })
end
L.hideobject = function(ins, s) emit(s, { "g4_hide_object", ins.args[1] }) end
L.resetdistortionworldpersistedcameraangles = function(_, s)
  emit(s, { "g4_dw_reset_camera" })
end
L.setsubscene63 = function(_, s) emit(s, { "g4_noop", "a subscene change" }) end

-- `startgiratinaoriginbattle <species> <level>` is `Encounter_NewVsGiratinaOrigin`
-- -- the same call shape as `startlegendarybattle` with the Origin Forme set
-- on the way in. This port models no forms (see `setpartygiratinaform`, a
-- no-op just above), so it fights the species it is handed, which is the same
-- Pokemon in its other shape.
L.startgiratinaoriginbattle = function(ins, s)
  emit(s, { "g4_legendary_battle", ins.args[1], ins.args[2] })
end
L.startdistortionworldgiratinashadowevent = function(ins, s)
  emit(s, { "g4_dw_shadow_start", ins.args[1] })
end

function Gen4ScriptVM.lower(instructions, state)
  local s = state or {}
  s.out = s.out or {}
  s.newLabel = s.newLabel or (function()
    local n = 0
    return function() n = n + 1; return ("R%04d"):format(n) end
  end)()
  for _, ins in ipairs(instructions or {}) do
    local handler = L[ins.name]
    if handler then
      handler(ins, s)
    elseif ins.variable then
      emit(s, { "g4_unimplemented", ins.name, "variable length" })
    else
      emit(s, { "g4_unimplemented", ins.name })
    end
  end
  return s.out
end

-- Black / White's NPC trades (0x1BF / 0x1BE / 0x120): src/script/Gen5TradeCommands.lua
require("src.script.Gen5TradeCommands").install(L)
-- HGSS's scripted Pokegear calls (SetPhoneCall / RunPhoneCall / UnsetPhoneCallTrigger):
-- src/script/HgssPhoneCallCommands.lua
require("src.script.HgssPhoneCallCommands").install(L)
-- Black / White's Battle Subway (0x15A and its kin): src/script/Gen5BattleSubway.lua
require("src.script.Gen5BattleSubway").install(L)
-- Black / White's Big Stadium / Small Court (0x1F3-0x1F8, 0x25C): src/script/Gen5Stadium.lua
require("src.script.Gen5Stadium").install(L)
-- Black / White's Pokemon Musical (0x167-0x16E, 0x05D): src/script/Gen5Musical.lua
require("src.script.Gen5Musical").install(L)
-- HGSS's MartSell (0x30E): src/script/HgssMartCommands.lua
require("src.script.HgssMartCommands").install(L)
-- Black / White's Poke Mart counter (0x149 BUY, 0x14E SELL):
-- src/script/Gen5MartCommands.lua
require("src.script.Gen5MartCommands").install(L)
-- HGSS's questions ({YESNO 0} then GetMenuChoice) keep the question on screen
-- under the YES / NO: src/script/HgssYesNoMessage.lua
require("src.script.HgssYesNoMessage").install()
-- HGSS phone rematches (GetPhoneBookRematch / ScrCmd_462): src/script/HgssPhoneRematch.lua
require("src.script.HgssPhoneRematch").install(L)
-- HGSS trainers offering their number (LoadPhoneDat / GetPhoneContactMsgIds /
-- the gift pair): src/script/HgssPhoneNumbers.lua
require("src.script.HgssPhoneNumbers").install(L)
-- HGSS's small var-answering field queries (fossils, gender, Kenya, the
-- radio's Poke Flute, Shiny Leaves...): src/script/HgssFieldQueries.lua
require("src.script.HgssFieldQueries").install(L)
-- HGSS's ScrCmd_344 (object facing), 546 (the Enigma Stone var check),
-- 811 / 812 (Mom's gift queue): src/script/HgssMiscCommands.lua
require("src.script.HgssMiscCommands").install(L)
-- HGSS's mailbox (376 / 377) and KenyaCheckPartyOrMailbox: src/script/HgssMailCommands.lua
require("src.script.HgssMailCommands").install(L)
-- HGSS's Move Reminder check (466), Unown-font message (527), GBA slot (528),
-- trendy words (538 / 540), sound-bank load (805): src/script/HgssFieldLeftovers.lua
require("src.script.HgssFieldLeftovers").install(L)
-- Black / White field commands with no Platinum row: src/script/Gen5FieldCommands.lua
require("src.script.Gen5FieldCommands").install(L)
-- Platinum's Jubilife TV rankings machines: src/script/Gen4RankingsMachine.lua
require("src.script.Gen4RankingsMachine").install(L)
-- scripted field pictures (the hideout trap / alarm / generators, the lake
-- guardian containment units, the Hall of Fame machine, the library TV):
-- src/script/Gen4FieldScenes.lua
require("src.script.Gen4FieldScenes").install(L)
-- Platinum's ScrCmd_2FB, the Spear Pillar cinematic: src/script/Gen4SpearPillarScene.lua
require("src.script.Gen4SpearPillarScene").install(L)
-- Platinum's scratch-off cards (M0499): src/script/Gen4ScratchOffCommands.lua
require("src.script.Gen4ScratchOffCommands").install(L)
-- Platinum's flower-shop Accessories, wall maps, list widths: src/script/Gen4PlatinumFieldApps.lua
require("src.script.Gen4PlatinumFieldApps").install(L)
-- HGSS's Pokeathlon dome: src/script/HgssPokeathlonCommands.lua
require("src.script.HgssPokeathlonCommands").install(L)
-- HGSS's Pokeathlon Dome counters and the Aprijuice stand (0x2E4 0x2E5 0x2E7
-- 0x303 0x304 0x342 0x343): src/script/HgssPokeathlonShops.lua
require("src.script.HgssPokeathlonShops").install(L)
-- Black / White's gym animations (0x185, 0x187-0x189): src/script/Gen5GymFxCommands.lua
require("src.script.Gen5GymFxCommands").install(L)
-- Black / White's script fades (0x1AD..0x1B0, 0x1B5..0x1B8, wait 0x1B1), the
-- SE stop 0xA7 and the SE wait 0xA8: src/script/Gen5FadeCommands.lua  -- bwlifts4
require("src.script.Gen5FadeCommands").install(L)  -- bwlifts4
-- the lifts' ride and current-floor window (Platinum PlayElevatorAnimation /
-- ShowCurrentFloor, HGSS ElevatorAnim / ElevatorCurFloorBox):
-- src/script/Gen4LiftCommands.lua
require("src.script.Gen4LiftCommands").install(L)
-- Platinum's ferry (PlayBoatCutscene): src/script/Gen4BoatCutscene.lua
require("src.script.Gen4BoatCutscene").install(L)
-- Platinum's TV (CallTVBroadcast / CallTVInterview / 27C), the 29F quake, the
-- Global Terminal's Wi-Fi gates and other rows the pt_cmd audit found
-- missing or no-op: src/script/PtMiscCommands.lua
require("src.script.PtMiscCommands").install(L)
-- the dress-up photos (Platinum 0A6 / ShowDressUpPhoto / 0A8 / *PhotoHasData /
-- SetDressUpPhotoTitle, HGSS ScrCmd_154 / 155 / 255 / 256), replacing the
-- "no photos" rows above: src/script/Gen4PhotoCommands.lua
require("src.script.Gen4PhotoCommands").install(L)

return Gen4ScriptVM
