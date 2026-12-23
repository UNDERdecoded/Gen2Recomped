-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 6: chapter E16 "Orre Survey" joined to the game at content load (from postgame/CellKit.apply's
-- "-- postgame3" line): the SURVEY LENS's shiny rolls (umbral/E16Survey.install: runmodes/Shiny1.wild and
-- daycare/DayCarePlus.newEgg wrapped once, active only while + flag sq54.key is set) and the engine's book (quests/e16's
-- `survey`, so the board's scripts read the loaded content's). The survey's people and sites are data: overlays/<town>_e16.
local M = {}
M.stats = { applied = 0 }
function M.apply(c)
  local S = require("src.colosseum.plus.umbral.E16Survey")
  S.install()
  local q = c and c.quests and c.quests.e16
  if q and q.survey then S.BOOK = q.survey end
  pcall(function() require("src.colosseum.plus.legends.E16Wilds").apply(c) end) -- legends20: the four wild regions' survey sites (legends/E16Wilds)
  M.stats.applied = M.stats.applied + 1
  return true
end
return M
