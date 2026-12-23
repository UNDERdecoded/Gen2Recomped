-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (COLOSSEUM_PLUS.md 43.21+): the tables of THE EDITOR. Pure (no love.*), applied onto
-- OutpostData by OutpostData.lua's "-- build3" line (after round 2's OutpostData2):
--   * the MODULAR KIT (catalog theme outbuild3, tools/colosseum_plus/assets/make_library_models_ob3.py): foundations,
--     floors, ceilings, walls (frame / stone / brick), a doorway, a windowed wall, an arch, doors, windows, stairs,
--     railings, columns, beams (trims), roof panels and half-gable triangles, gable ends, interior / exterior details.
--     Each one costs MATERIALS straight from the bag when placed in the editor (`cost`, scaled by the piece's size), so
--     the editor needs no crafting step; undo / delete give them back. `walk` = a surface Wes stands on ("flat" top or a
--     "ramp" along local +Z), `boxes` = its solid parts (local units before scale) for the multi-storey collision.
--   * the EDITOR's limits (pieces per base 1,500), the levels' defaults (ceiling 26 u, floor 2 u).
--   * GATHERING GROUNDS on the late roads R10 - R14 (coordinator 2026-12-22) and the gathering nodes' new looks (the road's
--     own trees with a felling ribbon, vein rocks).
-- Units: the model's origin = the middle of its footprint at its BOTTOM; w along local X, d along Z, h up; FRONT = +Z.

local M = {}

-- the editor's palette categories (in this order)
M.CATS = { "STRUCTURE", "OPENINGS", "STAIRS", "ROOF", "BUILDERS", "DETAIL", "KITS" }

