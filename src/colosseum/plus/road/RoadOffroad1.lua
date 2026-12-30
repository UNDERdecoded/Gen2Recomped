-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, OFFROAD round 1 (2026-12-22; user: "the roads areas outside the roads need more work as well",
-- "generate models for new assets needed, reuse models where they fit well"): the land BESIDE and BEYOND the road ribbon.
-- The round's audit (scratch kit colosseum/offroad1, SPEED 1 frames at 18 / 50 / 82 % of every road, ride / out / wide /
-- far cameras) found the same faults on every land road: the ground beside the ribbon flat and empty for hundreds of u
-- (one roadside rock every ~540 u, biome clusters from 170 u out), no rises or gullies near the road, nothing between
-- the road and the far canyon / dune horizon, the snow road dressed from the DESERT kit (cacti in the snow: the
-- `snow` flavour had no kit).
--
-- What this module adds, per road, by the biome's character (M.PROFILE, keyed by the segment id):
--   1. TERRAIN SHAPING (pure; Terrain.segment's "-- offroad1" lines, also in the RoadWorker thread): wind-shaped dune
--      ridges, flat-topped MESAS with stepped cliff sides far out (the steepness rule makes their sides rock), dry
--      GULLIES (their beds wear the hardpan's cracked crust = a dry riverbed; hardpan has an encounter table on every
--      road, so the encounter zones keep a table), low rolling rises / moraines on the green and snow roads. Nothing
--      changes within ~230 u of the road centre (the ribbon, its shoulder and the roadside walk), near the ends'
--      plazas / town vistas, in the canyons' walls, or near anything the room places (M.keep: npcs, finds, doors,
--      obstacles (STRENGTH sites), triggers, props, buildings, zones, entries) or the segment owns (stops, flats,
--      pools, rivers / streams / falls, lava, the deep-desert storm zones, legend sands): a smooth KEEP MASK.
--   2. ROADSIDE DRESSING in natural clusters (RoadPatch's "-- offroad1" line, before RoadMerge bakes the static decor):
--      NEAR clusters (100-460 u from the road centre, every ~170 u a side): scrub patches, rock scatters, grass, shrubs,
--      cacti, dead trees / snow rocks + snow pines / bushes + ferns by the biome; MID formations (500-1500 u): hoodoos,
--      tall rock pairs, saguaro stands, the Relic Forest's trees in green stretches, snow-pine groves; LANDMARKS (one
--      every ~2,600 u, alternating sides, 600-1500 u out): ruins (the new broken arch), wrecks, wind pumps, a far camp,
--      fence runs; POWER PYLON lines along the industrial roads (R6 / R8). Every spot passes RoadBiomeDecor.free (road,
--      water, lava, flats, plazas, stops, finds, doors, npcs, entries) + this module's keep list (zones, triggers,
--      obstacles) + a level test (no prop on a cliff / mesa side). Solid pieces get a collider of their own scaled
--      radius. Pieces are converted once at scale 1 (the actor is scaled); copies of a model in a terrain cell are baked
--      into one mesh by road/RoadMerge (one draw per material part per cell), with short draw reaches (LOW: half).
-- The new models are ORIGINALS (tools/colosseum_plus/assets/make_library_models_or1.py; catalog theme `offroad1`).

local M = {}
M.ON = true
M.SHAPE = true
M.DRESS = true
M.stats = { near = 0, mid = 0, landmarks = 0, pylons = 0, placed = 0, failed = 0, skipped = 0, keep = 0 }

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max

-- ---- noise (the Terrain hash: exact in doubles, JIT on or off; pure, thread-safe) ---------------------------------
local function hash(ix, iz, seed)
  local h = (ix * 73856093 + iz * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271 + iz % 977) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function smooth(t) return t * t * (3 - 2 * t) end
