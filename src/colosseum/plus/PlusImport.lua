-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ IMPORT PIECE (foundation round 3): what + wild catching needs from
-- the player's disc, read at import time into the player's own cache.
--
--   * every species' CATCH RATE: common_rel's 0x11C-byte species rows
--     (ColosseumParty.findSpecies anchors a row on its name id); the catch rate
--     is the byte right before the gender ratio (Round41Import: gender at the
--     name id - 0x16), i.e. the name id - 0x17. Checked on the USA disc
--     (round-3 kit): 387 rows, BULBASAUR 45, PIDGEY 255, PIKACHU 190, SNORLAX
--     25, MEWTWO 3. The Shadow table's own rate (Battle19Import, used for
--     Snags) is a separate value: 34 of 48 Shadow rows equal their species'
--     rate, 14 differ.
-- Written: data/generated/colosseum_plus3.lua = { version, catch = { [species] = rate }, count }
--
-- Hooked by one "-- plus" line in FieldImport (beside Round41Import). A cache
-- imported before that line has no file: PlusCatch falls back (see there).
-- Offsets are format constants; no disc bytes are in the repo.

local M = {}
M.PATH = "data/generated/colosseum_plus3.lua"
M.VERSION = 1
M.CATCH_COL = -0x17      -- relative to the name id (findSpecies' row anchor)
M.INDEX_COL = 0x16       -- the row's own species index (Round41Import.INDEX_COL)
M.MAX_SPECIES = 450

-- pure: { [species] = catch rate } from common_rel's bytes
function M.catchRates(rel)
  local out, n = {}, 0
  if type(rel) ~= "string" then return out, 0 end
  local okP, _, info = pcall(function() return require("src.colosseum.ColosseumParty").findSpecies(rel) end)
  if not (okP and info and info.first and info.stride) then return out, 0 end
  for i = 1, M.MAX_SPECIES do
    local row = info.first + (i - 1) * info.stride
    if row + info.stride > #rel then break end
    local a, b = rel:byte(row + M.INDEX_COL + 1, row + M.INDEX_COL + 2)
    if a and b and a * 256 + b == i and row + M.CATCH_COL >= 0 then
      out[i] = rel:byte(row + M.CATCH_COL + 1)
      n = n + 1
    end
  end
  return out, n
end

function M.build(rel)
  local catch, n = M.catchRates(rel)
  return { version = M.VERSION, catch = catch, count = n }
end

-- at import (FieldImport): imp.commonRel is the disc's common_rel
function M.write(imp)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.plusCatchRates = doc.count end
  return doc
end

-- run time: the cache's doc (nil on a cache imported before round 3)
local cacheDoc = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  local d = cacheDoc[cache]
  if d == nil then
    local ok, v = pcall(cache.loadLua, cache, M.PATH)
    d = ok and type(v) == "table" and v or false
    cacheDoc[cache] = d
  end
  return d or nil
end

return M
