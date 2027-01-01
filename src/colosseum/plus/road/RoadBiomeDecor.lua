-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 3: the DECOR of the road biomes, the DESERT's detail and the SEABED map
-- (user feedback 2026-12-16: "More DETAIL and DECORATIONS for the DESERT and UNDERWATER: desert - rock formations,
-- mesas / hoodoos, dunes with ripples, cacti / shrubs / dry grass clusters, bones / wrecks / ruins / signposts,
-- ground decals ..., varied per segment and density-scaled for LOW; underwater - seaweed forests, coral rock fields,
-- sand ripples, shipwrecks, ruins, schools of fish, light shafts, rocks with barnacles"; "FORESTS ... tree clusters
-- from disc Agate / Relic Forest pieces + originals").
--
-- Spots are PURE (tests): CLUSTERS of library pieces (disc pieces cut at run time by reference + the round-3
-- originals) along the road, chosen by the biome weights of road/RoadBiome (the desert fills what no region
-- claims), kept off the road, rivers, pools, lava, flats and stops; every piece FACES THE ROAD and the oncoming
-- rider (CAMERA RULE: the road's camera rides behind the bike looking along the road - no piece shows its back or
-- edge to it), +-20 deg. LOW / phones: half the clusters, fewer pieces each, a shorter draw reach. The seabed's
-- spots fill its open-water shapes by their flags (kelp forest, coral field, ruins) and face the region's way in.
-- Ground DECALS (cracks, tyre tracks, scattered stones, ripples, leaf litter, ash) are spots too; road/RoadBiomeFx
-- draws them as one batch.

local M = {}
M.stats = { placed = 0, clusters = 0, decals = 0, seabed = 0 }
local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
local B = require("src.colosseum.plus.road.RoadBiome")
local hash = function(i, seed) return B.hash(i, 17, seed) end

-- kits: { piece, weight, scale min, scale max, solid?, far? }; cluster: items min / max, spread (u), step along the
-- road (u), offset range from the road centre (u)
M.KITS = {
  forest = { n = { 4, 7 }, spread = 130, step = 300, off = { 190, 1400 }, far = 2200, items = {
    { "original3.orre_pine", 4, 1.0, 1.5 }, { "original3.orre_oak", 3, 0.9, 1.35 }, { "agate.spire_tree_a", 1, 0.8, 1.1 },
    { "agate.spire_tree_b", 1, 0.8, 1.1 }, { "agate.spire_tree_c", 1, 0.8, 1.0 }, { "original3.fallen_log", 1, 1, 1, false },
    { "mt_battle.fern_cluster_a", 2, 1.2, 1.6, false }, { "mt_battle.fern_cluster_b", 2, 1.2, 1.6, false }, { "mt_battle.bush_b", 2, 1.2, 1.6 },
    { "relic_forest.tall_plants", 2, 1.8, 2.6, false }, { "agate.stump", 1, 1.2, 1.6 }, { "relic_forest.root_snake", 1, 1.4, 1.8, false } } },
  grass = { n = { 3, 5 }, spread = 110, step = 380, off = { 180, 1400 }, far = 2000, items = {
    { "mt_battle.flower_orange", 2, 1.2, 1.6, false }, { "mt_battle.flower_pink", 2, 1.2, 1.6, false }, { "mt_battle.bush_a", 2, 1.2, 1.6 },
    { "mt_battle.sprout", 1, 1.4, 1.8, false }, { "mt_battle.leaf_plant", 1, 1.2, 1.6, false }, { "original3.orre_oak", 1, 0.9, 1.2 },
    { "desert.boulder_e", 1, 1.0, 1.4 }, { "mt_battle.bush_e", 1, 1.2, 1.5 } } },
  foothill = { n = { 2, 4 }, spread = 140, step = 420, off = { 220, 1700 }, far = 2600, items = {
    { "desert.boulder_a", 2, 1.2, 1.8 }, { "desert.boulder_c", 2, 1.2, 1.8 }, { "desert.rock_ledge", 2, 1.4, 2.2 },
    { "original3.orre_pine", 3, 0.9, 1.3 }, { "mt_battle.bush_c", 2, 1.2, 1.6 }, { "mt_battle.fern_a", 1, 1.2, 1.6, false },
    { "desert.rock_split", 1, 1.3, 1.8 }, { "original3.dry_grass", 2, 1, 1.3, false }, { "desert.stone_peak_b", 1, 5, 8 } } },
  volcanic = { n = { 2, 4 }, spread = 150, step = 360, off = { 200, 1600 }, far = 2600, dark = true, items = {
    { "original3.basalt_rock", 5, 1.0, 1.8 }, { "original3.lava_vent", 1, 1, 1.4, true, nil, vent = true }, { "desert.rock_shards", 2, 1.3, 2.0, true, dark = true },
    { "desert.rock_split", 2, 1.3, 2.0, true, dark = true }, { "desert.rock_blocks", 1, 1.3, 1.8, true, dark = true }, { "original3.dry_grass", 1, 0.8, 1.1, false } } },
  desert = { n = { 2, 4 }, spread = 120, step = 440, off = { 170, 1500 }, far = 2400, items = {
    { "original3.cactus_saguaro", 3, 0.9, 1.3 }, { "original3.cactus_barrel", 3, 0.9, 1.2 }, { "original3.prickly_pear", 2, 1, 1.3, false },
    { "original3.dry_grass", 4, 1, 1.4, false }, { "original.desert_shrub", 3, 1, 1.4, false }, { "desert.rock_stack", 1, 1.3, 2.0 },
    { "desert.hoodoo_a", 1, 1.6, 2.6 }, { "desert.mushroom_rock", 1, 1.4, 2.0 }, { "desert.boulder_b", 2, 1.0, 1.6 },
    { "desert.stone_a", 2, 1, 1.5, false }, { "original3.bones", 0.4, 1, 1.2 }, { "original3.ruin_column", 0.3, 1, 1.3 } } },
  dunes = { n = { 2, 4 }, spread = 140, step = 480, off = { 200, 1600 }, far = 2200, items = {
    { "original3.dry_grass", 5, 1, 1.4, false }, { "original.desert_shrub", 3, 1, 1.4, false }, { "original3.cactus_barrel", 1, 0.9, 1.1 },
    { "original3.bones", 0.6, 1, 1.2 }, { "desert.stone_b", 2, 1, 1.4, false } } }, -- road6: no dune_skirt here (a sand mound with no collision: Wes walked through / under it on a slope)
  mesa = { n = { 2, 3 }, spread = 160, step = 460, off = { 260, 1800 }, far = 2800, items = {
    { "desert.hoodoo_pair", 2, 2.0, 3.0 }, { "desert.hoodoo_b", 2, 1.8, 2.8 }, { "desert.rock_pair_tall", 2, 1.8, 2.6 },
    { "desert.rock_arch", 0.4, 2.0, 2.6 }, { "desert.rock_ledge", 2, 1.8, 2.6 }, { "original3.cactus_saguaro", 2, 1, 1.3 },
    { "original3.dry_grass", 2, 1, 1.3, false } } },
  salt = { n = { 1, 3 }, spread = 120, step = 520, off = { 200, 1500 }, far = 2200, items = {
    { "desert.rock_flat_a", 2, 1.2, 1.8, false, flat = 26 }, { "desert.rock_flat_b", 2, 1.2, 1.8, false, flat = 26 }, { "desert.stone_c", 2, 1, 1.4, false },
    { "original3.bones", 0.5, 1, 1.2 }, { "original3.dry_grass", 1, 0.8, 1.1, false } } },
}
-- offroad1 (audit 2026-12-22): the Northreach's `snow` flavour had no kit, so the snow road wore the DESERT kit (cacti, prickly
-- pears, dry grass in the snow): its own kit of snow-capped rocks and snow pines (OFFROAD 1 originals) + cold-land stones / logs
M.KITS.snow = { n = { 2, 4 }, spread = 140, step = 460, off = { 190, 1500 }, far = 2400, items = {
  { "offroad1.snow_rock", 4, 0.8, 1.6 }, { "offroad1.snow_pine", 4, 0.8, 1.3 }, { "original3.basalt_rock", 1.5, 1.0, 1.6 }, { "desert.stone_c", 2, 1.0, 1.4, false },
  { "original3.fallen_log", 1, 1, 1, false } } }
