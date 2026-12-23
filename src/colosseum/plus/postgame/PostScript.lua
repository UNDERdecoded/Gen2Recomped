-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 1: the post-game main line's script calls (E1 AFTER THE TOWER, E2 RECOVERY SQUAD), added to
-- a quest script's `p` (PlusScript's api, one "-- postgame1" line beside UmbralScript's):
--   p.pgMissing()   -> n, names   the + Shadows still OUT THERE for E2's recovery cells (plus/postgame/Recovery: knocked
--                                 out once and owed, or gone after their re-issue) - SABLE's count, the cell ledgers
--   p.pgSnagged(key) -> true / false   a roster row snagged ("shadow.snag_<key>"; the cells' "is it home?" lines)
-- Read only: the + store's flags through p.flag (a dotted name reads any namespace).

local Recovery = require("src.colosseum.plus.postgame.Recovery")
local M = {}

function M.script(p, host)
  local view = { flag = function(_, k) return p.flag(k) end }
  function p.pgMissing()
    local list = Recovery.missing(view)
    local names = {}
    for i, e in ipairs(list) do if i <= 4 then names[#names + 1] = tostring(e.name):upper() end end
    return #list, table.concat(names, ", ")
  end
  function p.pgSnagged(key) return p.flag("shadow.snag_" .. tostring(key)) and true or false end
  pcall(function() require("src.colosseum.plus.umbral.E16Survey").script(p, host) end) -- postgame6: p.surveyEval / surveyDaily / surveyRibbon (E16 ORRE SURVEY)
  return p
end

return M
