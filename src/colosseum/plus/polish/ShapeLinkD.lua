-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH D round 2 (2026-12-21, doc 23 "no box rooms"): the organic `shape` of polish D's former box rooms (the FROSTVEIN
-- slides lq01_ice1-3, the IRONHOLLOW depot yard, the MESA OBSERVATORY dome) is applied at content load like the other
-- chapters' links do (plus/lava/LavaShape: the shape's rock / blocked cells -> ground.blocks + sculpted rock), one
-- "-- polishD" line in PlusContent. Only the rooms listed here; never twice (_pD2Shaped).
local M = {}
M.ROOMS = { "plus:lq01_ice1", "plus:lq01_ice2", "plus:lq01_ice3", "plus:lq03_depot", "plus:lq13_dome" }
M.stats = { shaped = 0 }

function M.apply(c)
  local LS = require("src.colosseum.plus.lava.LavaShape")
  for _, id in ipairs(M.ROOMS) do
    local room = c and c.rooms and c.rooms[id]
    if room and room.shape and not room._pD2Shaped then
      room._pD2Shaped = true
      if pcall(LS.apply, room) then M.stats.shaped = M.stats.shaped + 1 end
    end
  end
  return M.stats.shaped
end

return M
