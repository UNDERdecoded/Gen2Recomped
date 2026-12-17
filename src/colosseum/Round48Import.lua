-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 48 FOR THE CACHE (cacheVersion 59): THE COLOSSEUM CHALLENGES' PRESENTATION IN BATTLE.
--
-- No love.* here. What start.dol's battle does before the trainers come out (the battle's phase
-- list 0x80375BB4..: 0x8020D784, 0x8020D698, 0x8020C15C (this one), 0x8020D1FC (the sides),
-- 0x8020CA98 (the send-outs)):
--   * the battle start (0x801EFA08) asks the battle's FIELD row for +0x10 (battle accessor kind
--     0x12 -> 0x8020DD44 -> field accessor 7) and starts it in the music call's second slot
--     (0x801659FC (id, 1000, 255) = 0x80165A44 r6 0, native 105's path): the colosseums' crowd
--     loops (effect rows 0x3D6..0x3DB on the USA disc);
--   * the LOAD step 0x8020C840 loads onto the foe trainer's handler: the BATTLE row's +0x14
--     (0x8020DFC0) and the field row's +0x08 (accessor kind 0x10 -> field accessor 5), both
--     kind-4 numbers of the event table 0x803727C8 (WzxFormat.TABLE: +0x00 the wzx archive);
--     with the battle KIND row's +0x17 set (accessor kind 0x33 -> 0x8020E488 -> 0x8020E260)
--     one of the list 0x80375970 (u16 numbers, count = the byte r13 - 0x7B08) picked at random
--     (0x800E0C54 mod count);
--   * the PLAY step 0x8020C15C: when the field has +0x08, both sequences start together
--     (0x801DA9E8: the round's name and the colosseum's fly-over), the step waits while the
--     fly-over plays (0x801DA94C; a frame each, 0x800F0308), then the kind-row pick (same
--     wait), then the round's name; the A button (pad bit 0x20 through 0x80103BA8, read only
--     when no fade runs) skips: fade out (0x801C41C8 (3, ..) + 0x801C40F0 (1)), the sequences
--     stopped (0x801DA9B4), the fade back in after the next part (0x801C41C8 (2, ..));
--     then the battle's MUSIC (accessor kind 0x11 -> 0x8020DD80: the battle row's song
--     (0x8020E008), else the field row's +0x0C, ...) through 0x80165A20 (song, 0, 0xFF).
-- Written: colosseum_round48.lua = { version,
--   battles = { [battle] = archive of +0x14 }, battleNums = { [battle] = +0x14 },
--   fields = { [field] = { intro = archive, introNum, song = +0x0C, crowd = +0x10 } },
--   kinds = { [kind] = +0x17 }, enter = { archives of the 0x80375970 list }, enterNums = {..} }

local M = {}
M.PATH = "data/generated/colosseum_round48.lua"
M.VERSION = 1
M.ENTER_LIST = 0x80375970   -- the trainer-entrance list (u16 kind-4 numbers)
M.ENTER_COUNT = -0x7B08     -- its count: a byte at r13 + this
M.KIND_SLOT, M.KIND_ROW = -0x78DC, 0x20 -- the battle kind table (common_rel, r13 slot)

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- a kind-4 number -> the wzx archive id (the event table row's +0x00)
function M.archiveOf(dol, secs, num)
  if not (num and num > 0 and num < 0x400) then return nil end
  local UL = require("src.colosseum.UiLayout")
  local W = require("src.colosseum.WzxFormat")
  local o = UL.offsetOf(secs, W.TABLE + num * 0x0C)
  local a = o and u32(dol, o)
  return (a and a > 0 and a < 0x10000) and a or nil
end

function M.build(imp)
  local doc = { version = M.VERSION, battles = {}, battleNums = {}, fields = {}, kinds = {}, enter = {}, enterNums = {},
    counts = { battles = 0, fields = 0, kinds = 0, enter = 0 } }
  local rel = imp.commonRel
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if not (okD and type(dol) == "string" and type(rel) == "string") then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local Rel = require("src.colosseum.RelModule")
  local B = require("src.colosseum.BattleImport")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  local s = m and m.raw
  if not (tabs and s) then return doc end
  local R13 = B.SLOT.battles + 0x78CC
  local function rows(slot, size)
    local off, n = Rel.table(m, tabs, slot)
    if not off or not n or n <= 0 or n > 20000 or off + n * size > #s then return nil end
    return off, n
  end
  -- the battle rows' +0x14
  local bo, bn = rows(B.SLOT.battles, B.ROW.battles)
  if bo then
    for i = 0, bn - 1 do
      local v = u32(s, bo + i * B.ROW.battles + 0x14)
      if v and v > 0 then
        doc.battleNums[i] = v
        doc.battles[i] = M.archiveOf(dol, secs, v) or false
        doc.counts.battles = doc.counts.battles + 1
      end
    end
  end
  -- the field rows' +0x08 / +0x0C / +0x10
  local fo, fnum = rows(B.SLOT.fields, B.ROW.fields)
  if fo then
    for i = 0, fnum - 1 do
      local o = fo + i * B.ROW.fields
      local intro, song, crowd = u32(s, o + 0x08), u32(s, o + 0x0C), u32(s, o + 0x10)
      if (intro or 0) > 0 or (song or 0) > 0 or (crowd or 0) > 0 then
        doc.fields[i] = { introNum = intro, intro = M.archiveOf(dol, secs, intro) or false, song = song, crowd = crowd }
        doc.counts.fields = doc.counts.fields + 1
      end
    end
  end
  -- the battle kind rows' +0x17
  local ko, kn = rows(R13 + M.KIND_SLOT, M.KIND_ROW)
  if ko then
    for i = 0, kn - 1 do
      doc.kinds[i] = byte(s, ko + i * M.KIND_ROW + 0x17 + 1) or 0
      doc.counts.kinds = doc.counts.kinds + 1
    end
  end
  -- the trainer-entrance list (start.dol)
  local r13 = require("src.colosseum.Round46Import").r13(dol)
  local co = r13 and UL.offsetOf(secs, r13 + M.ENTER_COUNT)
  local n = co and byte(dol, co + 1) or 0
  local lo = UL.offsetOf(secs, M.ENTER_LIST)
  if lo and n > 0 and n < 32 then
    for k = 0, n - 1 do
      local v = u16(dol, lo + 2 * k)
      doc.enterNums[#doc.enterNums + 1] = v
      doc.enter[#doc.enter + 1] = M.archiveOf(dol, secs, v) or false
    end
    doc.counts.enter = n
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.round48 = doc.counts.battles end
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
