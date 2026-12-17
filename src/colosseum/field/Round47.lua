-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 47'S PIECES, installed with the room's natives (FieldScripts), after round 46's:
--   * battle/Items47: the player's REVIVEs and X items in battle through the battle's item
--     kinds (the same effect-row rules as the trainers' items, Battle26AI).
--   * battle/Stats47: a member's six stats from its own record (IVs / EVs / nature / level) in
--     battle, at the level-up and on the summary's INFO page (Shadow members included).
local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Items47").install() end)
  pcall(function() require("src.colosseum.battle.Stats47").install() end)
end

return M