local function vnoise(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = smooth(fx - ix), smooth(fz - iz)
  local a, b = hash(ix, iz, seed), hash(ix + 1, iz, seed)
  local c, d = hash(ix, iz + 1, seed), hash(ix + 1, iz + 1, seed)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
local function h1(i, seed) return hash(i, 7, seed) end
M.vnoise, M.hash = vnoise, h1

-- ---- per-road profiles ----------------------------------------------------------------------------------------------
-- shape: dunes (ridge amplitude u), mesa (plateau height u; mesaT = noise threshold: lower = more mesas; mesaNear =
-- the nearest a mesa rises, u from the road centre), gully (depth u), hills (rolling amplitude u)
-- dress: near / mid kit names (M.NEAR / M.MID; nil = by the local biome), landmarks (M.LANDMARK sets), pylons
M.PROFILE = {
  R1 = { shape = { dunes = 24, mesa = 170, mesaT = 0.70, mesaNear = 1300, gully = 18, hills = 10 }, landmarks = { "ranch", "ruin", "wreck", "camp", "pump" }, fence = true },
  R2 = { shape = { dunes = 16, mesa = 150, mesaT = 0.71, mesaNear = 1300, gully = 22, hills = 10 }, landmarks = { "wreck", "ruin", "camp", "deadgrove", "pump" }, fence = true },
  R3 = { shape = { dunes = 14, mesa = 200, mesaT = 0.64, mesaNear = 1100, gully = 16, hills = 8 }, near = "canyon", mid = "mesa", landmarks = { "ruin", "arch", "wreck", "camp" } },
  R4 = { shape = { dunes = 10, mesa = 180, mesaT = 0.66, mesaNear = 1150, gully = 20, hills = 10 }, near = "canyon", mid = "mesa", landmarks = { "mine", "arch", "ruin", "camp" } },
  R5 = { shape = { dunes = 0, mesa = 0, gully = 14, hills = 26 }, landmarks = { "grove", "ruin", "camp" } },
  R6 = { shape = { dunes = 6, mesa = 110, mesaT = 0.74, mesaNear = 1600, gully = 8, hills = 4 }, near = "salt", mid = "salt", landmarks = { "lab", "wreck", "ruin" }, pylons = { off = 1050, every = 900 } },
  R8 = { shape = { dunes = 14, mesa = 140, mesaT = 0.72, mesaNear = 1400, gully = 14, hills = 8 }, landmarks = { "ruin", "wreck", "camp", "deadgrove" }, pylons = { off = -1000, every = 900 } },
  R9 = { shape = { dunes = 8, mesa = 200, mesaT = 0.64, mesaNear = 1100, gully = 16, hills = 8 }, near = "canyon", mid = "mesa", landmarks = { "scrap", "arch", "wreck", "ruin" } },
  R13 = { shape = { dunes = 12, mesa = 190, mesaT = 0.66, mesaNear = 1150, gully = 18, hills = 8 }, near = "canyon", mid = "mesa", landmarks = { "ruin", "arch", "wreck", "camp" } }, -- offroad5: POSTGAME r10's STAR TRAIL (red desert / mesa)
  R15 = { shape = { dunes = 0, mesa = 0, gully = 0, hills = 34 }, near = "snow", mid = "snow", landmarks = { "snowgrove", "snowrocks" } },
}

-- kits: { piece, weight, scale min, scale max, solid?, r = collider radius at scale 1 (solid pieces) }
M.NEAR = {
  desert = { { "offroad1.scrub_patch", 4, 0.9, 1.3 }, { "offroad1.rock_scatter", 3, 0.8, 1.2, true, r = 8 }, { "original3.dry_grass", 4, 1.0, 1.5 },
    { "original.desert_shrub", 3, 1.0, 1.5 }, { "original3.cactus_barrel", 1.2, 0.9, 1.2, true, r = 4 }, { "original3.prickly_pear", 1.2, 1.0, 1.3 },
    { "offroad1.dead_tree", 0.7, 0.8, 1.15, true, r = 4 }, { "desert.stone_a", 1, 1.0, 1.4 }, { "original3.bones", 0.3, 1.0, 1.2 } },
  canyon = { { "offroad1.rock_scatter", 5, 0.9, 1.4, true, r = 8 }, { "offroad1.scrub_patch", 2, 0.9, 1.2 }, { "original3.dry_grass", 3, 1.0, 1.4 },
    { "desert.boulder_c", 1.5, 1.0, 1.5, true, r = 10 }, { "desert.rock_trio", 1.2, 1.0, 1.4, true, r = 12 }, { "offroad1.dead_tree", 0.8, 0.8, 1.1, true, r = 4 },
    { "original.desert_shrub", 2, 1.0, 1.4 } },
  salt = { { "desert.stone_c", 3, 1.0, 1.5 }, { "desert.rock_flat_a", 2, 1.0, 1.5 }, { "original3.dry_grass", 2, 0.8, 1.1 },
    { "offroad1.rock_scatter", 1.2, 0.7, 1.0, true, r = 7 }, { "original3.bones", 0.6, 1.0, 1.2 }, { "original.desert_shrub", 1, 0.8, 1.1 } },
  green = { { "mt_battle.bush_a", 3, 1.2, 1.6, true, r = 6 }, { "mt_battle.bush_b", 3, 1.2, 1.6, true, r = 6 }, { "mt_battle.fern_cluster_a", 3, 1.2, 1.6 },
    { "mt_battle.flower_orange", 2, 1.2, 1.5 }, { "mt_battle.flower_pink", 2, 1.2, 1.5 }, { "desert.boulder_e", 1.2, 1.0, 1.4, true, r = 9 },
    { "original3.fallen_log", 0.6, 1.0, 1.0, true, r = 8 }, { "offroad1.scrub_patch", 1.5, 1.0, 1.3 } },
  snow = { { "offroad1.snow_rock", 4, 0.7, 1.3, true, r = 14 }, { "offroad1.snow_pine", 3, 0.6, 1.0, true, r = 6 }, { "desert.stone_c", 1, 1.0, 1.3 },
    { "original3.fallen_log", 0.6, 1.0, 1.0, true, r = 8 } },
  volcanic = { { "original3.basalt_rock", 4, 0.9, 1.5, true, r = 9 }, { "offroad1.rock_scatter", 2, 0.8, 1.2, true, r = 8 }, { "original3.dry_grass", 1, 0.8, 1.1 } },
  snowforest = { { "original3.orre_pine", 3, 0.8, 1.1, true, r = 6 }, { "mt_battle.fern_cluster_a", 2, 1.2, 1.5 }, -- (the green forest out of Agate: no snow on its pines) { "mt_battle.bush_b", 2, 1.2, 1.5, true, r = 6 },
    { "original3.fallen_log", 1, 1.0, 1.0, true, r = 8 }, { "offroad1.snow_rock", 1.5, 0.6, 1.0, true, r = 12 }, { "agate.stump", 0.8, 1.2, 1.5, true, r = 5 } },
}
M.MID = {
  desert = { { "desert.hoodoo_a", 2, 1.6, 2.6, true, r = 14 }, { "desert.rock_pair_tall", 2, 1.6, 2.4, true, r = 16 }, { "original3.cactus_saguaro", 3, 1.0, 1.4, true, r = 5 },
    { "desert.mushroom_rock", 1, 1.4, 2.0, true, r = 14 }, { "offroad1.dead_tree", 2, 1.1, 1.5, true, r = 5 }, { "desert.rock_stack", 1.5, 1.4, 2.0, true, r = 12 },
    { "offroad1.rock_scatter", 2, 1.4, 2.0, true, r = 12 } },
  mesa = { { "desert.hoodoo_pair", 2, 2.0, 3.0, true, r = 18 }, { "desert.rock_ledge", 2, 1.8, 2.8, true, r = 20 }, { "desert.rock_pair_tall", 2, 1.8, 2.6, true, r = 16 },
    { "desert.hoodoo_b", 2, 1.8, 2.8, true, r = 14 }, { "offroad1.rock_scatter", 2, 1.6, 2.2, true, r = 12 }, { "offroad1.dead_tree", 1, 1.1, 1.5, true, r = 5 } },
  salt = { { "desert.rock_flat_b", 2, 1.6, 2.4 }, { "desert.stone_peak_b", 1, 4, 6, true, r = 20 }, { "desert.boulder_f", 2, 1.4, 2.0, true, r = 12 } },
  green = { { "relic", 4, 1, 1, true, r = 8 }, { "original3.orre_pine", 2, 1.0, 1.4, true, r = 6 }, { "original3.orre_oak", 2, 0.9, 1.3, true, r = 7 },
    { "desert.boulder_e", 1, 1.6, 2.2, true, r = 14 } },
  snow = { { "offroad1.snow_pine", 5, 0.9, 1.5, true, r = 7 }, { "offroad1.snow_rock", 2, 1.4, 2.2, true, r = 22 } },
  volcanic = { { "original3.basalt_rock", 3, 1.6, 2.4, true, r = 14 }, { "desert.rock_shards", 1, 1.6, 2.2, true, r = 14 } },
  snowforest = { { "relic", 4, 1, 1, true, r = 8 }, { "original3.orre_pine", 3, 1.0, 1.4, true, r = 6 }, { "original3.orre_oak", 1, 0.9, 1.2, true, r = 7 } },
}
-- landmark sets: { piece, dx, dz, f, scale, solid, r }
M.LANDMARK = {
  ruin = { { "offroad1.ruin_arch", 0, 0, 0, 1.3, true, 30 }, { "original3.ruin_column", 70, 30, 20, 1.1, true, 6 }, { "offroad1.rock_scatter", -60, 20, 0, 1.2 }, { "original3.dry_grass", 30, -40, 0, 1.2 } },
  wreck = { { "pg7.halftrack", 0, 0, 25, 1.0, true, 20 }, { "pyrite.barrel_sheet", 46, 30, 40, 1.1 }, { "pyrite.crates_low", -40, 34, 10, 0.9, true, 10 }, { "offroad1.scrub_patch", 30, -30, 0, 1.1 } }, -- offroad6: the outskirt crate / wheel rendered as big pastel-pink cubes on the roads (a derelict half-track, Pyrite scrap)
  camp = { { "original.camp_tent", 0, 0, 0, 1.1, true, 16 }, { "original.camp_tent", 60, 26, 30, 1.0, true, 16 }, { "original.campfire", 28, -24, 0, 1.0 }, { "pyrite.barrel", -44, 20, 0, 1.1, true, 6 }, { "pyrite.crates_low", -30, -30, 20, 1.0, true, 8 } },
  pump = { { "legends.wind_pump", 0, 0, 0, 1.2, true, 8 }, { "pyrite.barrel", 26, 10, 0, 1.1, true, 4 }, { "offroad1.fence_posts", 0, 40, 0, 1.0 }, { "offroad1.scrub_patch", -40, -20, 0, 1.0 } },
  ranch = { { "offroad1.fence_posts", 0, 0, 0, 1.0 }, { "offroad1.fence_posts", 96, 6, 4, 1.0 }, { "offroad1.fence_posts", 190, 16, 8, 1.0 }, { "legends.wind_pump", 120, 90, 0, 1.1, true, 8 } },
  deadgrove = { { "offroad1.dead_tree", 0, 0, 0, 1.4, true, 5 }, { "offroad1.dead_tree", 50, 30, 120, 1.2, true, 5 }, { "offroad1.dead_tree", -40, 44, 230, 1.1, true, 5 }, { "offroad1.rock_scatter", 10, -30, 0, 1.2 }, { "original3.bones", 30, -10, 0, 1.0 } },
  arch = { { "desert.rock_arch", 0, 0, 0, 2.4, true, 24 }, { "offroad1.rock_scatter", 60, -20, 0, 1.4 }, { "offroad1.dead_tree", -60, 20, 0, 1.2, true, 5 } },
  mine = { { "pyrite.water_tank", 0, 0, 0, 1.3, true, 18 }, { "pyrite.crate_stack_a", 50, 30, 20, 1.1, true, 10 }, { "pyrite.barrel_group", -40, 30, 0, 1.0, true, 9 }, { "offroad1.rock_scatter", 20, -50, 0, 1.4 } },
  lab = { { "cipher_lab.steel_cylinders", 0, 0, 0, 1.3, true, 14 }, { "cipher_lab.metal_crates", 50, 20, 15, 1.2, true, 10 }, { "cipher_lab.generator", -50, 20, 90, 1.2, true, 10 }, { "offroad1.rock_scatter", 0, -50, 0, 1.0 } },
  scrap = { { "snagem.scrap_plate", 0, 0, 20, 1.5, true, 14 }, { "snagem.scrap_bars", 40, 26, 10, 1.4, true, 10 }, { "pg7.halftrack", -60, 40, 40, 1.0, true, 20 }, { "offroad1.rock_scatter", 30, -40, 0, 1.2 } }, -- offroad6: the half-track for the snagem wreck hull
  grove = { { "relic", 0, 0, 0, 1, true, 8 }, { "relic", 60, 30, 60, 1, true, 8 }, { "relic", -50, 40, 140, 1, true, 8 }, { "original3.fallen_log", 20, -40, 30, 1.0, true, 8 }, { "mt_battle.fern_cluster_a", -30, -20, 0, 1.4 } },
  snowgrove = { { "offroad1.snow_pine", 0, 0, 0, 1.5, true, 8 }, { "offroad1.snow_pine", 60, 30, 60, 1.3, true, 8 }, { "offroad1.snow_pine", -50, 40, 140, 1.2, true, 8 }, { "offroad1.snow_pine", 20, 80, 0, 1.6, true, 8 }, { "offroad1.snow_rock", -30, -30, 0, 1.2, true, 16 } },
  snowrocks = { { "offroad1.snow_rock", 0, 0, 0, 2.2, true, 30 }, { "offroad1.snow_rock", 70, 20, 90, 1.4, true, 20 }, { "offroad1.snow_pine", -50, 40, 0, 1.2, true, 8 } },
}
M.NEAR_STEP, M.NEAR_OFF = 150, { 100, 480 } -- offroad2: denser (was 170 / 190)
M.MID_STEP, M.MID_OFF = 620, { 520, 1500 }
M.LM_EVERY, M.LM_OFF = 1900, { 600, 1450 } -- offroad2: more landmarks (was 2600)
M.REACH = { near = 1500, mid = 2400, landmark = 3600, pylon = 5200 } -- offroad2 perf: the small near clusters stop drawing at 1,500 u -- (the biome kits' own reaches: RoadMerge groups by (cell, reach, light) - the same reach joins their groups, no extra draws)

function M.profile(def)
  if not M.ON or type(def) ~= "table" or def.sea or def.seabed or def.offroad == false then return nil end -- (a segment may opt out: offroad = false)
  return M.PROFILE[def.id or ""]
end

-- ---- the keep list (main thread, before the segment is built: RoadPatch's "-- offroad1" line) ------------------------
-- room = the road room's record (road units) -> room.segment.offroadKeep = { { x, z, r } } (serialised to the worker)
M.KEEP_R = 240
function M.keep(room)
  local def = type(room) == "table" and room.segment
  if type(def) ~= "table" then return nil end
  local out = {}
  local function add(x, z, r) if type(x) == "number" and type(z) == "number" then out[#out + 1] = { x, z, r } end end
  for _, k in ipairs({ "npcs", "finds", "obstacles", "doors", "props", "triggers" }) do
    for _, e in ipairs(room[k] or {}) do add(e.x, e.z, M.KEEP_R + (tonumber(e.r) or 0)) end
  end
  for _, e in ipairs(room.zones or {}) do add(e.x, e.z, M.KEEP_R + max(tonumber(e.w) or 0, tonumber(e.d) or 0, tonumber(e.r) or 0)); if out[#out] and out[#out][1] == e.x and out[#out][2] == e.z then out[#out][4] = "zone" end end -- offroad4: marked (the ground cover may grow in a wild zone)
  for _, e in ipairs(room.buildings or {}) do add(e.x, e.z, M.KEEP_R + 200) end
  for _, e in ipairs(room.entries or {}) do if type(e) == "table" then add(e[1], e[3], M.KEEP_R) end end
  def.offroadKeep = out
  M.stats.keep = #out
  -- offroad3: the ground cover's density for this device (LOW: half, phones: none), read in the terrain worker too
  local cov = 1
  pcall(function()
    local GS = package.loaded["src.colosseum.GfxSettings"]
    local e = GS and GS.eff and GS.eff()
    if e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) then cov = 0.5 end
  end)
  pcall(function() local Pf = require("src.core.Platform"); if Pf and Pf.isMobile and Pf.isMobile() then cov = 0; local F1 = require("src.colosseum.plus.road.Foliage1"); if F1.ON then cov = F1.PHONE_SCALE end end end) -- foliage1: phones get the new cover at PHONE_SCALE (measured on LOW 844 x 390)
  if M.COVER_SCALE then cov = M.COVER_SCALE end
  def.offroadCover = cov
  return out
end

-- the segment-level keep circles (stops, flats, pools, falls, lava, legend sands, storm zones) + lines (rivers, flows)
local function segKeep(def, W)
  local C, Ls = {}, {}
  local function add(x, z, r) if type(x) == "number" and type(z) == "number" and r then C[#C + 1] = { x, z, r } end end
  for _, e in ipairs(def.offroadKeep or {}) do add(e[1], e[2], e[3]) end
  for _, s in ipairs(def.stops or {}) do add(s.x, s.z, (s.r or 200) + 260) end
  for _, s in ipairs(def.flats or {}) do add(s.x, s.z, (s.r or 300) + (s.ramp or 400) + 120) end
  for _, s in ipairs(def.legendSands or {}) do add(s[1] or s.x, s[2] or s.z, (s[3] or s.r or 120) + 200) end
  for _, s in ipairs(def.deserts or {}) do add(s.x, s.z, max(s.rx or 0, s.rz or 0) + 400) end
  for _, s in ipairs(def.falls or {}) do add(s.x, s.z, 700) end
  local lava = def.lava
  if type(lava) == "table" then
    for _, p in ipairs(lava.pools or {}) do add(p.x, p.z, (p.r or 100) + 400) end
    for _, fl in ipairs(lava.flows or {}) do Ls[#Ls + 1] = { pts = fl.pts or {}, r = (fl.w or 60) + 300 } end
  end
  if W then
    for _, pl in ipairs(W.pools or {}) do add(pl.x, pl.z, pl.r + (pl.flat or 150) + 260) end
    for _, rv in ipairs(W.rivers or {}) do Ls[#Ls + 1] = { pts = rv.def and rv.def.pts or {}, r = rv.hw + rv.bank + rv.valley + 160 } end
  end
  return C, Ls
end

-- a bucket grid over the keep circles / lines -> mask(x, z): 0 inside a keep, 1 beyond its fade
local FADE = 260
local function keepMask(C, Ls, fade) -- offroad4: + fade (the ground cover passes a short one)
  local FADE = fade or FADE
  local CELL = 512
  local grid = {}
  local function put(cx, cz, item) local k = cx * 65536 + cz; local l = grid[k]; if not l then l = {}; grid[k] = l end; l[#l + 1] = item end
  for _, c in ipairs(C) do
    local R = c[3] + FADE
    for cz = floor((c[2] - R) / CELL), floor((c[2] + R) / CELL) do for cx = floor((c[1] - R) / CELL), floor((c[1] + R) / CELL) do put(cx, cz, { "c", c }) end end
  end
  for _, L in ipairs(Ls) do
    local P = L.pts
    for i = 1, #P - 1 do
      local a, b = P[i], P[i + 1]
      local R = L.r + FADE
      local seg = { "s", a[1], a[2], b[1], b[2], L.r }
      for cz = floor((min(a[2], b[2]) - R) / CELL), floor((max(a[2], b[2]) + R) / CELL) do
        for cx = floor((min(a[1], b[1]) - R) / CELL), floor((max(a[1], b[1]) + R) / CELL) do put(cx, cz, seg) end
      end
    end
  end
  return function(x, z)
    local l = grid[floor(x / CELL) * 65536 + floor(z / CELL)]
    if not l then return 1 end
    local m = 1
    for _, it in ipairs(l) do
      local d, r
      if it[1] == "c" then
        local c = it[2]; d = sqrt((x - c[1]) ^ 2 + (z - c[2]) ^ 2); r = c[3]
      else
        local ax, az, bx, bz = it[2], it[3], it[4], it[5]
        local vx, vz = bx - ax, bz - az
        local t = ((x - ax) * vx + (z - az) * vz) / max(1e-6, vx * vx + vz * vz)
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        d = sqrt((x - ax - vx * t) ^ 2 + (z - az - vz * t) ^ 2); r = it[6]
      end
      if d < r + FADE then
        local k = sstep(r, r + FADE, d)
        if k < m then m = k; if m <= 0 then return 0 end end
      end
    end
    return m
  end
end
M.keepMask = keepMask

-- ---- terrain shaping (Terrain.segment's "-- offroad1" lines) ---------------------------------------------------------
M.NEAR0 = 232   -- u from the road centre where shaping may begin (roadHalf 56 + flat pad 36 + 140 of roadside walk)
M.NEAR1 = 640   -- full shaping from here
-- offroad2 (SAND-DIG's find: the R1 convoy's flat stood on the green of r1_stand_grass): a flat / stop may name its own
-- GROUND (`ground = "sand"` / "hardpan" / ...); inside its radius (+ half its ramp) that kind wins over the biome regions'
-- conversion and their palette (road/RoadBiome's "-- offroad2" lines). Set for every segment (no profile needed).
-- flats whose plaza was a speckle of two kinds (half region green, half the flat's crust; audit 2026-12-22): one ground
M.GROUND = { rustgate = "hardpan", riverbend = "hardpan", research = "hardpan", p2_drift = "sand" }
function M.groundFor(s, def, T)
  local list = {}
  for _, fl in ipairs(def.flats or {}) do
    local gname = type(fl.ground) == "string" and fl.ground or (fl.ground ~= false and M.GROUND[fl.id or ""]) or nil -- (ground = false: none)
    if gname and T.KIND[gname] then list[#list + 1] = { fl.x, fl.z, (fl.r or 300) + (fl.ramp or 400) * 0.5, T.KIND[gname] } end
  end
  for _, st in ipairs(def.stops or {}) do if type(st.ground) == "string" and T.KIND[st.ground] and st.x then list[#list + 1] = { st.x, st.z, st.r or 200, T.KIND[st.ground] } end end
  if #list == 0 then return nil end
  return function(x, z)
    for _, g in ipairs(list) do
      local d2 = (x - g[1]) ^ 2 + (z - g[2]) ^ 2
      if d2 < g[3] * g[3] then return g[4] end
      local R2 = g[3] * 1.3
      if d2 < R2 * R2 then -- a ragged rim (no ring-shaped texture edge): dithered over the outer 30 %
        local t = (sqrt(d2) - g[3]) / (R2 - g[3])
        if vnoise(x, z, 46, 977) > 0.25 + 0.6 * t then return g[4] end
      end
    end
    return nil
  end
end

-- ---- offroad5: THE CAUSEWAY SHOULDER (r4's diagnosis of "the lighter rectangles beside R1's road"): where the land lies far
-- BELOW the road's grade the road runs on a causeway - its flat pad, then Terrain's 64 u shoulder ramp drops 35-55 u: a steep
-- bank whose flat top was lit brighter and whose top edge stepped on the 32 u grid. The ramp's width now grows with the drop
-- (Terrain landL's "-- offroad5" line asks s.shoulderW): SHOULDER + EASE_K u per u of drop past EASE_H0, up to EASE_MAX. Land
-- ABOVE the road (cuttings, canyon walls) keeps the 64 u ramp. Never round the room's placements (40 u + a 160 u fade round
-- every keep point: their ground does not move), stops, flats, river valleys and the road's two ends (the gates' plazas).
M.EASE = true
M.NLHASH = true -- offroad5: gullies / mesa tops drawn from the non-linear hash (M.vnoiseN, see hardWarp)
M.EASE_H0, M.EASE_K, M.EASE_MAX = 6, 6, 440
function M.easeInstall(s, def, T, Ls)
  if not M.EASE then return nil end
  local SH = T.SHOULDER or 64
  local C = {}
  for _, e in ipairs(def.offroadKeep or {}) do C[#C + 1] = { e[1], e[2], 40 } end
  for _, st in ipairs(def.stops or {}) do if st.x then C[#C + 1] = { st.x, st.z, (st.r or 200) + 60 } end end
  for _, fl in ipairs(def.flats or {}) do if fl.x then C[#C + 1] = { fl.x, fl.z, (fl.r or 300) + (fl.ramp or 400) } end end
  local em = keepMask(C, Ls or {}, 160)
  local length = s.length or 0
  return function(x, z, h, d)
    if h >= -M.EASE_H0 then return SH end
    local m = sstep(0, 500, min(z, length - z))
    if m <= 0 then return SH end
    m = m * em(x, z)
    if m <= 0 then return SH end
    local W = SH + min(M.EASE_MAX - SH, (-h - M.EASE_H0) * M.EASE_K)
    return SH + (W - SH) * m
  end
end

function M.install(s, def, T, fr)
  s.groundKind = M.groundFor(s, def, T) -- offroad2
  local P = M.profile(def)
  if not (P and M.SHAPE and P.shape) then return false end
  -- the green (8) / forest (9) kinds wear the GRASS map (TerrainTex kind 6) unless the segment maps them itself (the snow road)
  local tk = {}
  for k, v in pairs(s.texk or {}) do tk[k] = v end
  if tk[8] == nil then tk[8] = 6 end
  if tk[9] == nil then tk[9] = 6 end
  s.texk = tk
  pcall(M.coverInstall, s, def, T) -- offroad3
  do -- offroad3: soft lighting over the road's flat pad edge (Terrain.mesh put's "-- offroad3" line): normals from a wider stencil
    local half, pad, sh = s.roadHalf or 56, T.FLAT_PAD or 36, T.SHOULDER or 64
    local a0, a1, b1 = half + pad - 50, half + pad, half + pad + sh + 60
    s.padSoft = function(lx, lz)
      local d = abs(lx - s.roadX(lz))
      if d < a0 or d > b1 + 40 then return 0 end
      return sstep(a0, a1, d) * sstep(b1 + 40, b1, d)
    end
  end
  pcall(M.colourInstall, s, def, T) -- offroad3
  s.hardWarp = M.hardWarp(s) -- offroad4: the crust patches' outline warped (Terrain kindL's "-- offroad4" line)
  local S = P.shape
  local seed = (s.seed or 11) + 500
  local C, Ls = segKeep(def, s.water)
  local mask = keepMask(C, Ls)
  s.shoulderW = M.easeInstall(s, def, T, Ls) -- offroad5: the causeway's bank eased (Terrain landL's "-- offroad5" line)
  local length = s.length
  local canyons = type(def.canyons) == "table" and def.canyons or {}
  local n0 = (s.roadHalf or 56) + 176
  local function weight(x, z, d)
    local w = sstep(n0, n0 + (M.NEAR1 - M.NEAR0), d)
    if w <= 0 then return 0 end
    local dz = min(z, length - z)
    w = w * sstep(1400, 2400, dz)
    if w <= 0 then return 0 end
    for _, c in ipairs(canyons) do
      local z0, z1 = c[1] or c.z0 or 0, c[2] or c.z1 or 0
      if z > z0 - 700 and z < z1 + 700 then -- a canyon: its walls stay as they are; the plateau beyond their tops is shaped
        local e = sstep(z0 - 700, z0, z) * sstep(z1 + 700, z1, z)
        local half = tonumber(c.half) or 230
        w = w * ((1 - e) + e * sstep(half + 380, half + 700, d))
      end
    end
    if w <= 0 then return 0 end
    return w * mask(x, z)
  end
  M._weight = weight
  local DUN, MES, GUL, HIL = tonumber(S.dunes) or 0, tonumber(S.mesa) or 0, tonumber(S.gully) or 0, tonumber(S.hills) or 0
  local MT, MNEAR = tonumber(S.mesaT) or 0.68, tonumber(S.mesaNear) or 1200
  -- offroad5: gullies / mesa tops from the non-linear hash (the linear one ran their beds dead straight along world x), sampled
  -- on a lattice turned 34 degrees and domain-warped (smoothstep value noise's level lines run square to its lattice: even a good
  -- hash left box-cornered mesas and gully beds parallel to the world axes); chosen at install (NLHASH = false: the old land)
  local NL = M.NLHASH and M.vnoiseN
  local vn = NL or vnoise
  local function rot(wx, wz)
    if not NL then return wx, wz end
    local ox = (NL(wx, wz, 700, seed + 41) - 0.5) * 300
    local oz = (NL(wx - 517, wz + 283, 700, seed + 42) - 0.5) * 300
    wx, wz = wx + ox, wz + oz
    return wx * 0.8290 - wz * 0.5592, wx * 0.5592 + wz * 0.8290
  end
  local function gullyK(wx, wz)
    if GUL <= 0 then return 0 end
    wx, wz = rot(wx, wz)
    local g = 1 - abs(2 * vn(wx + 260 * vn(wx, wz, 900, seed + 7), wz, 820, seed + 8) - 1)
    return sstep(0.87, 0.97, g)
  end
  local function mesaK(wx, wz, d)
    if MES <= 0 then return 0 end
    local far = sstep(MNEAR, MNEAR + 500, d)
    if far <= 0 then return 0 end
    wx, wz = rot(wx, wz)
    local v = vn(wx, wz, 1500, seed + 5) + (vn(wx, wz, 260, seed + 6) - 0.5) * 0.06
    return far * (sstep(MT, MT + 0.05, v) * 0.65 + sstep(MT + 0.1, MT + 0.14, v) * 0.35)
  end
  s.offroad = function(x, z, h, d, wx, wz)
    local w = weight(x, z, d)
    if w <= 0 then return h end
    local add = 0
    if DUN > 0 then
      local n = vnoise(wx + 320 * vnoise(wx, wz, 700, seed + 1), wz, 430, seed + 2)
      local r = 1 - abs(2 * n - 1)
      add = add + DUN * r * r * (0.4 + 0.9 * vnoise(wx, wz, 1300, seed + 3))
    end
    if HIL > 0 then add = add + (vnoise(wx, wz, 560, seed + 4) - 0.42) * HIL end
    local mk = mesaK(wx, wz, d)
    if mk > 0 then add = add + mk * MES end
    local gk = gullyK(wx, wz)
    if gk > 0 then add = add - gk * GUL * (1 - mk) end
    return h + add * w
  end
  -- a chunk grid's kinds after the steepness rule: a ROCK vertex with fewer than 3 rock neighbours (of 8) takes its
  -- neighbours' commonest land kind, a land vertex ringed by 7+ rock neighbours becomes rock: no lone triangles of
  -- strata texture on a dune face, no sand pinholes in a cliff (the texture follows whole triangles)
  local ROCK, ROAD = T.KIND.rock, T.KIND.road
  s.offroadClean = function(kind, N)
    local flip = {}
    for j = 1, N - 2 do
      for i = 1, N - 2 do
        local k0 = kind[j * N + i + 1]
        if k0 ~= ROAD and k0 < 5 then
          local nr, cnt, best, bn = 0, {}, nil, 0
          for dj = -1, 1 do for di = -1, 1 do
            if di ~= 0 or dj ~= 0 then
              local kk = kind[(j + dj) * N + i + di + 1]
              if kk == ROCK then nr = nr + 1
              elseif kk ~= ROAD and kk < 5 then local c = (cnt[kk] or 0) + 1; cnt[kk] = c; if c > bn then best, bn = kk, c end end
            end
          end end
          if k0 == ROCK and nr < 3 and best then flip[#flip + 1] = { j * N + i + 1, best }
          elseif k0 ~= ROCK and nr >= 7 then flip[#flip + 1] = { j * N + i + 1, ROCK } end
        end
      end
    end
    for _, f in ipairs(flip) do kind[f[1]] = f[2] end
    return #flip
  end
  -- gully beds wear the hardpan's crust (a dry riverbed; hardpan keeps an encounter table on every road), mesa tops too
  s.offroadKind = function(x, z)
    local d = abs(x - s.roadX(z))
    local w = weight(x, z, d)
    if w < 0.35 then return nil end
    local wx, wz = fr:toWorld(x, z)
    if gullyK(wx, wz) > 0.45 then return T.KIND.hardpan end
    if mesaK(wx, wz, d) > 0.6 then return T.KIND.hardpan end
    return nil
  end
  return true
end

-- ---- the GRASS detail map (road/TerrainTex kind 6; "-- offroad1" lines there): the green / forest ground wore the sand's
-- wind ripples (tinted green). Fine blade streaks, clumps, dark tufts and a few pale dry patches; de-lit, mean ~TT.MEAN.
function M.grassTexel(TT, u, v)
  local P = TT.pnoise
  local warp = P(u, v, 5, 81) * 0.6
  local streak = math.sin(2 * math.pi * (u * 48 + warp * 3 + P(u, v, 12, 82) * 1.2))
  local clump = P(u, v, 10, 83)
  local l = 0.86 + 0.05 * (clump - 0.5) + 0.03 * streak * (0.5 + clump) + 0.05 * (P(u, v, 3, 84) - 0.5)
    + 0.035 * (TT.hash(floor(u * 256) % 256, floor(v * 256) % 256, 85) - 0.5)
  local t = P(u, v, 32, 86)
  if t > 0.74 then l = l - 0.09 * (t - 0.74) / 0.26 end
  local d = P(u, v, 4, 87)
  if d < 0.2 then l = l + 0.05 * (0.2 - d) / 0.2 end
  return l, 0.97, 1.0, 0.94
end

-- ---- offroad3: GROUND COVER and COLOUR PATCHES (coordinator r3: "two rounds of more props haven't fixed sparse") --------
-- Small instances baked into each FULL-DETAIL terrain chunk mesh as ONE extra part (Terrain.mesh's "-- offroad3" line; one draw
-- per near chunk, none on the LOD rings): crossed alpha-cut quads of grass tufts / dry stalks / scrub clumps and flat pebble
-- patches from one generated atlas (TerrainTex kind 7), by the ground kind under them (sand: stalks + dry tufts, crust: scrub +
-- pebbles, green / forest: green tufts, snow: snow clumps + stalks poking through, rock: a few pebbles), densest beside the road
-- and thinning to none at M.COVER_FAR; never on the road / its shoulder, water, flats, stop plazas, steep ground or the room's
-- placements. LOW: half, phones (or `segment.offroadCover = 0`): none (RoadOffroad1.keep writes the scale on the main thread).
M.COVER = true
M.COVER_FAR = 1150
M.COVER_FADE = 70 -- offroad4: the bare ring round a placement (40 u keep + this)
M.COVER_DENS = { [1] = 3.0, [2] = 2.4, [4] = 0.3, [7] = 1.4, [8] = 4.2, [9] = 3.4, [10] = 0.4 } -- offroad5: green 2.4 -> 4.2, forest 2.0 -> 3.4 (R5's green read plain) -- offroad4: sand 1.6 -> 3.0, crust 1.3 -> 2.4, wash 0.9 -> 1.4 (the long dune stretches still read empty at r3's densities)
-- { atlas cell (0 tuft, 1 stalks, 2 scrub, 3 pebbles), weight, tint, height min, max } per ground kind ([5] = snow-mapped land)
M.COVER_KIT = {
  [1] = { { 1, 6, { 214, 190, 128 }, 8, 16 }, { 0, 3, { 196, 178, 112 }, 7, 12 }, { 3, 2, { 176, 150, 116 }, 10, 18 }, { 2, 2, { 150, 140, 92 }, 9, 15 } }, -- offroad4: taller stalks + dry scrub clumps
  [2] = { { 2, 4, { 150, 142, 92 }, 7, 11 }, { 3, 4, { 160, 132, 104 }, 10, 18 }, { 1, 2, { 200, 178, 120 }, 7, 12 } },
  [4] = { { 3, 1, { 150, 120, 100 }, 9, 15 } },
  [7] = { { 3, 3, { 186, 168, 140 }, 10, 16 }, { 1, 1, { 206, 186, 130 }, 6, 10 } },
  [8] = { { 0, 6, { 118, 160, 76 }, 7, 14 }, { 2, 3, { 98, 132, 64 }, 8, 14 }, { 1, 1, { 170, 168, 100 }, 7, 12 }, { 0, 2, { 92, 136, 60 }, 9, 16 } }, -- offroad5: taller tufts, more clumps, a darker tall tuft
  [9] = { { 0, 5, { 90, 128, 62 }, 6, 10 }, { 2, 3, { 78, 112, 58 }, 7, 11 }, { 3, 1, { 120, 112, 90 }, 9, 14 } },
  [10] = { { 3, 1, { 84, 80, 78 }, 9, 15 } },
  snow = { { 2, 4, { 240, 244, 250 }, 5, 9 }, { 1, 2, { 196, 182, 140 }, 6, 11 }, { 3, 1, { 150, 156, 166 }, 9, 14 } },
}
local function coverPick(kit, h)
  local tot = 0
  for _, it in ipairs(kit) do tot = tot + it[2] end
  local t = h * tot
  for _, it in ipairs(kit) do t = t - it[2]; if t <= 0 then return it end end
  return kit[#kit]
end
-- build7: an outpost CLAIM clears the ground cover in its plot (user: "if you place a claim remove the grass or shrubbery in
-- the claim area"): boxes { x0, z0, x1, z1 } in road units, s.coverClear (the main thread's segment, set live by
-- outpost/OutpostClear) or def.obClear (the record the worker thread was handed)
function M.coverCleared(s, def, lx, lz, pad)
  local L = s.coverClear or (def and def.obClear)
  if not L then return false end
  pad = pad or 0
  for i = 1, #L do
    local b = L[i]
    if lx >= b[1] - pad and lx <= b[3] + pad and lz >= b[2] - pad and lz <= b[4] + pad then return true end
  end
  return false
end
function M.coverInstall(s, def, T)
  if not M.COVER then return end
  do local F1 = require("src.colosseum.plus.road.Foliage1"); if F1.ON then return F1.install(s, def, T, M) end end -- foliage1: the redrawn cover (clumps, 16 plants, wind; road/Foliage1); FOLIAGE1OFF=1 keeps the code below
  local scale = tonumber(def.offroadCover) or 1
  if scale <= 0 then return end
  local fr = s.frame
  local seed = (s.seed or 11) + 1700
  local snowK = s.texk or {}
  local small = {}
  for _, e in ipairs(def.offroadKeep or {}) do if e[4] ~= "zone" then small[#small + 1] = { e[1], e[2], 40 } end end -- offroad4: not round a wild zone's centre (cover is no obstacle; tufts fit a zone)
  for _, st in ipairs(def.stops or {}) do if st.x then small[#small + 1] = { st.x, st.z, (st.r or 200) * 0.55 } end end
  local keepM = keepMask(small, {}, M.COVER_FADE) -- offroad4: a short fade (the default 260 u left a ~300 u bare ring round every npc / find / door)
  local inv = 1 / 0.86
  s.cover = function(ch, H)
    local N, S = T.N, T.STEP
    local x0, z0 = ch.x0, ch.z0
    local kinds = ch.kind
    local v = {}
    local n = 0
    local function vert(x, y, z, u, w, c)
      v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = x, y, z, u, w
      v[n + 6], v[n + 7], v[n + 8], v[n + 9] = c[1], c[2], c[3], 255
      v[n + 10], v[n + 11], v[n + 12] = 0, 1, 0
      n = n + 12
    end
    local cxs, czs = floor(x0 / S), floor(z0 / S)
    for j = 0, N - 2 do
      for i = 0, N - 2 do
        local k = kinds[j * N + i + 1]
        if k ~= T.KIND.road and k ~= T.KIND.water and k ~= T.KIND.shallow and k ~= 11 then
          local hk = (cxs + i) * 7919 + (czs + j)
          local wx, wz = x0 + (i + 0.5) * S, z0 + (j + 0.5) * S
          local lx, lz = fr:toLocal(wx, wz)
          local d = abs(lx - s.roadX(lz))
          local f = sstep(M.COVER_FAR, (s.roadHalf or 56) + 140, d) * (d > (s.roadHalf or 56) + 34 and 1 or 0)
          local kitKey = (snowK[k] == 5) and "snow" or k
          local dens = (snowK[k] == 5) and 1.2 or (M.COVER_DENS[k] or 0)
          local p = dens * f * scale
          if p > 0.02 and (not s.flatAt or #(s.flats or {}) == 0 or s.flatAt(lx, lz) < 0.3) and keepM(lx, lz) > 0.99 then
            local h00, h10, h01, h11 = H(i, j), H(i + 1, j), H(i, j + 1), H(i + 1, j + 1)
            if math.max(h00, h10, h01, h11) - math.min(h00, h10, h01, h11) < S * 0.9 then -- not on steep ground (dune faces keep theirs)
              local cnt = floor(p) + ((h1(hk, seed) < p - floor(p)) and 1 or 0)
              local kit = M.COVER_KIT[kitKey]
              for q = 1, cnt do
                if not kit then break end
                local it = coverPick(kit, h1(hk * 3 + q, seed + 1))
                local fx, fz = h1(hk * 5 + q, seed + 2), h1(hk * 7 + q, seed + 3)
                local x, z = x0 + (i + fx) * S, z0 + (j + fz) * S
                local y = h00 + (h10 - h00) * fx + (h01 - h00) * fz + (h11 - h10 - h01 + h00) * fx * fz
                local br = 0.82 + 0.3 * h1(hk * 11 + q, seed + 4)
                local c = { math.min(255, it[3][1] * br * inv), math.min(255, it[3][2] * br * inv), math.min(255, it[3][3] * br * inv) }
                local cell = it[1]
                local u0, w0 = (cell % 2) * 0.5 + 0.01, floor(cell / 2) * 0.5 + 0.01
                local u1, w1 = u0 + 0.48, w0 + 0.48
                local size = it[4] + (it[5] - it[4]) * h1(hk * 13 + q, seed + 5)
                local a = h1(hk * 17 + q, seed + 6) * math.pi
                local ilx, ilz = fr:toLocal(x, z)
                if abs(ilx - s.roadX(ilz)) < (s.roadHalf or 56) + 26 + size or M.coverCleared(s, def, ilx, ilz, size) or (s.bores11 and require("src.colosseum.plus.road.RoadBore11").coverOff(s, ilx, ilz, size)) then -- (the instance itself stays off the road's edge) -- build7: + an outpost claim's cleared plot -- build15: + none under a tunnel / cave roof (road/RoadBore11.coverOff)
                elseif cell == 3 then -- a flat pebble patch on the ground
                  local ca, sa = math.cos(a) * size * 0.5, math.sin(a) * size * 0.5
                  local yy = y + 0.35
                  local p1 = { x - ca + sa, z - sa - ca }; local p2 = { x + ca + sa, z + sa - ca }
                  local p3 = { x + ca - sa, z + sa + ca }; local p4 = { x - ca - sa, z - sa + ca }
                  vert(p1[1], yy, p1[2], u0, w0, c); vert(p2[1], yy, p2[2], u1, w0, c); vert(p3[1], yy, p3[2], u1, w1, c)
                  vert(p1[1], yy, p1[2], u0, w0, c); vert(p3[1], yy, p3[2], u1, w1, c); vert(p4[1], yy, p4[2], u0, w1, c)
                else -- two crossed upright quads
                  local hw = size * (cell == 2 and 0.75 or 0.6)
                  for r = 0, 1 do
                    local aa = a + r * math.pi / 2
                    local dx, dz = math.cos(aa) * hw, math.sin(aa) * hw
                    local yb, yt = y - 0.6, y + size
                    vert(x - dx, yb, z - dz, u0, w1, c); vert(x + dx, yb, z + dz, u1, w1, c); vert(x + dx, yt, z + dz, u1, w0, c)
                    vert(x - dx, yb, z - dz, u0, w1, c); vert(x + dx, yt, z + dz, u1, w0, c); vert(x - dx, yt, z - dz, u0, w0, c)
                  end
                end
              end
            end
          end
        end
      end
    end
    M.stats.coverVerts = (M.stats.coverVerts or 0) + n / 12
    return v
  end
end

-- the cover atlas (TerrainTex kind 7, 2 x 2 cells; alpha = the shape, colour near-neutral: the vertex tint gives the hue)
function M.coverTexel(TT, u, w)
  local cx, cy = floor(u * 2), floor(w * 2)
  local s, t0 = u * 2 - cx, w * 2 - cy
  local t = 1 - t0 -- height up the sprite
  local cell = cy * 2 + cx
  local P = TT.pnoise
  local a, l = 0, 0.8
  if cell == 0 or cell == 1 then -- grass tuft (0) / dry stalks (1): tapering blades fanning from the foot
    local nb = cell == 0 and 9 or 6
    for b = 1, nb do
      local r1, r2, r3 = TT.hash(b, cell, 91), TT.hash(b, cell, 92), TT.hash(b, cell, 93)
      local top = (cell == 0 and 0.55 or 0.75) + r1 * (cell == 0 and 0.4 or 0.23)
      if t < top then
        local lean = (r2 - 0.5) * (cell == 0 and 0.9 or 0.5)
        local bx = 0.5 + (r3 - 0.5) * 0.3 + lean * t + 0.04 * (t / top) ^ 2 * (lean > 0 and 1 or -1)
        local wdt = (cell == 0 and 0.035 or 0.022) * (1 - t / top) + 0.006
        if abs(s - bx) < wdt then a = 1; l = 0.62 + 0.35 * t + 0.08 * r2 end
      end
      if cell == 1 and abs(t - top) < 0.05 and abs(s - (0.5 + (r3 - 0.5) * 0.3 + (r2 - 0.5) * 0.5 * top)) < 0.03 then a = 1; l = 0.9 end -- seed heads
    end
  elseif cell == 2 then -- scrub / snow clump: a lumpy dome of leaves
    local dx, dy = (s - 0.5) / 0.46, t / 0.75
    local rr = dx * dx + dy * dy
    local n = P(s, t0, 16, 94)
    if rr < 1 - 0.35 * n and t > 0.01 then a = (P(s, t0, 32, 95) > 0.28) and 1 or 0; l = 0.55 + 0.4 * t + 0.15 * (n - 0.5) end
  else -- pebbles: a scatter of small stones (seen from above)
    for b = 1, 11 do
      local px, py = 0.15 + 0.7 * TT.hash(b, 3, 96), 0.15 + 0.7 * TT.hash(b, 4, 96)
      local r = 0.05 + 0.07 * TT.hash(b, 5, 96)
      local dd = math.sqrt((s - px) ^ 2 + (t0 - py) ^ 2)
      if dd < r then a = 1; l = 0.6 + 0.35 * (1 - dd / r) * ((s < px) and 1 or 0.7) end
    end
  end
  return l, 1, 1, 1, a
end

-- a terrain chunk mesh's cover / blend-overlay parts cast no shadow (CmdlMesh's "-- offroad3" line skips noCast parts in the
-- shadow pass): the cover's alpha would cast square shadows and both doubled the chunk's draws in every shadow cascade
function M.markNoCast(mesh)
  if not (mesh and mesh.parts) then return 0 end
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local coverImg = TT._img and TT._img[7]
  local n = 0
  for _, p in ipairs(mesh.parts) do
    if p.translucent or (coverImg and p.image == coverImg) then p.noCast = true; n = n + 1; if not p.translucent and require("src.colosseum.plus.road.Foliage1").ON then mesh.hasSway = true end end -- foliage1: + the cover part sways (CmdlMesh:draw sends windT / windFade)
  end
  if n > 0 then mesh.hasNoCast = true end
  return n
end

-- offroad4: THE LIGHTER RECTANGLES beside R1's road were the crust (hardpan) patches: Terrain decides crust where a smoothstep
-- value noise (340 u lattice, world axes) passes a threshold, and that noise's level lines run square to the lattice - box-shaped
-- patches with straight edges (often cut straight across the road), read on the shoulder as lighter, smoother rectangles. The
-- sample point is now pushed about by a second, slower noise (domain warp, up to +-WARP u) and the threshold gets a fine jitter,
-- so the crust lies in rounded, ragged pans. The same field (placement and amount of crust barely change: wild zones keep
-- their kinds except near the old edges). Returns the warp function Terrain kindL calls: (wx, wz) -> wx', wz', jitter.
-- NOTE the Terrain hash is LINEAR in ix (an LCG over ix * a + iz * b): along one lattice row its values step by a fixed amount
-- mod 1, and on many rows that step is near 0 - whole rows of near-equal values, i.e. the long STRAIGHT crust edges along world x.
-- A warp drawn from that same hash is flat along those rows too, so the warp uses its own hash with a squaring (non-linear) step.
local function hashN(ix, iz, seed)
  local h = (ix * 73856093 + iz * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  local q = h % 46337
  h = (h + q * q * 7 + 1013) % 2147483647 -- (q * q * 7 < 2^34: exact in doubles)
  h = (h * 48271) % 2147483647
  q = h % 46337
  h = (h + q * q * 13) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function vnoiseN(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = smooth(fx - ix), smooth(fz - iz)
  local a, b = hashN(ix, iz, seed), hashN(ix + 1, iz, seed)
  local c, d = hashN(ix, iz + 1, seed), hashN(ix + 1, iz + 1, seed)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end
M.vnoiseN = vnoiseN
M.WARP, M.WARP_CELL, M.HARD_JIT = 150, 420, 0.05
function M.hardWarp(s)
  if not M.WARP or M.WARP <= 0 then return nil end
  local seed = (s.seed or 11) + 2100
  local A, C, J = M.WARP, M.WARP_CELL, M.HARD_JIT
  local vnoise = vnoiseN
  return function(wx, wz)
    -- two octaves: the slow one bends the patches, the fast one (smoothstep noise is flat near its lattice points, where the slow
    -- warp alone left 600 u straight edges) wiggles their rims
    local ox = (vnoise(wx, wz, C, seed) - 0.5) * 2 * A + (vnoise(wx, wz, C * 0.37, seed + 3) - 0.5) * A
    local oz = (vnoise(wx + 977, wz - 613, C, seed + 1) - 0.5) * 2 * A + (vnoise(wx - 331, wz + 419, C * 0.37, seed + 4) - 0.5) * A
    return wx + ox, wz + oz, (vnoise(wx, wz, 64, seed + 2) - 0.5) * 2 * J
  end
end

-- large-scale COLOUR PATCHES on the land (Terrain.mesh col()'s "-- offroad3" line): lighter / darker sweeps, dry-grass tinted
-- patches on sand and crust, darker rock-strewn patches - in the vertex colour, not as props
function M.colourInstall(s, def, T)
  local seed = (s.seed or 11) + 1900
  local snowK = s.texk or {}
  local vnoise = require("src.colosseum.plus.polish.FloorTex2").ON and vnoiseN or vnoise -- cpfloor2: colour only - the linear hash drew its patches as squares in rows
  s.colourVar = function(c, x, z, k)
    local b = 0.92 + 0.14 * vnoise(x, z, 820, seed) + 0.04 * (vnoise(x, z, 260, seed + 1) - 0.5)
    local r, g, bb = c[1] * b, c[2] * b, c[3] * b
    if snowK[k] ~= 5 and (k == 1 or k == 2 or k == 7) then
      local dg = sstep(0.6, 0.78, vnoise(x, z, 420, seed + 2)) * 0.28
      if dg > 0 then r, g, bb = r + (178 - r) * dg, g + (170 - g) * dg, bb + (104 - bb) * dg end
      local rk = sstep(0.68, 0.82, vnoise(x, z, 300, seed + 3)) * 0.12
      if rk > 0 then r, g, bb = r * (1 - rk), g * (1 - rk), bb * (1 - rk * 0.8) end
    end
    return { math.min(255, r), math.min(255, g), math.min(255, bb) }
  end
end

-- ---- roadside dressing (main thread, at the road's enter) -----------------------------------------------------------
local function pick(items, h)
  local tot = 0
  for _, it in ipairs(items) do tot = tot + it[2] end
  local t = h * tot
  for _, it in ipairs(items) do t = t - it[2]; if t <= 0 then return it end end
  return items[#items]
end

-- the kit name of a road point by the local biome (RoadBiomeDecor's kits) and the profile's override
local NEARMAP = { desert = "desert", dunes = "desert", mesa = "canyon", salt = "salt", forest = "green", grass = "green", foothill = "green", volcanic = "volcanic", snow = "snow" }
local MIDMAP = { desert = "desert", dunes = "desert", mesa = "mesa", salt = "salt", forest = "green", grass = "green", foothill = "green", volcanic = "volcanic", snow = "snow" }
function M.kitAt(seg, def, P, x, z, which)
  local BD = require("src.colosseum.plus.road.RoadBiomeDecor")
  local wx, wz = seg.frame:toWorld(x, z)
  local name = BD.kitAt(seg, def, x, z, wx, wz)
  local map = which == "mid" and MIDMAP or NEARMAP
  local k = map[name]
  local over = which == "mid" and P.mid or P.near
  if over and (name == "desert" or name == "dunes" or name == (def.decor and def.decor.flavour)) then k = over end -- the profile's own look where no region claims the land
  if name == "snow" or (def.decor and def.decor.flavour == "snow" and (name == "desert" or name == "dunes")) then k = "snow" end
  if def.decor and def.decor.flavour == "snow" and k == "green" then k = "snowforest" end -- the Northreach's pine forest out of Agate: no flowers / cacti
  return k or (which == "mid" and "desert" or "desert")
end

-- is a spot good: free (RoadBiomeDecor), outside the room's keep circles, and on level-enough ground
function M.spotOk(seg, def, x, z, pad, slopeR, keepM)
  local BD = require("src.colosseum.plus.road.RoadBiomeDecor")
  if not BD.free(seg, def, x, z, pad) then return false end
  if keepM and keepM(x, z) < 0.999 then return false end
  if slopeR and seg.height then
    local fr = seg.frame
    local cx, cz = fr:toWorld(x, z)
    local h0 = seg.height(cx, cz)
    for k = 0, 3 do
      local a = k * math.pi / 2 + 0.4
      local wx, wz = fr:toWorld(x + math.cos(a) * slopeR, z + math.sin(a) * slopeR)
      if abs(seg.height(wx, wz) - h0) > slopeR * 0.45 then return false end -- steeper than ~24 deg (a cliff, a mesa side)
    end
  end
  return true
end

-- the spots (pure: tests) -> { { piece, x, z, f, scale, solid, reach, r = collider r } } road units
function M.spots(seg, def, low)
  local P = M.profile(def)
  local out = {}
  if not (P and M.DRESS) then return out end
  local C = {}
  -- the room's keep list WITHOUT the fade's padding: spots stay a step off zones / triggers / obstacles (BD.free has the rest)
  for _, e in ipairs(def.offroadKeep or {}) do C[#C + 1] = { e[1], e[2], max(40, e[3] - M.KEEP_R + 60) } end
  local keepM = keepMask(C, {})
  local seed = (tonumber(def.seed) or 11) + 1201
  local BD = require("src.colosseum.plus.road.RoadBiomeDecor")
  local function face(x, z, j) return BD.faceRoad(seg, x, z, j) end
  local function put(it, x, z, f, sc, reach, tag)
    out[#out + 1] = { it[1], x, z, f, sc, it[5] == true, reach, r = it.r, tag = tag }
  end
  -- 1. near clusters
  local step = M.NEAR_STEP * (low and 2 or 1)
  local n = 0
  for z = 1500, seg.length - 1500, step do
    n = n + 1
    for side = -1, 1, 2 do
      local i = n * 2 + (side + 1) / 2
      if h1(i, seed) < 0.86 then
        local off = M.NEAR_OFF[1] + h1(i * 3 + 1, seed + 1) ^ 1.3 * (M.NEAR_OFF[2] - M.NEAR_OFF[1])
        local zc = z + (h1(i * 5 + 2, seed + 2) - 0.5) * step * 0.8
        local xc = seg.roadX(zc) + side * off
        local kit = M.NEAR[M.kitAt(seg, def, P, xc, zc, "near")] or M.NEAR.desert
        local cnt = 2 + floor(h1(i * 7 + 3, seed + 3) * 3)
        if low then cnt = max(1, cnt - 1) end
        for k = 1, cnt do
          local a = h1(i * 11 + k, seed + 4) * math.pi * 2
          local r = (k == 1) and 0 or (0.35 + 0.65 * h1(i * 13 + k, seed + 5)) * 70
          local x, zz = xc + math.sin(a) * r, zc + math.cos(a) * r
          local it = pick(kit, h1(i * 17 + k * 3, seed + 6))
          if abs(x - seg.roadX(zz)) >= M.NEAR_OFF[1] - 6 and M.spotOk(seg, def, x, zz, 14, 10, keepM) then
            local sc = it[3] + (it[4] - it[3]) * h1(i * 19 + k, seed + 7)
            put(it, x, zz, face(x, zz, (h1(i * 23 + k, seed + 8) - 0.5) * 160), sc, M.REACH.near, "near")
            M.stats.near = M.stats.near + 1
          else M.stats.skipped = M.stats.skipped + 1 end
        end
      end
    end
  end
  -- 2. mid formations
  step = M.MID_STEP * (low and 2 or 1)
  n = 0
  for z = 1600, seg.length - 1600, step do
    n = n + 1
    for side = -1, 1, 2 do
      local i = n * 2 + (side + 1) / 2
      if h1(i, seed + 20) < 0.8 then
        local off = M.MID_OFF[1] + h1(i * 3 + 1, seed + 21) * (M.MID_OFF[2] - M.MID_OFF[1])
        local zc = z + (h1(i * 5 + 2, seed + 22) - 0.5) * step * 0.7
        local xc = seg.roadX(zc) + side * off
        local kitName = M.kitAt(seg, def, P, xc, zc, "mid")
        local kit = M.MID[kitName] or M.MID.desert
        local cnt = 3 + floor(h1(i * 7 + 3, seed + 23) * 3) -- offroad2: fuller formations (was 2-4)
        if low then cnt = max(1, cnt - 2) end
        for k = 1, cnt do
          local a = h1(i * 11 + k, seed + 24) * math.pi * 2
          local r = (k == 1) and 0 or (0.4 + 0.6 * h1(i * 13 + k, seed + 25)) * 140
          local x, zz = xc + math.sin(a) * r, zc + math.cos(a) * r
          local it = pick(kit, h1(i * 17 + k * 3, seed + 26))
          if it[1] == "relic" then
            local rt = BD.relicTrees()
            local t = rt and rt[1 + floor(h1(i * 29 + k, seed + 27) * #rt) % #rt]
            it = t and { t[1], 1, t[3], t[4], true, r = 8 } or { "original3.orre_pine", 1, 1.0, 1.4, true, r = 6 }
          end
          if M.spotOk(seg, def, x, zz, 30, 18, keepM) then
            local sc = it[3] + (it[4] - it[3]) * h1(i * 19 + k, seed + 28)
            put(it, x, zz, face(x, zz, (h1(i * 23 + k, seed + 29) - 0.5) * 90), sc, M.REACH.mid, "mid")
            M.stats.mid = M.stats.mid + 1
          else M.stats.skipped = M.stats.skipped + 1 end
        end
      end
    end
  end
  -- 3. landmarks
  local sets = P.landmarks or {}
  if #sets > 0 then
    local k = 0
    for lz = 2300, seg.length - 2300, M.LM_EVERY * (low and 1.6 or 1) do
      k = k + 1
      local side = (k % 2 == 0) and 1 or -1
      local placed = false
      for try = 0, 3 do
        if placed then break end
        local zc = lz + try * 260
        local x = seg.roadX(zc) + side * (M.LM_OFF[1] + h1(k * 7 + try, seed + 41) * (M.LM_OFF[2] - M.LM_OFF[1]))
        if M.spotOk(seg, def, x, zc, 120, 40, keepM) then
          local set = M.LANDMARK[sets[1 + (k - 1) % #sets]] or {}
          local base = face(x, zc, 0)
          local rr = math.rad(base)
          local c, s = math.cos(rr), math.sin(rr)
          for _, p in ipairs(set) do
            local dx, dz = p[2] or 0, p[3] or 0
            local px, pz = x + dx * c + dz * s, zc - dx * s + dz * c
            local ref = p[1]
            local sc = p[5] or 1
            if ref == "relic" then
              local rt = BD.relicTrees()
              local t = rt and rt[1 + floor(h1(k * 31 + dx, seed + 43) * #rt) % #rt]
              ref = t and t[1] or "original3.orre_pine"; sc = t and t[4] or 1.2
            end
            if BD.free(seg, def, px, pz, 10) then
              out[#out + 1] = { ref, px, pz, base + (p[4] or 0), sc, p[6] == true, M.REACH.landmark, r = p[7], tag = "landmark" }
            end
          end
          M.stats.landmarks = M.stats.landmarks + 1
          placed = true
        end
      end
    end
  end
  -- a snow-capped piece never stands in a green stretch (the Northreach's forest out of Agate; cluster edges, landmark sets)
  if def.decor and def.decor.flavour == "snow" then
    local keepL = {}
    for _, sp in ipairs(out) do
      local ok = true
      if sp[1]:find("snow_", 1, true) then
        local wx, wz = seg.frame:toWorld(sp[2], sp[3])
        local k = BD.kitAt(seg, def, sp[2], sp[3], wx, wz)
        if k == "forest" or k == "grass" then ok = false end
      end
      if ok then keepL[#keepL + 1] = sp end
    end
    out = keepL
  end
  -- 4. a fence line along the ranch roads (short runs near the road, 200-260 u out)
  if P.fence then
    local k = 0
    for fz = 3000, seg.length - 3000, 1900 do
      k = k + 1
      local side = (k % 2 == 0) and 1 or -1
      local runs = 2 + floor(h1(k, seed + 51) * 3)
      for j = 0, runs - 1 do
        local zz = fz + j * 96
        local x = seg.roadX(zz) + side * (210 + h1(k * 3 + j, seed + 52) * 30)
        if M.spotOk(seg, def, x, zz, 20, 12, keepM) then
          local dx = seg.roadX(zz + 20) - seg.roadX(zz - 20)
          local f = math.deg(math.atan2(dx, 40)) + 90 -- the fence's X runs along the road
          out[#out + 1] = { "offroad1.fence_posts", x, zz, f, 1, false, M.REACH.near, tag = "fence" }
        end
      end
    end
  end
  -- 5. a power line (pylons) parallel to the road
  if P.pylons then
    local py = P.pylons
    for z = 1800, seg.length - 1800, py.every * (low and 1.5 or 1) do
      local x = seg.roadX(z) + py.off
      if M.spotOk(seg, def, x, z, 30, 20, keepM) then
        local dx = seg.roadX(z + 40) - seg.roadX(z - 40)
        local f = math.deg(math.atan2(dx, 80)) + 90 -- the cross arms across the line: the model's X across the road
        out[#out + 1] = { "offroad1.pylon", x, z, f - 90, 1, true, M.REACH.pylon, r = 18, tag = "pylon" }
        M.stats.pylons = M.stats.pylons + 1
      end
    end
  end
  return out
end

-- place the spots (RoadPatch's "-- offroad1" line, after the other decor and before RoadMerge)
function M.build(st, f, session)
  if not (M.ON and M.DRESS) then return 0 end
  local def, seg = st.segDef, st.seg
  if not (def and seg) or def.sea or def.seabed or not M.profile(def) then return 0 end
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local content = session and session.watcher and session.watcher.content
  local low = st.biomeLow
  if low == nil then
    pcall(function()
      local GS = package.loaded["src.colosseum.GfxSettings"] or require("src.colosseum.GfxSettings")
      local e = GS and GS.eff and GS.eff()
      low = e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) or false
    end)
    local okP, Platform = pcall(require, "src.core.Platform")
    if okP and Platform and Platform.isMobile and Platform.isMobile() then low = true end
  end
  local room = st.rec and st.rec.plusRoom
  if room and not def.offroadKeep then M.keep(room) end
  local spots = M.spots(seg, def, low)
  st.offroadSpots = spots
  local oldH = st.decorHeight
  st.decorHeight = seg.height
  local n = 0
  for _, sp in ipairs(spots) do
    local a = RD.place(st, f, content, sp[1], sp[2], sp[3], sp[4], 1, false)
    if a then
      n = n + 1
      a.drawFar = sp[7]
      a.biomeDecor = true
      a.offroad = sp.tag or true
      local scale = sp[5] or 1
      if abs(scale - 1) > 0.01 then
        local s = scale
        a.world = function(self)
          local r = math.rad(self.facing)
          local c, sn = math.cos(r), math.sin(r)
          return { c * s, 0, sn * s, self.x, 0, s, 0, self.y, -sn * s, 0, c * s, self.z, 0, 0, 0, 1 }
        end
      end
      a.decScale = scale -- collfit1: (was not known: a rock drawn 1.4 x its size was solid at 1 x)
      if require("src.colosseum.plus.assets.CollFit").scale(st, a, scale) then -- collfit1: its outline at the size it is drawn
      elseif sp[6] then
        local r = (sp.r or 6) * scale
        st.coll:addCircle(a.x, a.z, max(2, min(60, r)))
      end
    else M.stats.failed = M.stats.failed + 1 end
  end
  st.decorHeight = oldH
  M.stats.placed = M.stats.placed + n
  pcall(M.crowns, st, f, content) -- offroad2
  return n
end

-- offroad2 (coordinator r1 leftover 5): the tall sanctuary pines (relic_forest.tree_tall_*) are mostly trunk from a road's
-- camera; each gets a CROWN of the sanctuary's own boughs (relic_forest.bough_a, two-sided) high on its trunk. Same atlas /
-- material as the trees, so RoadMerge bakes them into the trees' own groups (no extra draw per tree).
M.CROWN = { { 0.72, 0, 1.1 }, { 0.84, 130, 1.0 }, { 0.93, 60, 1.6, "relic_forest.canopy_a" }, { 0.97, 230, 1.3, "relic_forest.canopy_b" } } -- { height share, turn deg, scale share, piece (bough_a) }: boughs + a leaf canopy on top (seen from the road the boughs alone read edge-on)
M.TALL_H = 180
function M.crowns(st, f, content)
  if not M.CROWN then return 0 end
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local list = {}
  for _, a in ipairs(st.decor or {}) do if tostring(a.pieceRef):match("^relic_forest%.tree_tall_") then list[#list + 1] = a end end
  local n = 0
  for _, a in ipairs(list) do
    local sc = 1
    local okW, w = pcall(a.world, a)
    if okW and type(w) == "table" then sc = sqrt(w[1] * w[1] + w[9] * w[9]) end
    local lx, lz = st.frame:toLocal(a.x, a.z)
    for k, c in ipairs(M.CROWN) do
      local turn = (a.facing or 0) + c[2]
      local b = RD.place(st, f, content, c[4] or "relic_forest.bough_a", lx, lz, 0, 1, false)
      if b then
        local s2 = sc * c[3]
        b.y = a.y + M.TALL_H * sc * c[1] - 12 * s2
        b.facing = turn
        b.drawFar = a.drawFar
        b.biomeDecor = true
        b.offroad = "crown"
        b.world = function(self)
          local r = math.rad(self.facing)
          local cc, sn = math.cos(r), math.sin(r)
          return { cc * s2, 0, sn * s2, self.x, 0, s2, 0, self.y, -sn * s2, 0, cc * s2, self.z, 0, 0, 0, 1 }
        end
        n = n + 1
      end
    end
  end
  M.stats.crowns = (M.stats.crowns or 0) + n
  return n
end

return M
