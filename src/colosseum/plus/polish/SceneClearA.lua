-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH A (2026-12-21; USER BUG: "the vanilla cutscene where the THUGS come out and DRIVE OFF has their
-- vehicle drive straight INTO the Colosseum+ GYM building placed in that town, and at one point the scene camera looks at
-- a wall"): the Outskirt Stand opening (S1_out fn 8, the truck's clip 2 drives off - docs PLAN "the Stand truck") ran
-- with GYM 2's engine shed (overlays/S1_out_assets2) and the overlay's other + pieces standing in the truck's way and in
-- the scene cameras' view. The disc's scenes were framed for the disc's town.
--
-- Rule: while a DISC script scene holds the field in a DISC room (field/FieldCutscene: the script camera `cut.cam` set or
-- the scene `locked`), every Colosseum+ overlay actor of that room - kit buildings, library pieces, + people, the +
-- doors' panels - is not drawn, so the scene plays as on the disc (the movers' paths and every camera key see only the
-- disc's town). Collision is untouched (scripted movers are placed by the script). When the scene ends, everything is
-- shown again. + rooms (their own scenes: plus/scene/SceneCam) are never touched.
-- PlusField calls M.tick(pf, f) every frame ("-- polishA" line). M.OFF = true switches the rule off (comparison shots).

local M = {}
M.OFF = false
M.stats = { hides = 0, shows = 0, frames = 0 }
M.hidden = {}   -- [actor] = original draw

-- pure: is a disc scene holding the field? (the script camera set, or the scene's lock)
function M.sceneOn(f)
  if not f or not f.rec or f.rec.plusRoom then return false end
  local cut = f.scripts and f.scripts.cut
  -- townfit6: OUR OWN scene camera (plus/space/SpaceScene: E4's well keepers, E16's survey photo, ...) is a script camera too: it hid the very
  -- person and pieces the shot was about
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if cut and cut.cam ~= nil and not cut.locked and SS and SS.owned == cut.cam then return false end
  return cut ~= nil and (cut.cam ~= nil or cut.locked == true)
end

-- pure: is this actor one of the + overlay's? (PlusField's injected npcs / props, HmDoor's panels)
function M.isPlus(a)
  return type(a) == "table" and (a.plus ~= nil or a.plusKind ~= nil or a.plusDoor ~= nil or a.pieceRef ~= nil)
end

local function noDraw() return 0 end

local function hide(a)
  if M.hidden[a] ~= nil then return end -- (false = no own draw: the class method)
  M.hidden[a] = rawget(a, "draw") or false
  a.draw = noDraw
  a._sceneClearA = true
  M.stats.hides = M.stats.hides + 1
end

local function showAll()
  for a, d in pairs(M.hidden) do
    if d then a.draw = d else a.draw = nil end
    a._sceneClearA = nil
    M.stats.shows = M.stats.shows + 1
  end
  M.hidden = {}
end

function M.tick(pf, f)
  if M.OFF or not M.sceneOn(f) then
    if next(M.hidden) then showAll() end
    return false
  end
  M.stats.frames = M.stats.frames + 1
  for _, a in ipairs(f.npcs or {}) do if M.isPlus(a) then hide(a) end end
  local P = f.props
  for _, a in ipairs(P and P.list or {}) do if a.plusDoor then hide(a) end end
  return true
end

return M
