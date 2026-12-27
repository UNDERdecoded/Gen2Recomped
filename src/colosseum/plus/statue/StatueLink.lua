-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STATUES-1 ("-- cpstat1"): the statue PEDESTALS joined to their rooms at content load (PlusContent.load,
-- one "-- cpstat1" line, like the other *Link modules). For every statue in statue/StatuePlaces:
--   * a solid PROP wearing the catalog pedestal (statues.<fam>_<shape>; its catalog `coll` makes it solid),
--   * an A-only SIGN obstacle on the same spot (model = false: the pedestal is the look) whose text is the plaque
--     (cpstat1.<id>) - TouchText rule: A only, never on bump;
--   * a `replace` statue prop of the room (the league's plain glass statues) is taken out first.
-- The POKeMON on top is plus/statue/StatueField's (run time, the player's own disc model). Rooms that are not loaded are skipped.
local P = require("src.colosseum.plus.statue.StatuePlaces")

local M = {}
M.stats = { rooms = 0, statues = 0, replaced = 0 }

local function near(a, b, d) return math.abs((a or 0) - (b or 0)) <= (d or 2) end

function M.applyRoom(rec, list)
  if type(rec) ~= "table" or rec._cpstat1 then return 0 end
  rec._cpstat1 = true
  rec.props = rec.props or {}
  rec.obstacles = rec.obstacles or {}
  local n = 0
  for _, s in ipairs(list) do
    if s.replace then
      for i = #rec.props, 1, -1 do
        local p = rec.props[i]
        if p.piece == s.replace.piece and near(p.x, s.replace.x) and near(p.z, s.replace.z) then table.remove(rec.props, i); M.stats.replaced = M.stats.replaced + 1 end
      end
    end
    rec.props[#rec.props + 1] = { id = "cps1_" .. s.id, piece = P.piece(s), x = s.x, y = s.y or 0, z = s.z, f = s.pf or 0, scale = s.scale }
    rec.obstacles[#rec.obstacles + 1] = { id = "cps1_" .. s.id, kind = "sign", x = s.x, y = s.y or 0, z = s.z, f = 0, look = "cpstat1." .. s.id, model = false }
    n = n + 1
  end
  return n
end

function M.apply(c)
  if type(c) ~= "table" or type(c.rooms) ~= "table" then return end
  for id, list in pairs(P.ROOMS) do
    local rec = c.rooms[id]
    if rec then
      local n = M.applyRoom(rec, list)
      if n > 0 then M.stats.rooms = M.stats.rooms + 1; M.stats.statues = M.stats.statues + n end
    end
  end
end

return M
