-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ THE AERIE'S WRECK - ONE LAYOUT for the cinematic (shot 4.4, CpiSet.wreckGlb) and for any field room that
-- builds the crash site (the playable ruins: CPLUS-CREDITS-1 / later rounds). Pure data + two helpers; no room or quest
-- file is touched here. -- cpintro4
-- Pieces: assets/catalog/aerie.lua ("aerie.<id>"), models data/models/library_cpintro4.lua (ORIGINAL Blender models,
-- tools/colosseum_plus/assets/make_library_models_cpintro4.py).
-- Units: FIELD units (Wes ~17.5 u). Axes: x across, z toward the camera (south), y up; f = degrees about y, 0 = the
-- piece's front toward +z (the field camera), the catalog rule. Origin = the middle of the crash site, on the sand.
-- THE WAY IN: the BREACH's opening (36 u clear width, ~30 u clear height under the torn top, the floor at y 2) faces +z; its threshold (stand here) and
-- the inside of the passage are given in M.ENTRY (world positions for the layout below, before any room offset).

local M = {}

M.PIECES = {
  -- piece id (aerie.<id>), x, z, f, scale; solid = blocks walking (the catalog's coll box), note
  { "breach", 0, -40, 0, 1.0, solid = true, note = "the hull wall with the torn opening: THE WAY IN" },
  { "hull", -175, -95, 25, 1.0, solid = true, note = "the leaning lens-hull section" },
  { "ring", 200, -130, -35, 1.0, solid = true, note = "the broken rotor ring arching out of the dune (passable under the arch is NOT promised: the buried end is solid)" },
  { "dais", -95, 60, 15, 1.0, solid = true, note = "the burst tube dais, half full of sand" },
  { "console", -40, 95, -20, 1.0, solid = true, note = "the toppled console, screen still lit (the readable log)" },
  { "debris", 120, 40, -15, 1.0, solid = false, note = "plates, girder, engine pod" },
  { "debris", -230, 70, 60, 0.9, solid = false },
  { "debris", 60, 170, 150, 0.8, solid = false },
  { "debris", 290, 10, -100, 0.85, solid = false },
}

-- the breach's opening in its own model space (f 0, scale 1): threshold in front, the passage running back (-z)
M.BREACH = { opening = { x0 = -18, x1 = 18, y0 = 2, y1 = 30 }, threshold = { 0, 2, 22 }, inside = { 0, 2, -20 }, passageEnd = { 0, 2, -36 } }

local function place(p, q)
  local a = math.rad(p[4] or 0)
  local s = p[5] or 1
  local x, y, z = q[1] * s, q[2] * s, q[3] * s
  return { p[2] + x * math.cos(a) + z * math.sin(a), y, p[3] - x * math.sin(a) + z * math.cos(a) }
end

-- world spots of the way in (the first "breach" piece): { threshold = {x,y,z}, inside = {...}, passageEnd = {...}, f }
function M.entry(pieces)
  for _, p in ipairs(pieces or M.PIECES) do
    if p[1] == "breach" then
      return { threshold = place(p, M.BREACH.threshold), inside = place(p, M.BREACH.inside), passageEnd = place(p, M.BREACH.passageEnd), f = p[4] or 0 }
    end
  end
end
M.ENTRY = M.entry()

-- cpintro5 (the user: "polish the crash site ... make it more detailed"): every piece above has a DETAIL companion
-- (catalog "aerie.<id>_det", model lib_aerie_<id>_det_ci5) drawn at the same x / z / f / scale, no collision of its own;
-- and the crash site gets SET DRESSING round the pieces (the impact trench along the furrow from the east, debris scatters,
-- half-buried crates, tube glass). A field room adds both lists to the PIECES it copies (rows in the same format).
M.DETAIL = { breach = "breach_det", hull = "hull_det", ring = "ring_det", dais = "dais_det", debris = "debris_det", console = "console_det" }
M.DRESSING = {
  { "crater", 170, 100, 8, 1.0, solid = false, note = "the scorched trench the Aerie ploughed in from the east (flat, berms <= 6 u: walk over it)" },
  { "scatter", 60, 10, 30, 1.0, solid = false }, { "scatter", -135, 5, 200, 1.0, solid = false }, { "scatter", 30, 125, 95, 0.9, solid = false },
  { "crates", -160, 150, 30, 1.0, solid = true, note = "thrown out of the hold" }, { "crates", 245, -45, -60, 0.9, solid = true },
  { "shards", -45, 40, 20, 1.0, solid = false, note = "tube glass flung from the dais" }, { "shards", -175, 115, -40, 0.85, solid = false },
}
-- glowing bits for flicker / sparks (model space, y up, per catalog piece id; kind = glow | flicker | spark), from
-- make_library_models_cpintro5.py's manifest
M.FX = {
  hull_det = { { "spark", -10.06, 49.14, 30.33 }, { "flicker", -11.33, 6.52, 43.03 } },
  breach_det = { { "spark", 1.88, 49.23, -15.12 }, { "glow", 0, 41.0, -16.0 }, { "flicker", 0, 41.0, -28.0 }, { "glow", 0, 41.0, -40.0 } },
  ring_det = { { "flicker", 82.11, 61.02, 0.0 }, { "spark", -94.43, 55.66, -2.81 } },
  dais_det = { { "flicker", 0, 7.8, 31.2 } },
  debris_det = { { "spark", 21.91, 8.5, 23.0 } },
  console_det = { { "flicker", 0, 8.6, 3.0 }, { "spark", -0.06, 0.3, -17.0 } },
}

-- the layout as field props for a room's prop list: { piece = "aerie.<id>", x, z (+ ox / oz), f (+ of), scale }
-- cpintro5: opts.all = also the detail companions and the set dressing (the cinematic); without it the list is the old one
function M.props(ox, oz, of, opts)
  local out = {}
  local list = M.PIECES
  if opts and opts.all then -- cpintro5
    list = {}
    for _, p in ipairs(M.PIECES) do
      list[#list + 1] = p
      local d = M.DETAIL[p[1]]
      if d then list[#list + 1] = { d, p[2], p[3], p[4], p[5], solid = false, detailOf = p[1] } end
    end
    for _, p in ipairs(M.DRESSING) do list[#list + 1] = p end
  end
  for _, p in ipairs(list) do
    local x, z = p[2], p[3]
    if of and of ~= 0 then
      local a = math.rad(of)
      x, z = p[2] * math.cos(a) + p[3] * math.sin(a), -p[2] * math.sin(a) + p[3] * math.cos(a)
    end
    out[#out + 1] = { piece = "aerie." .. p[1], x = x + (ox or 0), z = z + (oz or 0), f = (p[4] or 0) + (of or 0), scale = p[5] or 1, solid = p.solid, detailOf = p.detailOf }
  end
  return out
end

-- cpintro5: the model id of a catalog piece id ("aerie.hull" / "hull" -> lib_aerie_hull_ci4, "hull_det" -> lib_aerie_hull_det_ci5,
-- dressing -> lib_aerie_<id>_ci5)
function M.modelOf(piece)
  local id = tostring(piece):gsub("^aerie%.", "")
  if id:match("_det$") then return "lib_aerie_" .. id .. "_ci5" end
  for _, p in ipairs(M.DRESSING) do if p[1] == id then return "lib_aerie_" .. id .. "_ci5" end end
  return "lib_aerie_" .. id .. "_ci4"
end

-- cpintro5: the FX points of a placed prop row (props()), world (+ y0): list of { kind, x, y, z }
function M.fxOf(prop, y0)
  local list = M.FX[(tostring(prop.piece):gsub("^aerie%.", ""))]
  local out = {}
  if not list then return out end
  local a, s = math.rad(prop.f or 0), prop.scale or 1
  for _, q in ipairs(list) do
    local x, y, z = q[2] * s, q[3] * s, q[4] * s
    out[#out + 1] = { q[1], prop.x + x * math.cos(a) + z * math.sin(a), (y0 or 0) + y, prop.z - x * math.sin(a) + z * math.cos(a) }
  end
  return out
end

return M