local function B(t) t.grid = t.grid or 8; t.editor = true; t.scale = t.scale or 1; return t end
M.BUILDS = {
  -- STRUCTURE
  B{ id = "m_foundation", name = "STONE FOUNDATION BLOCK", piece = "outbuild3.foundation", w = 32, d = 32, h = 4, layer = "floor", solid = false, walk = "flat", cat = "STRUCTURE", cost = { stone = 3 } },
  B{ id = "m_floor", name = "BOARD FLOOR", piece = "outbuild3.floor", w = 32, d = 32, h = 2, layer = "floor", solid = false, walk = "flat", cat = "STRUCTURE", cost = { plank = 2 } },
  B{ id = "m_ceiling", name = "JOISTED CEILING / UPPER FLOOR", piece = "outbuild3.ceiling", w = 32, d = 32, h = 3, layer = "floor", solid = false, walk = "flat", cat = "STRUCTURE", cost = { plank = 2, wood = 1 } },
  B{ id = "m_wall", name = "FRAMED PLASTER WALL", piece = "outbuild3.wall_frame", w = 32, d = 3, h = 26, layer = "wall", solid = true, cat = "STRUCTURE", cost = { plank = 2 } },
  B{ id = "m_wall_stone", name = "STONE WALL", piece = "outbuild3.wall_stone", w = 32, d = 4, h = 26, layer = "wall", solid = true, cat = "STRUCTURE", cost = { stone = 3 } },
  B{ id = "m_wall_brick", name = "BRICK WALL", piece = "outbuild3.wall_brick", w = 32, d = 4, h = 26, layer = "wall", solid = true, cat = "STRUCTURE", cost = { brick = 3 } },
  B{ id = "m_column", name = "TURNED COLUMN", piece = "outbuild3.column", w = 5, d = 5, h = 26, layer = "object", solid = true, cat = "STRUCTURE", cost = { stone = 1, wood = 1 } },
  B{ id = "m_beam", name = "TIMBER BEAM / TRIM", piece = "outbuild3.beam", w = 32, d = 3, h = 3, layer = "object", solid = false, cat = "STRUCTURE", cost = { plank = 1 } },
  -- OPENINGS (the doorway and the arch: solid jambs and lintel, open in the middle)
  B{ id = "m_doorway", name = "DOORWAY WALL", piece = "outbuild3.wall_doorway", w = 32, d = 3, h = 26, layer = "wall", solid = true, cat = "OPENINGS", cost = { plank = 2 },
    boxes = { { -16, 0, -1.5, -6, 26, 1.5 }, { 6, 0, -1.5, 16, 26, 1.5 }, { -6, 21, -1.5, 6, 26, 1.5 } } },
  B{ id = "m_window_wall", name = "WINDOWED WALL", piece = "outbuild3.wall_windowed", w = 32, d = 3, h = 26, layer = "wall", solid = true, cat = "OPENINGS", cost = { plank = 2, glass = 1 } },
  B{ id = "m_arch", name = "STONE ARCH", piece = "outbuild3.arch", w = 32, d = 4, h = 26, layer = "wall", solid = true, cat = "OPENINGS", cost = { stone = 4 },
    boxes = { { -16, 0, -2, -8, 26, 2 }, { 8, 0, -2, 16, 26, 2 }, { -8, 20, -2, 8, 26, 2 } } },
  B{ id = "m_door", name = "PLANK DOOR (AJAR)", piece = "outbuild3.door", w = 13, d = 3, h = 21, layer = "object", solid = false, cat = "OPENINGS", attach = "wall", cost = { plank = 2, metal = 1 } },
  B{ id = "m_window", name = "SHUTTERED WINDOW", piece = "outbuild3.window", w = 12, d = 3, h = 11, layer = "object", solid = false, cat = "OPENINGS", attach = "wall", cost = { plank = 1, glass = 1 } },
  -- STAIRS / RAILINGS
  B{ id = "m_stairs", name = "STAIR FLIGHT", piece = "outbuild3.stairs", w = 16, d = 32, h = 28, layer = "object", solid = false, walk = "ramp", cat = "STAIRS", cost = { plank = 3 } },
  B{ id = "m_railing", name = "RAILING", piece = "outbuild3.railing", w = 32, d = 2, h = 11, layer = "wall", solid = true, cat = "STAIRS", cost = { wood = 1, plank = 1 } },
  -- ROOF (panels: a slab lying in local XZ, 2 u thick; the builder tilts and sizes them)
  B{ id = "m_roof", name = "SHINGLE ROOF PANEL", piece = "outbuild3.roof_panel", w = 32, d = 32, h = 2, layer = "roof", solid = false, cat = "ROOF", cost = { plank = 2 } },
  B{ id = "m_roof_tl", name = "ROOF CORNER (LEFT)", piece = "outbuild3.roof_tri_l", w = 32, d = 32, h = 2, layer = "roof", solid = false, cat = "ROOF", cost = { plank = 1 } },
  B{ id = "m_roof_tr", name = "ROOF CORNER (RIGHT)", piece = "outbuild3.roof_tri_r", w = 32, d = 32, h = 2, layer = "roof", solid = false, cat = "ROOF", cost = { plank = 1 } },
  B{ id = "m_gable", name = "GABLE END", piece = "outbuild3.gable", w = 32, d = 3, h = 16, layer = "wall", solid = false, cat = "ROOF", cost = { plank = 1 } },
  B{ id = "m_chimney", name = "BRICK CHIMNEY", piece = "outbuild3.chimney", w = 8, d = 8, h = 20, layer = "object", solid = true, cat = "ROOF", cost = { brick = 2 } },
  -- DETAIL (interior / exterior)
  B{ id = "m_table", name = "TRESTLE TABLE", piece = "outbuild3.table", w = 18, d = 10, h = 8, layer = "object", solid = true, cat = "DETAIL", cost = { plank = 2 } },
  B{ id = "m_chair", name = "CHAIR", piece = "outbuild3.chair", w = 6, d = 6, h = 11, layer = "object", solid = false, cat = "DETAIL", cost = { plank = 1 } },
  B{ id = "m_shelf", name = "WALL SHELF", piece = "outbuild3.shelf", w = 14, d = 4, h = 16, layer = "object", solid = false, cat = "DETAIL", attach = "wall", cost = { plank = 1 } },
  B{ id = "m_planter", name = "FLOWER BOX", piece = "outbuild3.planter", w = 14, d = 5, h = 7, layer = "object", solid = false, cat = "DETAIL", attach = "wall", cost = { plank = 1, berry = 1 } },
  B{ id = "m_awning", name = "CANVAS AWNING", piece = "outbuild3.awning", w = 24, d = 10, h = 5, layer = "object", solid = false, cat = "DETAIL", attach = "wall", cost = { fibre = 3, wood = 1 } },
}

