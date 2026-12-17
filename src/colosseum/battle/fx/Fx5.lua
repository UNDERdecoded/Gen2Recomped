-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 5: installs this round's pieces (called from battle/fx/Fx4.install; every
-- piece guards itself).
--   * battle/fx/Bolt5 (through Cmd4): type-4 kind 1, Thunder's bolts generated and drawn from code (needs
--     Fx4Import version 2 for the integers).
--   * battle/fx/Class5: a move's effect class by move number (Fx4Import v2 `classes`): two-turn moves' first turn
--     (the kind-3 charge sequence), multi-hit / Triple Kick later hits (defender only, via Spread4), the self /
--     target-status classes' no-wait start, the empty class.

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Class5").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Fx6").install(BA) end) -- fx r6: drain classes, procedural camera
end

return M
