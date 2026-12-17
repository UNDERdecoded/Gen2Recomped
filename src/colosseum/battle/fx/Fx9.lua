-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 9: installs this round's pieces (called from battle/fx/Fx8.install; every piece
-- guards itself).
--   * battle/fx/SendOut9: the send-out run's order and waits from the intro / send-out code (one THROW per trainer,
--     POKeMON one after another, each stage waited to its end marker, the HP box at OPEN, the cry at OUT).
--   * battle/fx/Snag9: the snag steps waited to their end markers, SHAKE restarted, the ball held on the ground after
--     the last shake until the snag's end.

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.SendOut9").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Snag9").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Fx10").install(BA) end) -- fx r10
end

return M
