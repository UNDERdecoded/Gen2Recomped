-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX ROUND 7 FOR THE CACHE (needs a cacheVersion bump - STORY owns the number): THE BATTLE
-- TRANSITIONS' TABLE. No love.* here.
--
-- start.dol, the battle start from the field (0x8020DAD0, natives 102 / 152 and Battle Mode's
-- 0x80069A60): the battle row (0x38 bytes, common_rel r13 - 0x78CC) +0x10 is a u32 index into
-- the transition table (0x80375980, 12-byte rows, count u32 at r13 - 0x7B00):
--   +0x00 u8  1 = copy the field's last frame into a texture first (0x801C432C, an EFB copy)
--   +0x02 u16 a sound started with it (0x80166AB8 (id, 0, 0)), 0 = none
--   +0x04 f32 the transition's own timer (fade record +0x14; seconds)
--   +0x08 u32 the setter that installs the per-frame draw callback (fade record +0x0C)
-- then 0x801C4164 (9, setter, copy, 1.0, timer): fade type 9 = mode 4 (held until the battle's
-- first frame sets type 8 = a 1.0 s timer that the callbacks read as the REVEAL progress).
-- Written: colosseum_fx7.lua = { version, rows = { [i] = { copy, sound, time, setter } },
--   battles = { [battle row] = transition index } }.

local M = {}
M.PATH = "data/generated/colosseum_fx7.lua"
M.VERSION = 1
M.TABLE = 0x80375980   -- the transition rows (start.dol)
M.COUNT = -0x7B00      -- their count: u32 at r13 + this
M.ROW = 0x0C
M.BATTLE_FIELD = 0x10  -- the battle row's transition index

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- the DOL's table -> rows (pure; dol = start.dol bytes)
function M.rows(dol)
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r13 = require("src.colosseum.Round46Import").r13(dol)
  local co = r13 and UL.offsetOf(secs, r13 + M.COUNT)
  local n = co and u32(dol, co) or 0
  local to = UL.offsetOf(secs, M.TABLE)
  local rows = {}
  if not to or n <= 0 or n > 64 then return rows, 0 end
  local f32 = require("src.colosseum.battle.fx.Fx4Import").f32
  for i = 0, n - 1 do
    local o = to + i * M.ROW
    local t = f32(dol, o + 4)
    rows[i] = { copy = byte(dol, o + 1), sound = u16(dol, o + 2), time = t and math.floor(t * 10000 + 0.5) / 10000,
      setter = u32(dol, o + 8) }
  end
  return rows, n
end

function M.build(imp)
  local doc = { version = M.VERSION, rows = {}, battles = {}, counts = { rows = 0, battles = 0 } }
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if okD and type(dol) == "string" then
    local rows, n = M.rows(dol)
    doc.rows, doc.counts.rows = rows, n
  end
  local rel = imp.commonRel
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local B = require("src.colosseum.BattleImport")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  local s = m and m.raw
  if not (tabs and s) then return doc end
  local off, bn = Rel.table(m, tabs, B.SLOT.battles)
  if off and bn and bn > 0 and bn < 20000 and off + bn * B.ROW.battles <= #s then
    for i = 0, bn - 1 do
      local v = u32(s, off + i * B.ROW.battles + M.BATTLE_FIELD)
      if v and v < 64 then doc.battles[i] = v; doc.counts.battles = doc.counts.battles + 1 end
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.fx7 = doc.counts.battles end
  return doc
end

return M
