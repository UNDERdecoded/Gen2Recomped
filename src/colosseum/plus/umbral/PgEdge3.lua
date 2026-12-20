-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 3: THE GROUND BELOW the post-game's dug rooms (coordinator's critique of round 2).
--   * the E2 RECOVERY cells (plus:e2_*): south of the cave lip, LightCave's `apron` laid the cave's rock texture flat
--     over 240 u toward the camera - zoomed out it read as a TILED FLOOR BAND under the room;
--   * the E3 dig / chute (plus:e3_dig, plus:e3_chute): below the south porch nothing was drawn - a BLACK VOID.
-- Both now get the ground the hideout halls already have (prologue/P1Backdrop `backdrop`, kind "dark": a wide dark earth
-- slab a little under the floor and a low ring of dark rock outside the room - untextured, vertex-coloured: night-dark
-- ground past the lip, never a tiled sheet, never the clear colour); the cells' flat apron goes (their rock lip stays).
-- postgame4: also `ground.seatProps` (legends/LegendGround) - the props sit on the dug relief, nothing floats.
-- Applied once per content load from postgame/CellKit.apply (its "-- postgame3" line). Pure Lua (the tests run it).

local M = {}
M.ROOMS = {
  "plus:e2_cellar", "plus:e2_coldstore", "plus:e2_rootcellar", "plus:e2_quarry", "plus:e2_pumproom", "plus:e2_depot",
  "plus:e2_shack", "plus:e2_pit", "plus:e3_dig", "plus:e3_chute",
}
M.MARGIN = 26
M.stats = { aprons = 0, backdrops = 0 }

function M.applyRoom(r)
  if type(r) ~= "table" or r._pgEdge3 then return false end
  local g = r.ground
  if type(g) ~= "table" or not (g.x0 and g.z0 and g.x1 and g.z1) then return false end
  r._pgEdge3 = true
  -- postgame4 (LEGENDS' find: crates up to 7 u over the dug relief): seat every prop on the floor under its footprint
  -- (legends/LegendGround; records with an explicit y - the dig's scaffold on its bench, stacked crates - stay as meant)
  if g.seatProps == nil then g.seatProps = true end
  local cv = r.look and r.look.cave
  if type(cv) == "table" and cv.apron then cv.apron = nil; M.stats.aprons = M.stats.aprons + 1 end
  if r.backdrop == nil then
    r.backdrop = { kind = "dark", x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1, margin = M.MARGIN }
    M.stats.backdrops = M.stats.backdrops + 1
  end
  return true
end

function M.apply(c)
  local n = 0
  for _, id in ipairs(M.ROOMS) do if M.applyRoom(c and c.rooms and c.rooms[id]) then n = n + 1 end end
  return n
end

return M
