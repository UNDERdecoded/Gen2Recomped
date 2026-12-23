-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TREASURE BOXES AND PRIZE MONEY TABLES AT IMPORT (round 25, cacheVersion 25).
-- No love.* here. All read from common_rel (prolog-stored tables, Rel.table
-- reads each count through slot - 4). FORMATS.md "Treasure boxes" and
-- "Prize money":
--   BOXES (r13 - 0x7964, 0x1C-byte rows; the floor load 0x80112FEC):
--     +0x00 u8  bits 5-7 the box MODEL kind (1 / 2 / 3 -> character file ids
--               0x377 / 0x378 / 0x379), bits 2-4 how the content is given
--               (0x80115E6C: 1 an item with a "found" line, 4 an item with
--               no "found" line, 2 money, 3 an e-file)
--     +0x01 u8  the quantity        +0x02 s16 the angle (degrees)
--     +0x04 u16 the room id         +0x06 u16 the TAKEN flag
--     +0x08 u16 a NEEDED flag (0 = none)
--     +0x0C u32 the content (an item in the scripts' numbering, or money)
--     +0x10 f32 x / y / z
--   TRAINER CLASSES (r13 - 0x7904, 0x0C-byte rows; 0x801FBD58): +0x00 u16
--     the class's base PAY.
--   BATTLE KINDS (r13 - 0x78DC, 0x20-byte rows; 0x8020E488): +0x04 u8 the
--     battle flag 0x20 (items allowed: the AI's item roll needs it), +0x0A u8 the
--     battle flag 0x26 (non-zero: the prize goes to the Colosseum's running
--     total, flag 0xA9E, instead of the wallet), +0x09 u8 flag 0x25.
--   BATTLES (r13 - 0x78CC, 0x38): +0x00 u8 the battle's KIND.
--   TRAINERS (r13 - 0x78FC, 0x34): +0x02 u16 the trainer's CLASS, +0x14 u16 x8
--     the trainer's ITEMS (0x801F9CBC puts each into the side's bag, one of
--     each, at the battle's start; accessor field 6).
-- Written: colosseum_box25.lua = { boxes = { [i] = row }, pay = { [class] = n },
--   kinds = { [kind] = { f25, f26 } }, battleKind = { [battle] = kind },
--   trainerClass = { [trainer] = class }, trainerItems = { [trainer] = { ids } }, counts }

local M = {}
M.PATH = "data/generated/colosseum_box25.lua"
local R13 = 0x80480820
M.SLOT = { boxes = R13 - 0x7964, pay = R13 - 0x7904, kinds = R13 - 0x78DC, battles = R13 - 0x78CC, trainers = R13 - 0x78FC }
M.ROW = { boxes = 0x1C, pay = 0x0C, kinds = 0x20, battles = 0x38, trainers = 0x34 }
M.MODEL_FILE = { [1] = 0x377, [2] = 0x378, [3] = 0x379 }

local function u8(s, o) return string.byte(s, o + 1) end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function s16(s, o) local v = u16(s, o); return v and (v >= 32768 and v - 65536 or v) end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
local function q(v) return v and math.floor(v * 1000 + 0.5) / 1000 or 0 end

-- one box row from raw bytes at offset o (0-based)
function M.boxRow(s, o)
  local b0 = u8(s, o)
  return { model = math.floor(b0 / 32) % 8, give = math.floor(b0 / 4) % 8, qty = u8(s, o + 1), angle = s16(s, o + 2),
    room = u16(s, o + 4), taken = u16(s, o + 6), need = u16(s, o + 8), item = u32(s, o + 0x0C),
    x = q(f32(s, o + 0x10)), y = q(f32(s, o + 0x14)), z = q(f32(s, o + 0x18)) }
end

function M.build(rel)
  local doc = { version = 1, boxes = {}, pay = {}, kinds = {}, battleKind = {}, trainerClass = {}, trainerItems = {},
    counts = { boxes = 0, pay = 0, kinds = 0, battles = 0, trainers = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local function rows(key, cap)
    local off, n = Rel.table(m, tabs, M.SLOT[key])
    if not off or not n or n <= 0 or n > cap or off + n * M.ROW[key] > #rel then return nil end
    doc.counts[key] = n
    return off, n
  end
  local o, n = rows("boxes", 4096)
  if o then for i = 0, n - 1 do doc.boxes[i] = M.boxRow(rel, o + i * M.ROW.boxes) end end
  o, n = rows("pay", 1024)
  if o then for i = 0, n - 1 do doc.pay[i] = u16(rel, o + i * M.ROW.pay) end end
  o, n = rows("kinds", 256)
  if o then for i = 0, n - 1 do local r = o + i * M.ROW.kinds; doc.kinds[i] = { f20 = u8(rel, r + 4), f24 = u8(rel, r + 8), f25 = u8(rel, r + 9), f26 = u8(rel, r + 0x0A) } end end -- r90: + f24 (flag 0x24, the EXP gate; Battle19.expAllowed90)
  o, n = rows("battles", 8192)
  if o then for i = 0, n - 1 do doc.battleKind[i] = u8(rel, o + i * M.ROW.battles) end end
  o, n = rows("trainers", 8192)
  if o then
    for i = 0, n - 1 do
      local r = o + i * M.ROW.trainers
      doc.trainerClass[i] = u16(rel, r + 2)
      local items = {}
      for k = 0, 7 do local v = u16(rel, r + 0x14 + 2 * k); if v and v > 0 then items[#items + 1] = v end end
      if #items > 0 then doc.trainerItems[i] = items end
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.boxes25 = doc.counts.boxes
  return doc
end

return M
