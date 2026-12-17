-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 32'S PIECES, installed with the room's natives (FieldScripts), after round 31's:
--   * native 195: the arrival entry (field/Arrive32);
--   * snags past a full party kept across saves (field/Box32).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Arrive32").install(scripts, t) end)
  pcall(function()
    local B = require("src.colosseum.field.Box32")
    B.install(require("src.colosseum.field.FieldShop"))
    local shop = scripts.shop
    if shop and shop.st and shop._box32 ~= shop.st and shop.loaded then B.loadBox(shop) end
  end)
end

return M
