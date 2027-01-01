-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 17 (COLOSSEUM_PLUS.md 43.54; tag "-- build17"): MORE ROUTE RESOURCES on every road (user
-- 2026-12-24: "continue adding more resources for building materials like rocks, trees, ores and others throughout all of the
-- road areas"). Pure (no love.*), applied onto OutpostData by its "-- build17" line (after build14):
--   * NINE NEW NODE KINDS with original models (make_library_models_b17.py, catalog theme outbuild17): GRANITE BOULDER,
--     RICH IRON SEAM, COAL SEAM, GRAVEL BED, BARREL CACTUS, FALLEN LOG, DRIFTWOOD, FROST QUARTZ, SCRAP HEAP. They give the
--     bag's existing materials (no new bag rows), take the four tool kinds (axe / pickaxe / shovel / sickle), regrow like every
--     node (OutpostState.nodeState) and have a rare drop per tool tier (D.RARE).
--   * the RESOURCE FIELD (outpost/OutpostNodes17 places it at run time, on the live road): spots in three BANDS each side of
--     the road (near 460-900 u, mid 950-1600 u, far 1650-2500 u from the centre line), the kinds picked by the LAND under the
--     spot (RoadBiomeDecor.kitAt: desert / dunes / mesa / canyon / foothill / volcanic / forest / grass / salt / snow), by the
--     band (the far band has the bigger rocks, the rich seams, the coal and - rarely - a gem vein: rarity by distance), shore
--     kinds beside water, scrap round the road's wrecks, and per-road extras (M.ROAD_EXTRA).
--   * the ICE ROAD (the Northreach, plus:ice_road) grows nodes too (gather-only: no base).

local M = {}

M.NODES = {
  boulder_big = { title = "GRANITE BOULDER", piece = "outbuild17.boulder_big", spent = "desert.rock_shards", gives = { stone = { 3, 5 } }, bonus = { gravel = 0.3 },
    hits = 6, regrow = 480, help = { types = { "ROCK", "GROUND", "FIGHTING" }, hm = "strength" }, verb = "BREAK", sound = "rock", r = 15 },
  ore_rich = { title = "RICH IRON SEAM", piece = "outbuild17.ore_rich", spent = "desert.rock_shards", gives = { ore = { 2, 3 } }, bonus = { stone = 0.5 },
    hits = 5, regrow = 900, help = { types = { "ROCK", "GROUND", "FIGHTING", "STEEL" }, hm = "rock_smash" }, verb = "MINE", sound = "rock", r = 14, needsTool = "pickaxe", mines = 1 },
  coal_seam = { title = "COAL SEAM", piece = "outbuild17.coal_seam", spent = "desert.rock_shards", gives = { coal = { 1, 2 } }, bonus = { stone = 0.4 },
    hits = 4, regrow = 600, help = { types = { "ROCK", "GROUND", "FIRE" }, hm = "rock_smash" }, verb = "MINE", sound = "rock", r = 14, needsTool = "pickaxe", mines = 1 },
  gravel_bed = { title = "GRAVEL BED", piece = "outbuild17.gravel_bed", gives = { gravel = { 2, 3 } }, bonus = { stone = 0.3 },
    hits = 3, regrow = 300, help = { types = { "GROUND", "WATER" } }, verb = "DIG", sound = "dig", r = 13, solid = false },
  cactus = { title = "BARREL CACTUS", piece = "outbuild17.cactus", gives = { fibre = { 1, 2 } }, bonus = { berry = 0.5 },
    hits = 2, regrow = 260, help = { types = { "GRASS", "BUG", "GROUND" } }, verb = "CUT", sound = "leaf", r = 9, scale = 1.25 },
  log = { title = "FALLEN LOG", piece = "outbuild17.log", gives = { wood = { 2, 4 } }, bonus = { fibre = 0.2 },
    hits = 3, regrow = 420, help = { types = { "FIGHTING", "GRASS", "BUG", "STEEL" }, move = "cut" }, verb = "CHOP", sound = "chop", r = 13 },
  driftwood = { title = "DRIFTWOOD", piece = "outbuild17.driftwood", gives = { wood = { 1, 3 } }, bonus = { fibre = 0.3 },
    hits = 2, regrow = 300, help = { types = { "WATER", "FIGHTING", "GRASS" }, move = "cut" }, verb = "CHOP", sound = "chop", r = 12, solid = false, scale = 1.2 },
  quartz = { title = "FROST QUARTZ", piece = "outbuild17.quartz", spent = "desert.rock_shards", gives = { glass = { 1, 2 } }, bonus = { diamond = 0.08, stone = 0.4 },
    hits = 5, regrow = 1200, help = { types = { "ICE", "ROCK", "STEEL" } }, verb = "MINE", sound = "rock", r = 12, needsTool = "pickaxe", mines = 2 },
  scrap = { title = "SCRAP HEAP", piece = "outbuild17.scrap", gives = { metal = { 1, 1 } }, bonus = { ore = 0.5 },
    hits = 3, regrow = 900, help = { types = { "STEEL", "FIGHTING", "ELECTRIC" } }, verb = "SALVAGE", sound = "rock", r = 12 },
}
-- which tool kind works each new node (OutpostData2.TOOL_KINDS[k].nodes / KIND_OF_NODE)
M.TOOL_OF = { boulder_big = "pickaxe", ore_rich = "pickaxe", coal_seam = "pickaxe", quartz = "pickaxe", scrap = "pickaxe",
  gravel_bed = "shovel", cactus = "sickle", log = "axe", driftwood = "axe" }
M.RARE = { boulder_big = "emerald", ore_rich = "diamond", coal_seam = "diamond", gravel_bed = "sand", cactus = "berry", log = "berry",
  driftwood = "berry", quartz = "diamond", scrap = "steel" }

-- ---- THE RESOURCE FIELD -----------------------------------------------------------------------------------------------------------
-- the roads that grow it: every land road + the ice road (the sea legs have no land)
M.ROOMS = { "plus:road_r1", "plus:road_r2", "plus:road_r3", "plus:road_r4", "plus:road_r5", "plus:road_r6", "plus:road_r7",
  "plus:road_r8", "plus:road_r9", "plus:road_r10", "plus:road_r11", "plus:road_r12", "plus:road_r13", "plus:road_r14", "plus:road_r15", "plus:road_r16", "plus:ice_road" }
-- widefield1 (user 2026-12-31: "resources for the outposts throughout the full road maps not just along the roads themselves but over any
-- hills etc"): one spot in every cell of the whole land that has none near; no walk-in test, so hills, mesas and far corners grow too (some
-- are for the jump or the glider). High (rise u over the road beside it) or far land grows the third band: the rich kinds.
M.WIDE = { cell = 620, gap = 430, ends = 900, tries = 6, high = 70, far = 1900 }
M.GATHER_ONLY = { ["plus:ice_road"] = true }

-- rows along the road (u), the ends kept clear (the gates / town vistas), the bands { off0, off1, keep chance }
M.FIELD = { row = 600, ends = 1300, bands = { { 330, 900, 0.75 }, { 950, 1600, 0.55 }, { 1650, 2500, 0.45 } }, -- (the near band from 330 u: the canyon roads' floors are narrow)
  spacing = 75,       -- u between any two nodes
  group = { 0.62, 0.92 }, -- a spot grows 1 node (h < .62), 2 (< .92), else 3
  groupR = { 42, 78 }, -- the extra nodes' distance from the spot
  rise = 70,          -- u: a spot more than this above / below the road beside it stands on a mesa / in a pit -> dropped
  climb = 0.62,       -- the steepest slope (rise / run) on the walk in from the road
  walkStep = 120,     -- u between the walk-in test's samples
  slopeR = 26, slopeRise = 13, -- the land round the node itself (~27 deg; OutpostData8.STEEP's collision test runs too)
  wreckR = { 90, 150 }, -- scrap nodes this far from a wreck / scrap landmark
  shoreR = 340,       -- a spot this near water grows the shore kinds
  shoreP = 0.65,
}
-- by the land (RoadBiomeDecor kit) and band: weighted lists (a name twice = twice as likely)
M.KINDS = {
  desert   = { { "scrub", "cactus", "cactus", "boulders", "sand", "log", "clay" }, { "boulders", "cactus", "ore", "gravel_bed", "log", "boulder_big" }, { "boulder_big", "ore", "ore_rich", "coal_seam", "gravel_bed", "boulder_big" } },
  dunes    = { { "sand", "sand", "cactus", "scrub" }, { "sand", "cactus", "boulders", "log" }, { "sand", "boulder_big", "ore", "ore_rich" } },
  mesa     = { { "boulders", "gravel_bed", "ore", "scrub", "log" }, { "boulder_big", "ore", "coal_seam", "gravel_bed", "boulders" }, { "ore_rich", "coal_seam", "boulder_big", "ore" } },
  foothill = { { "boulders", "tree", "scrub", "clay" }, { "boulder_big", "tree", "ore", "log" }, { "boulder_big", "ore_rich", "coal_seam", "tree" } },
  volcanic = { { "boulders", "gravel_bed", "ore" }, { "coal_seam", "ore", "boulder_big", "gravel_bed" }, { "ore_rich", "coal_seam", "coal_seam", "boulder_big" } },
  forest   = { { "tree", "log", "scrub", "clay" }, { "tree", "tree", "log", "boulder_big", "clay" }, { "tree", "boulder_big", "ore", "log" } },
  grass    = { { "tree", "scrub", "clay", "log" }, { "tree", "log", "boulders", "clay" }, { "tree", "boulder_big", "ore", "coal_seam" } },
  salt     = { { "sand", "gravel_bed", "scrub", "boulders" }, { "sand", "gravel_bed", "boulders", "clay" }, { "boulder_big", "ore", "gravel_bed", "ore_rich" } },
  snow     = { { "boulders", "log", "boulder_big" }, { "boulder_big", "log", "quartz", "boulders" }, { "quartz", "quartz", "boulder_big", "ore_rich" } },
  shore    = { { "clay", "driftwood", "driftwood", "gravel_bed", "scrub" }, { "driftwood", "clay", "gravel_bed" }, { "driftwood", "gravel_bed", "boulder_big" } },
}
M.KIND_ALIAS = { canyon = "mesa", snowforest = "snow" } -- (a style / flavour name -> the list it uses)
-- the far band's rare veins by the land (chance per spot): rarity by distance
M.RARE_VEIN = { desert = { "diamond_vein", 0.05 }, mesa = { "diamond_vein", 0.07 }, volcanic = { "diamond_vein", 0.08 }, dunes = { "diamond_vein", 0.03 },
  foothill = { "emerald_vein", 0.06 }, forest = { "emerald_vein", 0.05 }, grass = { "emerald_vein", 0.05 }, salt = { "diamond_vein", 0.04 } }
-- per road: extra kinds mixed into its mid / far bands (chance per spot), and the road's own leaning
M.ROAD_EXTRA = {
  ["plus:road_r6"] = { { "scrap", 0.10 } }, ["plus:road_r7"] = { { "scrap", 0.08 }, { "coal_seam", 0.08 } }, ["plus:road_r8"] = { { "scrap", 0.10 } },
  ["plus:road_r9"] = { { "scrap", 0.06 }, { "coal_seam", 0.06 } }, ["plus:road_r10"] = { { "coal_seam", 0.12 } },
  ["plus:road_r11"] = { { "driftwood", 0.25 }, { "scrap", 0.06 } }, ["plus:road_r12"] = { { "ore_rich", 0.08 } },
  ["plus:road_r13"] = { { "scrap", 0.06 }, { "star_vein", 0.02 } }, ["plus:road_r14"] = { { "quartz", 0.06 } },
}
M.WRECK_PIECES = { ["pg7.halftrack"] = true, ["snagem.scrap_plate"] = true, ["original3.wreck_cart"] = true }

local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash

-- pure: the list a land / flavour name uses
function M.listFor(kit, flavour)
  if flavour == "snow" and kit ~= "snow" then kit = "snow" end
  kit = M.KIND_ALIAS[kit] or kit
  return M.KINDS[kit] and kit or "desert"
end

-- pure: the kind for one node of a spot. kit = the land's list name, band 1..3, k = the node's index in the spot, room, i = the
-- spot's index, seed; shore = near water
function M.pick(kit, band, k, room, i, seed, shore)
  if shore and hash(i * 41 + 3, seed + 61) < M.FIELD.shoreP then kit = "shore" end
  if k == 1 and band >= 2 then
    for j, e in ipairs(M.ROAD_EXTRA[room] or {}) do
      if hash(i * 53 + j, seed + 71) < e[2] then return e[1] end
    end
  end
  if k == 1 and band == 3 then
    local rv = M.RARE_VEIN[kit]
    if rv and hash(i * 59 + 1, seed + 83) < rv[2] then return rv[1] end
  end
  local L = (M.KINDS[kit] or M.KINDS.desert)[band] or M.KINDS.desert[1]
  return L[1 + math.floor(hash(i * 31 + k * 7, seed + 91) * #L) % #L]
end

-- pure: the candidate spots of a road -> { { i, z, side, band, off } } (road units; tested on the live road by OutpostNodes17)
function M.candidates(room, length)
  local F = M.FIELD
  local seed = 0
  for c in tostring(room):gmatch(".") do seed = (seed * 31 + c:byte()) % 100003 end
  local out = {}
  local i = 0
  local row = 0
  for z = F.ends, length - F.ends, F.row do
    row = row + 1
    for side = -1, 1, 2 do
      for b, band in ipairs(F.bands) do
        i = i + 1
        if hash(i, seed + 17) < band[3] then
          local off = band[1] + hash(i * 3, seed + 19) * (band[2] - band[1])
          local zz = z + (hash(i * 5, seed + 23) - 0.5) * F.row * 0.8
          out[#out + 1] = { i = i, z = math.floor(zz), side = side, band = b, off = math.floor(off) }
        end
      end
    end
  end
  return out, seed
end

function M.extend(D)
  for kind, def in pairs(M.NODES) do if not D.NODES[kind] then D.NODES[kind] = def end end
  -- the tools
  if D.TOOL_KINDS and D.KIND_OF_NODE then
    for kind, tk in pairs(M.TOOL_OF) do
      local row = D.TOOL_KINDS[tk]
      if row and row.nodes and not D.KIND_OF_NODE[kind] then row.nodes[#row.nodes + 1] = kind; D.KIND_OF_NODE[kind] = tk end
    end
  end
  D.RARE = D.RARE or {}
  for kind, m in pairs(M.RARE) do if D.RARE[kind] == nil and (not D.MAT or D.MAT[m]) then D.RARE[kind] = m end end
  -- the ice road grows nodes (gather-only)
  D.NODE_ROOMS = D.NODE_ROOMS or {}
  for room in pairs(M.GATHER_ONLY) do D.NODE_ROOMS[room] = true end
  D.FIELD17 = M
  return D
end

return M
