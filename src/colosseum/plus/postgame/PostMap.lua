-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 2: the SNAGEM HIDEOUT on the + world map once E3 is open (COLOSSEUM_PLUS.md 3.5 E3, 15.3 R9).
-- The disc's hideout marker (its yards S2_out_1 / _2 / _3) never shows after the opening: its place flag is never set in a
-- vanilla run, so DRIVE R9 THE CANYON ROAD (built by ROAD r1) led nowhere a player could pick. 15.3 says R9 opens "the
-- hideout's marker (or E3 for the + rebuilt state)": in a + run, once E2's cell 4 has named the hideout (`e2.part1`), the
-- DRIVE / FAST TRAVEL screens (plus/road/RoadNet's place predicate, one "-- postgame2" line) count the hideout's place as
-- shown. Nothing here sets or fakes a disc flag (PlusUnder11's rule): the + map layer alone shows the marker, and only in
-- the + map modes RoadNet opens. FAST TRAVEL still asks the + road record's `visited` (the first trip is by DRIVE).
local M = {}
M.PLACES = { S2_out_1 = true, S2_out_2 = true, S2_out_3 = true }
M.GATE = "e2.part1"
M.stats = { opened = 0 }

-- pure (tests): is this place opened by the + layer?
function M.opens(name, gateSet) return gateSet == true and name ~= nil and M.PLACES[name] == true end

-- RoadNet's predicate: (session, field, the place's floor id) -> true when the + layer shows it
function M.open(s, f, floor)
  if not (s and s.store and floor) then return false end
  local okN, Net = pcall(require, "src.colosseum.plus.road.RoadNet")
  if not okN then return false end
  local nm = Net.floorName(f, floor)
  local ok = M.opens(nm, s.store:flag(M.GATE) == true)
  if ok then M.stats.opened = M.stats.opened + 1 end
  return ok
end

return M
