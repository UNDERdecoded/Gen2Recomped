-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B (2026-12-21): polish B's room-shape entries for polish/PolishStruct (same record format, COLOSSEUM_PLUS.md 23),
-- registered into PolishStruct.ROOMS by one line at its end (no edit of the shared table's other rooms).
--   QUARRY DRIFT (plus:hm_cave) was still round 7's box: a rectangle with three straight rock bars across it (the room
--   shape standard's "box caves before" list). Now a WINDING drift (polish/PolishShape.cave): in by the south doorway,
--   up the east side to the STRENGTH boulder's chamber, back west under a rock pillar, down to the cracked rock and its
--   item at the far west end - one way through, passages 44-64 u wide, rock stepped in depth, nooks for the rubble.
-- Pure Lua (no love.*).

local M = {}

M.ROOMS = {}

M.ROOMS["plus:hm_cave"] = {
  own = true,
  cave = { seed = 23, cell = 8, rough = 0.32, jag = { amp = 12, scale = 30 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { 0, 224 }, { 10, 170 }, { 60, 128 }, { 112, 80 }, { 120, 30 }, { 92, -10 }, { 30, -30 }, { -40, -40 }, { -100, -80 }, { -118, -140 }, { -120, -190 } },
        w = { 44, 52, 56, 60, 64, 56, 52, 54, 56, 50, 46 } },
    },
    chambers = { { 120, 40, 46 }, { -110, -170, 38 }, { 20, -30, 36 } },
    nooks = { { -60, 20, 16 }, { 150, 120, 14 }, { -20, 140, 16 }, { 60, -80, 16 } },
    pillars = { { 40, 60, 12 } },
    keep = { { -22, 196, 22, 230 }, { 84, 16, 156, 80 }, { -140, -204, -100, -156 } },   -- the doorway's porch, the boulder's push room, the cracked rock
  },
}

-- PolishStruct.apply wrapped (its ROOMS table is POLISH round 11's own list; tests count it): a room of ours is lent to
-- the table for its own apply call only
function M.register(PS)
  if type(PS) ~= "table" or type(PS.apply) ~= "function" or PS._structB then return false end
  PS._structB = true
  local orig = PS.apply
  PS.apply = function(rec)
    local mine = rec and rec.id and M.ROOMS[rec.id]
    if mine and PS.ROOMS[rec.id] == nil then
      PS.ROOMS[rec.id] = mine
      local ok, r = pcall(orig, rec)
      PS.ROOMS[rec.id] = nil
      return ok and r or false
    end
    return orig(rec)
  end
  return true
end

return M