-- the palette's PRESETS (a build + its starting size): no new model needed for a half wall
M.PRESETS = {
  { id = "half_wall", b = "m_wall", name = "HALF WALL", cat = "STRUCTURE", sy = 0.5 },
  { id = "low_stone", b = "m_wall_stone", name = "LOW STONE WALL", cat = "STRUCTURE", sy = 0.4 },
  { id = "post", b = "m_column", name = "SHORT POST", cat = "STAIRS", sy = 0.45 },
}

-- the builders (OutpostEdit.roof / arc): their parameters, defaults and limits
M.BUILDERS = {
  roof = { styles = { "gable", "hip", "shed", "curved" }, pitch = 30, pitchMin = 5, pitchMax = 60, over = 4, overMax = 16, segs = 6, segsMax = 16 },
  arc = { radius = 64, radiusMin = 24, radiusMax = 180, sweep = 180, sweepMin = 15, sweepMax = 360, segs = 8, segsMax = 24, piece = "m_wall_stone" },
}

M.LEVEL = { h = 26, t = 2, hMin = 14, hMax = 60, tMin = 1, tMax = 8, min = -2, max = 4 }
M.MAX_PIECES = 1500
M.HISTORY = 200 -- commands kept per base for the session (undo / redo)

-- ---- GATHERING on R10 - R14 (coordinator 2026-12-22): fitting each road's land; veins on the mountain roads ---------------
-- (spots are dropped at run time when they fall on water, lava, a stop, a find, a door / person, steep ground - Outpost.
-- landFree - and kept clear of the road's BUILDABLE LOTS, its JUMP sites and the enemy camps: M.nodeClear)
M.GROUNDS = {
  -- R10 the volcanic road: ash, basalt, cinder; ore and diamond in the black rock
  ["plus:road_r10"] = {
    { id = "r10a", z = 2300, side = -1, off = 470, kinds = { "ore", "ore", "boulders", "boulders", "sand", "diamond_vein" } },
    { id = "r10b", z = 6500, side = 1, off = 480, kinds = { "ore", "boulders", "sand", "ore", "diamond_vein", "scrub" } },
  },
  -- R11 dunes, salt marsh, beach: sand, clay at the brackish pools, dune scrub
  ["plus:road_r11"] = {
    { id = "r11a", z = 2200, side = -1, off = 460, kinds = { "sand", "sand", "scrub", "scrub", "clay", "boulders" } },
    { id = "r11b", z = 5900, side = 1, off = 470, kinds = { "clay", "clay", "scrub", "sand", "sand", "tree" } },
  },
  -- R12 the mesa switchbacks (a mountain road): stone, ore, DIAMOND and EMERALD veins, a few hardy trees
  ["plus:road_r12"] = {
    { id = "r12a", z = 2000, side = -1, off = 470, kinds = { "boulders", "ore", "diamond_vein", "emerald_vein", "boulders", "tree" } },
    { id = "r12b", z = 6000, side = 1, off = 460, kinds = { "ore", "ore", "emerald_vein", "boulders", "diamond_vein", "scrub" } },
  },
  -- R13 open desert under the sky, the meteor scar: STAR veins, ore, sand
  ["plus:road_r13"] = {
    { id = "r13a", z = 5300, side = 1, off = 560, kinds = { "star_vein", "ore", "boulders", "sand", "scrub", "star_vein" } },
    { id = "r13b", z = 7200, side = -1, off = 480, kinds = { "ore", "boulders", "sand", "scrub", "emerald_vein" } },
  },
  -- R14 the glass sand: sand, shards of ore, diamond in the fused glass
  ["plus:road_r14"] = {
    { id = "r14a", z = 5300, side = 1, off = 560, kinds = { "sand", "sand", "ore", "boulders", "diamond_vein" } },
    { id = "r14b", z = 6200, side = -1, off = 500, kinds = { "sand", "scrub", "boulders", "diamond_vein", "ore" } },
  },
}
-- roads that grow gathering nodes but take no base (R13: POSTGAME left it no lot)
M.NODE_ROOMS = { ["plus:road_r13"] = true }
M.NODE_CLEAR = { lot = 140, jump = 320, camp = 600 } -- u kept between a node and a lot's edge / a jump site / an enemy camp

-- pure: may a node stand at road-local (lx, lz) on `room`? def = the segment's def (its buildable lots), roadX = fn(z),
-- jumps = { { z, off } } (jump/JumpSites' rows for this road), camps = { { z, off } } (enemycamp/CampData's rows)
function M.nodeClear(def, lx, lz, roadX, jumps, camps)
  local C = M.NODE_CLEAR
  for _, l in ipairs(def and def.buildable or {}) do
    if type(l.x) == "number" and (lx - l.x) ^ 2 + (lz - l.z) ^ 2 < ((l.r or 140) + C.lot) ^ 2 then return false, "lot" end
  end
  local rx = roadX and roadX(lz) or 0
  for _, j in ipairs(jumps or {}) do
    local jx = (roadX and roadX(j.z) or 0) + (j.off or 0)
    if (lx - jx) ^ 2 + (lz - j.z) ^ 2 < C.jump ^ 2 then return false, "jump" end
  end
  for _, c in ipairs(camps or {}) do
    if math.abs(lz - c.z) < C.camp then return false, "camp" end
  end
  return true
end

-- the gathering nodes' looks (b: "the same detail bar as the road's own trees / rocks"): the road library's broadleaf /
-- conifer with a FELLING RIBBON (a red band and a painted blaze on the trunk, its own small model drawn with the tree),
-- vein-streaked ore rocks and gem veins (make_library_models_ob3.py)
M.NODE_LOOKS = {
  tree = { piece = "original3.orre_oak", mark = "outbuild3.mark_oak", alt = { piece = "original3.orre_pine", mark = "outbuild3.mark_pine" }, scale = 0.85 },
  ore = { piece = "outbuild3.ore_rock" },
  diamond_vein = { piece = "outbuild3.vein_diamond" },
  emerald_vein = { piece = "outbuild3.vein_emerald" },
  star_vein = { piece = "outbuild3.vein_star" },
}

function M.extend(D)
  for _, b in ipairs(M.BUILDS) do
    if not D.BUILD[b.id] then D.BUILDS[#D.BUILDS + 1] = b; b.ix = #D.BUILDS; D.BUILD[b.id] = b end
  end
  D.CATS, D.PRESETS, D.BUILDERS, D.LEVEL, D.HISTORY = M.CATS, M.PRESETS, M.BUILDERS, M.LEVEL, M.HISTORY
  D.RULES.maxPieces = math.max(D.RULES.maxPieces or 80, M.MAX_PIECES)
  for room, list in pairs(M.GROUNDS) do D.GROUNDS[room] = D.GROUNDS[room] or list end
  D.NODE_ROOMS = M.NODE_ROOMS
  D.nodeClear = M.nodeClear
  for kind, look in pairs(M.NODE_LOOKS) do
    local nd = D.NODES[kind]
    if nd then
      nd.piece = look.piece
      nd.mark = look.mark
      nd.alt = look.alt
      if look.scale then nd.scale = look.scale end
    end
  end
  return D
end

return M
