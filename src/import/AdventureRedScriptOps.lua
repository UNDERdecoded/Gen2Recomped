-- Adventure Red's opening-slice event-script profile.
--
-- This is intentionally not a second guessed Gen 3 command language.  The
-- opening inventory proved the operand widths for the commands below against
-- the patched ROM.  Commands not reached by that inventory stay explicitly
-- unknown so the importer reports the boundary instead of silently walking
-- through data with a retail width that has not been verified here.

local Retail = require("src.import.Gen3ScriptOps")

local AdventureRedScriptOps = {}

-- Adventure Red extends FireRed's movement-action table through $C9.  The
-- added rows are not arbitrary opcodes: their first step function loads one
-- of the four canonical direction values (1=down, 2=up, 3=left, 4=right)
-- before entering the movement helper. B2..B9 use a backward helper, so
-- those direction values describe facing rather than displacement. The
-- remaining custom groups retain their current fallback pending verification.
local function directionQuartet(first, kind)
  local dirs = { "down", "up", "left", "right" }
  local out = {}
  for i, dir in ipairs(dirs) do out[first + i - 1] = kind .. "_" .. dir end
  return out
end

local ADDED_MOVEMENT_ACTIONS = {}
-- These use the patched backward-step helper at 08F80B98: the direction
-- remains the facing, while (direction - 1) XOR 1 selects the displacement.
for id, name in pairs(directionQuartet(0xB2, "walk_back_slow")) do
  ADDED_MOVEMENT_ACTIONS[id] = name
end
for id, name in pairs(directionQuartet(0xB6, "walk_back_fast")) do
  ADDED_MOVEMENT_ACTIONS[id] = name
end
-- $BA..$BD and $BE..$C1 call a changed copy of the cartridge's jump setup (0806 4E3C, here
-- 08F80904) with the parameters of JUMP_2_* (distance 2, high arc) and JUMP_* (distance 1, low
-- arc).  The change: it faces the direction in r2 but moves (direction - 1) XOR 1, and the
-- per-frame mover flips it the same way, so these are hops BACKWARDS.  $AE..$B1 are the
-- ordinary-speed backward walk (08F80CD8).
for id, name in pairs(directionQuartet(0xAE, "walk_back")) do
  ADDED_MOVEMENT_ACTIONS[id] = name
end
for id, name in pairs(directionQuartet(0xBA, "jump2_back")) do
  ADDED_MOVEMENT_ACTIONS[id] = name
end
for id, name in pairs(directionQuartet(0xBE, "jump_back")) do
  ADDED_MOVEMENT_ACTIONS[id] = name
end
-- $C2..$C9 are DIAGONAL walks.  Their setup is the cartridge's own walk (the 0806 46FC
-- routine, relocated to 08F80680 / 08F80704) with one change: where it computes the
-- step vector from the facing, they look it up in a table at 08F80788 -- indexed by
-- facing-1 for $C2..$C5 and by facing+3 for $C6..$C9 -- whose entries are rows of the
-- cartridge's direction-vector table 083A64C8 (5 = SW, 6 = SE, 7 = NW, 8 = NE).  Read
-- off the ROM, facing / vector:
--   C2 down/SW   C3 up/NW   C4 left/SW   C5 right/SE
--   C6 down/SE   C7 up/NE   C8 left/NW   C9 right/NE
-- The per-frame mover reads the same table, so the walker slides along the diagonal.
local DIAGONAL_ACTIONS = {
  [0xC2] = "walkdiag_down_sw",  [0xC3] = "walkdiag_up_nw",
  [0xC4] = "walkdiag_left_sw",  [0xC5] = "walkdiag_right_se",
  [0xC6] = "walkdiag_down_se",  [0xC7] = "walkdiag_up_ne",
  [0xC8] = "walkdiag_left_nw",  [0xC9] = "walkdiag_right_ne",
}
for id, name in pairs(DIAGONAL_ACTIONS) do ADDED_MOVEMENT_ACTIONS[id] = name end

AdventureRedScriptOps.movementActions = ADDED_MOVEMENT_ACTIONS

