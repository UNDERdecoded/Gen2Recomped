-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A DISC DOOR PANEL USED OUTSIDE ITS ROOM STANDS SHUT THE GAME'S WAY (models round 15). No disc data here.
--
-- FROM CODE (models/PropAnim, FORMATS "Doors and small sets"): the room loader loops a set's first clip; the
-- floor load's native 96 state 3 then puts a door set in its CLOSED pose = the row's closed clip (+0x03), or,
-- when that is -1 (every door row on the USA disc), the CLOSE clip (+0x01) at its end - and holds it (loop
-- mode 0). The model's bind pose is never shown. COLOSSEUM+'s door panels (hm/HmDoor: BuildKit buildings, +
-- doors with a `look`) started and ended in the BIND pose (a.clip = false) and used clips 1 / 2 by position.
-- Here: the panel's own door row (the disc room's row whose object names that set, PropAnim.setOf) gives the
-- clips; the panel starts held at the closed pose and a.doorRow keeps PropAnim from dropping it to the bind pose
-- after a close. A set with no door row uses clips 0 / 1 (open / close: every door set's order on the disc).

local M = {}
M.stats = { rows = 0, fallback = 0, held = 0 }
M.FALLBACK = { open = 0, close = 1, opened = -1, closed = -1, kind = 1 }

-- the door row of a disc room's set (room archive name, 1-based set)
function M.rowFor(f, roomName, set)
  local okD, D23 = pcall(require, "src.colosseum.field.Door23")
  local rows = okD and D23.table(f)
  local okF, F21 = pcall(require, "src.colosseum.field.Field21")
  local doc = okF and F21.doc(f)
  local PA = require("src.colosseum.models.PropAnim")
  if rows and doc and doc.floors then
    for _, row in pairs(rows) do
      local fl = doc.floors[row.room]
      if fl and fl.archive == roomName and PA.setOf(row) == set then M.stats.rows = M.stats.rows + 1; return row end
    end
  end
  M.stats.fallback = M.stats.fallback + 1
  return M.FALLBACK
end

-- the floor load's state 3 on an actor: closed clip, else the close clip at its end; held
function M.close(a, row)
  local PA = require("src.colosseum.models.PropAnim")
  row = row or M.FALLBACK
  a.doorRow = row
  local c
  if (row.closed or -1) >= 0 then c = PA.hold(a, row.closed, false) else c = PA.hold(a, row.close, true) end
  a.state = "closed"
  if c then M.stats.held = M.stats.held + 1 end
  return c
end

-- the 1-based clip index of the row's open / close clip (for FieldProps:play)
function M.clipIx(row, which)
  row = row or M.FALLBACK
  local k = which == "open" and row.open or row.close
  return (k or (which == "open" and 0 or 1)) + 1
end

return M
