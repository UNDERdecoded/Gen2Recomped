-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FRONT-END ROUND 1's battle pieces, installed with the room's natives
-- (FieldScripts, one "-- front" line): the Shadow reveal (battle/ShadowReveal)
-- and the user-reported battle fixes (front/BattleFix1).

local M = {}

function M.install()
  pcall(function() require("src.colosseum.battle.ShadowReveal").install() end)
  pcall(function() require("src.colosseum.front.BattleFix1").install() end)
  pcall(function() require("src.colosseum.front.Snag1").install() end)
  pcall(function() require("src.colosseum.battle.Bag2").install() end)
  pcall(function() require("src.colosseum.field.Memo2").install() end) -- round 2c: the memo's seen record -- round 2: the battle's bag = the field's (user bug d)
  pcall(function() require("src.colosseum.front.HyperHud3").install() end) -- round 3: the HP box in Hyper Mode (0x8001DACC) + the foe's plain box until refreshed
  pcall(function() require("src.colosseum.front.ShadowAura3").install() end) -- round 3: the member viewer's Shadow / Hyper sequence (0x8010A88C) in every 3D picture
  pcall(function() require("src.colosseum.front.Party4").install() end) -- round 4: the party page's member panels (0x80019F6C: Shadow rows, Hyper Mode draw)
  pcall(function() require("src.colosseum.front.Target8").install() end) -- round 8: the double battle's target picker (window 0xFF arrows, 0x8026503C / 0x80011288)
  pcall(function() require("src.colosseum.front.Coupon9").install() end) -- round 9: the story's coupon marts (mart flow >= 2: coupon prices, the count + rank picture)
end

return M
