-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT RUNS WHEN THE PLAYER PRESSES PLAY ON POKEMON XD: the Colosseum runtime
-- host (ColosseumRuntime: callbacks, the error screen, pad / touch input,
-- graphics settings) with the XD game module and the "xd/" cache. Handing
-- the runtime its own module (extra.module) keeps the Colosseum-only boot
-- layers (the Colosseum title screen, COLOSSEUM+) out of an XD boot.
--
-- XD'S SAVES ARE NOT COLOSSEUM'S: the Colosseum field keeps its run in
-- colosseum_*.lua files at the save root. An XD boot turns on COLOSSEUM+'s
-- path map (plus/PlusSave: a root name "colosseum_<x>" becomes
-- "<R.SAVE_DIR>/colosseum_<x>"; the shared settings stay shared) for its
-- whole run, and turns it off on the way out, so playing XD never touches
-- a Colosseum save.

local R = {}

R.SAVE_DIR = "xd_save"

function R.boot(version, extra)
  extra = extra or {}
  local e = {}
  for k, v in pairs(extra) do e[k] = v end
  e.module = e.module or require("src.xd")
  e.cache = e.cache or require("src.colosseum.ColosseumCache").open(version or "xd")
  local Save = require("src.colosseum.plus.PlusSave")
  if not e.noSaveMap then Save.activate(R.SAVE_DIR) end
  local host = require("src.colosseum.ColosseumRuntime").boot(version or "xd", e)
  local quit = host.quit
  host.quit = function(self, ...)
    local r = { quit(self, ...) }
    if Save.activeDir() == R.SAVE_DIR then Save.deactivate() end
    return unpack(r)
  end
  if Save.activeDir() == R.SAVE_DIR and host.error then Save.deactivate() end
  return host
end

return R
