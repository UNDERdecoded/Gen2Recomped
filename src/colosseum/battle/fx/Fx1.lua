-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 1: installs this round's battle pieces (one
-- "-- fx" line in field/FieldScripts.lua calls it; every piece guards itself).
--   * battle/fx/MotionRate1: battle motions at the game's 0.5 frame a tick.
--   * battle/fx/KoOrder1: the knock-out order (HP drain speed from code, the
--     HP boxes follow the queue, the box leaves after the faint motion).
--   * battle/fx/SnagFx1: the snag / catch steps (front/Snag1's order) played as their sequences.
--   * battle/fx/HitDrain1: the HP bar drains from the hit, with the knock-back (the hit script's order).
--   * battle/fx/FaintFx1: a fainted POKeMON's removal (its ball's down-in) in the faint script's order.
--   * battle/fx/MoveFx1 (+ SeqPlayer1, WzxWalk, Fx1Import): every move's
--     sequences from the disc, started in the game's order and timing.

local M = {}

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  pcall(function() require("src.colosseum.battle.fx.MotionRate1").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.KoOrder1").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.MoveFx1").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.FaintFx1").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.SnagFx1").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Fx2").install(BA) end) -- fx r2: placement, shakes, cameras
  pcall(function() require("src.colosseum.battle.fx.StatusFx1").install(BA) end) -- uifx1: the status / stat-change pictures (battle/fx/StatusFx1)
  pcall(function() require("src.colosseum.battle.fx.HitDrain1").install(BA) end) -- last: its gate holds every other event
end

return M
