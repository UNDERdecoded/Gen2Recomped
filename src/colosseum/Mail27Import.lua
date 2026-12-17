-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA'S E-MAILS AND THE WORLD MAP'S PLACES AT IMPORT (round 27, cacheVersion 27).
-- No love.* here. Both tables live in small REL modules whose prologs store
-- them into start.dol's globals (RelModule.prologTables; the count through
-- the slot - 4), FORMATS.md "The e-mails" and "The world map's places":
--   E-MAILS (common.fsys "mail", type 0x1C; r13 - 0x7984 = 0x80478E9C, the
--     count at r13 - 0x7988; 0x2C-byte rows, read by start.dol 0x801D1338 ..
--     0x801D1620):
--     +0x00 u8  a condition kind (0x801D158C; 0..6, 0xFF none)
--     +0x01 u8  a comparison (0x801D142C; the automatic mails' test 0x801D2764)
--     +0x04 u16 / +0x06 u16 / +0x08 u16  the automatic mails' operands
--     +0x0C u32 / +0x10 u32 / +0x14 u32  three pda_menu text ids (sender,
--               subject, body - the roles RECONSTRUCTED from the texts' look)
--     +0x18 u32 an attachment word (3 rows)
--     +0x1C u32  (0x801D1548)
--     +0x20 u32 the flag SET when the mail is read (0x801D228C -> 0x80190528)
--     +0x24 u32 a common-script function run when read (0x0596xxxx; 0x800F7434)
--     +0x28 u32 (0x801D147C -> 0x8012BAD0 with the mail's id)
--   WORLD MAP PLACES (world_map.fsys "worldmap_menu_rel"; r13 - 0x7A44 =
--     0x80478DDC, the count at r13 - 0x7A48; 16-byte rows, read by
--     0x80025730 when the map opens):
--     +0x00 u32 the flag that SHOWS the place (0 = always; 0x801902E0 = native
--               81's test) - the map's unlock rule, from code
--     +0x04 u32 the floor (room id) travelled to; the cursor starts on the row
--               whose floor is the current one
--     +0x08 u32 the map model's part id (shown / hidden by 0x8005D8F8)
--     +0x0C u32 (not read here)
--     0x80025730 also: floor 0x66 with flag 0x45D set goes to floor 0x7B; the
--     current floor itself, or 0x7A from 0x0F / 0x0F from 0x7A, is no journey.
--   MAP NEIGHBOURS (r13 - 0x7A2C, count r13 - 0x7A30; 12-byte rows: u8 a
--     direction, u32 from part, u32 to part) - kept for the cursor (not used).
-- Written: colosseum_mail27.lua = { mails = { [id] = row }, places = { rows },
--   links = { rows }, special = { from, flag, to }, counts }

local M = {}
M.PATH = "data/generated/colosseum_mail27.lua"
M.MAIL_SLOT = 0x80478E9C   -- r13 - 0x7984
M.PLACE_SLOT = 0x80478DDC  -- r13 - 0x7A44
M.LINK_SLOT = 0x80478DF4   -- r13 - 0x7A2C
M.MAIL_ROW, M.PLACE_ROW, M.LINK_ROW = 0x2C, 0x10, 0x0C
M.MAIL_REL, M.MAP_REL = "mail", "worldmap_menu_rel"
-- 0x80025730's special rows (from code): a floor that becomes another once a flag is set,
-- and the pair of floors that are one place
M.SPECIAL = { from = 0x66, flag = 0x45D, to = 0x7B }
M.SAME = { { 0x7A, 0x0F } }

local function u8(s, o) return string.byte(s, o + 1) end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

local function tableOf(rel, slot, rowSize, cap)
  if type(rel) ~= "string" then return nil end
  local Rel = require("src.colosseum.RelModule")
  local ok, m = pcall(Rel.parse, rel)
  if not ok or not m then return nil end
  local tabs = Rel.prologTables(m)
  if not tabs then return nil end
  local off, n = Rel.table(m, tabs, slot)
  if not off or not n or n <= 0 or n > cap or off + n * rowSize > #rel then return nil end
  return off, n
end

function M.mailRow(s, o)
  return { cond = u8(s, o), cmp = u8(s, o + 1), a = u16(s, o + 4), b = u16(s, o + 6), c = u16(s, o + 8),
    sender = u32(s, o + 0x0C), subject = u32(s, o + 0x10), body = u32(s, o + 0x14), attach = u32(s, o + 0x18),
    w1c = u32(s, o + 0x1C), flag = u32(s, o + 0x20), script = u32(s, o + 0x24), w28 = u32(s, o + 0x28) }
end

function M.placeRow(s, o)
  return { flag = u32(s, o), floor = u32(s, o + 4), part = u32(s, o + 8), w0c = u32(s, o + 12) }
end

function M.build(mailRel, mapRel)
  local doc = { version = 1, mails = {}, places = {}, links = {}, special = M.SPECIAL, same = M.SAME,
    counts = { mails = 0, places = 0, links = 0 } }
  local o, n = tableOf(mailRel, M.MAIL_SLOT, M.MAIL_ROW, 1024)
  if o then
    for i = 0, n - 1 do doc.mails[i] = M.mailRow(mailRel, o + i * M.MAIL_ROW) end
    doc.counts.mails = n
  end
  o, n = tableOf(mapRel, M.PLACE_SLOT, M.PLACE_ROW, 256)
  if o then
    for i = 0, n - 1 do doc.places[i + 1] = M.placeRow(mapRel, o + i * M.PLACE_ROW) end
    doc.counts.places = n
  end
  o, n = tableOf(mapRel, M.LINK_SLOT, M.LINK_ROW, 1024)
  if o then
    for i = 0, n - 1 do
      local r = o + i * M.LINK_ROW
      doc.links[i + 1] = { dir = u8(mapRel, r), from = u32(mapRel, r + 4), to = u32(mapRel, r + 8) }
    end
    doc.counts.links = n
  end
  return doc
end

-- FieldImport.collect: keep the two modules when their archives pass by
function M.collect(imp, fs, archive)
  if archive == "common" and not imp.mailRel27 then
    local e = fs:find(M.MAIL_REL, 0x1C)
    if e then local ok, s = pcall(fs.read, fs, e); if ok then imp.mailRel27 = s end end
  elseif archive == "world_map" and not imp.mapRel27 then
    local e = fs:find(M.MAP_REL, 0x1C)
    if e then local ok, s = pcall(fs.read, fs, e); if ok then imp.mapRel27 = s end end
  end
end

function M.write(imp)
  local doc = M.build(imp.mailRel27, imp.mapRel27)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.mails27 = doc.counts.mails
  imp.stats.places27 = doc.counts.places
  imp.mailRel27, imp.mapRel27 = nil, nil
  return doc
end

return M
