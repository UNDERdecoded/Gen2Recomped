-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SEWER round 1: the round's field tick (PlusField.update, one "-- sewer1" line): Phenac dry during I2
-- (sewer/PhenacDry) and the Waterworks' falls (sewer/SewerFx).
local M = {}
function M.tick(P, f, dt)
  local okA, eA = pcall(require("src.colosseum.plus.sewer.PhenacDry").tick, P, f, dt)
  local okB, eB = pcall(require("src.colosseum.plus.sewer.SewerFx").tick, P, f, dt)
  M.err = (not okA and tostring(eA)) or (not okB and tostring(eB)) or nil
end
return M
