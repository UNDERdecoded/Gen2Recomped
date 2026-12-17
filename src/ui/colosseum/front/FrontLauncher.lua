-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- The launcher settings row for the Colosseum front end (three "-- front"
-- lines in RomImporter: rows, label, step): TITLE SCREEN ON / SKIP. ON shows
-- the game's boot logos, title and top menu; SKIP opens the field directly
-- (the old quick start, the saved run).

local M = {}

function M.launcherRows(ri, add)
  if not (ri and ri.ready and ri.ready.colosseum) then return end
  add({ kind = "section", label = "POKEMON COLOSSEUM: FRONT END",
    note = "TITLE SCREEN: ON plays the game's logos, title and top menu (CONTINUE / NEW GAME); SKIP goes straight to your saved run." })
  add({ kind = "option", scope = "coloFront", label = "TITLE SCREEN", row = { id = "coloFrontSkip", label = "TITLE SCREEN" } })
end

function M.launcherLabel(ri, entry)
  local FE = require("src.colosseum.front.FrontEnd")
  return FE.options().skip and "SKIP" or "ON"
end

function M.launcherStep(ri, entry, dir)
  local FE = require("src.colosseum.front.FrontEnd")
  FE.setSkip(not FE.options().skip)
  if ri then ri._settingsRowCache = nil end
end

return M