local VERIFIED = {
  [0x02] = true, [0x03] = true, [0x04] = true, [0x05] = true,
  [0x06] = true, [0x07] = true, [0x09] = true, [0x0F] = true,
  [0x11] = true, [0x16] = true, [0x18] = true, [0x19] = true,
  [0x1A] = true, [0x21] = true, [0x23] = true, [0x25] = true,
  [0x26] = true, [0x27] = true, [0x28] = true, [0x29] = true,
  [0x2A] = true, [0x2B] = true, [0x2F] = true, [0x31] = true,
  [0x32] = true, [0x33] = true, [0x34] = true, [0x35] = true,
  [0x36] = true, [0x3A] = true, [0x3D] = true, [0x42] = true,
  [0x43] = true, [0x4F] = true, [0x51] = true, [0x53] = true,
  [0x55] = true, [0x57] = true, [0x5A] = true, [0x5B] = true,
  [0x5C] = true, [0x63] = true, [0x65] = true, [0x68] = true,
  [0x6A] = true, [0x6C] = true, [0x6D] = true, [0x79] = true,
  [0x8F] = true, [0x97] = true, [0x99] = true, [0x9F] = true,
  [0xA1] = true, [0xA2] = true, [0xA4] = true, [0xA5] = true,
  [0xB6] = true, [0xB7] = true,
  -- Chapter 2 (Pallet interiors, Route 1, Viridian, Gym, Mart): reached by the
  -- 21-map slice. Every one of the 26 scripts that use them decodes to a
  -- terminator with the retail operand widths (independent decoder in
  -- tools/adventure_red_opening_probe.py), and each is followed by the retail
  -- continuation (showmonpic -> loadword/callstd, pokemart -> release/end, ...).
  -- Before this the extractor cut those scripts at the first of them: the Lab's
  -- four table Pokemon ran `lock` and never `release`d, which stalled Chapter 2.
  [0x1F] = true, [0x47] = true, [0x66] = true, [0x67] = true,
  [0x69] = true, [0x6B] = true, [0x75] = true, [0x76] = true,
  [0x7F] = true, [0x82] = true, [0x86] = true, [0x9C] = true,
  [0x9D] = true,
  -- Viridian Forest (the closing Chapter 2 scene): animateflash, removeitem
  [0x45] = true, [0x9A] = true,
  -- Chapters 3-5 (Phase 26).  Widths read off the patched ROM's own handlers in
  -- gScriptCmdTable (0x15F9B4), counting the operand reads of each (ScriptReadHalfword
  -- 080698F8, ScriptReadWord 08069910, inline ldrb [ctx+8] for bytes); they are
  -- FireRed's own layouts, so the retail table agrees:
  --   3B warpdoor      0806AB75  3 bytes + 2 halfwords          bbbww   FR-opcode-3B
  --   5D dotrainerbattle 0806C2D9  no reads, calls 08080464     (none)  FR-opcode-5D
  --   85 bufferstring  0806BF15 1 byte + 1 word                 bd      FR-opcode-85
  --   91 removemoney   0806C159 1 word + 1 byte (ignore flag)   db      FR-opcode-91
  --   92 checkmoney    0806C18D 1 word + 1 byte, result -> 800D db      FR-opcode-92
  --   AC opendoor      0806C5D5  2 halfwords (x, y)            ww      FR-opcode-AC
  --   AD closedoor     0806C62D  2 halfwords (x, y)             ww      FR-opcode-AD
  --   AE waitdooranim  0806C689  no reads, SetupNativeScript    (none)  FR-opcode-AE
  --   C5 waitmoncry    0806C541  no reads, SetupNativeScript    (none)  FR-opcode-C5
  [0x3B] = true, [0x5D] = true, [0x85] = true, [0x91] = true,
  [0x92] = true, [0xAC] = true, [0xAD] = true, [0xAE] = true,
  [0xC5] = true,
  -- Chapters 6-7 and Bonus 1-2 (Phase 27).  Same method as above (tools/test_adventure_red_script_widths.py reads the
  -- handlers); no Chapter 6-7 SCRIPT uses them -- the only scripts that decode into them are the two data tables below:
  --   00 nop            08069ED0  no reads                       (none)  FR-opcode-00
  --   95 updatemoneybox 0806C229  three inline bytes (x, y, a flag the handler tests before it redraws the box)  bbb  FR-opcode-95
  --   CA signmsg        0806C7BC  no reads (calls 08069A20)      (none)  FR-opcode-CA
  [0x00] = true, [0x95] = true, [0xCA] = true,
}
-- The rest of the language (whole-game import, 2026-12-22): every other opcode of the cartridge's table ($00-$D4) whose
-- handler was read off the ROM and consumes exactly the bytes given here -- tools/test_adventure_red_script_widths.py reads
-- all of them again.  Left out: $8A setberrytree, $96, $B1, whose FireRed handlers read nothing the retail row describes.
for _, opcode in ipairs({
  0x01, 0x08, 0x0A, 0x0B, 0x0C, 0x0D, 0x0E, 0x10, 0x12, 0x13, 0x14, 0x15, 0x17, 0x1B, 0x1C, 0x1D,
  0x1E, 0x20, 0x22, 0x24, 0x2C, 0x2D, 0x2E, 0x30, 0x37, 0x38, 0x39, 0x3C, 0x3E, 0x3F, 0x40, 0x41,
  0x44, 0x46, 0x48, 0x49, 0x4A, 0x4B, 0x4C, 0x4D, 0x4E, 0x50, 0x52, 0x54, 0x56, 0x58, 0x59, 0x5E,
  0x5F, 0x60, 0x61, 0x62, 0x64, 0x6E, 0x6F, 0x70, 0x71, 0x72, 0x73, 0x74, 0x77, 0x78, 0x7A, 0x7B,
  0x7C, 0x7D, 0x7E, 0x80, 0x81, 0x83, 0x84, 0x87, 0x88, 0x89, 0x8B, 0x8C, 0x8D, 0x8E, 0x90, 0x93,
  0x94, 0x98, 0x9B, 0x9E, 0xA0, 0xA3, 0xA6, 0xA7, 0xA8, 0xA9, 0xAA, 0xAB, 0xAF, 0xB0, 0xB2, 0xB3,
  0xB4, 0xB5, 0xB8, 0xB9, 0xBA, 0xBB, 0xBC, 0xBD, 0xBE, 0xBF, 0xC0, 0xC1, 0xC2, 0xC3, 0xC4, 0xC6,
  0xC7, 0xC8, 0xC9, 0xCB, 0xCC, 0xCD, 0xCE, 0xCF, 0xD0, 0xD1, 0xD2, 0xD3, 0xD4,
}) do VERIFIED[opcode] = true end
-- operand layouts the retail (Emerald) table has wrong or under another name for this cartridge: FireRed's
-- updatemoneybox takes x, y and the flag byte; $CA is signmsg (the retail table calls the slot nop1)
local COMMAND_OVERRIDES = {
  [0x95] = { "updatemoneybox", "bbb" },
  [0xCA] = { "signmsg", "" },
  -- FireRed's own commands in slots the retail (Emerald) table names differently
  [0x2C] = { "initclock", "" },
  [0x74] = { "drawboxtext", "" },
  [0xC7] = { "textcolor", "b" },
  [0xC8] = { "loadhelp", "d" },
  [0xC9] = { "unloadhelp", "" },
  [0xCB] = { "normalmsg", "" },
  [0xCC] = { "comparestat", "bd" },
  [0xD0] = { "setworldmapflag", "w" },
  [0xD3] = { "getbraillestringwidth", "d" },
  [0xD4] = { "bufferitemnameplural", "bww" },
}

