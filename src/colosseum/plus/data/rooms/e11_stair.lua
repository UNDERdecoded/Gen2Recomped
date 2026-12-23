-- COLOSSEUM+ LEGENDS round 18 room "plus:e11_stair": THE RELIC DEPTHS, lower room 1 - THE ROOT STAIR (chapter E11 "The
-- Deepest Light", COLOSSEUM_PLUS.md 3.5 / 9 #19). Down from the GROVE'S HEART (its east bay, after E10): a tall shaft the TIME
-- GROVE's roots hang through. Three LANDINGS step down round its walls (60 / 40 / 20 u) by root-gripped flights; the shaft's
-- floor lies far below every landing (the abyss you look into) and the last flight reaches it. Each flight is closed by a
-- ROOT CURTAIN that draws back only when the GLOW-MOSS on its landing is woken by a LIGHT lead (tier >= 1: "the moss knows
-- light, not hands"). REMNANT DELVER KESS (Shadow ALAKAZAM) waits on the second landing.
-- A NEW layout (hm/HmGround `cave`, legends/LegendShape: levels + ramps) ASSEMBLED BY REFERENCE: the Agate cave's moss, laid
-- stone and rock (M3_cave_1F_1), the sanctuary's paving; Agate's roots and stumps, the Relic Forest's mossy rocks and roots,
-- Mt. Battle's ferns, the lights' barrel lanterns. Props seated on the terrain (legends/LegendGround).
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local LAMP1, LAMP2, LAMP3 = { flag = "e11.lamp1" }, { flag = "e11.lamp2" }, { flag = "e11.lamp3" }
return {
  kind = "room",
  id = "plus:e11_stair",
  base = "M1_houseA_1F",
  title = "THE ROOT STAIR",
  -- 1 = in from the GROVE'S HEART (the top landing, south); 2 = back up from the archive (the shaft's floor, north)
  entries = { { 0, 60, 214, 180 }, { 0, 0, -262, 0 } },
  ground = {
    seatProps = true, -- (legends/LegendGround)
    kind = "cave", x0 = -230, z0 = -300, x1 = 200, z1 = 260,
    wallH = 110,
    camCut = { h = 12 },
    blocks = { { -230, 250, 200, 260 } },
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.01, 0.012, 0.018 },
    light = { amb = { 0.22, 0.24, 0.28 }, inf = { { 0.15, 0.95, 0.25, 0.45, 0.5, 0.55 } } },
    polish = { doorways = { { x = 0, z = -302, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 14 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 } },
      faces = { inset = 1, peaks = 4, tint = { 150, 160, 150 } }, scree = { n = 3, r = 6, h = 4 },
      surfaces = { moss = MOSS, pave = PAVE },
      patches = { { x = 0, z = 170, r = 46, s = "pave", tint = { 190, 190, 180 } }, { x = 0, z = 30, r = 30, s = "moss", tint = { 150, 180, 140 } }, { x = -150, z = 0, r = 30, s = "moss", tint = { 150, 180, 140 } } },
      relief = { seed = 181, noise = { amp = 1.6, scale = 30 }, mounds = { { 40, -120, 40, 30, 5, 0 }, { -60, -230, 30, 24, 4, 0 }, { 110, -60, 26, 22, 6, 0 } },
        flat = { { 0, -262, 24 }, { -150, -110, 20 } }, shade = { k = 0.45 } } },
  },
  fx = { haze = { 0.1, 0.14, 0.12, 0.12 } },
  look = {
    decals = {
      { 36, 208, 37, 28, 146, kind = "blot", c = { 40, 46, 40 }, a = 0.38 },
      { -68, -132, 46, 32, 29, kind = "blot", c = { 40, 46, 40 }, a = 0.29 },
      { 137, -162, 57, 30, 330, kind = "blot", c = { 40, 46, 40 }, a = 0.34 },
      { -162, 4, 51, 44, 82, kind = "blot", c = { 40, 46, 40 }, a = 0.27 },
      { 7, -250, 37, 36, 123, kind = "blot", c = { 40, 46, 40 }, a = 0.30 },
      { -175, 26, 31, 31, 122, kind = "blot", c = { 40, 46, 40 }, a = 0.31 },
      { -43, -219, 33, 37, 213, kind = "blot", c = { 40, 46, 40 }, a = 0.36 },
      { -31, 177, 47, 39, 151, kind = "blot", c = { 40, 46, 40 }, a = 0.30 },
      { 20, -110, 120, 90, 0, kind = "blot", c = { 30, 40, 30 }, a = 0.5 }, { -40, -220, 90, 60, 20, kind = "blot", c = { 36, 44, 34 }, a = 0.45 },
      { 0, 170, 60, 50, 0, kind = "cracks", c = { 60, 60, 54 }, a = 0.35 }, { 0, 30, 40, 36, 30, kind = "cracks", c = { 60, 60, 54 }, a = 0.3 },
    },
    -- the glow-moss on each landing (it wakes for a LIGHT lead), the roots' cold light far below
    pools = {
      { 30, 196, 18, c = { 0.55, 1.0, 0.65 }, a = 0.22, when = LAMP1 }, { 34, 50, 16, c = { 0.55, 1.0, 0.65 }, a = 0.22, when = LAMP2 },
      { -176, 20, 16, c = { 0.55, 1.0, 0.65 }, a = 0.22, when = LAMP3 }, { 30, -110, 60, c = { 0.4, 0.75, 0.6 }, a = 0.12 },
      { -40, -220, 40, c = { 0.5, 0.8, 0.7 }, a = 0.1 },
    },
    mist = { { 30, -110, 110, y = 0, c = { 0.4, 0.55, 0.5 }, a = 0.22, rise = 6, top = 40 }, { -40, -220, 70, y = 0, c = { 0.4, 0.5, 0.5 }, a = 0.16, rise = 4, top = 30 } },
    dust = { rate = 16, x0 = -230, z0 = -300, x1 = 200, z1 = 260, h = 110, c = { 0.75, 1.0, 0.8 }, a = 0.45, wind = 0.3 },
    grade = { 0.86, 0.96, 0.92, 0.08, vignette = 0.4 },
  },
  obstacles = {
    -- THE ROOT CURTAINS at the head of each flight: they draw back when the landing's glow-moss is woken
    { id = "e11_curtain1", kind = "gate", x = 0, y = 60, z = 112, w = 40, d = 6, look = "e11.curtain", when = LAMP1, piece = "agate.root_arch", scale = 0.9 },
    { id = "e11_curtain2", kind = "gate", x = -46, y = 40, z = 6, w = 40, d = 6, f = 90, look = "e11.curtain", when = LAMP2, piece = "agate.root_arch", scale = 0.9 },
    { id = "e11_curtain3", kind = "gate", x = -150, y = 20, z = -42, w = 40, d = 6, look = "e11.curtain", when = LAMP3, piece = "agate.root_arch", scale = 0.9 },
    { id = "e11_stair_sign", kind = "sign", x = -36, y = 60, z = 190, f = 0, look = "e11.stair_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e11_kess", char = 31, x = -26, y = 40, z = 40, f = 90, trainer = "e11.kess", sight = 40, name = "e11.kess_name" },
  },
  triggers = {
    { id = "e11_stair_in", x = 0, y = 60, z = 200, w = 40, d = 12, script = "e11.stair_in" },
    { id = "e11_lamp1", x = 34, y = 60, z = 190, w = 12, d = 10, script = "e11.lamp1", uxHint = { icon = "light", spent = LAMP1 } },
    { id = "e11_lamp2", x = 36, y = 40, z = 44, w = 12, d = 10, script = "e11.lamp2", uxHint = { icon = "light", spent = LAMP2 } },
    { id = "e11_lamp3", x = -176, y = 20, z = 14, w = 12, d = 10, script = "e11.lamp3", uxHint = { icon = "light", spent = LAMP3 } },
    { id = "e11_abyss", x = 0, y = 0, z = -200, w = 50, d = 12, script = "e11.abyss" },
    { id = "e11_stair_aid", x = -110, y = 0, z = -250, w = 12, d = 10, script = "e11.aid", uxHint = "heal" },
  },
  zones = { { id = "e11_stair_wild", x = 20, y = 0, z = -130, w = 120, d = 80, h = 30, table = "dex_post.depths_low_floor", rate = 0.03 } },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = 49, y = 60, z = 167, f = 0, scale = 0.95, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = -49, y = 60, z = 167, f = 315, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = -33, y = 60, z = 124, f = 225, scale = 0.73, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = 41, y = 60, z = 127, f = 15, scale = 0.69, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = -1, y = 43, z = 76, f = 195, scale = 0.63, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- polishD (removed) { id = "pD_heart_arch", piece = "agate.root_arch", x = 0, y = 60, z = 250, f = 0, scale = 0.8, solid = false }, -- polishD: the root arch over the way up into the heart
    -- the top landing: the keepers' old basket and lanterns, the moss lamp's stone
    { id = "st_lamp1", piece = "relic_forest.rock_moss_a", x = 40, y = 60, z = 198, f = 0, scale = 0.6, solid = false },
    { id = "st_lamp2", piece = "relic_forest.rock_moss_b", x = 42, y = 40, z = 52, f = 0, scale = 0.6, solid = false },
    { id = "st_lamp3", piece = "relic_forest.rock_moss_a", x = -184, y = 20, z = 20, f = 0, scale = 0.6, solid = false },
    { id = "st_lantern1", piece = "lights.barrel_lantern", x = -30, y = 60, z = 230, f = 0, solid = false },
    { id = "st_lantern2", piece = "lights.barrel_lantern", x = 30, y = 60, z = 230, f = 0, solid = false },
    { id = "st_stump1", piece = "agate.stump", x = -50, y = 60, z = 150, f = 40, scale = 0.6 },
    { id = "st_basket", piece = "interiors.crate_stack_small", x = -40, y = 60, z = 214, f = 10, scale = 0.52 }, -- polishD
    -- the TIME GROVE's roots hanging through the shaft, and roots down its walls
    { id = "st_hang1", piece = "agate.root_hanging", x = 60, y = 110, z = 120, f = 0, scale = 1.6, solid = false },
    { id = "st_hang2", piece = "agate.root_hanging", x = -80, y = 110, z = 60, f = 60, scale = 1.8, solid = false },
    { id = "st_hang3", piece = "agate.root_hanging", x = 40, y = 100, z = -60, f = 120, scale = 2.0, solid = false },
    { id = "st_hang4", piece = "agate.root_hanging", x = -20, y = 100, z = -150, f = 200, scale = 1.8, solid = false },
    { id = "st_hang5", piece = "agate.root_hanging", x = 110, y = 90, z = -150, f = 300, scale = 1.5, solid = false },
    { id = "st_tall1", piece = "agate.root_tall_a", x = 70, y = 0, z = -40, f = 0, scale = 1.4 },
    { id = "st_tall2", piece = "agate.root_tall_b", x = -100, y = 0, z = -90, f = 90, scale = 1.4 },
    { id = "st_tall3", piece = "agate.root_tall_a", x = 120, y = 0, z = -190, f = 200, scale = 1.3 },
    { id = "st_knot1", piece = "agate.root_knot", x = 60, y = 40, z = 10, f = 0, scale = 0.7, solid = false },
    { id = "st_knot2", piece = "agate.root_knot", x = -170, y = 20, z = -20, f = 90, scale = 0.7, solid = false },
    { id = "st_snake1", piece = "relic_forest.root_snake", x = 30, y = 0, z = -170, f = 0, scale = 1.0, solid = false },
    { id = "st_snake2", piece = "relic_forest.root_snake", x = -60, y = 0, z = -190, f = 140, scale = 0.9, solid = false },
    -- the abyss floor: mossy rocks, a fallen column, ferns, the delvers' rope and crates
    { id = "st_rock1", piece = "relic_forest.rock_moss_a", x = 100, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "st_rock2", piece = "relic_forest.rock_moss_b", x = -30, y = 0, z = -120, f = 60, scale = 1.0 },
    { id = "st_rock3", piece = "relic_forest.rock_moss_a", x = 80, y = 0, z = -230, f = 120, scale = 0.8 },
    { id = "st_col", piece = "original3.ruin_column", x = -100, y = 0, z = -150, f = 0, scale = 1.1 },
    { id = "st_fern1", piece = "mt_battle.fern_cluster_a", x = 20, y = 0, z = -80, f = 0, solid = false },
    { id = "st_fern2", piece = "mt_battle.fern_cluster_b", x = -80, y = 0, z = -250, f = 0, solid = false },
    { id = "st_fern3", piece = "mt_battle.fern_cluster_a", x = 140, y = 0, z = -150, f = 0, solid = false },
    { id = "st_fern4", piece = "mt_battle.fern_cluster_b", x = -150, y = 20, z = 30, f = 0, solid = false },
    { id = "st_fern5", piece = "mt_battle.fern_a", x = -20, y = 40, z = 50, f = 0, solid = false },
    { id = "st_fern6", piece = "mt_battle.fern_b", x = 30, y = 60, z = 150, f = 0, solid = false },
    { id = "st_rope", piece = "original2.rope_coil", x = 40, y = 40, z = 0, f = 0, scale = 0.6, solid = false },
    { id = "st_crates", piece = "interiors.crate_stack_small", x = -10, y = 40, z = 6, f = 30, scale = 0.52 }, -- polishD
    { id = "st_aid", piece = "interiors.crate_stack_small", x = -110, y = 0, z = -262, f = 0, scale = 0.59 }, -- polishD
    { id = "st_lantern3", piece = "lights.barrel_lantern", x = -30, y = 0, z = -270, f = 0, solid = false },
    { id = "st_lantern4", piece = "lights.barrel_lantern", x = 30, y = 0, z = -270, f = 0, solid = false },
    -- legends18 cave dressing (lua18/dress18.lua): ferns, mossy rocks, shards, roots, logs over the floors and landings
    { id = "d18_1", piece = "mt_battle.fern_cluster_a", x = -170, y = 0, z = -184, f = 85, scale = 0.88, solid = false }, -- legends18 cave dressing
    { id = "d18_2", piece = "mt_battle.sprout", x = -172, y = 0, z = -157, f = 75, scale = 0.91, solid = false }, -- legends18 cave dressing
    { id = "d18_3", piece = "mt_battle.fern_a", x = -156, y = 20, z = 18, f = 216, scale = 0.84, solid = false }, -- legends18 cave dressing
    { id = "d18_4", piece = "mt_battle.fern_a", x = -138, y = 0, z = -226, f = 188, scale = 0.85, solid = false }, -- legends18 cave dressing
    { id = "d18_5", piece = "relic_forest.tall_plants", x = -145, y = 0, z = -151, f = 24, scale = 0.74, solid = false }, -- legends18 cave dressing
    { id = "d18_6", piece = "mt_battle.sprout", x = -120, y = 0, z = -203, f = 323, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_7", piece = "mt_battle.fern_a", x = -114, y = 0, z = -139, f = 183, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_8", piece = "mt_battle.fern_a", x = -119, y = 0, z = -112, f = 208, scale = 0.94, solid = false }, -- legends18 cave dressing
    { id = "d18_9", piece = "mt_battle.sprout", x = -119, y = 0, z = -53, f = 207, scale = 0.73, solid = false }, -- legends18 cave dressing
    { id = "d18_10", piece = "relic_forest.tall_plants", x = -119, y = 0, z = 48, f = 218, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_11", piece = "mt_battle.sprout", x = -79, y = 0, z = -217, f = 1, scale = 1.06, solid = false }, -- legends18 cave dressing
    { id = "d18_12", piece = "mt_battle.fern_cluster_a", x = -93, y = 0, z = -182, f = 147, scale = 1.19, solid = false }, -- legends18 cave dressing
    { id = "d18_13", piece = "relic_forest.tall_plants", x = -77, y = 0, z = -152, f = 114, scale = 0.95, solid = false }, -- legends18 cave dressing
    { id = "d18_14", piece = "mt_battle.fern_a", x = -89, y = 0, z = -124, f = 287, scale = 1.05, solid = false }, -- legends18 cave dressing
    { id = "d18_15", piece = "mt_battle.fern_a", x = -63, y = 0, z = -280, f = 328, scale = 0.80, solid = false }, -- legends18 cave dressing
    { id = "d18_16", piece = "mt_battle.leaf_plant", x = -63, y = 0, z = -265, f = 270, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_17", piece = "mt_battle.leaf_plant", x = -52, y = 0, z = -228, f = 209, scale = 0.97, solid = false }, -- legends18 cave dressing
    { id = "d18_18", piece = "mt_battle.fern_a", x = -65, y = 0, z = -147, f = 143, scale = 1.04, solid = false }, -- legends18 cave dressing
    { id = "d18_19", piece = "mt_battle.fern_a", x = -59, y = 0, z = -121, f = 340, scale = 0.89, solid = false }, -- legends18 cave dressing
    { id = "d18_20", piece = "mt_battle.fern_b", x = -63, y = 0, z = -81, f = 276, scale = 0.89, solid = false }, -- legends18 cave dressing
    { id = "d18_21", piece = "mt_battle.fern_a", x = -60, y = 0, z = -31, f = 91, scale = 0.89, solid = false }, -- legends18 cave dressing
    { id = "d18_22", piece = "relic_forest.tall_plants", x = -67, y = 0, z = 32, f = 252, scale = 0.95, solid = false }, -- legends18 cave dressing
    { id = "d18_23", piece = "mt_battle.fern_b", x = -57, y = 0, z = 46, f = 1, scale = 1.00, solid = false }, -- legends18 cave dressing
    { id = "d18_24", piece = "mt_battle.sprout", x = -38, y = 0, z = -255, f = 321, scale = 0.94, solid = false }, -- legends18 cave dressing
    { id = "d18_25", piece = "relic_forest.tall_plants", x = -32, y = 0, z = -202, f = 335, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_26", piece = "mt_battle.fern_b", x = -39, y = 0, z = -190, f = 305, scale = 1.09, solid = false }, -- legends18 cave dressing
    { id = "d18_27", piece = "mt_battle.fern_a", x = -42, y = 0, z = -76, f = 2, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_28", piece = "mt_battle.leaf_plant", x = -33, y = 0, z = -48, f = 240, scale = 0.96, solid = false }, -- legends18 cave dressing
    { id = "d18_29", piece = "mt_battle.fern_b", x = -38, y = 0, z = -9, f = 282, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_30", piece = "mt_battle.leaf_plant", x = -35, y = 0, z = 81, f = 268, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_31", piece = "mt_battle.sprout", x = -9, y = 0, z = -287, f = 342, scale = 0.87, solid = false }, -- legends18 cave dressing
    { id = "d18_32", piece = "mt_battle.fern_cluster_a", x = -1, y = 0, z = -237, f = 229, scale = 0.82, solid = false }, -- legends18 cave dressing
    { id = "d18_33", piece = "mt_battle.fern_cluster_a", x = -11, y = 0, z = -139, f = 300, scale = 0.99, solid = false }, -- legends18 cave dressing
    { id = "d18_34", piece = "mt_battle.fern_b", x = -3, y = 0, z = -105, f = 265, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_35", piece = "mt_battle.fern_a", x = -17, y = 0, z = -57, f = 18, scale = 0.93, solid = false }, -- legends18 cave dressing
    { id = "d18_36", piece = "relic_forest.tall_plants", x = -9, y = 40, z = 21, f = 240, scale = 1.05, solid = false }, -- legends18 cave dressing
    { id = "d18_37", piece = "mt_battle.fern_cluster_a", x = -16, y = 60, z = 138, f = 112, scale = 1.12, solid = false }, -- legends18 cave dressing
    { id = "d18_38", piece = "relic_forest.tall_plants", x = -1, y = 60, z = 148, f = 98, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_39", piece = "mt_battle.fern_a", x = 18, y = 0, z = -278, f = 261, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_40", piece = "mt_battle.fern_b", x = 27, y = 0, z = -242, f = 253, scale = 1.17, solid = false }, -- legends18 cave dressing
    { id = "d18_41", piece = "mt_battle.fern_a", x = 17, y = 0, z = -205, f = 16, scale = 0.72, solid = false }, -- legends18 cave dressing
    { id = "d18_42", piece = "mt_battle.leaf_plant", x = 16, y = 0, z = -160, f = 64, scale = 1.06, solid = false }, -- legends18 cave dressing
    { id = "d18_43", piece = "mt_battle.sprout", x = 14, y = 0, z = -59, f = 54, scale = 0.99, solid = false }, -- legends18 cave dressing
    { id = "d18_44", piece = "relic_forest.tall_plants", x = 16, y = 40, z = -3, f = 282, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_45", piece = "mt_battle.fern_cluster_a", x = 47, y = 0, z = -258, f = 306, scale = 1.17, solid = false }, -- legends18 cave dressing
    { id = "d18_46", piece = "mt_battle.fern_cluster_a", x = 49, y = 0, z = -236, f = 53, scale = 0.73, solid = false }, -- legends18 cave dressing
    { id = "d18_47", piece = "mt_battle.fern_a", x = 47, y = 0, z = -178, f = 80, scale = 1.06, solid = false }, -- legends18 cave dressing
    { id = "d18_48", piece = "mt_battle.leaf_plant", x = 36, y = 0, z = -148, f = 161, scale = 1.15, solid = false }, -- legends18 cave dressing
    { id = "d18_49", piece = "mt_battle.fern_b", x = 52, y = 0, z = -113, f = 322, scale = 0.76, solid = false }, -- legends18 cave dressing
    { id = "d18_50", piece = "mt_battle.fern_cluster_a", x = 35, y = 0, z = -23, f = 292, scale = 0.84, solid = false }, -- legends18 cave dressing
    { id = "d18_51", piece = "mt_battle.fern_b", x = 49, y = 0, z = 81, f = 213, scale = 1.19, solid = false }, -- legends18 cave dressing
    { id = "d18_52", piece = "mt_battle.fern_a", x = 64, y = 0, z = -128, f = 46, scale = 1.17, solid = false }, -- legends18 cave dressing
    { id = "d18_53", piece = "relic_forest.tall_plants", x = 71, y = 0, z = -104, f = 7, scale = 0.81, solid = false }, -- legends18 cave dressing
    { id = "d18_54", piece = "mt_battle.fern_cluster_a", x = 77, y = 0, z = -71, f = 348, scale = 1.09, solid = false }, -- legends18 cave dressing
    { id = "d18_55", piece = "mt_battle.fern_b", x = 75, y = 0, z = -56, f = 256, scale = 0.98, solid = false }, -- legends18 cave dressing
    { id = "d18_56", piece = "mt_battle.fern_cluster_a", x = 68, y = 0, z = 29, f = 146, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_57", piece = "mt_battle.fern_a", x = 94, y = 0, z = -190, f = 216, scale = 0.93, solid = false }, -- legends18 cave dressing
    { id = "d18_58", piece = "mt_battle.leaf_plant", x = 88, y = 0, z = -85, f = 54, scale = 0.90, solid = false }, -- legends18 cave dressing
    { id = "d18_59", piece = "mt_battle.fern_b", x = 98, y = 0, z = -8, f = 279, scale = 0.94, solid = false }, -- legends18 cave dressing
    { id = "d18_60", piece = "mt_battle.fern_a", x = 126, y = 0, z = -211, f = 51, scale = 0.81, solid = false }, -- legends18 cave dressing
    { id = "d18_61", piece = "mt_battle.leaf_plant", x = 114, y = 0, z = -82, f = 237, scale = 0.97, solid = false }, -- legends18 cave dressing
    { id = "d18_62", piece = "mt_battle.fern_a", x = 128, y = 0, z = -47, f = 17, scale = 0.76, solid = false }, -- legends18 cave dressing
    { id = "d18_63", piece = "mt_battle.leaf_plant", x = 113, y = 0, z = -32, f = 221, scale = 0.82, solid = false }, -- legends18 cave dressing
    { id = "d18_64", piece = "mt_battle.fern_cluster_a", x = 146, y = 0, z = -127, f = 31, scale = 1.04, solid = false }, -- legends18 cave dressing
    { id = "d18_65", piece = "mt_battle.fern_b", x = 144, y = 0, z = -87, f = 332, scale = 0.84, solid = false }, -- legends18 cave dressing
    { id = "d18_66", piece = "desert.rock_pair_low", x = -161, y = 0, z = -192, f = 299, scale = 0.62 }, -- legends18 cave dressing
    { id = "d18_67", piece = "desert.stone_b", x = -137, y = 0, z = -165, f = 322, scale = 0.75 }, -- legends18 cave dressing
    { id = "d18_68", piece = "relic_forest.rock_moss_a", x = -16, y = 0, z = -55, f = 45, scale = 0.60 }, -- legends18 cave dressing -- polishD
    { id = "d18_69", piece = "desert.stone_c", x = 33, y = 0, z = -202, f = 8, scale = 0.50 }, -- legends18 cave dressing
    { id = "d18_70", piece = "relic_forest.rock_moss_a", x = 44, y = 0, z = -108, f = 226, scale = 0.74 }, -- legends18 cave dressing
    { id = "d18_71", piece = "relic_forest.rock_moss_b", x = 132, y = 0, z = -105, f = 29, scale = 0.65 }, -- legends18 cave dressing
    { id = "d18_72", piece = "original3.fallen_log", x = 108, y = 0, z = -229, f = 57, scale = 0.51 }, -- legends18 cave dressing
    { id = "d18_73", piece = "relic_forest.root_snake", x = -151, y = 20, z = 5, f = 170, scale = 0.70 }, -- legends18 cave dressing
    { id = "d18_74", piece = "relic_forest.root_snake", x = 89, y = 0, z = 11, f = 132, scale = 0.52 }, -- legends18 cave dressing
    { id = "d18_75", piece = "original3.fallen_log", x = 127, y = 0, z = -18, f = 30, scale = 0.52 }, -- legends18 cave dressing
  },
  doors = {
    { id = "to_heart", x = 0, y = 60, z = 238, r = 12, to = { room = "plus:lq15_heart", entry = 2 } }, -- polishD
    { id = "to_archive", x = 0, y = 0, z = -290, r = 12, to = { room = "plus:e11_archive", entry = 1 } },
  },
}