-- cpres1 (CPLUS-RES-1, user 2026-12-28: "more resources throughout the desert and road areas ... place more shrubs for scrub fiber
-- they should be very common same as trees ... some of the trees with no branches minable for wood"): every kit gains SCRUB
-- (offroad1.scrub_patch - a baked static piece, cheap on phones - plus the leaf-card desert shrub), BARE TRUNKS
-- (offroad1.bare_trunk: no branches) and, on the wooded kits, more trees; clusters grow by `n` and come a little closer along
-- the road (`step`). Every one of these is a harvest node (outpost/DecorNodes1). M.RES1 = false restores the old kits.
M.RES1 = true
M.RES1_ADD = {
  desert = { n = 2, step = 0.75, items = { { "offroad1.scrub_patch", 8, 0.9, 1.3, false }, { "original.desert_shrub", 3, 1, 1.4, false }, { "offroad1.bare_trunk", 2, 0.85, 1.25 },
    { "offroad1.dead_tree", 1, 0.9, 1.2 }, { "desert.boulder_d", 1.5, 1.0, 1.5 } } },
  dunes = { n = 2, step = 0.75, items = { { "offroad1.scrub_patch", 6, 0.9, 1.3, false }, { "original.desert_shrub", 2, 1, 1.4, false }, { "offroad1.bare_trunk", 1.2, 0.8, 1.15 } } },
  mesa = { n = 1, step = 0.8, items = { { "offroad1.scrub_patch", 3, 0.9, 1.3, false }, { "original.desert_shrub", 1.5, 1, 1.4, false }, { "offroad1.bare_trunk", 1.2, 0.9, 1.3 },
    { "desert.boulder_b", 1, 1.0, 1.5 } } },
  salt = { n = 1, step = 0.9, items = { { "offroad1.scrub_patch", 2.5, 0.8, 1.2, false }, { "offroad1.bare_trunk", 0.8, 0.8, 1.1 }, { "desert.boulder_e", 1, 1.0, 1.4 } } },
  foothill = { n = 2, step = 0.8, items = { { "offroad1.scrub_patch", 3, 0.9, 1.3, false }, { "original.desert_shrub", 1.5, 1, 1.4, false }, { "offroad1.bare_trunk", 1.2, 0.9, 1.3 },
    { "original3.orre_pine", 1.5, 0.9, 1.3 } } },
  volcanic = { n = 1, step = 0.9, items = { { "offroad1.scrub_patch", 1.5, 0.8, 1.1, false }, { "offroad1.bare_trunk", 1.5, 0.9, 1.3 } } },
  grass = { n = 1, step = 0.85, items = { { "mt_battle.bush_a", 2, 1.2, 1.6 }, { "offroad1.scrub_patch", 2, 0.9, 1.2, false }, { "original3.orre_oak", 1.5, 0.9, 1.3 },
    { "original3.orre_pine", 1, 0.9, 1.3 }, { "offroad1.bare_trunk", 0.8, 0.9, 1.2 } } },
  forest = { n = 1, step = 0.9, items = { { "mt_battle.bush_b", 2, 1.2, 1.6 }, { "offroad1.bare_trunk", 1, 1.0, 1.4 }, { "original3.fallen_log", 0.8, 1, 1, false } } },
  snow = { n = 1, step = 0.9, items = { { "offroad1.snow_pine", 1.5, 0.8, 1.3 }, { "offroad1.bare_trunk", 1, 0.8, 1.2 }, { "offroad1.scrub_patch", 1, 0.8, 1.1, false } } },
}
function M.applyRes1()
  if not M.RES1 or M._res1 then return end
  M._res1 = true
  M._res1Orig = {}
  for name, add in pairs(M.RES1_ADD) do
    local K = M.KITS[name]
    if K then
      M._res1Orig[name] = { n = K.n, step = K.step, count = #K.items }
      for _, it in ipairs(add.items) do K.items[#K.items + 1] = it end
      if add.n then K.n = { K.n[1] + add.n, K.n[2] + add.n } end
      if add.step then K.step = math.floor(K.step * add.step) end
    end
  end
end
-- the old kits again (tests / the before-after frame-time runs)
function M.undoRes1()
  if not M._res1 then return end
  for name, o in pairs(M._res1Orig or {}) do
    local K = M.KITS[name]
    if K then K.n, K.step = o.n, o.step; for i = #K.items, o.count + 1, -1 do K.items[i] = nil end end
  end
  M._res1, M._res1Orig, M._relicKits = false, nil, {}
end
M.applyRes1()
-- rare roadside LANDMARKS of the desert (one every `every` u, alternating sides): a wreck, a ruin, a signpost
M.LANDMARKS = {
  every = 2600,
  list = {
    { { "pg7.halftrack", 0, 0, 0, 1.0 }, { "pyrite.barrel_sheet", 40, 26, 30, 1.1 }, { "pyrite.crates_low", -36, 30, 10, 0.9 } }, -- offroad6: was snagem.wreck_hull + outskirt wheel / crate (big pastel-pink cubes on the roads)
    { { "original3.ruin_column", 0, 0, 0, 1 }, { "original3.ruin_column", 52, 18, 40, 1 }, { "desert.rock_blocks", -40, 20, 0, 0.6 } }, -- rpol1: the fallen blocks at a ruin's scale (1.4 = a 90 u boulder field)
    { { "original3.signpost_old", 0, 0, 0, 1 }, { "original3.dry_grass", 10, 8, 0, 1 } },
    { { "original3.bones", 0, 0, 0, 1 }, { "original3.cactus_saguaro", 46, -30, 0, 1 } },
    { { "pyrite.barrel_group", 0, 0, 0, 1.1 }, { "pyrite.crates_low", 30, 14, 20, 0.9 }, { "pyrite.barrel", -22, 12, 0, 1.0 }, { "pyrite.barrel_lying", -8, -20, 30, 1.0 },
      { "desert.boulder_e", 44, -18, 0, 0.9 }, { "original3.dry_grass", -34, -4, 0, 1 } }, -- offroad6: was outskirt rust block / drums (pink cubes); rpol1: the barrels themselves (the 1.2 rock_blocks hid them and crowded the camera), a few small rocks
  },
}

-- road6 (user, 2026-12-16): the forest stretches wear the RELIC FOREST sanctuary's own trees (Agate, the Relic Stone
-- room: POLISH r3's catalog entries `relic_forest.tree_*`, disc models by reference). When the catalog has them, the
-- forest kit's trees are mostly those (sizes normalised from each piece's box to ~M.RELIC_H u tall, mixed scales and
-- turns), the grass kit gets a few; without them the kits stay as they were (orre pines / oaks / Agate spires).
M.RELIC = true
M.RELIC_H = 130
M._relic = nil
function M.relicTrees()
  if M._relic ~= nil then return M._relic or nil end
  M._relic = false
  if not M.RELIC then return nil end
  local ok, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not ok then return nil end
  local okA, all = pcall(C.all)
  if not okA or type(all) ~= "table" then return nil end
  local out = {}
  for _, e in ipairs(all) do
    local ref = e.ref
    if type(ref) == "string" and ref:match("^relic_forest%.tree_") then
      local b = e.def and e.def.box
      local h = (type(b) == "table" and b[5] and b[2]) and (b[5] - b[2]) or 0
      local base = h > 1 and math.max(0.15, math.min(4, (M.RELIC_H / h) ^ 0.5)) or 1 -- (half-way to RELIC_H: the tall pines stay taller)
      out[#out + 1] = { ref, 1, base * 0.75, base * 1.3 }
    end
  end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  if #out > 0 then M._relic = out end
  return M._relic or nil
end
-- the kit with the relic trees in (forest: they take the trees' weight; grass: a few); cached per kit
M._relicKits = {}
function M.withRelic(name, K)
  if name ~= "forest" and name ~= "grass" then return K end
  local rt = M.relicTrees()
  if not rt then return K end
  local c = M._relicKits[name]
  if c then return c end
  local items = {}
  local share = name == "forest" and 8 or 1.5
  for _, it in ipairs(K.items) do
    local id = it[1]
    local tree = id == "original3.orre_pine" or id == "original3.orre_oak" or id:match("^agate%.spire_tree")
    if not (tree and name == "forest") then items[#items + 1] = it
    else items[#items + 1] = { it[1], it[2] * 0.25, it[3], it[4], it[5], it[6] } end -- (a few of the old trees stay: a mixed wood)
  end
  for _, r in ipairs(rt) do items[#items + 1] = { r[1], share / #rt, r[3], r[4] } end
  c = {}
  for k, v in pairs(K) do c[k] = v end
  c.items = items
  M._relicKits[name] = c
  return c
end

-- road6 (the sand-planes bug): a FLAT ground piece (a slab with no collision of its own) over uneven ground floats at
-- one edge - Wes walked under it. It is placed only where the land under its footprint (radius r, road units) stays
-- within M.LEVEL_TOL of its centre.
M.LEVEL_TOL = 1.5
function M.levelUnder(seg, x, z, r)
  if not (seg and seg.height and seg.frame) then return true end
  local fr = seg.frame
  local cx, cz = fr:toWorld(x, z)
  local h0 = seg.height(cx, cz)
  for k = 0, 7 do
    local a = k * math.pi / 4
    local wx, wz = fr:toWorld(x + math.cos(a) * r, z + math.sin(a) * r)
    if math.abs(seg.height(wx, wz) - h0) > M.LEVEL_TOL then return false end
  end
  return true
end

local function pick(items, h)
  local tot = 0
  for _, it in ipairs(items) do tot = tot + it[2] end
  local t = h * tot
  for _, it in ipairs(items) do
    t = t - it[2]
    if t <= 0 then return it end
  end
  return items[#items]
end

-- is a road point free for a prop (off the road, water, lava, flats, stops, events)?
function M.free(seg, def, x, z, pad)
  pad = pad or 40
  if abs(x - seg.roadX(z)) < (seg.roadHalf or 56) + 90 then return false end
  if x < seg.lx0 + 200 or x > seg.lx1 - 200 then return false end
  local W = seg.water
  if W then
    local RR = require("src.colosseum.plus.road.RoadRiver")
    local cls, _, rv, dd = RR.waterAt(W, x, z)
    if cls then return false end
    if rv and rv.pts and dd and dd < rv.hw + rv.bank + pad then return false end
    for _, pl in ipairs(W.pools) do if (x - pl.x) ^ 2 + (z - pl.z) ^ 2 < (pl.r + pl.flat + pad) ^ 2 then return false end end
  end
  if seg.lava and B.lavaAt(seg.lava, x, z) then return false end
  if seg.lava then
    for _, p in ipairs(seg.lava.pools) do if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.r + B.LAVA_RIM + pad) ^ 2 then return false end end
  end
  if seg.flatAt and #(seg.flats or {}) > 0 and seg.flatAt(x, z) > 0.05 then return false end
  if seg.plaza and seg.plaza(x, z) > 0.05 then return false end
  for _, st in ipairs(def.stops or {}) do if (x - st.x) ^ 2 + (z - st.z) ^ 2 < ((st.r or 200) + pad + 60) ^ 2 then return false end end
  for _, fd in ipairs(def._finds or {}) do if (x - fd.x) ^ 2 + (z - fd.z) ^ 2 < (pad + 30) ^ 2 then return false end end
  -- doors (caves, buildings), people, entries and the room's own props keep their space (a cave mouth must stay open)
  for _, l in ipairs({ def._doors, def._npcs, def._props }) do
    for _, e in ipairs(l or {}) do if type(e.x) == "number" and (x - e.x) ^ 2 + (z - e.z) ^ 2 < (pad + 70) ^ 2 then return false end end
  end
  for _, e in ipairs(def._entries or {}) do if (x - e[1]) ^ 2 + (z - e[3]) ^ 2 < (pad + 60) ^ 2 then return false end end
  if M.nearTrack(def, x, z, pad + 70) then return false end -- offroad6: nothing on a road's rail line (R7's segment.track)
  if seg.bores11 then local B11 = package.loaded["src.colosseum.plus.road.RoadBore11"]; if B11 and B11.blocks and B11.blocks(seg, x, z, pad) then return false end end -- build11: no decor in a tunnel / cave / hidden hollow's walls (road/RoadBore11)
  return true
end

-- offroad6: is a road point within r of the segment's TRACK line (segment.track.pts, road units; road/RoadTrack)? Buckets of
-- the line's pieces by z (built once per line; kept off the segment record, which is serialised to the terrain worker)
M._trackB = setmetatable({}, { __mode = "k" })
function M.nearTrack(def, x, z, r)
  local tr = def and def.track
  local P = type(tr) == "table" and tr.pts
  if type(P) ~= "table" or #P < 2 then return false end
  local B = M._trackB[P]
  if not B then
    B = {}
    for i = 1, #P - 1 do
      local a, b = P[i], P[i + 1]
      for k = math.floor((math.min(a[2], b[2]) - 400) / 256), math.floor((math.max(a[2], b[2]) + 400) / 256) do
        local l = B[k]; if not l then l = {}; B[k] = l end; l[#l + 1] = i
      end
    end
    M._trackB[P] = B
  end
  local l = B[math.floor(z / 256)]
  if not l then return false end
  for _, i in ipairs(l) do
    local a, b = P[i], P[i + 1]
    local vx, vz = b[1] - a[1], b[2] - a[2]
    local t = ((x - a[1]) * vx + (z - a[2]) * vz) / math.max(1e-6, vx * vx + vz * vz)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local dx, dz = x - a[1] - vx * t, z - a[2] - vz * t
    if dx * dx + dz * dz < r * r then return true end
  end
  return false
end

-- the facing (deg, road units) of a piece at x beside the road at z: toward the road and the oncoming rider
function M.faceRoad(seg, x, z, jitter)
  local side = x > seg.roadX(z) and 1 or -1
  return (side > 0 and 225 or 135) + (jitter or 0)
end

-- the kit at a road point: the strongest region's biome, else the segment's desert flavour
function M.kitAt(seg, def, x, z, wx, wz)
  local flavour = (def.decor and def.decor.flavour) or "desert"
  if not seg.regions or #seg.regions == 0 then return flavour, 1 end
  local ws, R, w = B.weights(seg.regions, x, z, wx, wz, seg.seed)
  local sum = 0
  for _, e in ipairs(ws) do sum = sum + e[2] end
  if not R then return flavour, 1 end
  -- dithered: a cluster belongs to the region with probability its weight
  local h = hash(floor(x / 7) * 31 + floor(z / 11), (seg.seed or 7) + 501)
  if h < w then return M.KITS[R.kind] and R.kind or flavour, w end
  if sum < 0.95 then return flavour, 1 - sum end
  return M.KITS[R.kind] and R.kind or flavour, w
end

-- all roadside spots of a segment (pure): { { piece, x, z, f, scale, solid, far, dark, vent } }
function M.spots(seg, def, low)
  local out = {}
  if def.sea or def.seabed then return out end
  local d = def.decor or {}
  if d.biome == false then return out end
  local seed = (tonumber(def.seed) or 11) + 701
  local fr = seg.frame
  local dens = tonumber(d.density) or 1
  local z = 1500
  local n = 0
  while z < seg.length - 1500 do
    n = n + 1
    local wx, wz = fr:toWorld(seg.roadX(z), z)
    local kitName = M.kitAt(seg, def, seg.roadX(z), z, wx, wz)
    local K = M.withRelic(kitName, M.KITS[kitName] or M.KITS.desert) -- road6: the Relic Forest's trees in the forests
    for side = -1, 1, 2 do
      local hk = hash(n * 2 + (side + 1) / 2, seed)
      local keep = hk < 0.78 * dens and not (low and hk > 0.39 * dens)
      if keep then
        local off = K.off[1] + hash(n * 7 + side, seed + 3) ^ 1.6 * (K.off[2] - K.off[1])
        local zc = z + (hash(n * 5 + side, seed + 5) - 0.5) * K.step * 0.7
        local xc = seg.roadX(zc) + side * off
        if M.free(seg, def, xc, zc, K.spread) then
          M.stats.clusters = M.stats.clusters + 1
          local cnt = K.n[1] + floor(hash(n * 3 + side, seed + 7) * (K.n[2] - K.n[1] + 1))
          if low then cnt = max(1, floor(cnt / 2)) end
          for k = 1, cnt do
            local a = hash(n * 31 + k * 7 + side, seed + 9) * math.pi * 2
            local r = (k == 1) and 0 or (0.3 + 0.7 * hash(n * 37 + k, seed + 11)) * K.spread
            local x, zz = xc + math.sin(a) * r, zc + math.cos(a) * r
            if M.free(seg, def, x, zz, 12) then
              local it = pick(K.items, hash(n * 41 + k * 13 + side, seed + 13))
              local sc = it[3] + (it[4] - it[3]) * hash(n * 43 + k, seed + 15)
              if it.flat and not M.levelUnder(seg, x, zz, it.flat * sc) then it = nil end -- road6: a flat slab only on level ground
              if it then out[#out + 1] = { it[1], x, zz, M.faceRoad(seg, x, zz, (hash(n * 47 + k, seed + 17) - 0.5) * 40), sc, it[5] ~= false, K.far,
                dark = it.dark or (K.dark and it.dark ~= false and it[1]:sub(1, 9) ~= "original3") or nil, vent = it.vent, kit = kitName, flat = it.flat } end
            end
          end
        end
      end
    end
    z = z + K.step
  end
  -- desert landmarks (wrecks, ruins, signposts, bones) where the desert rules
  local LM = M.LANDMARKS
  local k = 0
  for lz = 2400, seg.length - 2400, LM.every do
    k = k + 1
    local side = (k % 2 == 0) and 1 or -1
    local x = seg.roadX(lz) + side * (260 + hash(k, seed + 31) * 260)
    local wx, wz = fr:toWorld(x, lz)
    local kitName = M.kitAt(seg, def, x, lz, wx, wz)
    if (kitName == "desert" or kitName == "dunes" or kitName == "salt" or kitName == "mesa") and M.free(seg, def, x, lz, 90) and not (low and k % 2 == 1) then
      local set = LM.list[1 + floor(hash(k, seed + 33) * #LM.list) % #LM.list]
      local base = M.faceRoad(seg, x, lz, 0)
      for _, p in ipairs(set) do
        local ox, oz = p[2] * -side, p[3]
        out[#out + 1] = { p[1], x + ox, lz + oz, base + (p[4] or 0), p[5] or 1, true, 3600, landmark = true }
      end
    end
  end
  return out
end

-- ground decals (pure): { kind, x, z, size, rot (rad) } road units. Kinds: crack, tyre, stones, ripple, leaves, ash
M.DECAL_KIT = { desert = { "crack", "stones", "stones", "tyre" }, dunes = { "ripple", "ripple", "stones" }, mesa = { "crack", "stones" },
  salt = { "crack", "crack", "stones" }, forest = { "leaves", "leaves", "stones" }, grass = { "leaves", "stones" },
  foothill = { "stones", "crack", "leaves" }, volcanic = { "ash", "crack", "ash" } }
function M.decals(seg, def, low)
  local out = {}
  if def.sea then return out end
  local seed = (tonumber(def.seed) or 11) + 901
  local fr = seg.frame
  if def.seabed then
    -- the seabed: sand ripples and scattered shells / pebbles over every open shape
    local S = seg.seabed
    local i = 0
    for _, sh in ipairs(S.shapes) do
      local ax, az, bx, bz = sh.a[1], sh.a[2], sh.b[1], sh.b[2]
      local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
      local cnt = floor((len + sh.r * 2) * sh.r / 52000) * (low and 1 or 2)
      for k = 1, cnt do
        i = i + 1
        local t = hash(i, seed)
        local a = hash(i, seed + 1) * math.pi * 2
        local r = sqrt(hash(i, seed + 2)) * sh.r * 0.92
        local x, z = ax + (bx - ax) * t + math.sin(a) * r, az + (bz - az) * t + math.cos(a) * r
        out[#out + 1] = { hash(i, seed + 3) < 0.7 and "ripple" or "stones", x, z, 60 + hash(i, seed + 4) * 90, hash(i, seed + 5) * math.pi }
      end
    end
    M.stats.decals = #out
    return out
  end
  if (def.decor or {}).biome == false then return out end
  local step = low and 220 or 110
  local i = 0
  for z = 1400, seg.length - 1400, step do
    for side = -1, 1, 2 do
      i = i + 1
      local h = hash(i, seed)
      local wx, wz = fr:toWorld(seg.roadX(z), z)
      local kitName = M.kitAt(seg, def, seg.roadX(z), z, wx, wz)
      local list = M.DECAL_KIT[kitName] or M.DECAL_KIT.desert
      local kind = list[1 + floor(hash(i, seed + 1) * #list) % #list]
      -- (user bug 2026-12-16 "yellow planes covering the road": decals were 50-220 u squares centred 76 u from the road -
      -- they lay over it. Now small, and wholly off the road: the near edge stays 14 u past the road's edge)
      local size = (kind == "tyre" and 70 or 36) + hash(i, seed + 5) * 44
      local x, rot
      local edge = (seg.roadHalf or 56) + size * 0.75 + 14
      if kind == "tyre" then
        -- tyre tracks run beside the shoulder, parallel to the road
        x = seg.roadX(z) + side * (edge + h * 60)
        rot = math.atan2(seg.roadX(z + 20) - seg.roadX(z - 20), 40)
      else
        x = seg.roadX(z) + side * (edge + h ^ 1.5 * 900)
        rot = hash(i, seed + 2) * math.pi
      end
      local zz = z + (hash(i, seed + 3) - 0.5) * step
      if math.abs(x - seg.roadX(zz)) < edge then x = seg.roadX(zz) + side * edge end
      if M.free(seg, def, x, zz, 10) and hash(i, seed + 4) < 0.8 then
        out[#out + 1] = { kind, x, zz, size, rot }
      end
    end
  end
  M.stats.decals = #out
  return out
end

-- the seabed's prop spots (pure): kelp forests, coral fields, ruins, barnacle rocks; facing the region's way in
M.SEA_KITS = {
  kelp = { { "original3.kelp_tall", 5, 1.0, 1.4, false }, { "original.seaweed", 4, 1.4, 2.4, false }, { "original3.barnacle_rock", 1, 1, 1.3 } },
  coral = { { "original.coral_rock", 5, 1.0, 1.0 }, { "original3.barnacle_rock", 2, 1, 1.3 }, { "original.seaweed", 2, 1.2, 1.8, false } },
  ruins = { { "original3.ruin_column", 3, 1, 1.3 }, { "desert.rock_blocks", 2, 1.4, 2.0 }, { "phenac.wall_block", 1, 3, 4 }, { "original.seaweed", 2, 1.2, 2.0, false } },
  plain = { { "original3.barnacle_rock", 3, 1, 1.3 }, { "original.seaweed", 3, 1.2, 2.0, false }, { "desert.boulder_d", 1, 1.2, 1.6 }, { "original.coral_rock", 1, 1, 1 } },
}
function M.seabedSpots(seg, def, low)
  local out = {}
  local S = seg.seabed
  if not S then return out end
  local seed = (tonumber(def.seed) or 11) + 1201
  local avoid = {}
  for _, e in ipairs(def._entries or {}) do avoid[#avoid + 1] = { e[1], e[3], 70 } end
  for _, o in ipairs(def._obstacles or {}) do avoid[#avoid + 1] = { o.x, o.z, (o.r or 16) + 40 } end
  for _, fd in ipairs(def._finds or {}) do avoid[#avoid + 1] = { fd.x, fd.z, 40 } end
  for _, np in ipairs(def._npcs or {}) do avoid[#avoid + 1] = { np.x, np.z, 50 } end
  local function clear(x, z)
    for _, a in ipairs(avoid) do if (x - a[1]) ^ 2 + (z - a[2]) ^ 2 < a[3] * a[3] then return false end end
    return not require("src.colosseum.plus.road.RoadSeabed").solid(S, x, z, 14)
  end
  if not require("src.colosseum.plus.under.UnderFx1").OFF then return M.seaGardens(S, seed, low, clear, out) end -- under1
  local i = 0
  for si, sh in ipairs(S.shapes) do
    local kit = sh.kelp and "kelp" or sh.coral and "coral" or sh.ruins and "ruins" or "plain"
    local K = M.SEA_KITS[kit]
    local ax, az, bx, bz = sh.a[1], sh.a[2], sh.b[1], sh.b[2]
    local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local area = (len * 2 + math.pi * sh.r) * sh.r
    local per = kit == "kelp" and 36000 or kit == "coral" and 45000 or kit == "ruins" and 40000 or 140000 -- (pieces per u^2: ~300 on the whole seabed)
    local cnt = floor(area / per * (low and 0.45 or 1))
    -- the region's way in: its first entry (dive landing) or the shape's centre
    local fx, fz = (ax + bx) / 2, (az + bz) / 2
    for _, e in ipairs(def._entries or {}) do
      local okE = require("src.colosseum.plus.road.RoadSeabed").capDist(sh, e[1], e[3]) < 0
      if okE then fx, fz = e[1], e[3]; break end
    end
    for k = 1, cnt do
      i = i + 1
      local t = hash(i, seed)
      local a = hash(i, seed + 1) * math.pi * 2
      local r = sqrt(hash(i, seed + 2)) * sh.r * 0.95
      -- kelp grows in stands: pull every other plant toward a stand centre
      local x, z = ax + (bx - ax) * t + math.sin(a) * r, az + (bz - az) * t + math.cos(a) * r
      if clear(x, z) then
        local it = pick(K, hash(i, seed + 3))
        local sc = it[3] + (it[4] - it[3]) * hash(i, seed + 4)
        local face = math.deg(math.atan2(fx - x, fz - z)) + (hash(i, seed + 5) - 0.5) * 40
        out[#out + 1] = { it[1], x, z, face, sc, false, 1350, seabed = true, kit = kit } -- (Wes swims over / through the seabed's scatter: no piece walls a way off)
      end
    end
  end
  M.stats.seabed = #out
  return out
end

-- under1 (user 2026-12-31: "revamp the underwater areas ... more detailed"): the sea bed grows GARDENS: every garden has a heart (a tall
-- or broad piece) and its company round it, by region (coral, kelp, the deep trench, wrecks, old stones, the plain shelf). Nothing here
-- blocks the way. { piece, how often, scale from, to }.
M.GARDENS = {
  coral = { per = 150000, r = 84, n = 8, heart = { { "reef1.coral_table", 3, 1.5, 2.6 }, { "reef1.coral_brain", 2, 1.3, 2.4 }, { "reef1.coral_stag", 3, 1.4, 2.4 }, { "reef1.tube_sponge", 2, 1.2, 2.0 }, { "reef1.reef_head", 1, 0.9, 1.3 } },
    round = { { "reef1.coral_stag", 3, 0.8, 1.5 }, { "reef1.sea_fan", 3, 0.9, 1.7 }, { "reef1.anemone", 3, 0.7, 1.3 }, { "original.coral_rock", 3, 1.0, 1.7 }, { "reef1.coral_brain", 2, 0.6, 1.1 }, { "reef1.tube_sponge", 2, 0.7, 1.2 }, { "reef1.giant_clam", 1, 0.8, 1.2 }, { "original.seaweed", 2, 0.8, 1.4 }, { "reef1.shell_bed", 2, 0.8, 1.2 } } },
  kelp = { per = 84000, r = 92, n = 8, heart = { { "reef1.kelp_giant", 4, 0.85, 1.15 }, { "reef1.kelp_mid", 1, 1.1, 1.4 } },
    round = { { "reef1.kelp_giant", 3, 0.7, 1.0 }, { "reef1.kelp_mid", 4, 0.8, 1.3 }, { "reef1.kelp_short", 4, 0.8, 1.3 }, { "original.seaweed", 3, 1.0, 1.7 }, { "original3.barnacle_rock", 2, 1.0, 1.7 }, { "reef1.shell_bed", 1, 0.8, 1.2 } } },
  deep = { per = 180000, r = 78, n = 7, heart = { { "reef1.basalt_columns", 3, 1.4, 2.8 }, { "reef1.glow_whips", 2, 1.3, 2.0 }, { "reef1.vent_chimney", 1, 0.8, 1.1 } },
    round = { { "reef1.glow_bulbs", 4, 0.9, 1.7 }, { "reef1.glow_whips", 3, 0.8, 1.4 }, { "reef1.basalt_columns", 2, 0.7, 1.4 }, { "reef1.tube_sponge", 1, 0.7, 1.1 }, { "original3.barnacle_rock", 1, 1.0, 1.5 } } },
  wreck = { per = 190000, r = 80, n = 7, heart = { { "original3.barnacle_rock", 2, 1.8, 2.8 }, { "reef1.kelp_mid", 2, 0.8, 1.2 }, { "reef1.coral_brain", 1, 1.0, 1.6 } },
    round = { { "original.seaweed", 4, 1.0, 1.7 }, { "original3.barnacle_rock", 3, 0.8, 1.6 }, { "under.barrels_pair", 1, 0.6, 0.8 }, { "reef1.crate_sunk", 1, 0.8, 1.1 }, { "reef1.shell_bed", 2, 0.8, 1.3 }, { "reef1.kelp_short", 3, 0.8, 1.2 }, { "reef1.sea_fan", 1, 0.8, 1.2 } } },
  ruins = { per = 125000, r = 78, n = 7, heart = { { "reef1.column_sunk", 4, 1.2, 1.9 }, { "desert.rock_blocks", 1, 1.4, 2.0 }, { "reef1.coral_table", 1, 1.0, 1.6 } },
    round = { { "reef1.column_sunk", 1, 0.8, 1.2 }, { "reef1.amphorae", 2, 0.7, 1.0 }, { "original.seaweed", 4, 1.0, 1.7 }, { "reef1.shell_bed", 2, 0.8, 1.2 }, { "reef1.sea_fan", 2, 0.8, 1.4 }, { "original.coral_rock", 2, 0.9, 1.4 }, { "reef1.kelp_short", 2, 0.7, 1.1 } } },
  plain = { per = 250000, r = 82, n = 7, heart = { { "original3.barnacle_rock", 3, 1.6, 2.8 }, { "reef1.coral_brain", 2, 1.0, 1.8 }, { "reef1.kelp_mid", 2, 0.8, 1.1 }, { "desert.boulder_d", 1, 1.4, 2.2 }, { "reef1.coral_table", 1, 1.1, 1.8 } },
    round = { { "original.seaweed", 5, 1.0, 1.8 }, { "reef1.shell_bed", 3, 0.8, 1.4 }, { "original.coral_rock", 3, 0.9, 1.5 }, { "reef1.anemone", 2, 0.7, 1.2 }, { "reef1.kelp_short", 3, 0.8, 1.2 }, { "original3.barnacle_rock", 2, 0.8, 1.4 }, { "reef1.sea_fan", 1, 0.8, 1.3 } } },
}
function M.seaGardens(S, seed, low, clear, out)
  local i = 0
  for _, sh in ipairs(S.shapes) do
    local kit = sh.region == "trench" and "deep" or sh.region == "wreck" and "wreck" or sh.region == "drift" and "wreck" or sh.kelp and "kelp" or sh.coral and "coral" or sh.ruins and "ruins" or "plain"
    local K = M.GARDENS[kit]
    local ax, az, bx, bz = sh.a[1], sh.a[2], sh.b[1], sh.b[2]
    local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local cnt = math.max(3, floor((len * 2 + math.pi * sh.r) * sh.r / K.per))
    for g = 1, cnt do
      i = i + 1
      -- hearts spread evenly along the shape (its ends included), jittered: no bare stretch, no row
      local t = (g - 0.5) / cnt * (len + sh.r * 1.2) - sh.r * 0.6
      local off = (hash(i, seed) - 0.5) * 2
      local across = (abs(off) ^ 0.7) * (off < 0 and -1 or 1) * sh.r * 0.86
      local dx, dz = len > 0 and (bx - ax) / len or 0, len > 0 and (bz - az) / len or 1
      local hx, hz = ax + dx * t - dz * across, az + dz * t + dx * across
      local n = low and 3 or K.n
      for k = 0, n do
        local a = k * 2.4 + hash(i, seed + 7) * 6.28
        local r = k == 0 and 0 or K.r * (0.30 + 0.70 * sqrt(k / n)) * (0.8 + 0.4 * hash(i * 31 + k, seed + 2))
        local x, z = hx + math.sin(a) * r, hz + math.cos(a) * r
        if clear(x, z) then
          local L = k == 0 and K.heart or K.round
          if low then K.few = K.few or {}; local q = K.few[L]; if not q then q = {}; for e = 1, k == 0 and 2 or 3 do q[e] = L[e] end; K.few[L] = q end; L = q end -- (LOW: every kind of piece is a draw of its own - fewer kinds)
          local it = pick(L, hash(i * 17 + k, seed + 3))
          out[#out + 1] = { it[1], x, z, hash(i * 13 + k, seed + 5) * 360, it[3] + (it[4] - it[3]) * hash(i * 19 + k, seed + 4), false, 1350, seabed = true, kit = kit }
        end
      end
    end
  end
  M.stats.seabed = #out
  return out
end

-- place everything (RoadDecor.build's "-- road3" line): `place` = RoadDecor's placer
function M.place(st, f, content, place)
  local def, seg = st.segDef, st.seg
  local low = false
  pcall(function()
    local GS = package.loaded["src.colosseum.GfxSettings"] or require("src.colosseum.GfxSettings")
    local e = GS and GS.eff and GS.eff()
    low = e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) or false
  end)
  local okP, Platform = pcall(require, "src.core.Platform")
  if okP and Platform and Platform.isMobile and Platform.isMobile() then low = true end
  st.biomeLow = low
  -- the room's own placements to keep clear (doors, finds, npcs, entries; road units)
  local room = st.rec and st.rec.plusRoom or {}
  def._finds, def._entries, def._obstacles, def._npcs = room.finds, room.entries, room.obstacles, room.npcs
  def._doors, def._props = room.doors, room.props
  local spots = seg.seabed and M.seabedSpots(seg, def, low) or M.spots(seg, def, low)
  st.biomeSpots = spots
  st.vents = {}
  local n = 0
  st.decorHeight = seg.height -- (the pure height: placing ~500 pieces must not build every chunk's grid on the main thread)
  for _, sp in ipairs(spots) do
    local scale = sp[5] or 1
    -- every piece is cut / converted ONCE at scale 1 (a disc piece cut per distinct scale cost ~0.2 s each: 500 pieces
    -- hung the road's enter); the actor itself is scaled. Dark rocks: a model of their own (darkened by RoadBiomeFx).
    local a = place(st, f, content, sp[1], sp[2], sp[3], sp[4], sp.dark and 1.0003 or 1, sp[6])
    if a then
      n = n + 1
      a.drawFar = sp[7]
      a.biomeDecor = true
      if sp.dark then a.darkRock = true; if a.m then a.m.darkRock = true end end
      -- the library's ORIGINAL models keep their own size: scale the actor itself
      local m = a.m
      if abs(scale - 1) > 0.01 then
        local s = scale
        a.world = function(self)
          local r = math.rad(self.facing)
          local c, sn = math.cos(r), math.sin(r)
          return { c * s, 0, sn * s, self.x, 0, s, 0, self.y, -sn * s, 0, c * s, self.z, 0, 0, 0, 1 }
        end
      end
      a.decScale = scale -- cpres1: the collider grows with the piece (it was left at scale 1: Wes walked into big rocks); DecorNodes1 reads the scale
      if require("src.colosseum.plus.assets.CollFit").scale(st, a, scale) then -- collfit1: its outline at the size it is drawn
      elseif a.collCircle and abs(scale - 1) > 0.01 then a.collCircle.r = math.max(2, math.min(60, a.collCircle.r * scale)) end
      if sp.vent then st.vents[#st.vents + 1] = { x = a.x, y = a.y + 7 * scale, z = a.z } end
    end
  end
  st.decorHeight = nil
  M.stats.placed = M.stats.placed + n
  st.decals = M.decals(seg, def, low)
  return n
end

return M
