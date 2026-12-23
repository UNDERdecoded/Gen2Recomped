-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.29+): the tables of BLUEPRINTS / PREFABS, PERFORMANCE and the review
-- fixes. Pure (no love.*), applied onto OutpostData by OutpostData.lua's "-- build4" line (after round 3's OutpostData3):
--   * the PLANK DOOR becomes an ANIMATED door: its frame is the piece, its leaf a second model hinged at `hinge` (piece-local,
--     the model's units) that the field turns open as someone walks up (outpost/OutpostDoor) - make_library_models_ob4.py.
--   * pieces per base 4,000 (a blueprint's own limit), the performance BUDGETS (desktop / phone: chunk size, storey bands,
--     members per bake, re-bake milliseconds a frame, LOD and draw distances) and the LOD class of each piece (DETAIL pieces
--     leave the far LOD bakes and stop drawing sooner).
--   * the BASEMENT PIT (outpost/OutpostPit): how deep a dug cell's pit goes under its level, the yard's ground in the editor.

local M = {}

-- the door: the frame model (the piece) + the leaf (hinge at local x / y / z, the leaf running +X), how it swings
M.DOOR = { id = "m_door", frame = "outbuild4.door_frame", leaf = "outbuild4.door_leaf", hinge = { -5.5, 0, 0.6 }, open = 82, reach = 26, speed = 4.5,
  name = "PLANK DOOR" }

M.MAX_PIECES = 4000

-- PERFORMANCE (outpost/OutpostChunks, OutpostPerf): BUDGETS by device class
M.BUDGETS = {
  desktop = { cell = 64, band = 1, maxMembers = 96, maxVerts = 20000, bakeMs = 4, lod = 900, far = 2600, detailFar = 700, smallFar = 1100, cull = true },
  phone = { cell = 64, band = 1, maxMembers = 64, maxVerts = 10000, bakeMs = 2.5, lod = 520, far = 1500, detailFar = 380, smallFar = 650, cull = true },
}
-- a piece's LOD class: "detail" (furniture, fittings: out of the far bakes, drawn to detailFar), "small" (posts, beams,
-- railings, windows: to smallFar), else "main" (walls, floors, roofs: to far)
M.LOD_DETAIL = { m_table = true, m_chair = true, m_shelf = true, m_planter = true, m_window = true, m_door = true, m_awning = true,
  chest = true, cot = true, nest = true, crates = true, barrel = true, sign = true, radio = true }
M.LOD_SMALL = { m_column = true, m_beam = true, m_railing = true, m_chimney = true, lamp = true, fence = true }
function M.lodClass(bid) if M.LOD_DETAIL[bid] then return "detail" elseif M.LOD_SMALL[bid] then return "small" end return "main" end

-- the BASEMENT PIT: the pit floor lies this far under the dug level's floor top (the foundation blocks' skirt), the walls'
-- earth strata, the yard in the editor
M.PIT = { under = 5, rim = 0.35, strata = 6 }

function M.extend(D)
  local bd = D.BUILD[M.DOOR.id]
  if bd then
    bd.piece = M.DOOR.frame
    bd.leaf = M.DOOR.leaf
    bd.hinge = M.DOOR.hinge
    bd.name = M.DOOR.name
    bd.cardRef = "outbuild3.door" -- (round 3's door model, ajar: the palette card shows frame and leaf together)
  end
  D.DOOR = M.DOOR
  D.RULES.maxPieces = math.max(D.RULES.maxPieces or 80, M.MAX_PIECES)
  D.BUDGETS = M.BUDGETS
  D.lodClass = M.lodClass
  D.PIT = M.PIT
  return D
end

return M
