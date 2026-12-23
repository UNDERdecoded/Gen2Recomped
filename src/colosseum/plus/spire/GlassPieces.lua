-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 7: the GLASS LABYRINTH's light-puzzle pieces WEAR library models (chapter E14 / LQ18,
-- COLOSSEUM_PLUS.md 31.18). The puzzle rules stay puzzle/GymMech14's (beam, mirror, receiver, statue); an obstacle that
-- names `piece` (a catalog piece, or { unlit, lit } for a receiver / statue) is drawn as that ORIGINAL Blender model
-- (data/models/library_r7.lua) instead of GymMech14's code-built shape:
--   mirror   the pane turns with its state: state 1 ("\" - north <-> west, east <-> south) lies along world (1, 1), state 0
--            ("/") along (1, -1) - a FieldActor's local x runs to world (cos f, -sin f), so the yaw is -45 / 45 (+ `f`)
--   receiver / statue: the unlit or the lit piece by `o.lit`
--   beam     the lamp's piece (the STORM LENS) faces along the beam (`f`)
-- Called from hm/HmObstacles (makeActor / refreshModel: one anchored line each). Pure apart from the model lookup.

local M = {}
M.stats = { dressed = 0, missing = 0 }

-- which piece and which yaw for obstacle o (nil when it names no piece)
function M.pick(o)
  local d = o.def or {}
  local pc = d.piece
  if not pc then return nil end
  local k = o.kind
  if k == "mirror" then
    return type(pc) == "table" and pc[1] or pc, ((o.state or 0) == 1 and -45 or 45) + (d.yaw or 0)
  elseif k == "receiver" or k == "statue" then
    if type(pc) == "table" then return o.lit and (pc[2] or pc[1]) or pc[1], d.f or 0 end
    return pc, d.f or 0
  elseif k == "beam" then
    return type(pc) == "table" and pc[1] or pc, (d.f or 0) + (d.yaw or 0)
  end
  return nil
end

-- swap the actor's model / yaw (after HmObstacles made it, and after every refresh)
function M.dress(st, f, o, a)
  if not (o and a) then return end
  local id, yaw = M.pick(o)
  if not id then return end
  local P = require("src.colosseum.plus.assets.Pieces")
  local content = st and st.session and st.session.watcher and st.session.watcher.content
  local ok, pm = pcall(P.fieldModel, f or (st and st.f), id, tonumber(o.def.scale) or 1, content)
  if ok and pm and pm.mesh then
    a.m = pm
    a.facing = yaw
    M.stats.dressed = M.stats.dressed + 1
  else
    M.stats.missing = M.stats.missing + 1
  end
end

return M
