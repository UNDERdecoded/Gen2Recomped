-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH D round 2 (2026-12-21): PEOPLE STAND ON THE FINAL FLOOR. PlusField injects a + room's people right after the room
-- loads and snaps each one to f.coll:floorAt - before hm/HmGround has bound the room's terrain RELIEF (polish/PolishRelief),
-- so on raised terrain they stood on the flat 0 and were drawn 2-5 u sunk into a mound / bank (the polish D scan: e10_orval,
-- e10_valley's people, e11_vorn floating over its hollow). polish/PolishEdge.settle already lifts PROPS onto the relief;
-- this does the same for PEOPLE (plusKind "npcs"), once per actor, up or down, from HmGround's tick (one "-- polishD" line).
--   * the target is the relief's own height at the person's feet (a level / lift never moves anyone)
--   * an explicit y in the room data is kept when it is not ground level (a person placed on a terrace / deck / ledge:
--     |y - relief| > M.KEEP)
--   * only small moves (|dy| <= M.MAX): anything larger is a deliberate placement
-- Pure on its inputs (no love.*).

local M = {}
M.KEEP, M.MAX = 3, 12
M.stats = { settled = 0, kept = 0 }

-- pure: the y a person should stand at, or nil to leave him (e = the room record, ay = the actor's y, ry = the relief there)
function M.target(e, ay, ry)
  if type(ry) ~= "number" then return nil end
  if type(e.y) == "number" and e.y ~= 0 and math.abs(e.y - ry) > M.KEEP then return nil end -- (an explicit raised placement)
  if math.abs(ry - ay) < 0.25 or math.abs(ry - ay) > M.MAX then return nil end
  return ry
end

function M.settle(f)
  local co = f and f.coll
  local base = co and (co.hmBase or co)
  if not (base and base.relief and f.npcs) then return 0 end
  local PR = require("src.colosseum.plus.polish.PolishRelief")
  local n = 0
  for _, a in ipairs(f.npcs) do
    if a.plus and a.plusKind == "npcs" and not a._settledD and a.x then
      a._settledD = true
      local ok, ry = pcall(PR.floorH, base.relief, a.x, a.z)
      local y = ok and M.target(a.plus, a.y or 0, ry)
      if y then a.y = y; n = n + 1 else M.stats.kept = M.stats.kept + 1 end
    end
  end
  M.stats.settled = M.stats.settled + n
  return n
end

return M
