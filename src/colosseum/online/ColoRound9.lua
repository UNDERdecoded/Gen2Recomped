-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE ROUND 9: one install for the round's run-time pieces (ColoOnline.install).
--
--   ColoLinkWhy9   why a link ended, told to the player (round 8's x8c drop)
--   ColoVisitor9   Gen 3 visitors in Pyrite's hall as the disc's GBA trainers
--   ColoPlus9      online in COLOSSEUM+ mode: own options / trade journal /
--                  identity, "(+)" in PLAYERS, the link hello's plus block
--   ColoDressQ9    a brand-new person row's model load off the frame (ColoDress8's queue)
--   ColoKeepAlive9 the world link serviced inside a long frame (x9d / x9g drops)
--   saveShop       the trade's field save off the frame (SaveQueue42's worker)

local R = {}

R.installed = false

function R.install(co)
  if R.installed then return end
  R.installed = true
  pcall(function() require("src.colosseum.online.ColoLinkWhy9").install() end)
  pcall(function() require("src.colosseum.online.ColoVisitor9").install() end)
  pcall(function() require("src.colosseum.online.ColoPlus9").install() end)
  pcall(function() require("src.colosseum.online.ColoDressQ9").install() end)
  -- the world's ENet serviced inside long frames (file reads / writes): ColoKeepAlive9
  pcall(function() require("src.colosseum.online.ColoKeepAlive9").install() end)
  -- the PLAYERS list: "(+)" after a COLOSSEUM+ player (ColoCross8.gameTag is what the list calls)
  local okX, X = pcall(require, "src.colosseum.online.ColoCross8")
  if okX and type(X) == "table" and not X._plus9 then
    local orig = X.gameTag
    X._plus9 = orig
    X.gameTag = function(m, ...)
      local t = orig(m, ...)
      local okP, tag = pcall(function() return require("src.colosseum.online.ColoPlus9").tag(m) end)
      return t .. (okP and tag or "")
    end
  end
end

-- THE TRADE'S SAVE OFF THE FRAME. A link trade ends with the field's save
-- (FieldShop:save: four or five files, 0.4 - 1.6 s each on a busy drive, the
-- story's round-42 note). x9d measured a 9.4 s frame there: longer than
-- ENet's 5 s, so the world host dropped the Colosseum player ("connection
-- lost") right after the trade. The story's SaveQueue42 already sends the
-- save files' writes to a worker thread for the room-entry save; the trade's
-- save goes the same way (its public `deferred`); order is kept (a later
-- save on the main thread waits for the queued copies). The escrow journal
-- (online/, not a "colosseum_" file) stays a plain write.
R.stats = { deferred = 0, direct = 0 }
function R.saveShop(shop)
  local okQ, SQ = pcall(require, "src.colosseum.field.SaveQueue42")
  if okQ and type(SQ) == "table" and type(SQ.deferred) == "function" then
    R.stats.deferred = R.stats.deferred + 1
    do local okR, SR = pcall(require, "src.colosseum.field.SaveRules43"); if okR and type(SR) == "table" and SR.explicit then return SQ.deferred(SR.explicit, shop.save, shop) end end -- r80: a trade saves as the game's trade does (explicit: SaveRules43 held it while the Phenac desk's talk ran - a quit lost the host's side)
    return SQ.deferred(shop.save, shop)
  end
  R.stats.direct = R.stats.direct + 1
  return shop:save()
end

return R
