-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 195: THE ENTRY THE PLAYER CAME IN BY (round 32).
-- From start.dol: native 195 (0x8011392C) returns word +0xC of the room
-- transition record 0x80408378 - the entry index the last room change asked
-- for (native 95 / 125 and the warp planes fill it; Warp24). Scenes that
-- greet an arrival pick their side by it: subway B2_1's first-visit scene
-- (fn 5) walks Wes in at the west top for 0 and the east top for 1. Until
-- round 32 the native was an unknown stub (0), so B1's east door played the
-- west walk-in and left Wes on the wrong top floor.
-- The port's entry is 1-based (Field:spawn / the links' e); the record's is
-- 0-based. A past-the-list arrival (Warp24) keeps the index asked for.

local M = {}
M.N = { ARRIVAL_ENTRY = 195 }
M.stats = { calls = 0 }

function M.entry(f)
  local ev = f and f.events
  local lw = ev and ev.lastWarp
  if lw and lw.to == (f.rec and f.rec.archive) and type(lw.entry) == "number" then return math.max(0, lw.entry - 1) end
  return math.max(0, ((f and f.entryIx) or 1) - 1)
end

function M.install(scripts, t)
  local f = scripts.f
  if not f then return end
  local H = require("src.colosseum.ScriptNatives").HANDLED
  t[M.N.ARRIVAL_ENTRY] = function()
    M.stats.calls = M.stats.calls + 1
    return M.entry(f)
  end
  H[M.N.ARRIVAL_ENTRY] = true
end

return M
