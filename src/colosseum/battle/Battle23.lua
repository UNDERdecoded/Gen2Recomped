-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SINGLES OR DOUBLES FROM THE BATTLE'S STYLE (round 23).
-- From start.dol (Battle23Import): the battle row's byte +0x01 indexes the
-- battle style table; trainers per side x POKeMON each sends out (0x8020E124)
-- = the POKeMON in play per side. Round 18's "byte +0x02 = double" was the
-- whiteout flag (native 102, round 22). Without the round-23 import (an older
-- cache) the old reading stays.

local M = {}
M.stats = { looked = 0, doubles = 0, singles = 0, fallback = 0 }

local doc
function M.load(cache)
  if doc == nil then
    local ok, v = pcall(function() return cache:loadLua(require("src.colosseum.Battle23Import").PATH) end)
    doc = ok and type(v) == "table" and v or false
  end
  return doc
end

function M.reset() doc = nil end

-- the POKeMON in play per side for a battle (nil when the import is missing)
function M.perSide(d, battleId)
  if not d or not d.styles or not d.battles then return nil end
  local si = d.battles[battleId]
  local st = si and d.styles[si]
  if not st or not st.trainers or not st.out then return nil end
  return st.trainers * st.out, st
end

-- true when the battle is a double (cache: the field's cache, row: round 18's battle row)
function M.isDouble(cache, battleId, row)
  M.stats.looked = M.stats.looked + 1
  local n = cache and M.perSide(M.load(cache), battleId)
  if not n then
    M.stats.fallback = M.stats.fallback + 1
    return ((row and row.style) or 1) == 1
  end
  if n >= 2 then M.stats.doubles = M.stats.doubles + 1 else M.stats.singles = M.stats.singles + 1 end
  return n >= 2
end

return M
