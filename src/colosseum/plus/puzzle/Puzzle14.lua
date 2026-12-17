-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 14: the one seam between hm/HmObstacles (and PlusContent's validator) and the round-14 puzzle
-- kinds - the TYPE PUZZLE kit (puzzle/TypePuzzle, kind `type`) and the GYM MECHANICS (puzzle/GymMech14: rider,
-- crumble, belt, crane, console, beam, mirror, receiver, tide, pump, float, statue). Every "-- plus14" hook line in
-- those files calls this module only. The kinds list is plain data (no heavy requires) so the validator can load it.

local M = {}
M.KINDS = { type = true, rider = true, crumble = true, belt = true, crane = true, console = true, beam = true, mirror = true,
  receiver = true, tide = true, pump = true, float = true, statue = true }
-- HmObstacles.R: how far an obstacle blocks / how A finds it (negative: our own colliders; -1000: never "in front")
M.R = { type = -1, rider = -1, console = -1, beam = -1, mirror = -1, receiver = -1, pump = -1, statue = -1,
  crane = -1000, crumble = -1000, belt = -1000, tide = -1000, float = -1000 }

local function TP() return require("src.colosseum.plus.puzzle.TypePuzzle") end
local function GM() return require("src.colosseum.plus.puzzle.GymMech14") end

local installed = false
local function install()
  if installed then return end
  local Obst = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  if not Obst then return end
  for k, v in pairs(M.R) do Obst.R[k] = v end
  installed = true
end

function M.modelKind(o)
  if not M.KINDS[o.kind] then return nil end
  install()
  if o.kind == "type" then return TP().modelKind(o) end
  return GM().modelKind(o)
end
function M.actorArg(o)
  if not M.KINDS[o.kind] then return nil end
  if o.kind == "type" then return TP().actorArg(o) end
  return GM().actorArg(o)
end
function M.build(st, session, f)
  install()
  local any = false
  for _, o in ipairs(st.list) do if M.KINDS[o.kind] then any = true; break end end
  if not any then return end
  TP().build(st, session, f)
  GM().build(st, session, f)
  st.p14 = true
end
function M.update(session, f, st, dt)
  if not st.p14 then return end
  TP().update(session, f, st, dt)
  GM().update(session, f, st, dt)
end
function M.script(session, f, st, o)
  if not M.KINDS[o.kind] then return nil end
  if o.kind == "type" then return TP().script(session, f, st, o) end
  return GM().script(session, f, st, o)
end
-- HmObstacles.act's lists: belts / tides / cranes (a lever, a plate, a solved type puzzle, a receiver, a trial)
function M.act(st, def)
  if not (def and (def.belts or def.tides or def.cranes)) then return 0 end
  return GM().act(st, def) or 0
end
-- PlusContent: the entity checks of our kinds; err(field, why)
function M.validate(e, err)
  if not M.KINDS[e.kind] then return end
  if e.kind == "type" then TP().validate(e, err) else GM().validate(e, err) end
end

return M
