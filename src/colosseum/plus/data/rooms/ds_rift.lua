-- COLOSSEUM+ LEGENDS round 19 room "plus:ds_rift": DRAGONSPINE RIFT (COLOSSEUM_PLUS.md 9 #32, 10.5 `dragonspine`: after E14, Lv
-- 68-74). West of the SCOURED FLATS (legends/LegendKeys roomAdds on plus:e13_flats: the fault's mouth, open after E14): a
-- fault canyon where the desert split and violet crystal grew in the crack. A NEW outdoor layout (hm/HmGround `canyon`,
-- legends/LegendShape: the high terrace in from the flats and its stair down, the rift floor under the DRAGON'S SPINE, the
-- west neck over a fault crack to the crystal grotto, the ROOST on its ledge up a stair the old DRAGON SEAL closes)
-- ASSEMBLED BY REFERENCE: Pyrite's red rock and Mt. Battle's dark cavern rock, the desert's dust; the desert kit's hoodoos /
-- boulders / shards / bones, the library's dry grass and basalt; ROUND 19's ORIGINALS: the fault CRYSTAL SPINES and
-- clusters, the DRAGON'S SPINE (a fossil arch of vertebrae: the landmark), the ROOST.
-- SQ70 THE ROOST (quests/sq70): RANGER SOLVEIG watches the rift's dragons; a poacher has climbed to the ROOST with a Shadow.
--   P1 THE FAULT CRACK (PSYCHIC: a `float_block` gap - a stone lifted over the crack) to the crystal grotto (the ranger's
--      lost tracker, the evidence);
--   P2 THE DRAGON SEAL (DRAGON: `dragon_seal`) on the ROOST's stair - only a DRAGON-type POKeMON's cry opens it.
--   POACHER GRAFF (+ Shadow DRAGONITE) on the ROOST -> the roost's SALAMENCE comes home (the scene) -> SOLVEIG.
-- Wild: `dex_evo.dragonspine_floor` on the rift floor (Shelgon / Metang / Gardevoir / Salamence / Dragonite).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local REDROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SEALED = { flag = "sq70.seal" }
local HOME = { flag = "sq70.home" }
return {
  kind = "room",
  outdoors = true,
  id = "plus:ds_rift",
  base = "M1_houseA_1F",
  title = "DRAGONSPINE RIFT",
  -- 1 = in from the SCOURED FLATS (the high terrace, south)
  entries = { { 0, 20, 270, 180 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -290, z0 = -310, x1 = 290, z1 = 310,
    camCut = { h = 12 },
    blocks = { { -290, 292, 290, 310 } },
    dress = { floor = DUST, wall = REDROCK, trim = REDROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 24, clear = { 0 }, apron = { s = "floor", tint = { 170, 150, 170 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 6, tint = { 160, 130, 150 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { rock = ROCK, dirt = DIRT },
      patches = { { x = 0, z = 20, r = 90, s = "dirt", tint = { 170, 150, 160 } }, { x = -230, z = -170, r = 50, s = "rock", tint = { 150, 130, 170 } } },
      trails = {
        { pts = { { 0, 140 }, { 0, 20 }, { 20, -120 }, { 100, -200 } }, w = 16, lift = 1.0, tint = { 150, 130, 140 } },
        { pts = { { 0, 20 }, { -140, -20 }, { -205, -30 }, { -208, -100 } }, w = 12, lift = 1.0, tint = { 150, 130, 140 } },
      },
      relief = { seed = 193, noise = { amp = 2.8, scale = 40 }, trails = 1.0,
        mounds = { { -180, 120, 50, 40, 9, 0 }, { 190, 110, 50, 40, 10, 0 }, { 120, 0, 40, 30, 7, 0 }, { -100, -170, 40, 30, 6, 0 } },
        flat = { { 0, 20, 60 }, { -230, -170, 40 } }, shade = { k = 0.45 } } },
    clear = { 0.62, 0.5, 0.6 },
    light = { amb = { 0.5, 0.44, 0.56 }, inf = { { 0.35, 0.85, 0.3, 0.95, 0.85, 0.9 } } },
    terrain = { surfaces = { rock = REDROCK, dust = DUST }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.7, 0.6, 0.75, 0.08 } },
  -- played (round 19): the roost's SALAMENCE home on its nest once the scene has run (its disc battle model by reference)
  legendShow = { species = 397, x = 214, y = 30, z = -232, f = 200, h = 10, bob = 2, when = { flag = "sq70.home" } },
  look = {
    decals = {
      { -34, 121, 53, 41, 23, kind = "blot", c = { 70, 56, 80 }, a = 0.25 },
      { 169, -193, 38, 33, 35, kind = "blot", c = { 70, 56, 80 }, a = 0.31 },
      { -35, 6, 38, 27, 270, kind = "blot", c = { 70, 56, 80 }, a = 0.39 },
      { -64, 241, 54, 39, 92, kind = "blot", c = { 70, 56, 80 }, a = 0.37 },
      { -55, 7, 47, 34, 15, kind = "blot", c = { 70, 56, 80 }, a = 0.29 },
      { 22, -121, 49, 35, 81, kind = "blot", c = { 70, 56, 80 }, a = 0.32 },
      { 215, -203, 54, 37, 141, kind = "blot", c = { 70, 56, 80 }, a = 0.28 },
      { -19, -203, 45, 39, 293, kind = "blot", c = { 70, 56, 80 }, a = 0.27 },
      { -210, -128, 58, 41, 85, kind = "blot", c = { 70, 56, 80 }, a = 0.34 },
      { 49, 20, 41, 33, 271, kind = "blot", c = { 70, 56, 80 }, a = 0.26 },
      { 0, 20, 120, 80, 0, kind = "cracks", c = { 80, 60, 90 }, a = 0.35 }, { -206, -66, 40, 30, 0, kind = "cracks", c = { 40, 30, 50 }, a = 0.55 },
      { 196, -214, 50, 40, 0, kind = "blot", c = { 90, 76, 60 }, a = 0.4 },
    },
    -- the crystals' glow
    pools = {
      { -230, -170, 40, c = { 0.75, 0.6, 1.0 }, a = 0.3 }, { -60, 100, 24, c = { 0.75, 0.6, 1.0 }, a = 0.2 }, { 90, 60, 20, c = { 0.75, 0.6, 1.0 }, a = 0.2 },
      { 196, -214, 30, c = { 1.0, 0.7, 0.5 }, a = 0.18, when = HOME },
    },
    mist = { { -206, -66, 40, y = -4, c = { 0.6, 0.5, 0.8 }, a = 0.2, rise = 6, top = 40 }, { 0, 20, 200, y = 0, c = { 0.7, 0.6, 0.75 }, a = 0.08, rise = 3, top = 30 } },
    dust = { rate = 20, x0 = -290, z0 = -310, x1 = 290, z1 = 310, h = 90, c = { 0.9, 0.8, 1.0 }, a = 0.5, wind = 2.6 },
    birds = { { 0, -60, 260, 280, n = 3, speed = 0.3, c = { 50, 40, 60 } } },
    grade = { 0.98, 0.92, 1.04, 0.07, vignette = 0.34 },
  },
  obstacles = {
    -- P1 THE FAULT CRACK on the west neck (PSYCHIC): a stone lifted over it
    { id = "ds_crack", kind = "type", thing = "float_block", x = -206, y = 0, z = -66, f = 0, w = 84, d = 30, flag = "sq70.crack", look = "sq70.crack_look", doneLook = "sq70.crack_done" },
    -- P2 THE DRAGON SEAL across the ROOST's stair (DRAGON)
    { id = "ds_seal", kind = "type", thing = "dragon_seal", x = 100, y = 0, z = -214, f = 90, w = 56, d = 16, flag = "sq70.seal", look = "sq70.seal_look", doneLook = "sq70.seal_done" },
    { id = "ds_sign", kind = "sign", x = -40, y = 20, z = 230, f = 0, look = "sq70.sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "sq70_solveig", char = 19, x = 40, y = 20, z = 220, f = 270, talk = "sq70.talk_solveig", name = "sq70.solveig_name" },
    { id = "sq70_varo", char = 12, x = -80, y = 0, z = 40, f = 90, trainer = "sq70.varo", sight = 40, name = "sq70.varo_name" },
    { id = "sq70_ilse", char = 30, x = 80, y = 0, z = -80, f = 270, trainer = "sq70.ilse", sight = 40, name = "sq70.ilse_name" },
    { id = "sq70_graff", char = 43, x = 200, y = 30, z = -200, f = 270, talk = "sq70.graff", name = "sq70.graff_name", when = { flag = "sq70.beat_graff", is = false } },
  },
  triggers = {
    { id = "sq70_arrive", x = 0, y = 20, z = 254, w = 40, d = 12, script = "sq70.arrive" },
    { id = "sq70_spine", x = 0, y = 0, z = 60, w = 30, d = 10, script = "sq70.spine", uxHint = "clue" },
    { id = "sq70_tracker", x = -236, y = 0, z = -180, w = 12, d = 10, script = "sq70.tracker", uxHint = { icon = "item", spent = { flag = "sq70.tracker" } } },
    { id = "sq70_roost", x = 184, y = 30, z = -226, w = 14, d = 10, script = "sq70.roost", when = { flag = "sq70.beat_graff" }, uxHint = { icon = "hand", spent = HOME } },
    { id = "sq70_aid", x = 60, y = 20, z = 250, w = 12, d = 10, script = "sq70.aid", uxHint = "heal" },
  },
  zones = {
    { id = "ds_floor", x = 0, y = 0, z = 0, w = 110, d = 80, h = 30, table = "dex_evo.dragonspine_floor", rate = 0.035 },
    { id = "ds_south", x = 40, y = 0, z = -150, w = 60, d = 40, h = 30, table = "dex_evo.dragonspine_floor", rate = 0.035 },
  },
  props = {
    -- THE DRAGON'S SPINE arching over the rift floor (the landmark)
    { id = "ds_spine", piece = "legends.dragon_spine", x = 0, y = 0, z = 20, f = 10, scale = 1.4 },
    -- the fault crystals: spines and clusters along the walls and the crack
    { id = "ds_cs1", piece = "legends.crystal_spine", x = -140, y = 0, z = 140, f = 0, scale = 1.2 },
    { id = "ds_cs2", piece = "legends.crystal_spine", x = 150, y = 0, z = 80, f = 60, scale = 1.4 },
    { id = "ds_cs3", piece = "legends.crystal_spine", x = -250, y = 0, z = -200, f = 120, scale = 1.3 },
    { id = "ds_cs4", piece = "legends.crystal_spine", x = -200, y = 0, z = -220, f = 200, scale = 1.0 },
    { id = "ds_cs5", piece = "legends.crystal_spine", x = 240, y = 30, z = -250, f = 300, scale = 1.1 },
    { id = "ds_cs6", piece = "legends.crystal_spine", x = -60, y = 0, z = -170, f = 40, scale = 1.2 },
    { id = "ds_cc1", piece = "legends.crystal_cluster", x = -60, y = 0, z = 100, f = 0, scale = 1.0 },
    { id = "ds_cc2", piece = "legends.crystal_cluster", x = 90, y = 0, z = 60, f = 90, scale = 1.1 },
    { id = "ds_cc3", piece = "legends.crystal_cluster", x = -220, y = 0, z = -140, f = 180, scale = 1.2 },
    { id = "ds_cc4", piece = "legends.crystal_cluster", x = -180, y = 0, z = -20, f = 40, scale = 0.8, solid = false },
    { id = "ds_cc5", piece = "legends.crystal_cluster", x = 140, y = 0, z = -110, f = 270, scale = 0.9 },
    { id = "ds_cc6", piece = "legends.crystal_cluster", x = 70, y = 20, z = 280, f = 0, scale = 0.7 },
    -- THE ROOST on its ledge: the nest, bones, rock slabs
    { id = "ds_nest", piece = "legends.roost_nest", x = 214, y = 30, z = -232, f = 0, scale = 1.2 },
    { id = "ds_bones", piece = "original3.bones", x = 180, y = 30, z = -240, f = 60, scale = 0.8, solid = false },
    { id = "ds_slab", piece = "desert.rock_flat_c", x = 240, y = 30, z = -190, f = 0, scale = 0.8 },
    -- the terrace: SOLVEIG's lookout camp
    { id = "ds_tent", piece = "original.camp_tent", x = 60, y = 20, z = 270, f = 270, scale = 0.8 },
    { id = "ds_scope", piece = "legends.scope_small", x = 30, y = 20, z = 200, f = 0, scale = 1.0 },
    { id = "ds_aid", piece = "original2.produce_crates", x = 70, y = 20, z = 256, f = 0, scale = 0.45 },
    -- the poacher's gear at the seal (rope, crates)
    { id = "ds_rope", piece = "original2.rope_coil", x = 80, y = 0, z = -190, f = 0, scale = 0.7, solid = false, when = { flag = "sq70.beat_graff", is = false } },
    { id = "ds_crates", piece = "cipher_lab.metal_crates", x = 70, y = 0, z = -240, f = 20, scale = 0.5, when = { flag = "sq70.beat_graff", is = false } },
    -- (rocks, hoodoos, shards, dry grass: lua19/dress19.lua)
    -- legends19 dressing (lua19/dress19.lua)
    { id = "d19_1", piece = "original3.dry_grass", x = -279, y = 0, z = -220, f = 64, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_2", piece = "desert.rock_shards", x = -272, y = 0, z = -196, f = 280, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_3", piece = "original.desert_shrub", x = -269, y = 0, z = -146, f = 8, scale = 0.78, solid = false }, -- legends19 area dressing
    { id = "d19_4", piece = "original.desert_shrub", x = -255, y = 0, z = -222, f = 57, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_5", piece = "original3.dry_grass", x = -244, y = 0, z = -147, f = 109, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_6", piece = "original3.dry_grass", x = -244, y = 0, z = -106, f = 4, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_7", piece = "desert.rock_shards", x = -231, y = 0, z = -157, f = 125, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_8", piece = "original3.dry_grass", x = -233, y = 0, z = -121, f = 339, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_9", piece = "desert.rock_shards", x = -232, y = 0, z = -96, f = 233, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_10", piece = "original3.dry_grass", x = -204, y = 0, z = -199, f = 234, scale = 0.72, solid = false }, -- legends19 area dressing
    { id = "d19_11", piece = "original3.dry_grass", x = -200, y = 0, z = -159, f = 344, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_12", piece = "original3.dry_grass", x = -190, y = 0, z = -144, f = 200, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_13", piece = "original3.dry_grass", x = -191, y = 0, z = -115, f = 26, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_14", piece = "original3.dry_grass", x = -170, y = 0, z = -216, f = 42, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_15", piece = "desert.rock_shards", x = -180, y = 0, z = -91, f = 143, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_16", piece = "original.desert_shrub", x = -174, y = 0, z = 119, f = 295, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_17", piece = "original3.dry_grass", x = -153, y = 0, z = -117, f = 258, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_18", piece = "desert.rock_shards", x = -112, y = 0, z = 11, f = 169, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_19", piece = "desert.rock_shards", x = -112, y = 0, z = 42, f = 327, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_20", piece = "original.desert_shrub", x = -89, y = 0, z = -80, f = 212, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_21", piece = "original.desert_shrub", x = -102, y = 0, z = -6, f = 296, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_22", piece = "desert.rock_shards", x = -88, y = 0, z = 94, f = 246, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_23", piece = "original.desert_shrub", x = -76, y = 0, z = -164, f = 208, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_24", piece = "original3.dry_grass", x = -61, y = 0, z = -137, f = 332, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_25", piece = "original.desert_shrub", x = -73, y = 0, z = -65, f = 277, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_26", piece = "desert.rock_shards", x = -77, y = 0, z = 118, f = 343, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_27", piece = "desert.rock_shards", x = -48, y = 0, z = -215, f = 28, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_28", piece = "original.desert_shrub", x = -47, y = 0, z = -191, f = 224, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_29", piece = "original3.dry_grass", x = -38, y = 0, z = -170, f = 113, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_30", piece = "desert.rock_shards", x = -49, y = 0, z = -138, f = 118, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_31", piece = "original3.dry_grass", x = -35, y = 0, z = -109, f = 90, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_32", piece = "original3.dry_grass", x = -41, y = 0, z = -29, f = 95, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_33", piece = "original.desert_shrub", x = -49, y = 0, z = 15, f = 174, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_34", piece = "original3.dry_grass", x = -45, y = 0, z = 39, f = 187, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_35", piece = "original3.dry_grass", x = -34, y = 0, z = 127, f = 1, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_36", piece = "original3.dry_grass", x = -50, y = 0, z = 152, f = 152, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_37", piece = "desert.rock_shards", x = -7, y = 0, z = -68, f = 67, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_38", piece = "desert.rock_shards", x = -20, y = 0, z = -41, f = 58, scale = 0.78, solid = false }, -- legends19 area dressing
    { id = "d19_39", piece = "original3.dry_grass", x = -22, y = 0, z = -11, f = 258, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_40", piece = "original.desert_shrub", x = -13, y = 20, z = 181, f = 117, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_41", piece = "original3.dry_grass", x = -22, y = 20, z = 242, f = 166, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_42", piece = "original.desert_shrub", x = -25, y = 20, z = 283, f = 48, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_43", piece = "desert.rock_shards", x = 14, y = 0, z = -172, f = 260, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_44", piece = "desert.rock_shards", x = 2, y = 0, z = -81, f = 243, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_45", piece = "original3.dry_grass", x = 3, y = 20, z = 191, f = 143, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_46", piece = "desert.rock_shards", x = 15, y = 20, z = 229, f = 41, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_47", piece = "original3.dry_grass", x = 30, y = 0, z = -274, f = 183, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_48", piece = "original3.dry_grass", x = 36, y = 0, z = -242, f = 116, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_49", piece = "original3.dry_grass", x = 43, y = 0, z = -198, f = 278, scale = 0.79, solid = false }, -- legends19 area dressing
    { id = "d19_50", piece = "original3.dry_grass", x = 31, y = 0, z = -175, f = 269, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_51", piece = "original.desert_shrub", x = 34, y = 0, z = -31, f = 75, scale = 1.09, solid = false }, -- legends19 area dressing
    { id = "d19_52", piece = "desert.rock_shards", x = 36, y = 0, z = -9, f = 263, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_53", piece = "original3.dry_grass", x = 41, y = 0, z = 46, f = 142, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_54", piece = "desert.rock_shards", x = 45, y = 0, z = 65, f = 175, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_55", piece = "original3.dry_grass", x = 32, y = 0, z = 143, f = 169, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_56", piece = "original.desert_shrub", x = 63, y = 0, z = -220, f = 55, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_57", piece = "original3.dry_grass", x = 65, y = 0, z = -191, f = 261, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_58", piece = "original3.dry_grass", x = 66, y = 0, z = -135, f = 175, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_59", piece = "original3.dry_grass", x = 66, y = 0, z = -120, f = 203, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_60", piece = "original3.dry_grass", x = 67, y = 0, z = -94, f = 200, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_61", piece = "original3.dry_grass", x = 71, y = 0, z = -67, f = 13, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_62", piece = "original3.dry_grass", x = 57, y = 0, z = 73, f = 9, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_63", piece = "desert.rock_shards", x = 60, y = 0, z = 93, f = 122, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_64", piece = "original3.dry_grass", x = 86, y = 0, z = -303, f = 58, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_65", piece = "original3.dry_grass", x = 88, y = 0, z = -267, f = 293, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_66", piece = "desert.rock_shards", x = 81, y = 0, z = -223, f = 54, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_67", piece = "original3.dry_grass", x = 91, y = 0, z = -131, f = 219, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_68", piece = "original3.dry_grass", x = 96, y = 0, z = -64, f = 343, scale = 1.20, solid = false }, -- legends19 area dressing
    { id = "d19_69", piece = "desert.rock_shards", x = 94, y = 0, z = -27, f = 50, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_70", piece = "original.desert_shrub", x = 89, y = 0, z = 103, f = 81, scale = 0.72, solid = false }, -- legends19 area dressing
    { id = "d19_71", piece = "original.desert_shrub", x = 112, y = 0, z = -190, f = 338, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_72", piece = "original3.dry_grass", x = 109, y = 0, z = -135, f = 334, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_73", piece = "original3.dry_grass", x = 105, y = 0, z = -118, f = 205, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_74", piece = "desert.rock_shards", x = 111, y = 0, z = -67, f = 130, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_75", piece = "original3.dry_grass", x = 119, y = 0, z = -12, f = 326, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_76", piece = "original3.dry_grass", x = 117, y = 0, z = 44, f = 167, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_77", piece = "original3.dry_grass", x = 109, y = 0, z = 62, f = 134, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_78", piece = "original3.dry_grass", x = 131, y = 0, z = -140, f = 4, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_79", piece = "original3.dry_grass", x = 132, y = 0, z = 125, f = 264, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_80", piece = "original.desert_shrub", x = 163, y = 0, z = -148, f = 73, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_81", piece = "original3.dry_grass", x = 192, y = 30, z = -222, f = 119, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_82", piece = "original.desert_shrub", x = 194, y = 30, z = -164, f = 142, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_83", piece = "original.desert_shrub", x = 211, y = 30, z = -263, f = 30, scale = 1.07, solid = false }, -- legends19 area dressing
    { id = "d19_84", piece = "original3.dry_grass", x = 210, y = 30, z = -166, f = 11, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_85", piece = "original.desert_shrub", x = 216, y = 0, z = -141, f = 282, scale = 1.09, solid = false }, -- legends19 area dressing
    { id = "d19_86", piece = "desert.rock_shards", x = 240, y = 0, z = -160, f = 261, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_87", piece = "desert.rock_pair_low", x = -268, y = 0, z = -147, f = 93, scale = 0.66 }, -- legends19 area dressing
    { id = "d19_88", piece = "original3.cactus_barrel", x = -276, y = 0, z = -111, f = 165, scale = 0.86 }, -- legends19 area dressing
    { id = "d19_89", piece = "desert.rock_pair_low", x = -146, y = 0, z = -101, f = 25, scale = 0.72 }, -- legends19 area dressing
    { id = "d19_90", piece = "desert.rock_pair_low", x = -25, y = 0, z = -151, f = 95, scale = 0.79 }, -- legends19 area dressing
    { id = "d19_91", piece = "original3.cactus_barrel", x = -33, y = 0, z = -63, f = 250, scale = 0.64 }, -- legends19 area dressing
    { id = "d19_92", piece = "legends.crystal_cluster", x = 17, y = 0, z = -285, f = 148, scale = 0.66 }, -- legends19 area dressing
    { id = "d19_93", piece = "desert.rock_pair_low", x = 26, y = 0, z = -223, f = 159, scale = 0.52 }, -- legends19 area dressing
    { id = "d19_94", piece = "desert.stone_c", x = 93, y = 0, z = -43, f = 176, scale = 0.74 }, -- legends19 area dressing
    { id = "d19_95", piece = "original3.bones", x = -287, y = 0, z = -210, f = 227, scale = 0.61 }, -- legends19 area dressing
    { id = "d19_96", piece = "desert.stone_a", x = 207, y = 0, z = -282, f = 159, scale = 0.67 }, -- legends19 area dressing
  },
  doors = {
    { id = "to_flats", x = 0, y = 20, z = 300, r = 14, to = { room = "plus:e13_flats", entry = 5 } },
  },
  finds = {
    { id = "ds_find_grotto", x = -250, y = 0, z = -170, item = 69, n = 1 },                 -- PP UP in the crystal grotto
    { id = "ds_find_floor", x = 40, y = 0, z = 120, item = 25, n = 1, hidden = true },     -- MAX REVIVE under the east crystals (hidden)
  },
}
