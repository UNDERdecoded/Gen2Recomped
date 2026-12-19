-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DOOR TABLE AT IMPORT (round 23, cacheVersion 22).
-- No love.* here. Native 96 (room, door, state; start.dol 0x80116958) indexes
-- one global table of 0x18-byte rows that common_rel's prolog stores at
-- r13 - 0x7954 (its count word through r13 - 0x7958). FORMATS.md "Doors":
--   +0x00 s8  the open clip      +0x01 s8 the close clip
--   +0x02 s8  the opened clip    +0x03 s8 the closed clip (instant states)
--   +0x07 u8  the kind (1 / 3: the open flag is restored at the floor load,
--             2: always closed at the load)
--   +0x0A s16 the COLLISION OBJECT the door hides when it opens (native
--             118's list, -1 = none)
--   +0x0C u16 the room id
--   +0x0E u16 the door's OPEN FLAG (set on open, cleared on close)
--   +0x10 u16 a flag an animated open needs (0 = none): unset -> stays shut
--   +0x14 u32 the door model's file id
-- Written: colosseum_door23.lua = { doors = { [door id] = row }, count }

local D = {}
D.PATH = "data/generated/colosseum_door23.lua"
D.SLOT = 0x80480820 - 0x7954 -- the table; Rel.table reads the count through slot - 4
D.ROW = 0x18

local function u8(s, o) return string.byte(s, o + 1) end
local function s8(s, o) local v = string.byte(s, o + 1); return v and (v >= 128 and v - 256 or v) end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function s16(s, o) local v = u16(s, o); return v and (v >= 32768 and v - 65536 or v) end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- one row from raw bytes at offset o (0-based)
function D.row(s, o)
  return { open = s8(s, o), close = s8(s, o + 1), opened = s8(s, o + 2), closed = s8(s, o + 3), kind = u8(s, o + 7),
    obj = s16(s, o + 0x0A), room = u16(s, o + 0x0C), flag = u16(s, o + 0x0E), req = u16(s, o + 0x10), model = u32(s, o + 0x14),
    clip5 = s8(s, o + 5), clip6 = s8(s, o + 6), joint = u8(s, o + 8) } -- models r5: native 97's extra clips (mode 0x04 / 0x08) and the pass-through joint (0x80116470)
end

function D.build(rel)
  local doc = { version = 1, doors = {}, count = 0 }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, D.SLOT)
  if not off or not n or n <= 0 or n > 4096 or off + n * D.ROW > #rel then return doc end
  for i = 0, n - 1 do doc.doors[i] = D.row(rel, off + i * D.ROW) end
  doc.count = n
  pcall(function() require("src.colosseum.models.DoorArea15").annotate(doc, rel, m, tabs) end) -- models r15: each row's open-flag AREA (the flag table's bits 6-7; models/DoorArea15)
  return doc
end

function D.write(imp)
  local doc = D.build(imp.commonRel)
  imp:_write(D.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.doors23 = doc.count
  return doc
end

return D
