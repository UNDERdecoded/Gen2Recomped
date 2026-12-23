-- COLOSSEUM+ LEGENDS round 15 room "plus:lq15_heart": THE GROVE'S HEART - the hollow at the TIME GROVE's centre, ringed by
-- roots as wide as houses (COLOSSEUM_PLUS.md 9 #19, LQ15 "The Grove Hunt"). In from the grove (plus:lq15_grove) through the
-- root wall's archway. An ORGANIC hollow (hm/HmGround `canyon`, legends/LegendShape: a ring of root-bays round the open floor,
-- the old ROOT DAIS raised in the north with its steps, root pillars left standing) ASSEMBLED BY REFERENCE as the grove (the
-- sanctuary's grass / mossy cliff, the Relic Forest's trunks / canopies / roots, Agate's root house / spire trees / roots,
-- Mt. Battle's ferns and flowers). FENN's BRAND round CELEBI on the dais: plus/lava/LavaField's captive (the disc's battle model
-- by reference) and rig (violet field lines; gold once broken).
-- The way: the archway -> the reveal -> FENN before the dais (Shadow CELEBI) -> the snag -> KEEPER LIORA.
local GRASS = { room = "M3_shrine_1F", mat = 1, px = { 770, 2, 252, 252 }, tile = 48 }
local CLIFF = { room = "M3_shrine_1F", mat = 1, px = { 770, 770, 252, 252 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local CAPTIVE = { all = { { flag = "lq15.snagged", is = false }, { flag = "lq15.beat_fenn", is = false } } }
local BROKEN = { any = { { flag = "lq15.beat_fenn" }, { flag = "lq15.snagged" } } }
local BEATEN = { flag = "lq15.beat_fenn" }
return {
  kind = "room",
  outdoors = true,
  id = "plus:lq15_heart",
  base = "M1_houseA_1F",
  title = "GROVE'S HEART",
  entries = { { 0, 0, 182, 180 }, { 136, 0, -206, 300 } },   -- 2 (legends18): back up the root stair (E11)
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    canopyFade = true, -- legends17: canopies / trees between the camera and Wes fade (legends/CanopyFade)
    kind = "canyon", x0 = -200, z0 = -260, x1 = 200, z1 = 220,
    camCut = { h = 12 },
    blocks = { { -200, 204, 200, 220 } },
    dress = { floor = GRASS, wall = CLIFF, trim = CLIFF, plate = SLAB },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 120, 150, 100 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 150, 170, 140 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = EARTH },
      trails = { { pts = { { 0, 210 }, { -10, 120 }, { 10, 40 }, { 0, -60 } }, w = 18, lift = 1.0, tint = { 150, 130, 100 } } },
      relief = { seed = 152, noise = { amp = 2.0, scale = 36 }, trails = 1.0,
        mounds = { { -120, 100, 30, 26, 7, 0 }, { 130, 80, 30, 26, 7, 0 } },
        flat = { { 0, 182, 26 }, { 0, -40, 70 }, { 0, -150, 50 } },
        shade = { k = 0.4 } } },
    clear = { 0.58, 0.76, 0.62 },
    light = { amb = { 0.54, 0.64, 0.54 }, inf = { { 0.2, 0.9, 0.4, 0.85, 1.0, 0.8 } },
      pts = { { 0, 70, -150, 0.6, 0.5, 1.0 }, { 0, 50, 40, 0.8, 1.0, 0.7 } } },
    terrain = { surfaces = { rock = CLIFF, grass = GRASS, earth = EARTH }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.7, 0.9, 0.72, 0.08 } },
  look = {
    decals = {
      -- legends16: the trees' shade on the floor
      { -101, -102, 57, 49, 7, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -78, -92, 55, 34, 252, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -79, -52, 51, 44, 167, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { -62, -18, 60, 40, 288, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { -27, -206, 50, 46, 339, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { -28, -93, 45, 50, 214, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { -29, -54, 56, 42, 187, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -37, -32, 50, 36, 315, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { -29, 22, 53, 43, 36, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { -9, 41, 46, 45, 75, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { 7, 118, 58, 34, 16, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { 37, -102, 40, 46, 285, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { 43, -69, 47, 48, 140, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { 45, -34, 42, 45, 118, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 44, 10, 54, 35, 73, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { 41, 85, 60, 42, 318, kind = "blot", c = { 22, 40, 20 }, a = 0.55 },
      { 33, 117, 40, 45, 206, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { 81, -86, 42, 36, 29, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 81, 18, 41, 48, 344, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { 79, 81, 55, 44, 131, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { 118, 16, 48, 39, 69, kind = "blot", c = { 22, 40, 20 }, a = 0.43 },
      { 107, 52, 45, 46, 214, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -88, -57, 38, 28, 153, kind = "blot", c = { 30, 50, 26 }, a = 0.31 },
      { -86, -4, 32, 21, 90, kind = "blot", c = { 30, 50, 26 }, a = 0.37 },
      { -31, -87, 28, 24, 285, kind = "blot", c = { 30, 50, 26 }, a = 0.39 },
      { -31, -44, 39, 29, 252, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { -29, -2, 37, 27, 84, kind = "blot", c = { 30, 50, 26 }, a = 0.39 },
      { -26, 37, 28, 33, 113, kind = "blot", c = { 30, 50, 26 }, a = 0.37 },
      { 13, 142, 37, 32, 107, kind = "blot", c = { 30, 50, 26 }, a = 0.37 },
      { 43, -99, 32, 28, 272, kind = "blot", c = { 30, 50, 26 }, a = 0.35 },
      { 62, -61, 38, 33, 130, kind = "blot", c = { 30, 50, 26 }, a = 0.30 },
      { 60, -3, 35, 34, 109, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { 58, 83, 32, 30, 93, kind = "blot", c = { 30, 50, 26 }, a = 0.32 },
      { 101, 0, 33, 34, 332, kind = "blot", c = { 30, 50, 26 }, a = 0.35 },
      { 108, 32, 29, 23, 177, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { 0, -150, 90, 90, 0, kind = "cracks", c = { 60, 70, 50 }, a = 0.3 }, { 0, -40, 140, 120, 30, kind = "blot", c = { 50, 70, 40 }, a = 0.25 },
      { -80, 40, 26, 20, 40, kind = "pebbles", c = { 70, 80, 60 }, a = 0.5 }, { 80, -20, 26, 20, 140, kind = "pebbles", c = { 70, 80, 60 }, a = 0.5 },
      { -40, 130, 24, 18, 10, kind = "blot", c = { 60, 50, 36 }, a = 0.4 }, { 60, 120, 22, 16, 80, kind = "blot", c = { 60, 50, 36 }, a = 0.4 },
    },
    pools = { { -130, -116, 13, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { -74, -7, 19, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 3, -194, 19, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -24, -109, 14, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { -27, 36, 18, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -7, 89, 13, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -5, 193, 12, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 23, -192, 21, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 44, -115, 19, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { 34, -79, 12, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { 54, 41, 16, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { 36, 119, 14, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 104, -5, 16, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 106, 41, 17, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 134, 14, 16, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, -- legends16: dappled light through the canopy
      { 0, -150, 50, c = { 0.6, 0.4, 1.0 }, a = 0.22, when = CAPTIVE }, { 0, -150, 50, c = { 0.7, 1.0, 0.5 }, a = 0.22, when = BROKEN },
      { 0, 0, 90, c = { 0.7, 1.0, 0.6 }, a = 0.12 } },
    mist = { { 0, -150, 70, y = 0, c = { 0.5, 0.4, 0.9 }, a = 0.16, rise = 5, top = 80, when = CAPTIVE }, { 0, 40, 140, c = { 0.75, 0.95, 0.75 }, a = 0.1 } },
    dust = { rate = 12, x0 = -200, z0 = -260, x1 = 200, z1 = 220, h = 60, c = { 0.85, 1.0, 0.7 }, a = 0.5, wind = 0.6 },
    grade = { 0.86, 1.0, 0.86, 0.06, vignette = 0.34 },
  },
  legendShow = { species = 251, x = 0, y = 34, z = -164, f = 0, h = 8, bob = 3, when = { flag = "lq15.purified" } },   -- legends16: the PURIFIED CELEBI over its dais (E10)
  lava = {
    ns = "lq15",
    -- THE CAPTIVE: CELEBI in FENN's BRAND over the root dais (plus/lava/LavaField: the disc's battle model by reference)
    captives = { { id = "celebi", species = 251, x = 0, z = -160, y = 34, f = 0, mh = 26, when = CAPTIVE } },
    rigs = { { x = 0, z = -160, r = 30, h = 64, when = CAPTIVE, lit = BROKEN } },
  },
  npcs = {
    { id = "lq15_fenn", char = 81, x = 0, y = 0, z = -96, f = 0, talk = "lq15.talk_fenn", name = "lq15.fenn_name", when = { flag = "lq15.fenn_gone", is = false } },
    { id = "lq15_liora", char = 13, x = 40, y = 0, z = 60, f = 270, talk = "lq15.talk_liora", name = "lq15.liora_name", when = BEATEN },
  },
  triggers = {
    { id = "lq15_heart_in", x = 0, y = 0, z = 166, w = 40, d = 14, script = "lq15.heart_in" },
    { id = "lq15_fenn_stop", x = 0, y = 0, z = -60, w = 70, d = 10, script = "lq15.talk_fenn", when = { flag = "lq15.beat_fenn", is = false } },
    { id = "lq15_brand", x = 0, y = 0, z = -118, w = 30, d = 8, script = "lq15.brand", when = BEATEN },
    { id = "e10_celebi_at", x = 0, y = 0, z = -84, w = 50, d = 10, script = "e10.depart", when = { all = { { flag = "lq15.done" }, { flag = "lq15.purified" } } }, uxHint = { icon = "light", spent = { flag = "e10.went" } } },   -- legends16: E10's departure
    { id = "sq60_old", x = 44, y = 0, z = -124, w = 14, d = 10, script = "sq60.old_ring", when = { flag = "sq60.done" }, uxHint = "clue" },   -- legends17: SQ60's ring, grown
    { id = "lq15_aid2", x = -50, y = 0, z = 150, w = 12, d = 10, script = "lq15.first_aid" },   -- (play r15: by the log it sat under the log's collision)
  },
  props = {
    { id = "pD_stair_arch", piece = "agate.root_arch", x = 160, y = 0, z = -236, f = 330, scale = 0.9, solid = false, when = { flag = "e10.done" } }, -- polishD: the root stair's arch (the way down to E11)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 202, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 202, f = 0, solid = false }, -- polishD way-out marker
    -- the ROOT DAIS (the old keepers' stone ring under the brand), the root house, the great trunks round the hollow
    { id = "lq15_dais", piece = "agate.deck_c", x = 0, y = 10, z = -160, f = 0, scale = 1.1, solid = false },
    -- polishD (removed) { id = "h_roothouse", piece = "agate.root_house", x = -150, y = 0, z = -170, f = 30, scale = 0.8 },
    { id = "h_t1", piece = "relic_forest.trunk_thick", x = -170, y = 0, z = 40, f = 0, scale = 1.4 },
    { id = "h_t2", piece = "relic_forest.trunk_thick", x = 170, y = 0, z = 0, f = 60, scale = 1.4 },
    { id = "h_t3", piece = "relic_forest.trunk_tall", x = 150, y = 0, z = -190, f = 0, scale = 1.4 },
    { id = "h_t4", piece = "relic_forest.tree_tall_b", x = -180, y = 0, z = 170, f = 0, scale = 1.6 },
    { id = "h_t5", piece = "relic_forest.tree_tall_d", x = 180, y = 0, z = 170, f = 0, scale = 1.6 },
    { id = "h_t6", piece = "relic_forest.tree_tall_a", x = 0, y = 0, z = -250, f = 0, scale = 1.8 },
    { id = "h_spire1", piece = "agate.spire_tree_b", x = -110, y = 0, z = -60, f = 0, scale = 1.0 },
    { id = "h_spire2", piece = "agate.spire_tree_d", x = 110, y = 0, z = -90, f = 0, scale = 1.0 },
    { id = "h_roots1", piece = "relic_forest.root_snake", x = -70, y = 0, z = -130, f = 30, scale = 0.8, solid = false },
    { id = "h_roots2", piece = "relic_forest.root_curl", x = 70, y = 0, z = -130, f = 300, scale = 0.8, solid = false },
    { id = "h_knot", piece = "agate.root_knot", x = -120, y = 0, z = 120, f = 0, scale = 0.9, solid = false },
    { id = "h_hang1", piece = "agate.root_hanging", x = -40, y = 90, z = -200, f = 0, solid = false },
    { id = "h_hang2", piece = "agate.root_hanging", x = 50, y = 90, z = -210, f = 0, solid = false },
    { id = "h_rock1", piece = "relic_forest.rock_moss_a", x = 120, y = 0, z = 130, f = 0, scale = 0.9 },
    { id = "h_rock2", piece = "relic_forest.rock_moss_b", x = -130, y = 0, z = -10, f = 0, scale = 0.8 },
    { id = "h_fern1", piece = "mt_battle.fern_cluster_a", x = -80, y = 0, z = 80, f = 0, solid = false },
    { id = "h_fern2", piece = "mt_battle.fern_cluster_b", x = 80, y = 0, z = 60, f = 0, solid = false },
    { id = "h_fern3", piece = "mt_battle.fern_cluster_a", x = -60, y = 0, z = -190, f = 0, solid = false },
    { id = "h_fern4", piece = "mt_battle.fern_cluster_b", x = 60, y = 0, z = -190, f = 0, solid = false },
    { id = "h_flow1", piece = "mt_battle.flower_pink", x = -30, y = 0, z = -110, f = 0, solid = false },
    { id = "h_flow2", piece = "mt_battle.flower_orange", x = 34, y = 0, z = -110, f = 0, solid = false },
    { id = "h_plants1", piece = "relic_forest.tall_plants", x = -100, y = 0, z = 30, f = 0, solid = false },
    { id = "h_plants2", piece = "relic_forest.tall_plants", x = 100, y = 0, z = 30, f = 0, solid = false },
    { id = "h_log", piece = "relic_forest.hollow_log", x = -72, y = 0, z = 168, f = 90, scale = 0.7 },
    -- FENN's kit by the dais: the brand's emitter posts, a crate, lamps
    { id = "h_post1", piece = "cipher_lab.pipe_post_a", x = -40, y = 0, z = -140, f = 0, scale = 0.8 },
    { id = "h_post2", piece = "cipher_lab.pipe_post_b", x = 40, y = 10, z = -140, f = 0, scale = 0.8 }, -- polishD
    { id = "h_crate", piece = "cipher_lab.metal_crates", x = 90, y = 0, z = -40, f = 20, scale = 0.6 },
    { id = "h_lamp", piece = "lights.barrel_lantern", x = -36, y = 0, z = -80, f = 0, solid = false },
    -- legends15 (density): the forest floor clustered along the root walls (lua15/forest15.lua; soft plants walk-through, rocks / stumps / trunks solid)
    { id = "f15_1", piece = "relic_forest.tall_plants", x = -131, y = 0, z = -149, f = 54, scale = 0.87, solid = false }, -- legends15 forest
    { id = "f15_2", piece = "relic_forest.tree_pine_a", x = -130, y = 0, z = -92, f = 138, scale = 0.85 }, -- legends15 forest
    { id = "f15_3", piece = "mt_battle.bush_e", x = -107, y = 0, z = -150, f = 135, scale = 1.11, solid = false }, -- legends15 forest
    { id = "f15_4", piece = "mt_battle.flower_pink", x = -102, y = 0, z = -106, f = 140, scale = 1.01, solid = false }, -- legends15 forest
    { id = "f15_5", piece = "mt_battle.fern_b", x = -106, y = 0, z = 54, f = 122, scale = 0.85, solid = false }, -- legends15 forest
    { id = "f15_6", piece = "mt_battle.bush_d", x = -89, y = 0, z = -39, f = 272, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_7", piece = "mt_battle.leaf_plant", x = -87, y = 0, z = -29, f = 198, scale = 1.01, solid = false }, -- legends15 forest
    { id = "f15_8", piece = "mt_battle.sprout", x = -75, y = 0, z = -109, f = 294, scale = 0.96, solid = false }, -- legends15 forest
    { id = "f15_9", piece = "mt_battle.sprout", x = -82, y = 0, z = 13, f = 119, scale = 1.09, solid = false }, -- legends15 forest
    { id = "f15_10", piece = "mt_battle.fern_cluster_a", x = -69, y = 0, z = 0, f = 99, scale = 0.98, solid = false }, -- legends15 forest
    { id = "f15_11", piece = "mt_battle.sprout", x = -50, y = 0, z = -114, f = 12, scale = 0.85, solid = false }, -- legends15 forest
    { id = "f15_12", piece = "mt_battle.fern_b", x = -47, y = 0, z = 7, f = 286, scale = 1.11, solid = false }, -- legends15 forest
    { id = "f15_13", piece = "relic_forest.tall_plants", x = -45, y = 0, z = 20, f = 317, scale = 1.15, solid = false }, -- legends15 forest
    { id = "f15_14", piece = "mt_battle.bush_b", x = -46, y = 0, z = 35, f = 110, scale = 0.94, solid = false }, -- legends15 forest
    { id = "f15_15", piece = "mt_battle.leaf_plant", x = -36, y = 10, z = -164, f = 316, scale = 1.13, solid = false }, -- legends15 forest -- polishD
    { id = "f15_16", piece = "relic_forest.tall_plants", x = -40, y = 0, z = -122, f = 16, scale = 1.13, solid = false }, -- legends15 forest
    { id = "f15_17", piece = "mt_battle.sprout", x = -37, y = 0, z = 42, f = 232, scale = 0.70, solid = false }, -- legends15 forest
    { id = "f15_18", piece = "agate.spire_tree_b", x = -38, y = 0, z = 54, f = 97, scale = 1.20 }, -- legends15 forest
    { id = "f15_20", piece = "relic_forest.tall_plants", x = -36, y = 0, z = 184, f = 300, scale = 0.74, solid = false }, -- legends15 forest
    { id = "f15_21", piece = "mt_battle.bush_b", x = -20, y = 10, z = -197, f = 186, scale = 0.86, solid = false }, -- legends15 forest -- polishD
    { id = "f15_22", piece = "mt_battle.sprout", x = -25, y = 10, z = -182, f = 144, scale = 1.20, solid = false }, -- legends15 forest -- polishD
    -- polishD (removed) { id = "f15_23", piece = "mt_battle.sprout", x = -26, y = 0, z = -167, f = 171, scale = 1.19, solid = false }, -- legends15 forest
    { id = "f15_24", piece = "mt_battle.bush_b", x = -22, y = 0, z = 73, f = 161, scale = 0.79, solid = false }, -- legends15 forest
    { id = "f15_25", piece = "mt_battle.bush_e", x = -12, y = 0, z = -210, f = 86, scale = 0.90, solid = false }, -- legends15 forest
    { id = "f15_26", piece = "relic_forest.tall_plants", x = -11, y = 0, z = 101, f = 91, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_27", piece = "mt_battle.fern_b", x = -13, y = 0, z = 116, f = 179, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_28", piece = "relic_forest.hollow_log", x = 10, y = 0, z = -203, f = 42, scale = 0.84 }, -- legends15 forest
    -- polishD (removed) { id = "f15_29", piece = "mt_battle.bush_b", x = 25, y = 0, z = -149, f = 132, scale = 1.08, solid = false }, -- legends15 forest
    { id = "f15_30", piece = "mt_battle.fern_b", x = 24, y = 0, z = 137, f = 114, scale = 0.79, solid = false }, -- legends15 forest
    { id = "f15_31", piece = "mt_battle.sprout", x = 36, y = 10, z = -170, f = 194, scale = 0.70, solid = false }, -- legends15 forest -- polishD
    { id = "f15_32", piece = "mt_battle.bush_e", x = 36, y = 0, z = 112, f = 183, scale = 0.90, solid = false }, -- legends15 forest
    { id = "f15_33", piece = "mt_battle.bush_d", x = 50, y = 0, z = -94, f = 344, scale = 0.85, solid = false }, -- legends15 forest
    { id = "f15_34", piece = "relic_forest.trunk_tall", x = 57, y = 0, z = -122, f = 136, scale = 1.06 }, -- legends15 forest
    { id = "f15_35", piece = "mt_battle.bush_d", x = 62, y = 0, z = -94, f = 317, scale = 0.72, solid = false }, -- legends15 forest
    { id = "f15_36", piece = "mt_battle.bush_a", x = 80, y = 0, z = -93, f = 340, scale = 1.06, solid = false }, -- legends15 forest
    { id = "f15_37", piece = "mt_battle.bush_c", x = 72, y = 0, z = -54, f = 121, scale = 0.84, solid = false }, -- legends15 forest
    { id = "f15_38", piece = "mt_battle.flower_pink", x = 71, y = 0, z = 29, f = 42, scale = 0.79, solid = false }, -- legends15 forest
    { id = "f15_39", piece = "mt_battle.flower_orange", x = 74, y = 0, z = 85, f = 51, scale = 0.91, solid = false }, -- legends15 forest
    { id = "f15_40", piece = "agate.spire_tree_b", x = 86, y = 0, z = -64, f = 220, scale = 1.03 }, -- legends15 forest
    { id = "f15_41", piece = "mt_battle.leaf_plant", x = 86, y = 0, z = -23, f = 198, scale = 0.73, solid = false }, -- legends15 forest
    { id = "f15_42", piece = "mt_battle.bush_e", x = 85, y = 0, z = 35, f = 335, scale = 0.81, solid = false }, -- legends15 forest
    { id = "f15_43", piece = "relic_forest.hollow_log", x = 106, y = 0, z = -125, f = 144, scale = 0.86 }, -- legends15 forest
    { id = "f15_44", piece = "mt_battle.fern_cluster_a", x = 100, y = 0, z = -8, f = 67, scale = 0.85, solid = false }, -- legends15 forest
    { id = "f15_45", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = 54, f = 158, scale = 1.16, solid = false }, -- legends15 forest
    { id = "f15_46", piece = "mt_battle.bush_d", x = 104, y = 0, z = 67, f = 251, scale = 1.12, solid = false }, -- legends15 forest
    { id = "f15_47", piece = "mt_battle.bush_a", x = 127, y = 0, z = -3, f = 186, scale = 0.75, solid = false }, -- legends15 forest
    { id = "f15_48", piece = "mt_battle.fern_b", x = 134, y = 0, z = 17, f = 221, scale = 0.93, solid = false }, -- legends15 forest
    { id = "f15_49", piece = "mt_battle.fern_b", x = 137, y = 0, z = 28, f = 99, scale = 0.81, solid = false }, -- legends15 forest
    { id = "f15_50", piece = "mt_battle.bush_e", x = 129, y = 0, z = 41, f = 348, scale = 0.87, solid = false }, -- legends15 forest
    { id = "f15_51", piece = "relic_forest.tall_plants", x = 135, y = 0, z = 56, f = 148, scale = 0.72, solid = false }, -- legends15 forest
    -- legends16 (density, the coordinator's critique: a lawn, not a forest): LEAFY PINES IN THE WALK on a jittered grid off the trail
    -- (collision gaps between them), undergrowth / ferns over the floor, logs / roots / mossy rocks (lua16/forest16.lua)
    { id = "m16_1", piece = "relic_forest.tree_pine_c", x = -101, y = 0, z = -102, f = 343, scale = 1.03 }, -- legends16 forest (walk)
    { id = "m16_4", piece = "relic_forest.tall_plants", x = -91, y = 0, z = -114, f = 59, scale = 1.12, solid = false }, -- legends16 forest (walk)
    { id = "m16_5", piece = "relic_forest.tree_tall_d", x = -78, y = 0, z = -92, f = 319, scale = 0.96 }, -- legends16 forest (walk)
    { id = "m16_7", piece = "mt_battle.fern_a", x = -61, y = 0, z = -97, f = 79, scale = 1.03, solid = false }, -- legends16 forest (walk)
    { id = "m16_8", piece = "mt_battle.bush_a", x = -90, y = 0, z = -80, f = 165, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_9", piece = "mt_battle.fern_a", x = -64, y = 0, z = -94, f = 212, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_10", piece = "relic_forest.tree_tall_a", x = -79, y = 0, z = -52, f = 129, scale = 0.85 }, -- legends16 forest (walk)
    { id = "m16_12", piece = "mt_battle.bush_a", x = -89, y = 0, z = -55, f = 331, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_13", piece = "mt_battle.bush_e", x = -77, y = 0, z = -68, f = 164, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_14", piece = "relic_forest.tree_tall_d", x = -62, y = 0, z = -18, f = 344, scale = 0.80 }, -- legends16 forest (walk)
    { id = "m16_16", piece = "mt_battle.bush_e", x = -67, y = 0, z = -27, f = 266, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_17", piece = "mt_battle.fern_a", x = -63, y = 0, z = -6, f = 194, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_18", piece = "mt_battle.bush_e", x = -47, y = 0, z = -23, f = 330, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_19", piece = "relic_forest.tree_pine_b", x = -27, y = 0, z = -206, f = 113, scale = 1.15 }, -- legends16 forest (walk)
    { id = "m16_24", piece = "mt_battle.bush_a", x = -38, y = 0, z = -97, f = 58, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_27", piece = "mt_battle.bush_e", x = -16, y = 0, z = -48, f = 49, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_28", piece = "relic_forest.tree_tall_b", x = -37, y = 0, z = -32, f = 62, scale = 1.06 }, -- legends16 forest (walk)
    { id = "m16_30", piece = "mt_battle.leaf_plant", x = -49, y = 0, z = -41, f = 280, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_33", piece = "mt_battle.bush_a", x = -17, y = 0, z = 8, f = 269, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_36", piece = "mt_battle.bush_a", x = -23, y = 0, z = 47, f = 27, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_39", piece = "relic_forest.tall_plants", x = 18, y = 0, z = 104, f = 174, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_40", piece = "relic_forest.tree_pine_d", x = 37, y = 0, z = -102, f = 332, scale = 1.14 }, -- legends16 forest (walk)
    { id = "m16_43", piece = "mt_battle.bush_a", x = 39, y = 0, z = -113, f = 219, scale = 0.95, solid = false }, -- legends16 forest (walk)
    { id = "m16_44", piece = "relic_forest.tree_pine_b", x = 43, y = 0, z = -69, f = 338, scale = 0.96 }, -- legends16 forest (walk)
    { id = "m16_46", piece = "mt_battle.fern_cluster_a", x = 42, y = 0, z = -81, f = 60, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_47", piece = "relic_forest.tree_pine_b", x = 45, y = 0, z = -34, f = 246, scale = 1.08 }, -- legends16 forest (walk)
    { id = "m16_50", piece = "mt_battle.fern_a", x = 33, y = 0, z = -22, f = 12, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_51", piece = "mt_battle.bush_e", x = 59, y = 0, z = -40, f = 308, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_52", piece = "mt_battle.leaf_plant", x = 47, y = 0, z = -45, f = 352, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_53", piece = "relic_forest.tree_pine_d", x = 44, y = 0, z = 10, f = 120, scale = 0.99 }, -- legends16 forest (walk)
    { id = "m16_55", piece = "mt_battle.fern_a", x = 31, y = 0, z = 17, f = 131, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_56", piece = "mt_battle.fern_a", x = 50, y = 0, z = -5, f = 104, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_57", piece = "mt_battle.fern_cluster_a", x = 32, y = 0, z = 21, f = 196, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_60", piece = "mt_battle.bush_a", x = 27, y = 0, z = 92, f = 107, scale = 0.95, solid = false }, -- legends16 forest (walk)
    { id = "m16_61", piece = "relic_forest.tall_plants", x = 25, y = 0, z = 83, f = 134, scale = 0.86, solid = false }, -- legends16 forest (walk)
    { id = "m16_62", piece = "mt_battle.bush_a", x = 30, y = 0, z = 89, f = 61, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_65", piece = "relic_forest.tree_pine_b", x = 81, y = 0, z = -86, f = 287, scale = 1.14 }, -- legends16 forest (walk)
    { id = "m16_68", piece = "relic_forest.tree_tall_c", x = 81, y = 0, z = 18, f = 36, scale = 1.08 }, -- legends16 forest (walk)
    { id = "m16_70", piece = "mt_battle.bush_a", x = 68, y = 0, z = 24, f = 244, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_71", piece = "mt_battle.fern_cluster_a", x = 91, y = 0, z = 27, f = 105, scale = 1.15, solid = false }, -- legends16 forest (walk)
    { id = "m16_72", piece = "relic_forest.tree_tall_c", x = 79, y = 0, z = 81, f = 196, scale = 0.91 }, -- legends16 forest (walk)
    { id = "m16_74", piece = "mt_battle.bush_a", x = 79, y = 0, z = 68, f = 66, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_75", piece = "mt_battle.fern_cluster_b", x = 69, y = 0, z = 77, f = 113, scale = 0.96, solid = false }, -- legends16 forest (walk)
    { id = "m16_76", piece = "relic_forest.tree_pine_c", x = 118, y = 0, z = 16, f = 177, scale = 0.95 }, -- legends16 forest (walk)
    { id = "m16_78", piece = "mt_battle.bush_e", x = 128, y = 0, z = 20, f = 209, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_79", piece = "mt_battle.fern_a", x = 130, y = 0, z = 17, f = 74, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_80", piece = "mt_battle.fern_cluster_a", x = 111, y = 0, z = 6, f = 248, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_81", piece = "relic_forest.tree_tall_c", x = 107, y = 0, z = 52, f = 265, scale = 0.79 }, -- legends16 forest (walk)
    { id = "m16_83", piece = "mt_battle.fern_a", x = 122, y = 0, z = 55, f = 88, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_84", piece = "relic_forest.tall_plants", x = 96, y = 0, z = 47, f = 98, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_85", piece = "agate.root_knot", x = 93, y = 0, z = -11, f = 216, scale = 0.64, solid = false }, -- legends16 forest (walk)
    { id = "m16_86", piece = "mt_battle.bush_c", x = -122, y = 0, z = -107, f = 334, scale = 0.62, solid = false }, -- legends16 forest (walk)
    { id = "m16_87", piece = "mt_battle.fern_cluster_a", x = -112, y = 0, z = -85, f = 236, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_88", piece = "mt_battle.bush_e", x = -115, y = 0, z = -72, f = 44, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_89", piece = "mt_battle.bush_a", x = -102, y = 0, z = -120, f = 43, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_90", piece = "mt_battle.fern_a", x = -90, y = 0, z = -2, f = 140, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_91", piece = "mt_battle.fern_cluster_a", x = -102, y = 0, z = 58, f = 226, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_92", piece = "mt_battle.fern_cluster_a", x = -72, y = 0, z = 6, f = 333, scale = 0.61, solid = false }, -- legends16 forest (walk)
    { id = "m16_93", piece = "mt_battle.bush_c", x = -67, y = 0, z = 152, f = 302, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_94", piece = "mt_battle.bush_c", x = -46, y = 0, z = -110, f = 124, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_95", piece = "mt_battle.fern_a", x = -60, y = 0, z = -88, f = 157, scale = 0.62, solid = false }, -- legends16 forest (walk)
    { id = "m16_96", piece = "mt_battle.bush_c", x = -59, y = 0, z = -66, f = 274, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_97", piece = "mt_battle.leaf_plant", x = -59, y = 0, z = -41, f = 226, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_98", piece = "mt_battle.fern_cluster_a", x = -38, y = 10, z = -160, f = 67, scale = 1.02, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_99", piece = "mt_battle.fern_a", x = -28, y = 10, z = -131, f = 195, scale = 1.00, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_100", piece = "relic_forest.tall_plants", x = -28, y = 0, z = -118, f = 262, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_101", piece = "mt_battle.bush_c", x = -37, y = 0, z = -72, f = 44, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_102", piece = "mt_battle.fern_cluster_b", x = -29, y = 0, z = 41, f = 207, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_103", piece = "relic_forest.tall_plants", x = -26, y = 0, z = 65, f = 44, scale = 0.97, solid = false }, -- legends16 forest (walk)
    -- polishD (removed) { id = "m16_104", piece = "relic_forest.tall_plants", x = -10, y = 0, z = -182, f = 241, scale = 1.05, solid = false }, -- legends16 forest (walk)
    -- polishD (removed) { id = "m16_105", piece = "mt_battle.bush_e", x = -16, y = 0, z = -141, f = 38, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_106", piece = "mt_battle.bush_e", x = -5, y = 0, z = -84, f = 330, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_107", piece = "mt_battle.bush_e", x = -16, y = 0, z = 2, f = 4, scale = 0.65, solid = false }, -- legends16 forest (walk)
    { id = "m16_108", piece = "mt_battle.fern_cluster_a", x = -9, y = 0, z = 22, f = 114, scale = 1.06, solid = false }, -- legends16 forest (walk)
    -- polishD (removed) { id = "m16_109", piece = "mt_battle.fern_a", x = 20, y = 0, z = -158, f = 354, scale = 0.60, solid = false }, -- legends16 forest (walk)
    { id = "m16_110", piece = "mt_battle.bush_c", x = 16, y = 0, z = -18, f = 225, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_111", piece = "mt_battle.fern_a", x = 17, y = 0, z = 153, f = 250, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_112", piece = "mt_battle.fern_cluster_b", x = 33, y = 10, z = -174, f = 335, scale = 0.99, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_113", piece = "mt_battle.fern_cluster_b", x = 31, y = 0, z = -47, f = 164, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_114", piece = "mt_battle.bush_c", x = 42, y = 0, z = -19, f = 4, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_115", piece = "mt_battle.fern_cluster_a", x = 32, y = 0, z = 15, f = 70, scale = 0.72, solid = false }, -- legends16 forest (walk)
    { id = "m16_116", piece = "mt_battle.fern_cluster_a", x = 56, y = 0, z = -86, f = 185, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_117", piece = "mt_battle.fern_cluster_a", x = 59, y = 0, z = -52, f = 145, scale = 0.64, solid = false }, -- legends16 forest (walk)
    { id = "m16_118", piece = "mt_battle.bush_c", x = 53, y = 0, z = 45, f = 39, scale = 1.03, solid = false }, -- legends16 forest (walk)
    { id = "m16_119", piece = "mt_battle.fern_a", x = 59, y = 0, z = 81, f = 87, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_120", piece = "mt_battle.leaf_plant", x = 109, y = 0, z = 40, f = 116, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_121", piece = "mt_battle.bush_e", x = 121, y = 0, z = 70, f = 209, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_122", piece = "mt_battle.bush_a", x = 139, y = 0, z = 37, f = 163, scale = 0.74, solid = false }, -- legends16 forest (walk)
    -- legends16: more pines where they cannot stand between the play camera (south of Wes) and the walk (lua16/addtrees.lua)
    { id = "t16_1", piece = "relic_forest.tree_tall_a", x = -35, y = 0, z = -169, f = 222, scale = 0.98 }, -- legends16 forest (camera-clear)
    -- polishD (removed) { id = "t16_2", piece = "relic_forest.tree_tall_b", x = 11, y = 0, z = -157, f = 235, scale = 0.83 }, -- legends16 forest (camera-clear)
    -- legends17: the leaf cover back - canopies, boughs, the dropped pines, an edge ring (legends/CanopyFade thins any in the camera's way)
    { id = "m16_2", piece = "relic_forest.canopy_a", x = -110, y = 110, z = -94, f = 124, scale = 1.19, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_3", piece = "relic_forest.bough_a", x = -96, y = 43, z = -101, f = 104, scale = 0.93, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_6", piece = "relic_forest.canopy_a", x = -70, y = 80, z = -94, f = 282, scale = 1.04, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_11", piece = "relic_forest.canopy_a", x = -77, y = 107, z = -56, f = 153, scale = 1.16, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_15", piece = "relic_forest.canopy_b", x = -59, y = 94, z = -23, f = 252, scale = 1.45, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_20", piece = "relic_forest.canopy_b", x = -22, y = 70, z = -214, f = 303, scale = 1.23, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_21", piece = "relic_forest.bough_a", x = -21, y = 36, z = -213, f = 253, scale = 0.93, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_22", piece = "relic_forest.tree_tall_c", x = -28, y = 0, z = -93, f = 93, scale = 0.90 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_23", piece = "relic_forest.canopy_b", x = -21, y = 103, z = -95, f = 262, scale = 1.04, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_25", piece = "relic_forest.tree_tall_c", x = -29, y = 0, z = -54, f = 290, scale = 0.88 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_26", piece = "relic_forest.canopy_a", x = -34, y = 89, z = -53, f = 46, scale = 1.08, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_29", piece = "relic_forest.canopy_a", x = -27, y = 101, z = -34, f = 251, scale = 1.29, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_31", piece = "relic_forest.tree_pine_d", x = -29, y = 0, z = 22, f = 222, scale = 1.08 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_32", piece = "relic_forest.canopy_b", x = -21, y = 71, z = 30, f = 55, scale = 1.47, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_34", piece = "relic_forest.tree_pine_c", x = -9, y = 0, z = 41, f = 135, scale = 1.10 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_35", piece = "relic_forest.canopy_a", x = -9, y = 92, z = 51, f = 317, scale = 1.22, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_37", piece = "relic_forest.tree_pine_c", x = 7, y = 0, z = 118, f = 301, scale = 0.82 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_38", piece = "relic_forest.canopy_a", x = 8, y = 110, z = 123, f = 316, scale = 1.31, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_41", piece = "relic_forest.canopy_a", x = 39, y = 105, z = -96, f = 180, scale = 1.18, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_42", piece = "relic_forest.bough_a", x = 33, y = 36, z = -100, f = 236, scale = 1.04, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_45", piece = "relic_forest.canopy_b", x = 39, y = 83, z = -75, f = 282, scale = 1.30, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_48", piece = "relic_forest.canopy_a", x = 50, y = 106, z = -26, f = 261, scale = 1.18, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_49", piece = "relic_forest.bough_a", x = 51, y = 46, z = -30, f = 220, scale = 0.98, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_54", piece = "relic_forest.canopy_a", x = 35, y = 91, z = 9, f = 75, scale = 1.17, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_58", piece = "relic_forest.tree_pine_a", x = 41, y = 0, z = 85, f = 245, scale = 0.99 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_59", piece = "relic_forest.canopy_b", x = 35, y = 76, z = 89, f = 211, scale = 1.12, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_63", piece = "relic_forest.tree_tall_b", x = 33, y = 0, z = 117, f = 303, scale = 1.08 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_64", piece = "relic_forest.canopy_a", x = 31, y = 75, z = 119, f = 33, scale = 1.42, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_66", piece = "relic_forest.canopy_a", x = 83, y = 90, z = -93, f = 43, scale = 1.22, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_67", piece = "relic_forest.bough_a", x = 89, y = 48, z = -93, f = 310, scale = 1.07, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_69", piece = "relic_forest.bough_a", x = 87, y = 37, z = 13, f = 60, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_73", piece = "relic_forest.canopy_a", x = 70, y = 76, z = 86, f = 16, scale = 1.41, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_77", piece = "relic_forest.canopy_a", x = 111, y = 110, z = 23, f = 169, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_82", piece = "relic_forest.canopy_a", x = 108, y = 97, z = 59, f = 175, scale = 1.30, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "c17_1", piece = "relic_forest.canopy_b", x = -126, y = 64, z = -85, f = 339, scale = 1.66, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_2", piece = "relic_forest.bough_a", x = -118, y = 41, z = -86, f = 328, scale = 1.07, solid = false }, -- legends17 edge bough
    { id = "c17_3", piece = "relic_forest.canopy_b", x = -89, y = 69, z = -93, f = 277, scale = 1.73, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_4", piece = "relic_forest.bough_a", x = -81, y = 43, z = -89, f = 136, scale = 0.97, solid = false }, -- legends17 edge bough
    { id = "c17_5", piece = "relic_forest.canopy_b", x = -91, y = 74, z = -54, f = 81, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_6", piece = "relic_forest.canopy_b", x = -91, y = 71, z = 2, f = 42, scale = 1.32, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_7", piece = "relic_forest.canopy_b", x = -33, y = 79, z = -182, f = 32, scale = 1.30, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_8", piece = "relic_forest.bough_a", x = -25, y = 47, z = -178, f = 15, scale = 1.02, solid = false }, -- legends17 edge bough
    { id = "c17_9", piece = "relic_forest.canopy_b", x = -34, y = 70, z = -132, f = 188, scale = 1.64, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_10", piece = "relic_forest.canopy_a", x = -30, y = 86, z = -105, f = 95, scale = 1.76, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_11", piece = "relic_forest.canopy_a", x = -41, y = 66, z = 5, f = 17, scale = 1.63, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_12", piece = "relic_forest.bough_a", x = -35, y = 37, z = 0, f = 20, scale = 1.04, solid = false }, -- legends17 edge bough
    { id = "c17_13", piece = "relic_forest.canopy_b", x = -34, y = 71, z = 32, f = 144, scale = 1.55, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_14", piece = "relic_forest.bough_a", x = -26, y = 41, z = 29, f = 238, scale = 1.12, solid = false }, -- legends17 edge bough
    { id = "c17_15", piece = "relic_forest.canopy_a", x = -53, y = 87, z = 151, f = 307, scale = 1.60, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_16", piece = "relic_forest.canopy_a", x = -46, y = 67, z = 190, f = 71, scale = 1.56, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_17", piece = "relic_forest.canopy_a", x = 20, y = 60, z = -190, f = 283, scale = 1.62, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_18", piece = "relic_forest.canopy_b", x = 23, y = 79, z = -139, f = 330, scale = 1.41, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_19", piece = "relic_forest.canopy_a", x = -11, y = 85, z = 69, f = 65, scale = 1.58, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_20", piece = "relic_forest.canopy_b", x = 24, y = 72, z = 116, f = 90, scale = 1.49, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_21", piece = "relic_forest.canopy_a", x = 29, y = 72, z = 154, f = 192, scale = 1.69, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_22", piece = "relic_forest.canopy_b", x = 29, y = 80, z = 181, f = 313, scale = 1.58, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_23", piece = "relic_forest.bough_a", x = 21, y = 43, z = 182, f = 62, scale = 0.98, solid = false }, -- legends17 edge bough
    { id = "c17_24", piece = "relic_forest.canopy_b", x = 57, y = 76, z = -140, f = 67, scale = 1.49, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_25", piece = "relic_forest.canopy_a", x = 49, y = 82, z = -108, f = 248, scale = 1.45, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_26", piece = "relic_forest.bough_a", x = 44, y = 40, z = -102, f = 133, scale = 1.05, solid = false }, -- legends17 edge bough
    { id = "c17_27", piece = "relic_forest.canopy_a", x = 69, y = 86, z = -41, f = 88, scale = 1.80, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_28", piece = "relic_forest.bough_a", x = 61, y = 43, z = -41, f = 53, scale = 1.12, solid = false }, -- legends17 edge bough
    { id = "c17_29", piece = "relic_forest.canopy_b", x = 58, y = 65, z = 85, f = 130, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_30", piece = "relic_forest.bough_a", x = 51, y = 47, z = 82, f = 358, scale = 1.19, solid = false }, -- legends17 edge bough
    { id = "c17_31", piece = "relic_forest.canopy_a", x = 96, y = 70, z = -83, f = 143, scale = 1.64, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_32", piece = "relic_forest.bough_a", x = 89, y = 43, z = -81, f = 156, scale = 0.94, solid = false }, -- legends17 edge bough
    { id = "c17_33", piece = "relic_forest.canopy_b", x = 99, y = 70, z = -63, f = 290, scale = 1.37, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_34", piece = "relic_forest.bough_a", x = 94, y = 46, z = -57, f = 330, scale = 1.14, solid = false }, -- legends17 edge bough
    { id = "c17_35", piece = "relic_forest.canopy_a", x = 102, y = 83, z = -3, f = 68, scale = 1.55, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_36", piece = "relic_forest.bough_a", x = 95, y = 45, z = -4, f = 6, scale = 1.09, solid = false }, -- legends17 edge bough
    { id = "c17_37", piece = "relic_forest.canopy_b", x = 90, y = 82, z = 44, f = 284, scale = 1.77, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_38", piece = "relic_forest.canopy_b", x = 99, y = 86, z = 82, f = 232, scale = 1.72, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_39", piece = "relic_forest.canopy_b", x = 133, y = 71, z = 22, f = 107, scale = 1.73, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_40", piece = "relic_forest.canopy_a", x = 130, y = 80, z = 71, f = 337, scale = 1.46, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
  },
  doors = {
    { id = "heart_out", x = 0, y = 0, z = 208, r = 12, to = { room = "plus:lq15_grove", entry = 2 } },
    { id = "to_e11", x = 156, y = 0, z = -226, r = 12, to = { room = "plus:e11_stair", entry = 1 }, when = { flag = "e10.done" } },   -- legends18: the root stair down (E11)
  },
  finds = {
    { id = "lq15_find_house", x = -120, y = 0, z = -130, item = 98, n = 1, hidden = true },   -- LEAF STONE by the root house (hidden)
  },
}
