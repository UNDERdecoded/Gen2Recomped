-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 46'S PIECES, installed with the room's natives (FieldScripts), after round 45's:
--   * battle/Nature46: a trainer POKeMON's personality / nature / gender by the game's builder
--     (0x801F9F78 -> 0x80124410); snagged members keep it; old saves' members fixed before
--     the battle's stats are computed.
--   * field/Relic46: the Relic Stone's purification scene (the relic floor's stage and camera,
--     the POKeMON, the four sequences, the fades) around round 29's lines.
--   * field/Ending46: after the credits (the floor's native Main): the save question, then
--     the title.
local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Nature46").install() end)
  pcall(function() require("src.colosseum.field.Relic46").install() end)
  pcall(function() require("src.colosseum.field.Ending46").install() end)
end

return M
