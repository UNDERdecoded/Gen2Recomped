-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE-WIN FLAG TABLE AT IMPORT (story round 77, cacheVersion 76).
-- No love.* here. common_rel r13 - 0x789C (count r13 - 0x78A0): 8-byte rows, u16 flag, u16 0, u32 a trainer's NAME id.
-- start.dol 0x8020DAD0 (after a won battle): the battle row's side-1 trainer (0x8020E068(row, 1) = row +0x18 + 8),
-- its trainer row (0x801FCCC4, r13 - 0x78FC, 0x34 bytes) +0x08 = the name id (0x801FCC7C), looked up in this table
-- (0x80261388); a found row's flag is set (0x80261444 -> 0x80190528). The trainer talk (0x8018A21C) reads the same
-- rows for message variable 0x59.
-- Written: colosseum_battlewin77.lua = { win = { [name id] = flag }, names = { [trainer id] = name id }, counts }.

local B = {}
B.PATH = "data/generated/colosseum_battlewin77.lua"
B.R13 = 0x80480820
B.SLOT_WIN, B.SLOT_TRAINERS = B.R13 - 0x789C, B.R13 - 0x78FC
B.WIN_ROW, B.TRAINER_ROW = 8, 0x34

local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function B.build(rel)
  local doc = { version = 2, win = {}, names = {}, rows = {}, counts = { rows = 0, flags = 0, trainers = 0 } } -- story78: version 2 keeps every row by index (rows)
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, B.SLOT_WIN)
  if off and n and n > 0 and n < 4096 and off + n * B.WIN_ROW <= #rel then
    doc.counts.rows = n
    for i = 0, n - 1 do
      local o = off + i * B.WIN_ROW
      local flag, name = u16(rel, o), u32(rel, o + 4)
      doc.rows[i] = { flag or 0, name or 0 } -- story78: by index = a room character row's +0x08 (0x8018A1FC: the speaker's name, field/Speaker78)
      -- 0x80261388 returns the FIRST row with the name: a later duplicate is never read
      if flag and flag > 0 and name and name > 0 and not doc.win[name] then doc.win[name] = flag; doc.counts.flags = doc.counts.flags + 1 end
    end
  end
  local toff, tn = Rel.table(m, tabs, B.SLOT_TRAINERS)
  if toff and tn and tn > 0 and tn < 4096 and toff + tn * B.TRAINER_ROW <= #rel then
    for i = 0, tn - 1 do
      local name = u32(rel, toff + i * B.TRAINER_ROW + 8)
      if name and name > 0 then doc.names[i] = name; doc.counts.trainers = doc.counts.trainers + 1 end
    end
  end
  return doc
end

function B.write(imp)
  local doc = B.build(imp.commonRel)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.battleWin77 = doc.counts.flags
  return doc
end

return B
