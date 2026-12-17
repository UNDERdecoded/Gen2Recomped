-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ NEW GAME START OPTIONS (foundation round 2).
--
--   "normal"  the game's own opening: nothing to do (the slot is empty, so the
--             field starts a new game exactly as the vanilla NEW GAME).
--   "phenac"  DEVELOPMENT ONLY (offered with the editor's gate): a test start in
--             Phenac City. Once the new game's field is up, the + slot's story
--             point is set to the arrival in Phenac (M.STORY: the milestones up
--             to it, as the field's own F6 debug step does) and the field loads
--             Phenac (M.ROOM, entry M.ENTRY). It changes only this + slot's own
--             save (a COLOSSEUM+ run never touches the vanilla files).
-- The new game's party (the disc's starters) is kept as the new game made it.

local M = {}
M.STORY = 995       -- arrived in Phenac (the arrival + the first battle there)
M.ROOM = "M1_out"
M.ENTRY = 5         -- the plaza
M.SETTLE = 20       -- frames the new game's field runs first
M.stats = { applied = 0 }

function M.apply(session, f, opt)
  if opt ~= "phenac" then session.startDone = true; return true end
  session.startFrames = (session.startFrames or 0) + 1
  if session.startFrames < M.SETTLE then return false end
  local sc = f.scripts
  if not (sc and sc.flags and f.rooms and f.events) or f.events.phase or f.battle then
    if session.startFrames > 60 * 30 then session.startDone = true; session:toast("COLOSSEUM+: the Phenac start gave up (the field was never ready)", 8) end
    return false
  end
  session.startDone = true
  local ix
  for i, r in ipairs(f.rooms) do if r.name == M.ROOM and r.archive == M.ROOM then ix = i; break end end
  if not ix then session:toast("COLOSSEUM+: " .. M.ROOM .. " is not in the cache", 6); return false end
  if sc.cut then sc.cut.locked = false end
  sc.flags:setStory(M.STORY)
  pcall(sc.reload, sc)
  f:loadRoom(ix, M.ENTRY)
  M.stats.applied = M.stats.applied + 1
  session.store:setVar("plus.devStart", M.ROOM)
  session:toast("COLOSSEUM+ DEV START: Phenac City (story " .. M.STORY .. ")", 4)
  return true
end

return M
