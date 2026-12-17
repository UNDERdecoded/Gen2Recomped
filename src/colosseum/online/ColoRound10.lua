-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE ROUND 10: one install for the round's run-time pieces (ColoOnline.install).
--
--   ColoStage10   Battle Mode's colosseum -> field and names from the game's code
--                 (ColoImport10's file; older caches keep round 7's list)
--   ColoBubble10  chat bubbles / name tags that never cover each other, sized
--                 for small windows
--   ColoKeep10    the world link serviced while SaveQueue42 waits for its worker
--   EnetTimeout10 (src/online/net) ENet peers dropped after 15 s of silence, not 5
--   ColoTrade10   the trade shown in the game's order (panels + lines, the scene,
--                 the swapped panels + the traded line); the parties shown as
--                 they were until it has played

local R = {}

R.installed = false

function R.install(co)
  local okS = pcall(function() require("src.colosseum.online.ColoStage10").install(co) end)
  if R.installed then return end
  R.installed = true
  pcall(function() require("src.colosseum.online.ColoBubble10").install(require("src.colosseum.online.ColoOnline")) end)
  pcall(function() require("src.colosseum.online.ColoKeep10").install() end)
  pcall(function() require("src.online.net.EnetTimeout10").install() end)
  pcall(function() require("src.colosseum.online.ColoTrade10").install() end)
  return okS
end

return R
