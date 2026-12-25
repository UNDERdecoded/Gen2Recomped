-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 16: one install point for the round's pieces (Xd6Field calls it once, after round 15's).
local M = {}

function M.install(XS)
  if M._done then return end
  M._done = true
  pcall(function() require("src.xd.Xd16Opening").install(XS) end) -- the opening's rig and its riders
  pcall(function() require("src.xd.Xd39Lights").install(XS) end) -- xd39o3: a scene file's lights (38.58 / 38.59), after round 15's stubs
  pcall(function() require("src.xd.Xd39Ptcl").install(XS) end) -- xd39o7: the opening's particle banks on their characters (35.107, cache 30)
  pcall(function() require("src.xd.Xd39Flare").install(XS) end) -- xd39o7: the opening's lens flare (0.157, cache 30's op_lensflare)
  pcall(function() require("src.xd.Xd39Xlu16") end) -- xd39o16: loaded = Field draws the opening floors' actors OPA first, XLU after the room's XLU
end

return M
