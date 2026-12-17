-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 100 (k, on): A ROW'S "SHOWN AT CREATION" BIT (tv round 1, user bug: the
-- Outskirt Stand's truck was invisible). From code:
--   * native 100 = 0x801CB148: 0x8011711C(k) finds the current room's k-th character
--     row (0-based, the REL's 0x24-byte rows) and 0x80116E6C sets bit 7 of its first
--     byte (= bit 31 of the flag word) to `on`; returns 1.
--   * the room's characters are made (0x80113248) after the setup functions: each
--     row's visibility is that bit (0x80117054: byte 0 >> 7), passed to the same
--     body native 50 uses (0x8018C1E8).
-- So a setup function can show a row the REL leaves hidden. The Outskirt Stand's
-- setup (S1_out function 1) shows the Snagem truck's row this way while story flag
-- 986 is clear; the port never handled native 100, so the truck never appeared and
-- the opening scene (function 8: the two grunts climb in, the truck's clip 2 drives
-- it off) played with no truck. The Stand's bar uses it the same way for one row.
-- Outside the setup the bit only matters when the room's characters are made
-- again (the game rebuilds them only on a room load), so the port changes the row's
-- entry in the script's visibility table only while the setup runs.

local M = {}
M.NATIVE = 100
M.stats = { calls = 0, setup = 0, late = 0 }

-- pure on the scripts object: apply native 100 (k 0-based)
function M.apply(scripts, k, on)
  M.stats.calls = M.stats.calls + 1
  if type(scripts) ~= "table" then return 1 end
  k = math.floor(tonumber(k) or -1)
  if k < 0 then return 1 end
  if scripts.inSetup and type(scripts.vis) == "table" then
    scripts.vis[k + 1] = (tonumber(on) or 0) ~= 0
    M.stats.setup = M.stats.setup + 1
  else
    M.stats.late = M.stats.late + 1
  end
  return 1
end

-- the VM handler: (vm, th, args); args[2] = k, args[3] = on
function M.handler(vm, th, a)
  local f = require("src.colosseum.video.TvScreen").currentField
  local scripts = f and f.scripts
  return M.apply(scripts, a and a[2], a and a[3])
end

return M
