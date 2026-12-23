-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS - the script calls (PlusScript's "-- legends31" line): p.raidBeacon() opens the
-- RAID BEACON's lobby (plus/raid/RaidDen) and waits while it is up; p.raidBoss() = today's boss { id, name, level }.

local M = {}
function M.script(p, host)
  if type(p) ~= "table" or p.raidBeacon then return end
  function p.raidBeacon()
    local Den = require("src.colosseum.plus.raid.RaidDen")
    if not Den.openLobby() then return false end
    local guard = 0
    while Den.ui and Den.ui.kind == "lobby" and guard < 36000 do if p.wait then p.wait(1 / 30) else break end; guard = guard + 1 end
    return true
  end
  function p.raidBoss()
    local RS = require("src.colosseum.plus.raid.RaidState")
    local b = RS.bossFor(require("src.colosseum.plus.raid.RaidDen").day())
    return { id = b.id, name = b.name, level = b.level }
  end
end
return M