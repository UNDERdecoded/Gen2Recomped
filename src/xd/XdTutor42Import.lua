-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-REIMPORT-42 (-- xdre42, cache 42): THE MOVE TUTOR's table (M3_cave_1F_2 baba1 "TEACHER LADY",
-- natives 40.65 / 40.66 / 40.69 / 40.79, XD-CUTSCENES-14 CKPT 2). No game data here: read from the player's disc.
-- FROM CODE (start.dol USA): the rows live in common_rel; its prolog stores their address in DOL slot 0x804E87EC
-- (r13 - 0x7634) and the row count's address in the slot before it (0x804E87E8, r13 - 0x7638). 0x8005E414 (the list
-- window's builder) walks them, 0xC bytes each:
--   +0x00 u16 the move id (copied into the list rows [r13 - 0x5548])
--   +0x04 u32 a STORY MILESTONE row (r13 - 0x74E4 = slot 0x804E893C, xd_r8 milestones): the row is offered only when
--             story value 0x3C4 (0x801A0364(0x3C4)) >= that milestone's +0x08 value
--   +0x08 u32 the TAUGHT flag id (0x801A02F0 -> the list row's taught byte; 40.66 sets it)
-- USA disc: 12 rows (MIMIC .. SELFDESTRUCT), flags 0x6C7 .. 0x6D2.
-- Written: xd_tutor42.lua = { tutor42 = { rows = { [1..n] = { move, milestone, flag } }, count } }

local T = {}

T.PATH = "data/generated/xd_tutor42.lua"
T.SLOT, T.ROW = 0x804E87EC, 0x0C
T.ON = os.getenv("XDRE42TUTOR") ~= "0"

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- (pure) n rows at file offset off
function T.rows(s, off, n)
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * T.ROW
    if #s < o + T.ROW then break end
    out[#out + 1] = { move = u16(s, o), milestone = u32(s, o + 4), flag = u32(s, o + 8) }
  end
  return out
end

function T.build(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil, "common_rel not parsed" end
  local off, n = Rel.table(m, Rel.prologTables(m), T.SLOT)
  if not off or not n or n <= 0 or n > 64 or off + n * T.ROW > #commonRel then return nil, "no move tutor table" end
  local rows = T.rows(commonRel, off, n)
  return { rows = rows, count = #rows }
end

function T.finish(imp, commonRel)
  local t, why = T.build(commonRel)
  if not t then imp.log[#imp.log + 1] = "xdre42 tutor42: " .. tostring(why); return nil end
  imp:_write(T.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize({ tutor42 = t }) .. "\n")
  return t
end

-- the run side: the table, or nil (a cache before 42)
function T.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, T.PATH)
  v = ok and type(v) == "table" and v.tutor42 or nil
  return type(v) == "table" and type(v.rows) == "table" and v or nil
end

return T
