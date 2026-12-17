-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TRAINER AI'S TABLES, AT IMPORT (round 24, cacheVersion 24).
-- No love.* here. Found in start.dol (FORMATS.md "The trainer AI"):
--   * 0x801F923C (a side's turn): the trainer row's u16 +0x06 (field 2 of the
--     accessor 0x801FB1C0) non-zero -> the AI (0x802342CC); zero -> the
--     player's input. So +0x06 is the trainer's AI PROFILE index.
--   * AI PROFILES: 0x28-byte rows, common_rel's prolog stores them at
--     r13 - 0x78EC (count through r13 - 0x78F0); fields 31-56 of the accessor
--     = bytes +0x00..+0x19, 57-60 = small arrays at +0x20.. . 0x802342CC rolls
--     +0x07 (switch), +0x08 (item, when the battle allows items) and +0x06 (a
--     "fixed / combo" action whose evaluator returns 0 on the retail disc)
--     against rand() % 100, in that order, then the move action.
--   * AI CONDITIONS: 0x14-byte rows at r13 - 0x78F4 (count r13 - 0x78F8):
--     +0x00 s32 the POINTS, +0x04 u32 the action's label id, +0x08 the
--     judgement's label id, +0x0C the condition's label id, +0x10 u32 a key.
--     0x80239984 (score, ?, row) adds a row's points and clamps to +-200.
-- The labels are message ids of the common text (the developers' debug
-- editor names them); the port keys the conditions by them. Only ids and
-- numbers are written to the cache.

local A = {}
A.PATH = "data/generated/colosseum_ai24.lua"
local R13 = 0x80480820
A.SLOT = { profiles = R13 - 0x78EC, conditions = R13 - 0x78F4, trainers = R13 - 0x78FC }
A.ROW = { profiles = 0x28, conditions = 0x14, trainers = 0x34 }
A.PROFILE_BYTES = 0x1A

local function u8(s, o) return string.byte(s, o + 1) end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); return a * 256 + b end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end

function A.build(rel)
  local doc = { version = 1, profiles = {}, conditions = {}, trainers = {}, counts = { profiles = 0, conditions = 0, trainers = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local po, pn = Rel.table(m, tabs, A.SLOT.profiles)
  if po and pn and pn > 0 and pn < 4096 and po + pn * A.ROW.profiles <= #rel then
    for i = 0, pn - 1 do
      local o = po + i * A.ROW.profiles
      local b = {}
      for k = 0, A.PROFILE_BYTES - 1 do b[k] = u8(rel, o + k) end
      doc.profiles[i] = { combo = b[6], switch = b[7], item = b[8], b = b }
    end
    doc.counts.profiles = pn
  end
  local co, cn = Rel.table(m, tabs, A.SLOT.conditions)
  if co and cn and cn > 0 and cn < 8192 and co + cn * A.ROW.conditions <= #rel then
    for i = 0, cn - 1 do
      local o = co + i * A.ROW.conditions
      doc.conditions[i] = { pts = s32(rel, o), act = u32(rel, o + 4), judge = u32(rel, o + 8), label = u32(rel, o + 12), key = u32(rel, o + 16) }
    end
    doc.counts.conditions = cn
  end
  local to, tn = Rel.table(m, tabs, A.SLOT.trainers)
  if to and tn and tn > 0 and tn < 8192 and to + tn * A.ROW.trainers <= #rel then
    for i = 0, tn - 1 do
      local v = u16(rel, to + i * A.ROW.trainers + 6)
      if v > 0 then doc.trainers[i] = v end
    end
    doc.counts.trainers = tn
  end
  return doc
end

function A.write(imp)
  local doc = A.build(imp.commonRel)
  imp:_write(A.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.ai24 = doc.counts.profiles
  return doc
end

return A
