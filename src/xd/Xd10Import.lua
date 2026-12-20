-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 10'S LAYERS AT IMPORT (cacheVersion 11). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Round 10"):
--   * THE LEVEL-UP MOVES: the species table (common_rel slot 0x804EA638, 0x124-byte rows)
--     holds 20 four-byte entries from +0xC4: { u8 level, u8 0, u16 move }, a level of 0
--     ends the list (start.dol 0x80145B48 reads entry k's level, 0x80145B14 its move; the
--     MOVE TEACHER's list 0x8005E6BC walks the 20 of them).
-- Written: xd_r10.lua = { learn = { [species] = { { level, move }, ... } } }

local X = {}

X.PATH = "data/generated/xd_r10.lua"
X.SPECIES_SLOT, X.SPECIES_ROW = 0x804EA638, 0x124
X.LEARN_AT, X.LEARN_MAX = 0xC4, 20

local byte = string.byte

-- one species row's level-up moves (pure): s = the REL bytes, o = the row's offset
function X.learnset(s, o)
  local out = {}
  for k = 0, X.LEARN_MAX - 1 do
    local p = o + X.LEARN_AT + 4 * k
    local lv, z, hi, lo = byte(s, p + 1, p + 4)
    if not lo or lv == 0 then break end
    out[#out + 1] = { lv, hi * 256 + lo }
  end
  return out
end

function X.learnsets(s, off, n)
  local out = {}
  for sp = 0, n - 1 do
    local o = off + sp * X.SPECIES_ROW
    if o + X.SPECIES_ROW > #s then break end
    local l = X.learnset(s, o)
    if #l > 0 then out[sp] = l end
  end
  return out
end

function X.finish(imp, commonRel)
  local doc = { learn = {} }
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if m then
    local off, n = Rel.table(m, Rel.prologTables(m), X.SPECIES_SLOT)
    if off and n and n > 0 and n < 4096 then doc.learn = X.learnsets(commonRel, off, n) end
  end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

-- THE MOVE TEACHER's list (pure; 0x8005E6BC): the level-up moves at or under the POKeMON's
-- level, in the table's order, each once (0x8005E794 keeps one of each)
function X.teachable(learn, level)
  local out, seen = {}, {}
  for _, e in ipairs(learn or {}) do
    if e[1] <= (level or 0) and not seen[e[2]] then seen[e[2]] = true; out[#out + 1] = e[2] end
  end
  return out
end

return X