local function copyMap(source)
  local result = {}
  for key, value in pairs(source) do result[key] = value end
  return result
end

local commands = {}
local evidence = {}
for opcode = 0, Retail.OPCODE_COUNT - 1 do
  local retail = COMMAND_OVERRIDES[opcode] or Retail.COMMANDS[opcode + 1]
  if VERIFIED[opcode] then
    commands[opcode + 1] = { retail[1], retail[2] }
  else
    commands[opcode + 1] = { ("unknown_$%02X"):format(opcode), nil }
  end
end

local pointerKinds = {
  [0x04] = { "script" },
  [0x05] = { "script" },
  [0x06] = { "script" },
  [0x07] = { "script" },
  [0x0F] = { "text" },
  [0x23] = { "data" },
  [0x4F] = { "movement" },
  [0x50] = { "movement" },
  [0x5C] = { "battle" },
  [0x67] = { "text" },
  [0x78] = { "text" },
  [0x85] = { "text" },
  [0x9B] = { "text" },
  [0xA1] = { "battle" },
  [0xBD] = { "text" },
  [0xBE] = { "text" },
  [0xDB] = { "text" },
  [0xDF] = { "text" },
}

for opcode = 0, Retail.OPCODE_COUNT - 1 do
  local row = commands[opcode + 1]
  evidence[opcode] = {
    opcode = opcode,
    mnemonic = row[1],
    operands = row[2],
    source = VERIFIED[opcode]
      and "Adventure Red opening inventory; retail handler layout agrees"
      or "not reached by Adventure Red opening inventory",
    pointerKinds = pointerKinds[opcode] or {},
  }
