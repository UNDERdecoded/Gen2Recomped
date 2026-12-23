-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH C (2026-12-21, user: "doorways are proper doorways with animated doors"): a + door that wears the
-- game's own door panel (`look`, hm/HmDoor) takes Wes through it in the game's order - he STOPS at the door, the door
-- OPENS (its clip plays out), then he WALKS IN (the room change) - as field/DoorHold66 does for the disc's house doors.
-- hm/HmDoor already opens the panel as Wes comes near (26 u); when he reaches the warp circle while the clip still runs,
-- PlusField's door pass asks M.ready(d) first (one "-- polishC" line) and the room change waits for the panel to stand
-- open. Wes is held on the spot where he reached the circle while he waits. A door with no panel, a panel
-- with no clip, or a clip that never ends (M.MAX seconds) never holds anyone.

local M = {}
M.ON = true
M.MAX = 2.0          -- the longest wait (s): the + panels' clips run ~40 frames (1.3 s); the game's house door slides in 22
M.stats = { holds = 0, released = 0, timeouts = 0 }
M.wait = {}

local function now() return (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock() end

-- the HmDoor entry of a door def (by id within the current door state)
function M.entry(d)
  local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
  local st = HD and HD.state
  if not (st and d and d.look) then return nil end
  for _, e in ipairs(st.list or {}) do if e.def == d or (e.def and d.id and e.def.id == d.id) then return e end end
  return nil
end

-- pure: is a panel actor's state past its opening clip?
function M.isOpen(a) return a == nil or a.hidden == true or a.state == "open" or (a.state ~= "opening" and a.clip == false) end

-- may Wes walk through `d` now? (false = stop and wait for the panel)
function M.ready(d, f)
  if not M.ON or not (d and d.look) then return true end
  local e = M.entry(d)
  if not e then return true end
  local key = tostring(d.id)
  if M.isOpen(e.a) then
    if M.wait[key] then M.wait[key] = nil; M.wait[key .. "@"] = nil; M.stats.released = M.stats.released + 1 end
    return true
  end
  local t = now()
  if not M.wait[key] then M.wait[key] = t; M.stats.holds = M.stats.holds + 1 end
  if t - M.wait[key] > M.MAX then M.wait[key] = nil; M.wait[key .. "@"] = nil; M.stats.timeouts = M.stats.timeouts + 1; return true end
  -- the stop: Wes stands at the door while it opens (kept on the spot where he reached the warp circle)
  local p = f and f.player
  if p then
    local h = M.wait[key .. "@"]
    if not h then M.wait[key .. "@"] = { p.x, p.z } else p.x, p.z = h[1], h[2] end
  end
  return false
end

return M
