-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-5 (-- xdpost5): THE BATTLE CD TABLE (xdre41: hooked into XdImport since cache 41 - the
-- cache build calls build(commonRel) and writes PATH as { bcd41 = ... }). No game data here: everything is read from the player's disc.
-- FROM CODE (start.dol USA): common_rel's table in DOL slot 0x804E89D4 (r13 - 0x744C; the row count in the slot before
-- it, r13 - 0x7450), 0x3C-byte rows by CD number; the getters 0x8028C010 .. 0x8028C3D4 read:
--   +0x00 u8  group bits (0x40 / 0x80: which of the REALGAM TOWER BATTLE CD shops 0x10 .. 0x12 stocks it - 0x80063334)
--   +0x01 u8  the TURN LIMIT (0x8028C394; the battle's turn check 0x801EF240 / 0x80209480: turns > limit -> it ends)
--   +0x02 u8  the style (1 single, 2 double; 0x8028C354 -> the CD state +0x16, 0x801F18C0)
--   +0x04 u16 the battle field (0x8020CA8C: battle kinds 14 (the CD battle) and 15 (the sim) take it over the row's)
--   +0x08 u16 / +0x0A u16 the player's side {deck, trainer} (0x8028C314), +0x0C / +0x0E the foe's (0x8028C2D4)
--   +0x10 u32 the title id (0x8028C294), +0x14 / +0x18 u32 the description ids (0x8028C254 / 0x8028C214)
--   +0x1C u32 the CLEARED flag (0x8028C06C; 0x8028C010 tests it for the menu's mark, 0x8005D018)
-- USA disc: 68 rows; row 0 = the opening sim (Virtual 1 / 2), rows 1 .. 50 the CDs (Virtual 2n+1 "VdiskNN_p" vs 2n+2
-- "VdiskNN_e"), 51 .. 55 empty, 56 .. 67 the HQ LAB's BATTLE SIM lessons (Virtual 103 .. "TutorNN").
-- Written: xd_bcd41.lua = { bcd41 = { rows = { [n] = { group, turns, style, field, pDeck, pTrainer, fDeck, fTrainer,
--   title, desc, cond, flag } }, count, lessons = { [0..] = CD row (0 = EXIT) }, lessonCount } }

local B = {}

B.PATH = "data/generated/xd_bcd41.lua"
B.SLOT, B.ROW = 0x804E89D4, 0x3C
B.LESSON_SLOT = 0x804E8804 -- xdpost5: the BATTLE SIM lesson list (u16 rows of this table)

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- (pure) one 0x3C-byte row at file offset o
function B.row(s, o)
  if #s < o + B.ROW then return nil end
  return { group = byte(s, o + 1), turns = byte(s, o + 2), style = byte(s, o + 3), field = u16(s, o + 4),
    pDeck = u16(s, o + 8), pTrainer = u16(s, o + 0x0A), fDeck = u16(s, o + 0x0C), fTrainer = u16(s, o + 0x0E),
    title = u32(s, o + 0x10), desc = u32(s, o + 0x14), cond = u32(s, o + 0x18), flag = u32(s, o + 0x1C) }
end

-- (pure) rows from a table at offset off, n rows
function B.rows(s, off, n)
  local out = {}
  for i = 0, n - 1 do out[i] = B.row(s, off + i * B.ROW) end
  return out
end

function B.build(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil, "common_rel not parsed" end
  local off, n = Rel.table(m, Rel.prologTables(m), B.SLOT)
  if not off or not n or n <= 0 or n > 512 or off + n * B.ROW > #commonRel then return nil, "no BATTLE CD table" end
  local out = { rows = B.rows(commonRel, off, n), count = n }
  -- the HQ LAB's BATTLE SIM lesson list (40.57 = 0x8005EEC8: r13 - 0x761C, count r13 - 0x7620): u16 CD-table rows,
  -- the last entry 0 = the EXIT row (0x8005CE2C: label 57038; picking it returns -1). USA disc: 56 .. 67, 0.
  local lo, ln = Rel.table(m, Rel.prologTables(m), B.LESSON_SLOT)
  if lo and ln and ln > 0 and ln <= 64 and lo + 2 * ln <= #commonRel then
    out.lessons = {}
    for i = 0, ln - 1 do out.lessons[i] = u16(commonRel, lo + 2 * i) end
    out.lessonCount = ln
  end
  return out
end

return B
