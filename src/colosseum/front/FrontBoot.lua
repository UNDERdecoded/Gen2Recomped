-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FRONT END'S SEAM (one "-- front" line in ColosseumRuntime.boot, after
-- the COLOSSEUM+ seam): the runtime's game module is wrapped so newGame
-- returns the front end (front/FrontEnd), which builds the real game when the
-- player picks CONTINUE / NEW GAME. Skipped (the old quick start) when:
--   * a COLOSSEUM+ run is starting (host.plus: + keeps its own entry),
--   * a harness / test hands its own module (extra.module),
--   * the launcher's option says so (colosseum_front.lua { skip = true }),
--   * the cache has no front-end import (an older cache: front/Front1Import).

local M = {}
M.stats = { wrapped = 0, skipped = 0 }

function M.preBoot(host)
  if not host or (host.plus and not host.plus.front) then M.stats.skipped = M.stats.skipped + 1; return false end -- plus: a COLOSSEUM+ run shows the title + top menu too (host.plus.front)
  local extra = host.extra or {}
  if extra.module or extra.noFront then M.stats.skipped = M.stats.skipped + 1; return false end
  local FE = require("src.colosseum.front.FrontEnd")
  if FE.options().skip then M.stats.skipped = M.stats.skipped + 1; return false end
  local real = require("src.colosseum")
  extra.module = setmetatable({
    isReady = function(cache) return real.isReady(cache) end,
    newGame = function(opts)
      if not require("src.colosseum.front.Front1Import").load(opts.cache) then return real.newGame(opts) end
      return FE.new(opts, real, host)
    end,
  }, { __index = real })
  host.extra = extra
  M.stats.wrapped = M.stats.wrapped + 1
  return true
end

return M