end

AdventureRedScriptOps.commands = commands
AdventureRedScriptOps.commandEvidence = evidence
AdventureRedScriptOps.reachableOpcodes = VERIFIED
AdventureRedScriptOps.unresolvedBoundaries = {
  [9044228] = {
    script = 9043662,
    opcode = 0xFF,
    reason = "unknown-opcode; documented opening-slice ROM reference",
  },
}
-- Two Chapter 3-5 script roots that are DATA, not code (Phase 26).  Once the spec learned bufferstring and
-- warpdoor the importer walked into them, decoded garbage as a `pokemart` and read a pointer past the end of
-- the ROM (martLists: GBA read past the end of the ROM: 7F328632), which failed the whole import.
--   S09ABE67 (Route 4 west, object 16): bytes `32 82 32 82 32 85 32 85 32 85 32 86 ... 32 87 ... 90 06 91 06
--     92 06 ...` -- a table of (byte, byte) pairs.  The cache has always held its first two commands; the
--     stop is placed where the cut used to be (the `bufferstring` at 09ABE6C), so nothing changes.
--   S0981990 (Pewter, object 21): the Phase 5 audit already lists it as a data_script; its first byte read
--     as `warpdoor` and the "command" walk contains $F7, which no FireRed table has.  Empty in the cache
--     before, empty now (stop at its first byte).
AdventureRedScriptOps.dataRootStops = {
  [10141292] = {
    script = 10141287,
    opcode = 0x85,
    reason = "data table, not a script (S09ABE67); kept cut where the cache always cut it",
  },
  [9968016] = {
    script = 9968016,
    opcode = 0x3B,
    reason = "data table, not a script (S0981990, Pewter object 21); empty in the cache before and after",
  },
  -- Phase 27: the two Chapter 6-7 roots the importer used to cut at their first byte.  Both are DATA the full
  -- decoder happens to read as commands (nop / signmsg, which the spec did not know until now); they stay empty.
  --   S0955FE3 (Mt. Moon 2F and the hub, object): `00 9D 55 9B 08 | 16 07 00 05 | 64 5D 95 08 | 74 5F 95 08 |
  --     AC 5F 95 08 | AC 5F 95 08 | FF FF ...` -- a 0x089B559D pointer, a word and four 0x0895xxxx pointers, not a script
  --   S09AF284 (Route 24, object): `CA 31 CA 31 ... CD 31 A9 30 ...` -- a table of u16 values (tile ids), not a script
  [9789411] = {
    script = 9789411,
    opcode = 0x00,
    reason = "data (pointer table), not a script (S0955FE3, Mt. Moon object); cached empty before and after",
  },
  [10154628] = {
    script = 10154628,
    opcode = 0xCA,
    reason = "data (u16 table), not a script (S09AF284, Route 24 object); cached empty before and after",
  },
}
-- the importer's walk stops at the two data roots; the audit's FULL decode (which builds its own spec from
-- unresolvedBoundaries) must not, so it can still see them run into an out-of-table opcode and call them data
local strictBoundaries = copyMap(AdventureRedScriptOps.unresolvedBoundaries)
for at, row in pairs(AdventureRedScriptOps.dataRootStops) do strictBoundaries[at] = row end

AdventureRedScriptOps.spec = {
  commands = commands,
  trainerBattleLength = copyMap(Retail.TRAINER_BATTLE_LENGTH),
  trainerBattleScriptSlot = copyMap(Retail.TRAINER_BATTLE_SCRIPT_SLOT),
  trainerBattleCantSlot = copyMap(Retail.TRAINER_BATTLE_CANT_SLOT),
  terminators = copyMap(Retail.TERMINATORS),
  warpYield = copyMap(Retail.WARP_YIELD),
  unresolvedBoundaries = strictBoundaries,
}

return AdventureRedScriptOps
