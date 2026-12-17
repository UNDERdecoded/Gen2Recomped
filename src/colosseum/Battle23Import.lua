-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT MAKES A BATTLE SINGLE OR DOUBLE, AT IMPORT (round 23, cacheVersion 22).
-- No love.* here. Round 18 read the battle row's byte +0x02 as "double"; round
-- 22 found native 102 using it for the whiteout. start.dol answers it
-- (FORMATS.md "Battle styles"):
--   * the battle row's byte +0x01 is an index into the BATTLE STYLE table
--     (common_rel's prolog stores it at r13 - 0x791C, count through
--     r13 - 0x7920; 8-byte rows, read by 0x8020E204). The battle setup's
--     debug editor (0x80006908) edits +0x01 against that table's names.
--   * a style row: +0x00 u8 trainers per side, +0x01 u8 the party size,
--     +0x02 u8 POKeMON each trainer sends out, +0x04 u32 the style's name id.
--     0x8020E124 multiplies +0x00 by +0x02: the POKeMON in play per side.
-- Written: colosseum_battle23.lua = { styles = { [i] = { trainers, party, out, name } },
--   battles = { [battle id] = style index }, counts }

local B = {}
B.PATH = "data/generated/colosseum_battle23.lua"
local R13 = 0x80480820
B.SLOT = { styles = R13 - 0x791C, battles = R13 - 0x78CC }
B.ROW = { styles = 8, battles = 0x38 }

local function u8(s, o) return string.byte(s, o + 1) end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function B.build(rel)
  local doc = { version = 1, styles = {}, battles = {}, counts = { styles = 0, battles = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local so, sn = Rel.table(m, tabs, B.SLOT.styles)
  if so and sn and sn > 0 and sn < 64 and so + sn * B.ROW.styles <= #rel then
    for i = 0, sn - 1 do
      local o = so + i * B.ROW.styles
      doc.styles[i] = { trainers = u8(rel, o), party = u8(rel, o + 1), out = u8(rel, o + 2), name = u32(rel, o + 4) }
    end
    doc.counts.styles = sn
  end
  local bo, bn = Rel.table(m, tabs, B.SLOT.battles)
  if bo and bn and bn > 0 and bn < 8192 and bo + bn * B.ROW.battles <= #rel then
    for i = 0, bn - 1 do doc.battles[i] = u8(rel, bo + i * B.ROW.battles + 1) end
    doc.counts.battles = bn
  end
  return doc
end

function B.write(imp)
  local doc = B.build(imp.commonRel)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.styles23 = doc.counts.styles
  return doc
end

return B
