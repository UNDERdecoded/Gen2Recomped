-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, V35 CANDIDATE IMPORT PIECE (-- xdpost2, XD-POSTGAME-2): MIROR B.'S ROAMING TABLE. No game data here;
-- no love.*. NOT hooked into XdImport (no cache bump): kit xd/xd29s toolsP/mirorb35.lua calls M.build on the disc's
-- common_rel and writes M.PATH into a kit appdata only. At the v35 bump: one line in XdImport after Xd34Import -
--   pcall(require("src.xd.XdMiror35Import").finish, self, self.commonRel4)
-- xdcache35: HOOKED in cache 35 (that line is in XdImport after Xd34Import's finish).
-- FROM CODE (start.dol): the DOL global 0x804E87FC ([r13 - 0x7624]; set by common_rel's prolog, sec 1 +0x7AC) points
-- at a 0x6C-byte row read by the MIROR B. step 0x80295C0C / appear 0x80295F78 / radar 0x80296484:
--   +0x00 u16 every (the walk ticks between rolls)   +0x02 u16 up (roll < up: level + 1)
--   +0x04 u16 down (roll < up + down: level - 1)     +0x06 u16 mod (the roll = rand % mod)
--   +0x08 u16 max (level + 1 >= max - 1: appear)     +0x0A u16 stay (ticks present before he leaves)
--   +0x0C u32 flag: on      +0x10 u32 value: ticks   +0x14 u32 value: level   +0x18 u32 value: where (room id)
--   +0x1C u32 value: time present   +0x20 u32 flag: held   +0x24 u32 flag (radar)   +0x28 / +0x2C u32 milestone rows
--   (story inside [row a, row b] = no appear, and a present MIROR B. leaves)   +0x30 u32 flag: talk variant (rand & 1)
--   +0x34 seven 8-byte destinations: u16 weight, u16 room id, u16 0, u16 the radar's place line.
-- Written: xd_mirorb35.lua = { mirorb35 = { every, up, down, mod, max, stay, on, ticks, level, where, time, held,
--   radar, msA, msB, storyA, storyB, variant, dest = { { weight, room, line } x7 } } }.

local M = {}
M.PATH = "data/generated/xd_mirorb35.lua"
M.SLOT = 0x804E87FC
M.SLOTS = { milestones = 0x804E893C }
M.DESTS, M.MILESTONE_ROW = 7, 0x20

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- (pure) the row at file offset o of s (+ the milestone table's offset / count for the story marks)
function M.decode(s, o, mo, mn)
  if not (s and o and o + 0x34 + M.DESTS * 8 <= #s) then return nil, "row out of range" end
  local t = { every = u16(s, o), up = u16(s, o + 2), down = u16(s, o + 4), mod = u16(s, o + 6), max = u16(s, o + 8),
    stay = u16(s, o + 0x0A), on = u32(s, o + 0x0C), ticks = u32(s, o + 0x10), level = u32(s, o + 0x14),
    where = u32(s, o + 0x18), time = u32(s, o + 0x1C), held = u32(s, o + 0x20), radar = u32(s, o + 0x24),
    msA = u32(s, o + 0x28), msB = u32(s, o + 0x2C), variant = u32(s, o + 0x30), dest = {} }
  for k = 0, M.DESTS - 1 do
    local p = o + 0x34 + k * 8
    t.dest[k + 1] = { weight = u16(s, p), room = u16(s, p + 2), line = u16(s, p + 6) }
  end
  if mo and mn then
    if t.msA < mn then t.storyA = u32(s, mo + t.msA * M.MILESTONE_ROW + 8) end
    if t.msB < mn then t.storyB = u32(s, mo + t.msB * M.MILESTONE_ROW + 8) end
  end
  return t
end

-- (pure) the table from common_rel's bytes (nil + why)
function M.build(rel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(rel) == "string" and Rel.parse(rel)
  if not m then return nil, "common_rel not parsed" end
  local T = Rel.prologTables(m)
  local o = T[M.SLOT]
  if not o then return nil, "no MIROR B. slot" end
  local mo, mn = Rel.table(m, T, M.SLOTS.milestones)
  return M.decode(rel, o, mo, mn)
end

function M.finish(imp, rel)
  local t, why = M.build(rel)
  if not t then imp.log[#imp.log + 1] = "xdpost2 mirorb35: " .. tostring(why); return nil end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize({ mirorb35 = t }) .. "\n")
  return t
end

-- the run side: the cache's table (nil before the v35 bump unless a kit wrote the file)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and type(v.mirorb35) == "table" and v.mirorb35 or nil
end

return M
