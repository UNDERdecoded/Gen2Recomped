-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 11: THE UNDER as a FAST TRAVEL destination in COLOSSEUM+ - the VANILLA rule (16.16).
-- The disc's Under marker on the world map (place floor 0x7A, room "M4_out_2") shows once its place flag 2574 is
-- set, and the game sets it itself: M4_out_2's room setup, the first time Wes rides M4_enter_1F's lift (144) down
-- into it (STORY round 52's finding). A + run plays the same disc rooms and scripts, so the flag comes the same way;
-- nothing here sets or fakes a disc flag. The only + part is the + road record (RoadNet) that + FAST TRAVEL also
-- asks for ("visited"): RoadNet marks a place while Wes stands on it, and a save whose lift ride happened before the
-- + record existed would miss it - so once the disc's own flag 2574 is set, "M4_out_2" counts as visited.
-- (Round 11's first version invented a + visited mark on any Under room and forced the marker on; replaced by this
-- rule on the coordinator's note.)

local M = {}
M.FLAG = 2574
M.PLACE = "M4_out_2"
M.stats = { marked = 0 }

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ under: %s", s) end) end

-- pure (tests): should the + record mark the Under visited?
function M.shouldMark(flagSet, already) return flagSet == true and not already end

-- per frame (PlusField): the disc flag set by the game -> the + road record knows the Under
function M.tick(s, f)
  if not (s and s.store and f and f.flags and f.flags.test) then return end
  local okF, set = pcall(f.flags.test, f.flags, M.FLAG)
  if not (okF and set) then return end
  local okR, Net = pcall(require, "src.colosseum.plus.road.RoadNet")
  if not okR then return end
  local v = Net.record(s.store).visited
  if M.shouldMark(true, v[M.PLACE] == true) then
    v[M.PLACE] = true
    s.store.dirty = true
    M.stats.marked = M.stats.marked + 1
    log("the Under's map flag 2574 is set (the game's own lift ride): + FAST TRAVEL may go there")
  end
end

function M.install() end -- (round 11 first version wrapped the world map; no longer needed)

return M
