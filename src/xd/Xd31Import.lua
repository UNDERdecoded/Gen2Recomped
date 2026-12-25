-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, CACHE 31 IMPORT PIECE (-- xd31c, XD-CACHE-31; user-approved 30 -> 31): THE POKe SPOT TABLES.
-- No game data here; no love.* (import side). Read from common_rel at import time (FORMATS "Round 35"; layout
-- checked on the user's disc in kit xd/cache31 lua/spotdump.lua):
--   * spot rows: the DOL global 0x804E898C ([r13 - 0x7494]) -> 0x1C-byte rows, count at [0x804E8988] (3). Row +0x18 is
--     the address of a 12-byte DOL header (filled by common_rel's prolog): +4 -> u32 row count, +8 -> the encounter
--     rows (12 bytes: u8 min level, u8 max level, u16 species, u16 0, u16 percent, u32 eat time).
--   * constants 0x804E89C4 ([r13 - 0x745C], u16): min, force, step, odds, valueIs (+8), +0xA, +0xC; +0x10 u32 the
--     milestone row (its story value = the special roll's mark; milestone table 0x804E893C, 0x20-byte rows, story +8),
--     +0x14 u32 the game value compared with valueIs.
--   * special rows 0x804E8998 ([r13 - 0x7488]): encounter rows (MUNCHLAX / BONSLY), count at [0x804E8994].
-- Written: xd_r35.lua = { spots35 = { n, k = { min, force, step, odds, storyMark, storyRow, value, valueIs },
--   special = { rows }, spots = { [0] = { rows }, [1] = .., [2] = .. } } } - the shape Xd35Spot.TABLES takes.

local M = {}
M.PATH = "data/generated/xd_r35.lua"
M.SLOTS = { spots = 0x804E898C, special = 0x804E8998, consts = 0x804E89C4, milestones = 0x804E893C }
M.SPOT_ROW, M.ENC_ROW, M.MILESTONE_ROW = 0x1C, 12, 0x20

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- (pure) n encounter rows at o
function M.rows(s, o, n)
  local out = {}
  for i = 0, (n or 0) - 1 do
    local p = o + i * M.ENC_ROW
    if p + M.ENC_ROW > #s then break end
    out[#out + 1] = { min = byte(s, p + 1), max = byte(s, p + 2), species = u16(s, p + 2), pct = u16(s, p + 6), eat = u32(s, p + 8) }
  end
  return out
end

-- (pure) the spots35 table from common_rel's bytes (nil + why)
function M.build(rel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(rel) == "string" and Rel.parse(rel)
  if not m then return nil, "common_rel not parsed" end
  local T = Rel.prologTables(m)
  local dolPtr = {} -- file offset of an ADDR32 word -> the DOL address it holds
  for _, r in ipairs(m.relocs) do
    if r.module == 0 and r.type == Rel.ADDR32 then
      local sec = m.sections[r.sec]
      if sec and sec.off > 0 then dolPtr[sec.off + r.off] = r.addend end
    end
  end
  local so, sn = Rel.table(m, T, M.SLOTS.spots)
  if not so or not sn or sn <= 0 or sn > 16 then return nil, "no spot rows" end
  local out = { n = sn, spots = {}, special = {}, k = {} }
  for k = 0, sn - 1 do
    local hdr = dolPtr[so + k * M.SPOT_ROW + 0x18]
    local co, ro = hdr and T[hdr + 4], hdr and T[hdr + 8]
    local cnt = co and u32(rel, co)
    out.spots[k] = (ro and cnt and cnt > 0 and cnt < 64) and M.rows(rel, ro, cnt) or {}
  end
  local xo, xn = Rel.table(m, T, M.SLOTS.special)
  if xo and xn and xn > 0 and xn < 16 then out.special = M.rows(rel, xo, xn) end
  local ko = T[M.SLOTS.consts]
  if ko and ko + 0x18 <= #rel then
    local K = out.k
    K.min, K.force, K.step, K.odds, K.valueIs = u16(rel, ko), u16(rel, ko + 2), u16(rel, ko + 4), u16(rel, ko + 6), u16(rel, ko + 8)
    K.pctA, K.pctB = u16(rel, ko + 0x0A), u16(rel, ko + 0x0C)
    K.storyRow, K.value = u32(rel, ko + 0x10), u32(rel, ko + 0x14)
    local mo, mn = Rel.table(m, T, M.SLOTS.milestones)
    if mo and mn and K.storyRow and K.storyRow < mn then K.storyMark = u32(rel, mo + K.storyRow * M.MILESTONE_ROW + 8) end
  end
  return out
end

function M.finish(imp, rel)
  local t, why = M.build(rel)
  if not t then imp.log[#imp.log + 1] = "xd31 spots: " .. tostring(why); return nil end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize({ spots35 = t }) .. "\n")
  imp.stats.spots35 = t.n
  return t
end

-- the run side: the cache's spots35 (nil on a cache < 31)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and type(v.spots35) == "table" and v.spots35 or nil
end

return M
