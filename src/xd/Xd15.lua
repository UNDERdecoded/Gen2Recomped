-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 15: one install point for the round's pieces (Xd6Field calls it once).
local M = {}

function M.install(XS)
  if M._done then return end
  M._done = true
  pcall(function() require("src.xd.Xd15Battle").install() end) -- the battle scene's alpha (black stands)
  pcall(function() require("src.xd.Xd15Opening").install(XS) end) -- the opening cinematic's natives (scene cameras, riders, skip)
end

return M
