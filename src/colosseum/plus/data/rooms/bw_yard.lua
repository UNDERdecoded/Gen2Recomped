-- COLOSSEUM+ LEGENDS round 21 room "plus:bw_yard": THE BROOD WORKS, room 1 of 5 - THE DRY GULLY (main quest MQH "Shadow from
-- the Shell", chapter I5; COLOSSEUM_PLUS.md 9 #28, 10.6a). Off R5 east of the Tobin River (legends/LegendRoad roadMark: the
-- rockfall at the mouth, the courier PIM). A NEW outdoor layout (hm/HmGround `canyon`, legends/LegendShape: the winding gully
-- up from the mouth, the courier's VAN in a sand clearing, the peons' camp on the bend, a side wash, the narrow LOADING NECK,
-- the apron under the cliff and the raised LOADING DOCK with the works' BLAST DOOR in the north face) ASSEMBLED BY REFERENCE:
-- Mt. Battle's red rock and Pyrite's dirt, the desert's dust; the Cipher truck, crates, cylinders; the Under's door frame;
-- library camp / lamps / fences.
--   * P1 THE LOADING NECK: a Cipher crate jammed in the neck - STRENGTH (badge 2) pushes it out onto the apron;
--   * BROOD PEONS RUDD and SKEL (sight); the van (A clue: the Hoenn label); the arrival scene (SceneCam: the gully, the van,
--     the blast door).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local CRATED = { flag = "mqh.crate", is = false }
return {
  kind = "room",
  outdoors = true,
  id = "plus:bw_yard",
  base = "M1_houseA_1F",
  title = "THE DRY GULLY",
  -- 1 = in from R5 (the mouth, south); 2 = out of the works (the loading dock, north)
  entries = { { 0, 0, 270, 180 }, { 0, 0, -270, 0 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -270, z0 = -310, x1 = 270, z1 = 310,
    camCut = { h = 10 }, -- (build-right sweep: 12 u caps read as c SOUTH MED walls)
    blocks = { { -270, 300, 270, 310 } },
    -- the LOADING NECK: rock shoulders either side (30 u between them - the crate fills it)
    walls = { { -203, -178, -15, -146, 40 }, { 15, -178, 203, -146, 40 } },
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 22, clear = { 0 }, apron = { s = "floor", tint = { 190, 150, 120 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 6, tint = { 180, 130, 110 } }, scree = { n = 5, r = 7, h = 5 },
      surfaces = { rock = ROCK, dirt = DIRT },
      patches = { { x = -90, z = 140, r = 70, s = "dirt", tint = { 200, 170, 140 } }, { x = 0, z = -230, r = 70, s = "dirt", tint = { 170, 150, 140 } },
        -- legends22: ground variety - red grit under the cliffs, a pale wash bed, the camp's trampled earth
        { x = 60, z = -40, r = 46, s = "dirt", tint = { 150, 110, 90 } }, { x = -170, z = 0, r = 50, s = "dirt", tint = { 220, 200, 170 } },
        { x = -30, z = 60, r = 40, s = "rock", tint = { 170, 120, 100 } }, { x = 30, z = 230, r = 44, s = "rock", tint = { 160, 120, 100 } },
        { x = 40, z = -110, r = 36, s = "rock", tint = { 150, 115, 100 } } },
      trails = {
        { pts = { { 0, 290 }, { 10, 230 }, { -60, 140 }, { -50, 50 }, { 40, -30 }, { 30, -100 }, { 0, -140 } }, w = 18, lift = 1.0, tint = { 150, 120, 100 } },
        { pts = { { 0, -190 }, { 0, -246 } }, w = 16, lift = 1.0, tint = { 140, 130, 124 } },
        -- legends22: the crane truck's tyre tracks up the gully (two dark ruts) and the van's skid into the clearing
        { pts = { { -8, 296 }, { 2, 230 }, { -68, 140 }, { -58, 50 }, { 32, -30 }, { 22, -100 }, { -8, -130 } }, w = 4, lift = 1.1, tint = { 96, 76, 62 } },
        { pts = { { 8, 296 }, { 18, 230 }, { -52, 140 }, { -42, 50 }, { 48, -30 }, { 38, -100 }, { 8, -130 } }, w = 4, lift = 1.1, tint = { 96, 76, 62 } },
        { pts = { { -40, 170 }, { -80, 140 }, { -104, 124 } }, w = 5, lift = 1.1, tint = { 104, 80, 64 } },
      },
      relief = { seed = 211, noise = { amp = 2.6, scale = 40 }, trails = 1.0,
        mounds = { { 130, 60, 40, 30, 8, 0 }, { -170, 150, 40, 30, 7, 0 }, { 140, -160, 36, 30, 6, 0 } },
        flat = { { -90, 140, 60 }, { 0, -240, 70 }, { 60, -40, 40 } }, shade = { k = 0.45 } } },
    clear = { 0.7, 0.55, 0.45 },
    light = { amb = { 0.56, 0.5, 0.46 }, inf = { { 0.35, 0.85, 0.3, 1.0, 0.9, 0.8 } } },
    terrain = { surfaces = { rock = ROCK, dust = DUST }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.85, 0.72, 0.6, 0.07 } },
  look = {
    decals = { -- legends21 area dressing (lua19/dress19.lua gully)
      { 84, -8, 44, 41, 158, kind = "blot", c = { 80, 52, 36 }, a = 0.34 },
      { 42, 30, 32, 34, 47, kind = "blot", c = { 80, 52, 36 }, a = 0.35 },
      { -16, 117, 57, 26, 133, kind = "blot", c = { 80, 52, 36 }, a = 0.39 },
      { -4, 120, 55, 31, 336, kind = "blot", c = { 80, 52, 36 }, a = 0.30 } },
    dust = { rate = 10, x0 = -260, z0 = -300, x1 = 260, z1 = 300, h = 30, c = { 1, 0.9, 0.8 }, a = 0.4, wind = 5 },
    glows = {
      { 0, 34, -300, 12, c = { 1.0, 0.3, 0.25 }, a = 0.5, pulse = 7 },                       -- the blast door's warning lamp
      { -58, 30, -252, 9, c = { 1.0, 0.86, 0.6 }, a = 0.35 }, { 58, 30, -252, 9, c = { 1.0, 0.86, 0.6 }, a = 0.35 },
      { 52, 6, -40, 10, c = { 1.0, 0.6, 0.3 }, a = 0.45, pulse = 5 },                          -- the peons' fire
    },
    mist = { { 52, -40, 10, y = 6, c = { 0.55, 0.52, 0.5 }, a = 0.22, rise = 8, top = 50 } }, -- the camp fire's smoke
  },
  zones = {
    { id = "bw_gully_low", x = -40, y = 0, z = 140, w = 90, d = 90, h = 30, table = "roads.r5_rocks", rate = 0.03 },
    { id = "bw_gully_mid", x = 40, y = 0, z = -40, w = 60, d = 60, h = 30, table = "roads.r5_rocks", rate = 0.03 },
  },
  obstacles = {
    -- P1 THE LOADING NECK: the crate (STRENGTH pushes it north onto the apron, two pushes)
    { id = "bw_crate", kind = "boulder", x = 0, y = 0, z = -160, piece = "cipher_lab.metal_crate", scale = 0.7 },
    { id = "bw_sign_yard", kind = "sign", x = 40, y = 0, z = -262, f = 0, look = "mqh.sign_yard", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "mqh_rudd", char = 108, x = -40, y = 0, z = 60, f = 0, trainer = "mqh.rudd", sight = 40, name = "mqh.rudd_name" },
    { id = "mqh_skel", char = 43, x = 52, y = 0, z = -54, f = 0, trainer = "mqh.skel", sight = 40, name = "mqh.skel_name" },
  },
  triggers = {
    { id = "mqh_arrive", x = 0, y = 0, z = 236, w = 70, d = 16, script = "mqh.arrive" },
    { id = "mqh_van", x = -60, y = 0, z = 170, w = 20, d = 12, script = "mqh.van", uxHint = { icon = "clue", spent = { flag = "mqh.yard" } } },
    { id = "mqh_neck", x = 0, y = 0, z = -206, w = 70, d = 12, script = "mqh.crate_clear", when = CRATED, walkIn = true },
  },
  finds = {
    { id = "bw_find_wash", x = -186, y = 0, z = -22, item = 21, n = 2, hidden = true },   -- HYPER POTION x2 in the side wash's junk
    { id = "bw_find_van", x = -94, y = 0, z = 50, item = 3, n = 3 },                     -- GREAT BALL x3 by the van (build-right scan: was in the narrowed clearing's wall)
  },
  props = {
    { id = "d19_1", piece = "original3.dry_grass", x = -207, y = 0, z = 24, f = 85, scale = 1.10, solid = false }, -- legends21 area dressing
    { id = "d19_2", piece = "original3.dry_grass", x = -174, y = 0, z = -44, f = 185, scale = 0.78, solid = false }, -- legends21 area dressing
    { id = "d19_3", piece = "mt_battle.bush_e", x = -172, y = 0, z = -2, f = 111, scale = 0.90, solid = false }, -- legends21 area dressing
    { id = "d19_4", piece = "original3.dry_grass", x = -145, y = 0, z = -31, f = 239, scale = 1.03, solid = false }, -- legends21 area dressing
    { id = "d19_5", piece = "original3.dry_grass", x = -148, y = 0, z = -12, f = 231, scale = 0.86, solid = false }, -- legends21 area dressing
    { id = "d19_6", piece = "original.desert_shrub", x = -146, y = 0, z = 18, f = 331, scale = 0.72, solid = false }, -- legends21 area dressing
    { id = "d19_7", piece = "original3.dry_grass", x = -155, y = 0, z = 39, f = 131, scale = 0.92, solid = false }, -- legends21 area dressing
    { id = "d19_8", piece = "original.desert_shrub", x = -149, y = 0, z = 76, f = 210, scale = 1.00, solid = false }, -- legends21 area dressing
    { id = "d19_9", piece = "original.desert_shrub", x = -132, y = 0, z = 35, f = 274, scale = 1.11, solid = false }, -- legends21 area dressing
    { id = "d19_10", piece = "mt_battle.bush_e", x = -126, y = 0, z = 63, f = 356, scale = 1.11, solid = false }, -- legends21 area dressing
    { id = "d19_11", piece = "original3.dry_grass", x = -127, y = 0, z = 89, f = 162, scale = 1.05, solid = false }, -- legends21 area dressing
    { id = "d19_12", piece = "original3.dry_grass", x = -129, y = 0, z = 165, f = 189, scale = 0.81, solid = false }, -- legends21 area dressing
    { id = "d19_13", piece = "original3.dry_grass", x = -122, y = 0, z = 200, f = 335, scale = 0.97, solid = false }, -- legends21 area dressing
    { id = "d19_14", piece = "mt_battle.bush_e", x = -108, y = 0, z = 14, f = 312, scale = 0.98, solid = false }, -- legends21 area dressing
    { id = "d19_15", piece = "original3.dry_grass", x = -101, y = 0, z = 49, f = 137, scale = 0.72, solid = false }, -- legends21 area dressing
    { id = "d19_16", piece = "original3.dry_grass", x = -95, y = 0, z = 111, f = 335, scale = 1.05, solid = false }, -- legends21 area dressing
    { id = "d19_17", piece = "original3.dry_grass", x = -80, y = 0, z = -244, f = 13, scale = 1.02, solid = false }, -- legends21 area dressing
    { id = "d19_18", piece = "original.desert_shrub", x = -69, y = 0, z = -2, f = 212, scale = 0.83, solid = false }, -- legends21 area dressing
    { id = "d19_19", piece = "mt_battle.bush_e", x = -81, y = 0, z = 39, f = 194, scale = 0.72, solid = false }, -- legends21 area dressing
    { id = "d19_21", piece = "original.desert_shrub", x = -80, y = 0, z = 203, f = 69, scale = 1.20, solid = false }, -- legends21 area dressing
    { id = "d19_23", piece = "original3.dry_grass", x = -49, y = 0, z = 21, f = 165, scale = 1.09, solid = false }, -- legends21 area dressing
    { id = "d19_26", piece = "original3.dry_grass", x = -20, y = 0, z = -84, f = 95, scale = 0.82, solid = false }, -- legends21 area dressing
    { id = "d19_27", piece = "original3.dry_grass", x = -31, y = 0, z = -27, f = 281, scale = 1.13, solid = false }, -- legends21 area dressing
    { id = "d19_28", piece = "original3.dry_grass", x = -24, y = 0, z = -11, f = 330, scale = 1.05, solid = false }, -- legends21 area dressing
    { id = "d19_29", piece = "original3.dry_grass", x = -15, y = 0, z = 62, f = 179, scale = 0.83, solid = false }, -- legends21 area dressing
    { id = "d19_30", piece = "original3.dry_grass", x = -25, y = 0, z = 87, f = 50, scale = 1.07, solid = false }, -- legends21 area dressing
    { id = "d19_31", piece = "original3.dry_grass", x = -22, y = 0, z = 117, f = 251, scale = 0.74, solid = false }, -- legends21 area dressing
    { id = "d19_32", piece = "original3.dry_grass", x = -17, y = 0, z = 167, f = 303, scale = 1.16, solid = false }, -- legends21 area dressing
    { id = "d19_33", piece = "mt_battle.bush_e", x = -26, y = 0, z = 215, f = 4, scale = 0.85, solid = false }, -- legends21 area dressing
    { id = "d19_34", piece = "mt_battle.bush_e", x = -5, y = 0, z = -106, f = 327, scale = 0.83, solid = false }, -- legends21 area dressing
    { id = "d19_35", piece = "mt_battle.bush_e", x = 8, y = 0, z = -91, f = 326, scale = 0.79, solid = false }, -- legends21 area dressing
    { id = "d19_36", piece = "original.desert_shrub", x = 10, y = 0, z = -56, f = 158, scale = 1.15, solid = false }, -- legends21 area dressing
    { id = "d19_37", piece = "original3.dry_grass", x = 13, y = 0, z = 36, f = 67, scale = 1.12, solid = false }, -- legends21 area dressing
    { id = "d19_38", piece = "original3.dry_grass", x = 0, y = 0, z = 63, f = 58, scale = 0.78, solid = false }, -- legends21 area dressing
    { id = "d19_39", piece = "original3.dry_grass", x = -2, y = 0, z = 93, f = 258, scale = 1.18, solid = false }, -- legends21 area dressing
    { id = "d19_40", piece = "mt_battle.bush_e", x = 2, y = 0, z = 118, f = 184, scale = 1.03, solid = false }, -- legends21 area dressing
    { id = "d19_41", piece = "original3.dry_grass", x = -3, y = 0, z = 181, f = 50, scale = 1.10, solid = false }, -- legends21 area dressing
    { id = "d19_44", piece = "mt_battle.bush_e", x = 25, y = 0, z = 47, f = 152, scale = 1.14, solid = false }, -- legends21 area dressing
    { id = "d19_45", piece = "mt_battle.bush_e", x = 34, y = 0, z = 178, f = 75, scale = 1.19, solid = false }, -- legends21 area dressing
    { id = "d19_46", piece = "original3.dry_grass", x = 33, y = 0, z = 192, f = 291, scale = 0.95, solid = false }, -- legends21 area dressing
    { id = "d19_47", piece = "original3.dry_grass", x = 27, y = 0, z = 232, f = 13, scale = 0.83, solid = false }, -- legends21 area dressing
    { id = "d19_49", piece = "original3.dry_grass", x = 56, y = 0, z = -164, f = 116, scale = 1.10, solid = false }, -- legends21 area dressing
    { id = "d19_50", piece = "original3.dry_grass", x = 63, y = 0, z = -120, f = 278, scale = 0.79, solid = false }, -- legends21 area dressing
    { id = "d19_51", piece = "original3.dry_grass", x = 51, y = 0, z = -97, f = 269, scale = 1.03, solid = false }, -- legends21 area dressing
    { id = "d19_52", piece = "original3.dry_grass", x = 49, y = 0, z = 19, f = 139, scale = 1.07, solid = false }, -- legends21 area dressing
    { id = "d19_53", piece = "original3.dry_grass", x = 60, y = 0, z = 221, f = 347, scale = 0.90, solid = false }, -- legends21 area dressing
    { id = "d19_54", piece = "mt_battle.bush_e", x = 76, y = 0, z = -185, f = 259, scale = 0.86, solid = false }, -- legends21 area dressing
    { id = "d19_55", piece = "original.desert_shrub", x = 81, y = 0, z = -34, f = 232, scale = 1.01, solid = false }, -- legends21 area dressing
    { id = "d19_56", piece = "original.desert_shrub", x = 79, y = 0, z = -2, f = 234, scale = 1.11, solid = false }, -- legends21 area dressing
    { id = "d19_57", piece = "original.desert_shrub", x = 85, y = 0, z = 17, f = 116, scale = 0.97, solid = false }, -- legends21 area dressing
    { id = "d19_58", piece = "mt_battle.bush_e", x = 76, y = 0, z = 245, f = 266, scale = 0.98, solid = false }, -- legends21 area dressing
    { id = "d19_59", piece = "desert.rock_flat_a", x = -199, y = 0, z = -59, f = 203, scale = 0.89 }, -- legends21 area dressing
    { id = "d19_60", piece = "original3.cactus_barrel", x = -107, y = 0, z = 11, f = 15, scale = 0.73 }, -- legends21 area dressing
    { id = "d19_61", piece = "desert.boulder_b", x = -140, y = 0, z = 82, f = 176, scale = 0.71 }, -- legends21 area dressing
    { id = "d19_62", piece = "desert.stone_c", x = -133, y = 0, z = 115, f = 92, scale = 0.69 }, -- legends21 area dressing
    { id = "d19_63", piece = "desert.boulder_b", x = -120, y = 0, z = 189, f = 129, scale = 0.66 }, -- legends21 area dressing
    { id = "d19_65", piece = "desert.boulder_d", x = -82, y = 0, z = 24, f = 16, scale = 0.78 }, -- legends21 area dressing
    { id = "d19_66", piece = "desert.boulder_b", x = -9, y = 0, z = 50, f = 11, scale = 0.62 }, -- legends21 area dressing
    { id = "d19_67", piece = "desert.boulder_d", x = -12, y = 0, z = 125, f = 300, scale = 0.81 }, -- legends21 area dressing
    { id = "d19_68", piece = "desert.boulder_d", x = 1, y = 0, z = 172, f = 135, scale = 0.53 }, -- legends21 area dressing
    { id = "d19_69", piece = "desert.boulder_b", x = 34, y = 0, z = 56, f = 88, scale = 0.73 }, -- legends21 area dressing
    { id = "d19_70", piece = "under.barrel", x = -165, y = 0, z = -32, f = 24, scale = 0.68 }, -- legends21 area dressing
    { id = "d19_71", piece = "under.barrel", x = -197, y = 0, z = 25, f = 326, scale = 0.52 }, -- legends21 area dressing
    -- the courier's van in its clearing, its heated box thrown open, the cradles
    { id = "bw_outcrop_1", piece = "desert.rock_blocks", x = -100, y = 0, z = 84, f = 70, scale = 0.6 }, -- (build-right density: the clearing read open, walk 0.63)
    { id = "bw_outcrop_2", piece = "desert.rock_blocks", x = -36, y = 0, z = 26, f = 20, scale = 0.45 },
    -- legends22 (coordinator: "rubble, crates, tracks"): rubble at the cliff feet, crate stacks and drums along the haul road
    { id = "bw_rubble_1", piece = "desert.rock_shards", x = -48, y = 0, z = 236, f = 0, scale = 0.9 },
    { id = "bw_rubble_2", piece = "desert.boulder_b", x = 48, y = 0, z = 206, f = 47, scale = 1.2 },
    { id = "bw_rubble_3", piece = "desert.rock_pair_low", x = -122, y = 0, z = 176, f = 94, scale = 1.0 },
    { id = "bw_rubble_4", piece = "desert.rock_shards", x = -12, y = 0, z = 98, f = 141, scale = 0.8 },
    { id = "bw_rubble_5", piece = "desert.boulder_b", x = -92, y = 0, z = 30, f = 188, scale = 1.1 },
    { id = "bw_rubble_6", piece = "desert.rock_pair_low", x = 78, y = 0, z = 10, f = 235, scale = 1.0 },
    { id = "bw_rubble_7", piece = "desert.rock_shards", x = 72, y = 0, z = -92, f = 282, scale = 0.9 },
    { id = "bw_rubble_8", piece = "desert.boulder_b", x = -40, y = 0, z = -110, f = 329, scale = 1.0 },
    { id = "bw_rubble_9", piece = "desert.rock_shards", x = -60, y = 0, z = -232, f = 16, scale = 0.9 },
    { id = "bw_rubble_10", piece = "desert.rock_pair_low", x = 66, y = 0, z = -222, f = 63, scale = 0.9 },
    { id = "bw_outcrop_3", piece = "desert.rock_blocks", x = -14, y = 0, z = 124, f = 140, scale = 0.55 }, -- (build-right zoom walk 0.37: the van clearing read open)
    { id = "bw_outcrop_4", piece = "desert.rock_blocks", x = 16, y = 0, z = 170, f = 250, scale = 0.5 },
    { id = "bw_van_drums", piece = "under.barrels_pair", x = -78, y = 0, z = 98, f = 60 },
    { id = "bw_van_crate3", piece = "under.crate_pair", x = -132, y = 0, z = 86, f = 10, scale = 0.8 },
    { id = "bw_outcrop_5", piece = "desert.rock_blocks", x = 14, y = 0, z = 36, f = 300, scale = 0.45 },
    { id = "bw_outcrop_6", piece = "desert.rock_blocks", x = -16, y = 0, z = -14, f = 80, scale = 0.42 },
    { id = "bw_outcrop_7", piece = "desert.rock_blocks", x = -92, y = 0, z = 170, f = 20, scale = 0.5 },
    { id = "bw_van_crate4", piece = "cipher_lab.metal_crates", x = -52, y = 0, z = 210, f = 340, scale = 0.6 },
    { id = "bw_outcrop_8", piece = "desert.rock_blocks", x = -112, y = 0, z = 66, f = 150, scale = 0.42 },
    { id = "bw_outcrop_9", piece = "desert.rock_blocks", x = 4, y = 0, z = -44, f = 40, scale = 0.4 },
    { id = "bw_outcrop_10", piece = "desert.rock_blocks", x = -70, y = 0, z = 192, f = 230, scale = 0.42 },
    { id = "bw_outcrop_11", piece = "desert.rock_blocks", x = 8, y = 0, z = 138, f = 70, scale = 0.42 },
    { id = "bw_outcrop_12", piece = "desert.boulder_b", x = -12, y = 0, z = 0, f = 10, scale = 1.4 },
    { id = "bw_outcrop_13", piece = "desert.rock_blocks", x = -44, y = 0, z = -30, f = 120, scale = 0.5 },
    { id = "bw_outcrop_14", piece = "desert.rock_blocks", x = -86, y = 0, z = 128, f = 10, scale = 0.45 },
    { id = "bw_haul_crates", piece = "cipher_lab.metal_crates", x = -96, y = 0, z = -214, f = 15, scale = 0.8 },
    { id = "bw_haul_crate2", piece = "under.crate_pair", x = 98, y = 0, z = -210, f = 200, scale = 0.8 },
    { id = "bw_haul_drums", piece = "under.barrels_pair", x = -30, y = 0, z = -120, f = 40 },
    { id = "bw_haul_drum2", piece = "under.barrel_lying", x = 28, y = 0, z = 40, f = 70, solid = false },
    { id = "bw_van_crate2", piece = "cipher_lab.metal_crate", x = -130, y = 0, z = 150, f = 30, scale = 0.6 },
    { id = "bw_camp_crate2", piece = "under.crate_box", x = 90, y = 0, z = -50, f = 10, scale = 0.8 },
    { id = "bw_van", piece = "cipher_lab.cipher_truck", x = -110, y = 0, z = 120, f = 200, scale = 0.9 },
    { id = "bw_van_crates", piece = "outskirt.crate_weathered_a", x = -50, y = 0, z = 190, f = 30 },
    { id = "bw_van_box", piece = "under.metal_box", x = -66, y = 0, z = 182, f = 60, scale = 1.1, solid = false },
    { id = "bw_van_wheel", piece = "outskirt.wagon_wheel", x = -140, y = 0, z = 178, f = 80, solid = false },
    -- the peons' camp on the bend
    { id = "bw_tent", piece = "original.camp_tent", x = 92, y = 0, z = -78, f = 300 },
    { id = "bw_fire", piece = "original.campfire", x = 52, y = 0, z = -40, f = 0, solid = false },
    { id = "bw_camp_drums", piece = "under.barrels_pair", x = 96, y = 0, z = -22, f = 20 },
    { id = "bw_camp_crates", piece = "pyrite.crate_stack_a", x = 26, y = 0, z = -78, f = 110, scale = 0.8 },
    { id = "bw_camp_bench", piece = "original2.stone_bench", x = 60, y = 0, z = -12, f = 0, scale = 0.7 },
    -- the side wash's junk
    { id = "bw_junk", piece = "furnish.junk_heap", x = -196, y = 0, z = -4, f = 30 },
    { id = "bw_junk_barrel", piece = "under.barrel_lying", x = -164, y = 0, z = 18, f = 80, solid = false },
    -- the LOADING NECK's posts and the apron's lamps
    { id = "bw_neck_post_w", piece = "cipher_lab.pipe_post_a", x = -44, y = 0, z = -192, f = 0 },
    { id = "bw_neck_post_e", piece = "cipher_lab.pipe_post_a", x = 44, y = 0, z = -192, f = 0 },
    { id = "bw_lamp_w", piece = "lights.street_lamp", x = -58, y = 0, z = -252, f = 0 },
    { id = "bw_lamp_e", piece = "lights.street_lamp", x = 58, y = 0, z = -252, f = 0 },
    -- the LOADING DOCK and the BLAST DOOR in the north face
    { id = "bw_dock", piece = "cipher_lab.metal_crates", x = -44, y = 0, z = -282, f = 0 },
    { id = "bw_dock_cyl", piece = "cipher_lab.steel_cylinders", x = 46, y = 0, z = -280, f = 0 },
    { id = "bw_dock_clamp", piece = "cipher_lab.floor_clamp", x = -20, y = 0, z = -262, f = 0, solid = false },
    { id = "bw_blast_door", piece = "bk_under.door_frame", x = 0, y = 0, z = -304, f = 0, kit = { dw = 30, dh = 34, open = true } },
    { id = "bw_door_light", piece = "lights.red_light_bar", x = 0, y = 36, z = -306, f = 0, solid = false },
    { id = "bw_door_pipes", piece = "cipher_lab.machine_pipes", x = 64, y = 0, z = -300, f = 0, solid = false },
    -- the mouth's fence and sign
    { id = "bw_fence", piece = "outskirt.fence_run_b", x = 60, y = 0, z = 262, f = 90, scale = 0.6 },
    { id = "bw_mouth_sign", piece = "original3.signpost_old", x = -44, y = 0, z = 270, f = 30, scale = 1.1 },
  },
  doors = {
    { id = "yard_out", x = 0, y = 0, z = 292, r = 14, to = { room = "plus:road_r5", entry = 1 } },
    { id = "to_hall", x = 0, y = 0, z = -296, r = 10, to = { room = "plus:bw_hall", entry = 1 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -303, f = 0 }, stepIn = true },
  },
}
