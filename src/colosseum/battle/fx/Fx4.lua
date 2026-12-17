-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 4: installs this round's pieces (called from battle/fx/Fx3.install; every
-- piece guards itself).
--   * battle/fx/Cmd4 (+ Fx4Import): the type-4 effect commands of kinds 1..12 from code - afterimages and the
--     screen motion blur (kind 9), the screen distortion (kind 12), the battler mirroring the scene (kind 8),
--     model flights (kind 5), the view-filling models (kind 11). Kind 1 (Thunder's bolts): fx r5's Bolt5.
--   * battle/fx/Spread4: the effect class's later targets (target kinds 1 / 4 / 6: the defender's sequence only)
--     and later hits (both again) - round 1 played the first damage motion's sequence only.
--   * battle/fx/Tint4: a battler's colour keys as multiply / add passes over the drawn model (the material shaders
--     ignored round 1's draw colour); SeqPlayer1 / ParticleDraw1: the size-class generator scale, the caller's
--     shader kept around the PRIM / ENV particles (coordinator findings from FRONT r4).
--   * battle/fx/Layout4: the battlers' places as 0x801C3430 sets them - OPT-IN (Layout4.ON), a proposal for the
--     battle owner (BattleApp's reconstructed 22 / 36 / 78).

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Cmd4").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Tint4") end) -- battler colour keys over any material shader (MoveFx1 uses it)
  pcall(function() require("src.colosseum.battle.fx.Spread4").install() end) -- a spread move's later targets, a multi-hit move's later hits
  pcall(function() require("src.colosseum.battle.fx.Layout4").install(BA) end) -- OFF until the battle owner switches it on
  pcall(function() require("src.colosseum.battle.fx.Fx5").install(BA) end) -- fx r5: Thunder's bolts, effect classes (two-turn, multi-hit)
end

return M
