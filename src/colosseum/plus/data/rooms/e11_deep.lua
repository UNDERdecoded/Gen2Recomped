-- COLOSSEUM+ LEGENDS round 18 room "plus:e11_deep": THE RELIC DEPTHS, lower room 3 - THE DEEPEST LIGHT (chapter E11, 3.5 /
-- 7.1). The bottom of the Depths: an amphitheatre of rock terraces falling to the LIGHT WELL, a pool that has held the first
-- keepers' light since the Relic Stone was raised. In from the archive on the top terrace (30 u), the long stepped ramp down,
-- two side ledges (15) with their own steps. ARCHIVIST VORN of the remnant has rigged the well with a drain (a generator,
-- pipe banks, cylinders) to bottle the light as a weapon - the boss (Shadow GARDEVOIR). After him the keepers come down and
-- SEAL THE ARCHIVE (the scene): the light sinks into the well, the seal stones close. E11 DONE.
-- A NEW layout (hm/HmGround `cave`, legends/LegendShape: levels + ramps) ASSEMBLED BY REFERENCE: the Agate cave's rock, moss and
-- carved block, the sanctuary's slabs; the Cipher lab's machinery and the Under's pipes for VORN's rig; round 17's standing
-- stones for the seal ring; the Relic Forest's roots and mossy rocks.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local RIG = { flag = "e11.beat_vorn", is = false }
local SEALED = { flag = "e11.sealed" }
return {
  kind = "room",
  id = "plus:e11_deep",
  base = "M1_houseA_1F",
  title = "THE DEEPEST LIGHT",
  -- 1 = in from the archive (the top terrace, south)
  entries = { { 0, 30, 236, 180 } },
  ground = {
    seatProps = true, -- (legends/LegendGround)
    kind = "cave", x0 = -240, z0 = -280, x1 = 240, z1 = 270,
    wallH = 120,
    camCut = { h = 12 },
    blocks = { { -240, 262, 240, 270 } },
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = SLAB },
    clear = { 0.008, 0.01, 0.02 },
    light = { amb = { 0.22, 0.24, 0.32 }, inf = { { 0.0, 0.95, 0.3, 0.5, 0.56, 0.75 } } },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 } },
      faces = { inset = 1, peaks = 5, tint = { 140, 150, 170 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { moss = MOSS, slab = SLAB },
      patches = { { x = 0, z = -100, r = 70, s = "slab", tint = { 200, 204, 220 } }, { x = -150, z = 40, r = 30, s = "moss", tint = { 150, 170, 150 } }, { x = 150, z = 40, r = 30, s = "moss", tint = { 150, 170, 150 } } },
      relief = { seed = 183, noise = { amp = 1.8, scale = 34 }, mounds = { { -180, -180, 40, 30, 6, 0 }, { 190, -190, 40, 30, 6, 0 } },
        flat = { { 0, -100, 80 }, { 0, 20, 40 } }, shore = { { water = "e11_well", band = 10, rise = 0.4, depth = 8, wav = 2, slope = 0.5, edge = 1 } }, shade = { k = 0.45 } } },
  },
  fx = { haze = { 0.12, 0.14, 0.24, 0.12 } },
  look = {
    decals = {
      { -83, 73, 51, 42, 236, kind = "blot", c = { 40, 46, 40 }, a = 0.31 },
      { 21, 80, 35, 33, 121, kind = "blot", c = { 40, 46, 40 }, a = 0.39 },
      { -42, -15, 51, 42, 19, kind = "blot", c = { 40, 46, 40 }, a = 0.33 },
      { 113, 174, 36, 28, 178, kind = "blot", c = { 40, 46, 40 }, a = 0.32 },
      { -78, -27, 44, 24, 169, kind = "blot", c = { 40, 46, 40 }, a = 0.27 },
      { -38, 92, 55, 34, 76, kind = "blot", c = { 40, 46, 40 }, a = 0.36 },
      { -63, -69, 38, 36, 342, kind = "blot", c = { 40, 46, 40 }, a = 0.38 },
      { -14, -162, 57, 25, 298, kind = "blot", c = { 40, 46, 40 }, a = 0.28 },
      { 83, 23, 55, 24, 254, kind = "blot", c = { 40, 46, 40 }, a = 0.37 },
      { 11, 49, 40, 42, 135, kind = "blot", c = { 40, 46, 40 }, a = 0.26 },
      { 68, 203, 57, 29, 124, kind = "blot", c = { 40, 46, 40 }, a = 0.27 },
      { -83, 58, 60, 36, 310, kind = "blot", c = { 40, 46, 40 }, a = 0.38 },
      { 219, 81, 41, 39, 26, kind = "blot", c = { 40, 46, 40 }, a = 0.35 },
      { 41, 33, 45, 24, 26, kind = "blot", c = { 40, 46, 40 }, a = 0.31 },
      { 120, 101, 48, 26, 27, kind = "blot", c = { 40, 46, 40 }, a = 0.38 },
      { -19, 58, 54, 30, 213, kind = "blot", c = { 40, 46, 40 }, a = 0.34 },
      { 0, -100, 140, 110, 0, kind = "cracks", c = { 60, 64, 80 }, a = 0.3 }, { 60, -60, 40, 30, 20, kind = "blot", c = { 30, 30, 40 }, a = 0.5, when = RIG },
    },
    -- THE LIGHT WELL's glow (bright until the seal, then a soft ember), the rig's red lamps
    pools = {
      { 0, -110, 60, c = { 1.0, 0.95, 0.75 }, a = 0.35, when = { flag = "e11.sealed", is = false } }, { 0, -110, 40, c = { 1.0, 0.9, 0.6 }, a = 0.15, when = SEALED },
      { 70, -70, 16, c = { 1.0, 0.3, 0.25 }, a = 0.3, when = RIG }, { -70, -70, 16, c = { 1.0, 0.3, 0.25 }, a = 0.3, when = RIG },
      { 0, 200, 40, c = { 0.7, 0.8, 1.0 }, a = 0.1 }, { -150, 40, 20, c = { 0.6, 1.0, 0.7 }, a = 0.15 }, { 150, 40, 20, c = { 0.6, 1.0, 0.7 }, a = 0.15 },
    },
    mist = { { 0, -110, 90, y = 0, c = { 0.9, 0.9, 1.0 }, a = 0.18, rise = 10, top = 70 }, { 0, 0, 200, y = 0, c = { 0.4, 0.45, 0.6 }, a = 0.12, rise = 4, top = 30 } },
    dust = { rate = 22, x0 = -240, z0 = -280, x1 = 240, z1 = 270, h = 120, c = { 1.0, 0.95, 0.8 }, a = 0.55, wind = 0.25 },
    grade = { 0.9, 0.94, 1.06, 0.07, vignette = 0.42 },
  },
  obstacles = {
    -- THE LIGHT WELL (real water - the glow is its own)
    { id = "e11_well", kind = "water", x = 0, y = 0, z = -120, r = 44 },
  },
  npcs = {
    { id = "e11_vorn", char = 20, x = 0, y = -4, z = -40, f = 0, talk = "e11.vorn", name = "e11.vorn_name", when = RIG }, -- polishD
    { id = "e11_sefa", char = 14, x = -40, y = 0, z = 20, f = 180, talk = "e11.sefa", name = "e11.sefa_name", when = { flag = "e11.beat_vorn" } },
    { id = "e11_keeper1", char = 49, x = 40, y = 0, z = 20, f = 180, talk = "e11.keeper", name = "e11.keeper_name", when = { flag = "e11.beat_vorn" } },
  },
  triggers = {
    { id = "e11_deep_in", x = 0, y = 30, z = 218, w = 60, d = 12, script = "e11.deep_in" },
    { id = "e11_well_look", x = 0, y = 0, z = -66, w = 20, d = 8, script = "e11.well", when = { flag = "e11.beat_vorn" }, uxHint = { icon = "light", spent = SEALED } },
    { id = "e11_deep_aid", x = -50, y = 30, z = 222, w = 12, d = 10, script = "e11.aid", uxHint = "heal" },
  },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = 49, y = 30, z = 213, f = 270, scale = 1.01, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = -60, y = 30, z = 180, f = 315, scale = 1.00, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = 70, y = 30, z = 193, f = 240, scale = 0.93, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = -55, y = 30, z = 157, f = 255, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = 55, y = 30, z = 157, f = 105, scale = 0.61, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "mt_battle.sprout", x = -17, y = 30, z = 142, f = 300, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 30, z = 254, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 30, z = 254, f = 0, solid = false }, -- polishD way-out marker
    -- VORN's DRAIN RIG over the well: a generator, pipe banks, cylinders, a duct into the pool, his crates
    { id = "dp_gen", piece = "cipher_lab.generator", x = 80, y = 0, z = -60, f = 270, scale = 0.6, when = RIG },
    { id = "dp_pipes1", piece = "cipher_lab.machine_pipes", x = -80, y = 0, z = -60, f = 90, scale = 0.6, when = RIG },
    { id = "dp_cyl", piece = "cipher_lab.steel_cylinders", x = 100, y = 0, z = -110, f = 0, scale = 0.6, when = RIG },
    { id = "dp_duct", piece = "under.duct_corrugated", x = 40, y = 0, z = -80, f = 45, scale = 0.6, solid = false, when = RIG },
    { id = "dp_post1", piece = "cipher_lab.pipe_post_a", x = -40, y = 0, z = -70, f = 0, scale = 0.7, when = RIG },
    { id = "dp_post2", piece = "cipher_lab.pipe_post_b", x = 40, y = 0, z = -70, f = 0, scale = 0.7, when = RIG },
    { id = "dp_crates", piece = "cipher_lab.metal_crates", x = -100, y = 0, z = -110, f = 20, scale = 0.6, when = RIG },
    { id = "dp_lamp1", piece = "lights.red_light_bar", x = 70, y = 0, z = -70, f = 0, scale = 0.6, solid = false, when = RIG },
    { id = "dp_lamp2", piece = "lights.red_light_bar", x = -70, y = 0, z = -70, f = 0, scale = 0.6, solid = false, when = RIG },
    -- THE SEAL RING round the well (round 17's standing stones; the keepers set them again)
    { id = "dp_seal1", piece = "legends.standing_stone", x = -70, y = 0, z = -170, f = 30, scale = 0.8 },
    { id = "dp_seal2", piece = "legends.standing_stone", x = 70, y = 0, z = -170, f = 330, scale = 0.8 },
    { id = "dp_seal3", piece = "legends.standing_stone", x = 0, y = 0, z = -190, f = 0, scale = 0.9 },
    { id = "dp_seal4", piece = "legends.standing_stone", x = -90, y = 0, z = -110, f = 80, scale = 0.7 },
    { id = "dp_seal5", piece = "legends.standing_stone", x = 90, y = 0, z = -110, f = 280, scale = 0.7 },
    -- the terraces: lanterns, the keepers' old benches, roots and mossy rocks, ferns
    { id = "dp_lan1", piece = "lights.barrel_lantern", x = -50, y = 30, z = 246, f = 0, solid = false },
    { id = "dp_lan2", piece = "lights.barrel_lantern", x = 50, y = 30, z = 246, f = 0, solid = false },
    { id = "dp_bench1", piece = "original2.stone_bench", x = -170, y = 15, z = 60, f = 90, scale = 0.7 },
    { id = "dp_bench2", piece = "original2.stone_bench", x = 170, y = 15, z = 60, f = 270, scale = 0.7 },
    { id = "dp_col1", piece = "original3.ruin_column", x = -200, y = 0, z = -60, f = 0, scale = 1.3 },
    { id = "dp_col2", piece = "original3.ruin_column", x = 200, y = 0, z = -40, f = 0, scale = 1.3 },
    { id = "dp_tall1", piece = "agate.root_tall_a", x = -210, y = 0, z = 120, f = 0, scale = 1.4 },
    { id = "dp_tall2", piece = "agate.root_tall_b", x = 210, y = 0, z = 130, f = 0, scale = 1.4 },
    { id = "dp_hang1", piece = "agate.root_hanging", x = -60, y = 120, z = 60, f = 0, scale = 2.0, solid = false },
    { id = "dp_hang2", piece = "agate.root_hanging", x = 80, y = 120, z = -20, f = 90, scale = 2.0, solid = false },
    { id = "dp_hang3", piece = "agate.root_hanging", x = -20, y = 120, z = -200, f = 200, scale = 1.8, solid = false },
    { id = "dp_moss1", piece = "relic_forest.rock_moss_a", x = -140, y = 0, z = -160, f = 0, scale = 0.9 },
    { id = "dp_moss2", piece = "relic_forest.rock_moss_b", x = 150, y = 0, z = -160, f = 0, scale = 0.9 },
    { id = "dp_moss3", piece = "relic_forest.rock_moss_a", x = -110, y = 0, z = 0, f = 60, scale = 0.7 },
    { id = "dp_moss4", piece = "relic_forest.rock_moss_b", x = 110, y = 0, z = 10, f = 0, scale = 0.7 },
    { id = "dp_fern1", piece = "mt_battle.fern_cluster_a", x = -160, y = 0, z = -100, f = 0, solid = false },
    { id = "dp_fern2", piece = "mt_battle.fern_cluster_b", x = 160, y = 0, z = -90, f = 0, solid = false },
    { id = "dp_fern3", piece = "mt_battle.fern_a", x = -70, y = 30, z = 210, f = 0, solid = false },
    { id = "dp_fern4", piece = "mt_battle.fern_b", x = 70, y = 30, z = 210, f = 0, solid = false },
    { id = "dp_snake", piece = "relic_forest.root_snake", x = -120, y = 0, z = -220, f = 30, scale = 1.1, solid = false },
    { id = "dp_rub1", piece = "desert.rock_shards", x = 180, y = 0, z = -230, f = 0, scale = 0.7, solid = false },
    { id = "dp_rub2", piece = "desert.rock_shards", x = -190, y = 0, z = -240, f = 0, scale = 0.7, solid = false },
    { id = "dp_aid", piece = "interiors.crate_stack_small", x = -58, y = 30, z = 236, f = 0, scale = 0.59 }, -- polishD
    -- legends18 cave dressing (lua18/dress18.lua): ferns, mossy rocks, shards, roots, logs over the floors and landings
    { id = "d18_1", piece = "mt_battle.fern_b", x = -140, y = 0, z = -104, f = 5, scale = 1.03, solid = false }, -- legends18 cave dressing
    { id = "d18_2", piece = "mt_battle.leaf_plant", x = -113, y = 0, z = -138, f = 6, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_3", piece = "mt_battle.fern_a", x = -128, y = 0, z = -91, f = 253, scale = 0.80, solid = false }, -- legends18 cave dressing
    { id = "d18_4", piece = "relic_forest.tall_plants", x = -117, y = 0, z = -62, f = 327, scale = 0.93, solid = false }, -- legends18 cave dressing
    { id = "d18_5", piece = "mt_battle.fern_a", x = -130, y = 15, z = 47, f = 50, scale = 1.03, solid = false }, -- legends18 cave dressing
    { id = "d18_6", piece = "mt_battle.sprout", x = -122, y = 0, z = 103, f = 218, scale = 0.87, solid = false }, -- legends18 cave dressing
    { id = "d18_7", piece = "mt_battle.fern_cluster_a", x = -113, y = 0, z = 154, f = 250, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_8", piece = "mt_battle.leaf_plant", x = -115, y = 0, z = 175, f = 170, scale = 0.73, solid = false }, -- legends18 cave dressing
    { id = "d18_9", piece = "mt_battle.leaf_plant", x = -103, y = 0, z = -223, f = 47, scale = 0.82, solid = false }, -- legends18 cave dressing
    { id = "d18_10", piece = "mt_battle.sprout", x = -88, y = 0, z = -168, f = 187, scale = 0.91, solid = false }, -- legends18 cave dressing
    { id = "d18_11", piece = "relic_forest.tall_plants", x = -103, y = 0, z = -88, f = 86, scale = 0.88, solid = false }, -- legends18 cave dressing
    { id = "d18_12", piece = "mt_battle.leaf_plant", x = -89, y = 0, z = -29, f = 145, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_13", piece = "mt_battle.leaf_plant", x = -96, y = 0, z = 55, f = 209, scale = 1.08, solid = false }, -- legends18 cave dressing
    { id = "d18_14", piece = "mt_battle.sprout", x = -95, y = 0, z = 71, f = 79, scale = 1.02, solid = false }, -- legends18 cave dressing
    { id = "d18_15", piece = "mt_battle.leaf_plant", x = -99, y = 0, z = 98, f = 159, scale = 0.82, solid = false }, -- legends18 cave dressing
    { id = "d18_16", piece = "mt_battle.fern_cluster_a", x = -97, y = 0, z = 128, f = 351, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_17", piece = "mt_battle.fern_a", x = -100, y = 0, z = 154, f = 236, scale = 1.07, solid = false }, -- legends18 cave dressing
    { id = "d18_18", piece = "mt_battle.leaf_plant", x = -104, y = 0, z = 168, f = 60, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_19", piece = "relic_forest.tall_plants", x = -102, y = 0, z = 204, f = 139, scale = 1.02, solid = false }, -- legends18 cave dressing
    { id = "d18_20", piece = "relic_forest.tall_plants", x = -77, y = 0, z = -236, f = 267, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_21", piece = "mt_battle.fern_a", x = -78, y = 0, z = -215, f = 148, scale = 1.11, solid = false }, -- legends18 cave dressing
    { id = "d18_22", piece = "mt_battle.fern_cluster_a", x = -78, y = 0, z = -104, f = 192, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_23", piece = "mt_battle.fern_b", x = -68, y = 0, z = -6, f = 288, scale = 0.85, solid = false }, -- legends18 cave dressing
    { id = "d18_24", piece = "mt_battle.sprout", x = -65, y = 0, z = 18, f = 140, scale = 0.87, solid = false }, -- legends18 cave dressing
    { id = "d18_25", piece = "mt_battle.fern_cluster_a", x = -63, y = 0, z = 79, f = 103, scale = 1.09, solid = false }, -- legends18 cave dressing
    { id = "d18_26", piece = "mt_battle.fern_cluster_a", x = -72, y = 0, z = 99, f = 246, scale = 1.19, solid = false }, -- legends18 cave dressing
    { id = "d18_27", piece = "mt_battle.fern_a", x = -79, y = 0, z = 170, f = 217, scale = 0.73, solid = false }, -- legends18 cave dressing
    { id = "d18_28", piece = "mt_battle.fern_cluster_a", x = -42, y = 0, z = -156, f = 41, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_29", piece = "mt_battle.sprout", x = -49, y = 0, z = -108, f = 346, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_30", piece = "mt_battle.fern_a", x = -50, y = 0, z = -61, f = 22, scale = 0.74, solid = false }, -- legends18 cave dressing
    { id = "d18_31", piece = "relic_forest.tall_plants", x = -35, y = 0, z = 0, f = 33, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_32", piece = "mt_battle.fern_b", x = -35, y = 30, z = 167, f = 210, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_33", piece = "mt_battle.sprout", x = -23, y = 0, z = -71, f = 97, scale = 0.81, solid = false }, -- legends18 cave dressing -- polishD
    { id = "d18_34", piece = "relic_forest.tall_plants", x = 14, y = 0, z = -264, f = 31, scale = 0.79, solid = false }, -- legends18 cave dressing
    { id = "d18_35", piece = "mt_battle.leaf_plant", x = 5, y = 0, z = -167, f = 249, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_36", piece = "mt_battle.fern_a", x = 4, y = 0, z = -66, f = 273, scale = 0.88, solid = false }, -- legends18 cave dressing -- polishD
    { id = "d18_37", piece = "mt_battle.sprout", x = 1, y = 0, z = -10, f = 190, scale = 1.14, solid = false }, -- legends18 cave dressing
    { id = "d18_38", piece = "mt_battle.sprout", x = 0, y = 0, z = 26, f = 185, scale = 1.20, solid = false }, -- legends18 cave dressing
    { id = "d18_39", piece = "mt_battle.leaf_plant", x = 16, y = 0, z = 54, f = 113, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_40", piece = "mt_battle.leaf_plant", x = 27, y = 0, z = -260, f = 173, scale = 1.20, solid = false }, -- legends18 cave dressing
    { id = "d18_41", piece = "mt_battle.fern_b", x = 30, y = 0, z = -243, f = 293, scale = 1.07, solid = false }, -- legends18 cave dressing
    { id = "d18_42", piece = "mt_battle.fern_a", x = 42, y = 0, z = -180, f = 311, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_43", piece = "relic_forest.tall_plants", x = 51, y = 0, z = -138, f = 213, scale = 0.80, solid = false }, -- legends18 cave dressing -- polishD
    { id = "d18_44", piece = "mt_battle.sprout", x = 38, y = 0, z = -82, f = 291, scale = 1.12, solid = false }, -- legends18 cave dressing -- polishD
    { id = "d18_45", piece = "mt_battle.fern_a", x = 28, y = 0, z = -37, f = 314, scale = 1.12, solid = false }, -- legends18 cave dressing
    { id = "d18_46", piece = "mt_battle.leaf_plant", x = 36, y = 0, z = 37, f = 10, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_47", piece = "relic_forest.tall_plants", x = 30, y = 30, z = 144, f = 249, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_48", piece = "mt_battle.fern_a", x = 25, y = 30, z = 181, f = 295, scale = 0.80, solid = false }, -- legends18 cave dressing
    { id = "d18_49", piece = "mt_battle.fern_cluster_a", x = 27, y = 30, z = 203, f = 143, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_50", piece = "mt_battle.fern_a", x = 29, y = 30, z = 223, f = 208, scale = 0.98, solid = false }, -- legends18 cave dressing
    { id = "d18_51", piece = "mt_battle.fern_cluster_a", x = 65, y = 0, z = -237, f = 250, scale = 0.97, solid = false }, -- legends18 cave dressing
    { id = "d18_52", piece = "relic_forest.tall_plants", x = 56, y = 0, z = -222, f = 42, scale = 0.84, solid = false }, -- legends18 cave dressing
    { id = "d18_53", piece = "mt_battle.sprout", x = 67, y = 0, z = -133, f = 39, scale = 1.19, solid = false }, -- legends18 cave dressing
    { id = "d18_54", piece = "mt_battle.fern_b", x = 56, y = 0, z = -25, f = 86, scale = 0.98, solid = false }, -- legends18 cave dressing
    { id = "d18_55", piece = "mt_battle.leaf_plant", x = 62, y = 0, z = 100, f = 170, scale = 0.88, solid = false }, -- legends18 cave dressing
    { id = "d18_56", piece = "mt_battle.fern_b", x = 61, y = 0, z = 131, f = 318, scale = 1.11, solid = false }, -- legends18 cave dressing
    { id = "d18_57", piece = "relic_forest.tall_plants", x = 80, y = 0, z = -222, f = 161, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_58", piece = "mt_battle.fern_a", x = 86, y = 0, z = -191, f = 114, scale = 1.20, solid = false }, -- legends18 cave dressing
    { id = "d18_59", piece = "mt_battle.fern_b", x = 77, y = 0, z = -154, f = 116, scale = 1.19, solid = false }, -- legends18 cave dressing
    { id = "d18_60", piece = "mt_battle.leaf_plant", x = 90, y = 0, z = -8, f = 157, scale = 0.76, solid = false }, -- legends18 cave dressing
    { id = "d18_61", piece = "mt_battle.leaf_plant", x = 83, y = 0, z = 40, f = 178, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_62", piece = "mt_battle.fern_cluster_a", x = 85, y = 0, z = 69, f = 269, scale = 0.86, solid = false }, -- legends18 cave dressing
    { id = "d18_63", piece = "mt_battle.leaf_plant", x = 78, y = 0, z = 92, f = 304, scale = 0.91, solid = false }, -- legends18 cave dressing
    { id = "d18_64", piece = "mt_battle.fern_a", x = 93, y = 0, z = 129, f = 39, scale = 0.79, solid = false }, -- legends18 cave dressing
    { id = "d18_65", piece = "mt_battle.leaf_plant", x = 94, y = 0, z = 204, f = 22, scale = 0.96, solid = false }, -- legends18 cave dressing
    { id = "d18_66", piece = "mt_battle.fern_b", x = 91, y = 0, z = 223, f = 114, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_67", piece = "mt_battle.fern_b", x = 110, y = 0, z = -189, f = 249, scale = 1.18, solid = false }, -- legends18 cave dressing
    { id = "d18_68", piece = "mt_battle.fern_b", x = 108, y = 0, z = -127, f = 8, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_69", piece = "relic_forest.tall_plants", x = 111, y = 0, z = -81, f = 300, scale = 1.02, solid = false }, -- legends18 cave dressing
    { id = "d18_70", piece = "relic_forest.tall_plants", x = 105, y = 0, z = -62, f = 355, scale = 0.79, solid = false }, -- legends18 cave dressing
    { id = "d18_71", piece = "mt_battle.fern_b", x = 109, y = 0, z = -39, f = 300, scale = 1.03, solid = false }, -- legends18 cave dressing
    { id = "d18_72", piece = "mt_battle.leaf_plant", x = 117, y = 0, z = 203, f = 312, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_73", piece = "relic_forest.tall_plants", x = 107, y = 0, z = 228, f = 258, scale = 0.79, solid = false }, -- legends18 cave dressing
    { id = "d18_74", piece = "relic_forest.tall_plants", x = 133, y = 0, z = -83, f = 349, scale = 1.16, solid = false }, -- legends18 cave dressing
    { id = "d18_75", piece = "mt_battle.fern_cluster_a", x = 136, y = 0, z = -60, f = 351, scale = 0.82, solid = false }, -- legends18 cave dressing
    { id = "d18_76", piece = "mt_battle.fern_a", x = 142, y = 0, z = 94, f = 215, scale = 0.94, solid = false }, -- legends18 cave dressing
    { id = "d18_77", piece = "mt_battle.fern_b", x = 171, y = 0, z = -132, f = 347, scale = 0.76, solid = false }, -- legends18 cave dressing
    { id = "d18_78", piece = "mt_battle.leaf_plant", x = 210, y = 0, z = 103, f = 251, scale = 0.81, solid = false }, -- legends18 cave dressing
    { id = "d18_79", piece = "desert.rock_pair_low", x = -79, y = 0, z = -23, f = 33, scale = 0.60 }, -- legends18 cave dressing
    { id = "d18_80", piece = "relic_forest.rock_moss_b", x = -112, y = 0, z = 136, f = 157, scale = 0.60 }, -- legends18 cave dressing
    { id = "d18_81", piece = "relic_forest.rock_moss_a", x = -37, y = 0, z = -254, f = 77, scale = 0.57 }, -- legends18 cave dressing
    { id = "d18_82", piece = "relic_forest.rock_moss_b", x = -30, y = 0, z = -31, f = 345, scale = 0.87 }, -- legends18 cave dressing
    { id = "d18_83", piece = "relic_forest.rock_moss_a", x = -24, y = 30, z = 161, f = 310, scale = 0.58 }, -- legends18 cave dressing -- polishD
    { id = "d18_84", piece = "relic_forest.rock_moss_a", x = 71, y = 0, z = -193, f = 134, scale = 0.53 }, -- legends18 cave dressing -- polishD
    { id = "d18_85", piece = "relic_forest.rock_moss_a", x = 82, y = 0, z = 52, f = 75, scale = 0.55 }, -- legends18 cave dressing
    { id = "d18_86", piece = "relic_forest.rock_moss_a", x = 99, y = 0, z = 95, f = 236, scale = 0.41 }, -- legends18 cave dressing -- polishD
    { id = "d18_87", piece = "desert.stone_b", x = 87, y = 0, z = 164, f = 328, scale = 0.85 }, -- legends18 cave dressing
    { id = "d18_88", piece = "agate.stump", x = 204, y = 0, z = 84, f = 208, scale = 0.51 }, -- legends18 cave dressing
  },
  doors = {
    { id = "to_archive", x = 0, y = 30, z = 260, r = 12, to = { room = "plus:e11_archive", entry = 2 } },
  },
}
