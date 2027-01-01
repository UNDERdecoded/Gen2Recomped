-- ROADS-KIT (roadkit1, user 2026-12-31: "Audit the roads for blank areas and plan some new additions"): R1 THE LONG ROAD, filled. The format is
-- in road/RoadMore1.lua's header. ORIGINAL data; people, items and POKeMON by the player's own disc's numbers.
local function TM(n) return 288 + n end
return {
  kind = "roadmore",
  road = "plus:road_r1",
  vales = {
    -- THE GREEN BOWL: a ring of rock in the west with a pond in it. In: chop the trees in the gap (east) or ROCK CLIMB (south). Out: the inner stair
    { id = "rk_r1_bowl", x = -2850, z = 8300, r = 330, wall = 150, lobes = { { 3, 0.05, 0.6 }, { 5, 0.03, 1.9 } }, kind = "green", clefts = { { a = 90, w = 92 } },
      stair = { a = 200, dir = 1 } },
    -- WHISTLE BOWL: a dry ring in the east. In: ROCK SMASH (west) or a glide from THE NEEDLE. Out: the inner stair
    { id = "rk_r1_whistle", x = 2750, z = 15100, r = 270, wall = 150, lobes = { { 2, 0.06, 0.3 }, { 5, 0.03, 0.8 } }, kind = "sand", clefts = { { a = 270, w = 92 } },
      stair = { a = 60, dir = 1 } },
  },
  mesas = {
    -- THE NEEDLE: a ramp winds up its side; the jumping-off place for gliders
    { id = "rk_r1_needle", x = 2750, z = 16280, r = 120, h = 330, open = true, stair = { a = 0, dir = 1, w = 100, deg = 38 } },
    -- NEST ROCK: nothing leads up. REED WING or better from THE NEEDLE
    { id = "rk_r1_nest", x = 2080, z = 16850, r = 90, h = 150 },
  },
  pools = {
    { id = "rk_r1_bowl_pond", x = -2975, z = 8415, r = 88, depth = 14, flat = 10, green = 60, vale = "rk_r1_bowl", wild = "roadkit.r1_pond", rate = 0.05, lobes = { { 2, 0.12, 0.7 }, { 3, 0.08, 2.1 } } },
    { id = "rk_r1_tarn", x = 2850, z = 3300, r = 210, depth = 20, flat = 180, green = 90, lobes = { { 3, 0.08, 0.4 } }, islands = { { 2850, 3300, 50, 26 }, { 2896, 3326, 34, 15 }, { 2806, 3332, 30, 11 }, { 2832, 3254, 28, 13 }, { 2888, 3268, 22, 9 } }, wild = "roadkit.r1_tarn", rate = 0.05 },
  },
  flats = { { id = "rk_r1_posts_flat", x = -2500, z = 12650, r = 260, ramp = 260, road = false } },
  fallEdits = { r1_verge_falls = { ledge = 44 } },
  sites = {
    { id = "rk_r1_bowl_in", title = "THE GREEN BOWL", x = -2850, z = 8300, r = 320,
      -- roaddress1: an old tree on its rocks in the middle, the pond at its feet, JORUN's camp by the way in; the north-east stays open for a base
      ground = { vale = "rk_r1_bowl", pools = { "rk_r1_bowl_pond" }, green = true, cover = 1.9,
        ways = { { w = 46, { 480, 4 }, { 420, 0 }, { 320, 6 }, { 230, 30 }, { 150, 40 }, { 60, 26 }, { -10, 50 }, { -40, 70 } }, { w = 26, { 96, 32 }, { 74, -40 }, { 20, -110 }, { -50, -170 }, { -96, -262 } },
          { w = 22, { 10, 46 }, { 20, 120 }, { 8, 220 }, { 4, 330 } } },
        soil = { { 122, 66, 52 }, { -12, -34, 44 } }, wet = { { -60, 40, 40 }, { -190, 190, 60 } } },
      walls = { { vale = "rk_r1_bowl", look = "green", a = { 292, 310, 328, 345, 18, 35, 50, 65, 115, 131, 147, 163, 180 }, s = 1.06, talus = true },
        { vale = "rk_r1_bowl", side = "out", look = "red", a = { 24, 48, 72, 108, 132, 156, 186, 214, 242, 270, 300, 330 }, soft = { 72 }, s = 0.98, talus = true } },
      stairs = { { vale = "rk_r1_bowl", look = "green", rise = 205 } },
      decor = { { "roadkit.elder_tree", -14, -36, 40, 1.12 }, { "original.camp_tent", 172, 104, 235, 1.05 }, { "original.campfire", 116, 60, 0, 1 }, { "original3.fallen_log", 92, 82, 40, 0.8 }, { "original3.lantern_post", 210, 46, 270, 1 },
        { "original3.lantern_post", -22, 84, 200, 0.9 }, { "original2.net_rack", 150, 140, 200, 0.8 }, { "original2.produce_crates", 196, 78, 20, 0.6 }, { "original.lily_pads", -140, 96, 0, 1.1, solid = false }, { "original.lily_pads", -96, 146, 80, 0.8, solid = false },
        { "original3.fallen_log", -196, 60, 110, 1.1 }, { "original3.orre_oak", 60, 236, 60, 1.1 }, { "original3.orre_oak", -188, -52, 60, 1.2 }, { "original3.orre_oak", 128, -236, 200, 1.25 } },
      groves = { { -128, 116, 120, 14, { "original.reeds", "original.reeds", "mt_battle.leaf_plant", "mt_battle.fern_cluster_a" }, { 0.8, 1.35 }, solid = false, ring = 88 },
        { 150, -220, 90, 10, { "original3.orre_oak", "mt_battle.bush_a", "mt_battle.fern_cluster_b", "mt_battle.bush_c" }, { 0.8, 1.2 }, gap = 30 }, { -178, -66, 60, 9, { "mt_battle.bush_a", "mt_battle.fern_cluster_a", "roadkit.talus_green_b", "original3.orre_oak" }, { 0.7, 1.15 }, gap = 26 },
        { -14, -36, 62, 12, { "mt_battle.flower_pink", "mt_battle.fern_a", "mt_battle.flower_orange", "mt_battle.sprout" }, { 0.9, 1.5 }, solid = false, gap = 13 }, { 70, 246, 70, 9, { "mt_battle.bush_b", "mt_battle.fern_cluster_b", "roadkit.talus_green_b", "mt_battle.fern_a" }, { 0.6, 1.1 } },
        { 236, 150, 60, 7, { "mt_battle.bush_a", "mt_battle.fern_cluster_a", "mt_battle.fern_b" }, { 0.8, 1.2 }, solid = false } },
      npcs = { { id = "rk_r1_jorun", char = 25, dx = 128, dz = 92, f = 200, talk = "rk1.talk_jorun", name = "rk1.jorun_name" } },
      finds = { { id = "rk_r1_bowl_f1", dx = -150, dz = -120, item = 109, n = 1 }, { id = "rk_r1_bowl_f2", dx = -196, dz = -4, item = 98, n = 1, hidden = true } },
      woodbars = { { id = "rk_r1_bowl_wood", dx = 418, dz = 0, f = 90, w = 96, piece = "roadkit.wood_bar_green", hits = 3 } },
      climbs = { { id = "rk_r1_bowl_climb", dx = 0, dz = 432, f = 0, w = 44 } } },
    { id = "rk_r1_whistle_in", title = "WHISTLE BOWL", x = 2750, z = 15100, r = 265,
      -- roaddress1: three wind-bored blades of rock in the middle (the whistle), VASK's camp in the lee of the south-west wall
      ground = { vale = "rk_r1_whistle", cover = 1.3, ways = { { w = 40, { -400, 0 }, { -270, 0 }, { -160, -14 }, { -84, -50 } }, { w = 26, { -84, -50 }, { -10, -62 }, { 90, -20 }, { 150, 50 }, { 196, 112 } }, { w = 20, { -84, -50 }, { -30, 70 }, { 30, 170 } } },
        soil = { { -92, -84, 54 } }, wet = { { 60, 76, 30 } }, grass = { { 84, 96, 34 } } },
      walls = { { vale = "rk_r1_whistle", look = "red", a = { 205, 239, 304, 340, 14, 44 }, s = 1.32, talus = true }, { vale = "rk_r1_whistle", side = "out", look = "red", a = { 16, 52, 90, 128, 166, 204, 238, 302, 338 }, s = 1.2, talus = true } },
      stairs = { { vale = "rk_r1_whistle", look = "red", rise = 270 } },
      decor = { { "roadkit.whistle_rock", 40, 44, 285, 1.05 }, { "crowns.ridgetent", -118, -112, 40, 1 }, { "camp1.rack", -146, -62, 70, 0.8 }, { "original2.stone_bench", -52, -86, 250, 0.9 }, { "original.campfire", -78, -76, 0, 1 }, { "original2.rope_coil", -96, -128, 0, 0.9, solid = false },
        { "original3.lantern_post", -128, -30, 90, 1 }, { "crowns.crate", -84, -136, 15, 1 }, { "crowns.crate", -72, -142, 60, 0.9 }, { "original3.bones", 128, -30, 40, 1.0, solid = false }, { "offroad1.dead_tree", -120, 130, 0, 1.1 }, { "desert.rock_ledge", 120, 140, 200, 0.8 } },
      groves = { { 130, 120, 60, 8, { "desert.boulder_f", "desert.rock_shards", "original3.cactus_barrel", "original3.dry_grass" }, { 0.5, 1.0 } }, { -130, 130, 60, 9, { "original3.dry_grass", "original.desert_shrub", "original3.prickly_pear" }, { 0.9, 1.4 }, solid = false },
        { 40, 60, 70, 11, { "original3.dry_grass", "desert.stone_c", "original.desert_shrub" }, { 0.7, 1.2 }, solid = false, ring = 40 }, { 10, -170, 60, 8, { "original.desert_shrub", "original3.cactus_saguaro", "original3.dry_grass", "desert.rock_shards" }, { 0.7, 1.1 }, gap = 28 } },
      npcs = { { id = "rk_r1_vask", char = 16, dx = -60, dz = -56, f = 270, trainer = "roadkit.r1_vask", sight = 60, name = "roadkit.r1_vask_name", optional = true } },
      finds = { { id = "rk_r1_whistle_f1", dx = -108, dz = -148, item = 110, n = 2 }, { id = "rk_r1_whistle_f2", dx = 74, dz = 150, item = TM(28), n = 1 } }, -- TM28 DIG
      obstacles = { { id = "rk_r1_whistle_rock", kind = "crack", dx = -363, dz = 0, f = 270, flag = "roadmore.rk_r1_whistle_rock", when = { flag = "roadmore.rk_r1_whistle_rock", is = false }, look = "roadkit.gap_rock_look", gapW = 96, _rh1 = true } } },
    { id = "rk_r1_whistle_gap", x = 2387, z = 15100, r = 10, -- the rocks that leave only the cracked one's way
      decor = { { "desert.boulder_c", 0, -30, 40, 1.0, y = -46 }, { "desert.boulder_e", 0, 32, 200, 1.0, y = -46 } } },
    { id = "rk_r1_needle_top", title = "THE NEEDLE", x = 2750, z = 16280, r = 110,
      ground = { mesa = "rk_r1_needle", r = 118, cover = 1.6, ways = { { w = 26, { 0, 118 }, { -6, 60 }, { 10, 0 }, { -60, -70 } } }, soil = { { -56, -64, 30 } } },
      walls = { { mesa = "rk_r1_needle", look = "red", a = { 258, 296, 332 }, soft = { 258, 296, 332 }, s = 1.66, talus = true } },
      decor = { { "offroad1.fence_posts", 60, -60, 40, 0.8, solid = false }, { "original3.signpost_old", 50, 40, 0, 1 }, { "camp1.banner", -84, -38, 220, 0.9 }, { "original2.stone_bench", 64, 6, 260, 0.8 }, { "original3.lantern_post", 30, 76, 180, 0.9 }, { "desert.rock_stack", -76, 40, 0, 0.3 } },
      groves = { { 0, 0, 112, 14, { "desert.boulder_f", "desert.rock_shards", "desert.stone_c", "desert.boulder_g" }, { 0.45, 0.8 }, solid = false, ring = 100, gap = 24 }, { 66, -20, 46, 8, { "original3.dry_grass", "desert.stone_c", "original.desert_shrub" }, { 0.6, 1.1 }, solid = false, gap = 16 }, { -70, 44, 40, 7, { "desert.rock_shards", "original3.dry_grass", "desert.stone_a" }, { 0.4, 0.9 }, solid = false, gap = 16 } },
      obstacles = { { id = "rk_r1_needle_sign", kind = "sign", dx = -40, dz = 40, piece = "legends.standing_stone", scale = 0.5, look = "roadkit.needle_sign", uxHint = { icon = "clue" } } } },
    { id = "rk_r1_nest_top", title = "NEST ROCK", x = 2080, z = 16850, r = 90,
      ground = { mesa = "rk_r1_nest", r = 90, cover = 2, wet = { { -40, -30, 16 } } },
      walls = { { mesa = "rk_r1_nest", look = "red", a = { 0, 60, 120, 180, 240, 300 }, s = 0.72, talus = true } },
      decor = { { "roadkit.great_nest", 0, 0, 20, 1.15, solid = false }, { "original3.bones", -52, 24, 0, 0.8, solid = false }, { "offroad1.dead_tree", 48, -38, 60, 0.8 }, { "desert.rock_shards", 44, 40, 10, 0.6 } },
      groves = { { 0, 0, 74, 14, { "original3.dry_grass", "original3.dry_grass", "desert.stone_a", "desert.stone_c" }, { 0.6, 1.3 }, solid = false, ring = 40, gap = 14 } },
      finds = { { id = "rk_r1_nest_f1", dx = 4, dz = 6, item = 211, n = 1 } } }, -- SHARP BEAK
    { id = "rk_r1_posts", title = "THE TALL POSTS", x = -2500, z = 12650, r = 280,
      ground = { base = 0.7, r = 250, cover = 1.4, ways = { { w = 34, { 250, 30 }, { 150, 70 }, { 40, 110 }, { -120, 108 }, { -150, 60 } }, { w = 22, { -120, 108 }, { -120, 20 }, { -30, -90 }, { 90, -60 }, { 150, 70 } } }, soil = { { -120, 60, 34 }, { -66, 60, 40 }, { 44, 46, 34 }, { -68, -34, 32 } } },
      decor = { { "outskirt.fence_run_b", -196, -40, 90, 1 }, { "original2.stone_bench", 150, 100, 250, 1 }, { "original2.stone_bench", 166, 40, 280, 0.9 }, { "salvage.lanterns", 100, 134, 20, 1 }, { "original2.rope_coil", -150, 34, 0, 1, solid = false }, { "original3.workbench", -176, 20, 90, 0.9 },
        { "original3.fallen_log", -30, -128, 100, 0.9 }, { "camp1.banner", 176, 0, 270, 0.9 }, { "crowns.crate", -166, -4, 20, 1 } },
      groves = { { 40, -130, 70, 9, { "desert.rock_shards", "original3.dry_grass", "desert.boulder_f" }, { 0.5, 1.0 }, gap = 26 }, { -160, 150, 60, 9, { "original.desert_shrub", "original3.dry_grass", "original3.prickly_pear" }, { 0.8, 1.3 }, solid = false }, { 170, 150, 50, 7, { "original3.dry_grass", "desert.stone_c" }, { 0.7, 1.2 }, solid = false } },
      jump = {
        blocks = { { id = "a", u = -120, v = 60, w = 32, d = 32, h = 22, piece = "roadkit.jump_step" }, { id = "b", u = -66, v = 60, w = 40, d = 60, h = 40, piece = "roadkit.jump_pier" },
          { id = "c", u = -8, v = 78, r = 12, h = 54, piece = "roadkit.jump_pillar" }, { id = "d", u = 44, v = 46, r = 22, h = 72, piece = "roadkit.jump_lookout" },
          { id = "e", u = 44, v = -22, r = 12, h = 54, piece = "roadkit.jump_pillar" }, { id = "f", u = -10, v = -50, r = 12, h = 54, piece = "roadkit.jump_pillar" }, { id = "g", u = -68, v = -34, r = 22, h = 72, piece = "roadkit.jump_lookout" } },
        signs = { { id = "rk_r1_posts_sign", u = -170, v = 96, look = "roadkit.r1_posts_sign", piece = "original3.signpost_old", face = 0 } },
        markers = { { u = -150, v = 60, face = 90 } }, area = { u = -10, v = 14, r = 210 } },
      course = { start = "a", goal = "g", par = 24, item = 65, n = 1 } },
    { id = "rk_r1_verge", title = "BEHIND THE VERGE FALLS", x = -340, z = 3500, r = 60, secret = true, mouths = { { id = "rk_r1_verge_in", fall = "r1_verge_falls", room = "plus:rk_r1_verge" } } },
    { id = "rk_r1_tarn", title = "STILL TARN", x = 2850, z = 3300, r = 330,
      ground = { pools = { "rk_r1_tarn" }, green = true, r = 330, cover = 1.9, ways = { { w = 30, { -330, 110 }, { -290, 96 }, { -262, 84 }, { -236, 90 } }, { w = 20, { -262, 84 }, { -266, -10 }, { -230, -130 }, { -120, -240 } } }, soil = { { -276, 100, 26 } } },
      decor = { { "original2.rowboat", -262, 132, 60, 1 }, { "original2.net_rack", -300, 60, 80, 0.8 }, { "original3.lantern_post", -286, 128, 90, 1 }, { "original3.ruin_column", 4, -26, 0, 0.75 }, { "original3.ruin_column", 26, -6, 40, 0.55 }, { "original3.ruin_column", -24, -10, 80, 0.45 }, { "original3.lantern_post", 10, 8, 200, 0.8 },
        { "original.lily_pads", -120, 90, 0, 1.2, solid = false }, { "original.lily_pads", 110, -96, 90, 1.0, solid = false }, { "original.lily_pads", 60, 140, 40, 0.9, solid = false }, { "original3.fallen_log", 214, 110, 30, 1.1 } },
      groves = { { 40, 24, 24, 5, { "original.reeds", "original3.dry_grass", "mt_battle.fern_a" }, { 0.8, 1.1 }, solid = false, gap = 12 }, { -40, 34, 20, 4, { "original.reeds", "mt_battle.fern_b" }, { 0.8, 1.2 }, solid = false, gap = 12 }, { 14, -30, 26, 4, { "roadkit.talus_green_b", "mt_battle.bush_a", "original.palm_short" }, { 0.4, 0.8 }, gap = 16 },
        { 0, 0, 262, 30, { "original.reeds", "original.reeds", "mt_battle.fern_cluster_a", "mt_battle.leaf_plant" }, { 0.8, 1.35 }, solid = false, ring = 212, gap = 20 }, { -270, -30, 60, 9, { "original.reeds", "mt_battle.fern_cluster_a" }, { 0.8, 1.3 }, solid = false }, { 200, -190, 70, 8, { "original3.orre_oak", "mt_battle.bush_a", "mt_battle.fern_cluster_b" }, { 0.8, 1.1 } } },
      finds = { { id = "rk_r1_tarn_f1", dx = -8, dz = 14, item = 209, n = 1 } }, -- MYSTIC WATER, on the island (SURF)
      obstacles = { { id = "rk_r1_tarn_sign", kind = "sign", dx = -262, dz = 60, piece = "original3.signpost_old", look = "roadkit.tarn_sign", uxHint = { icon = "clue" } } } },
    { id = "rk_r1_camp", title = "THE DRY CAMP", x = -2700, z = 5600, r = 200,
      ground = { base = 0.6, r = 190, cover = 1.2, ways = { { w = 32, { 190, 90 }, { 110, 66 }, { 44, 40 } }, { w = 20, { 44, 40 }, { -40, 40 }, { -90, 60 } } }, soil = { { 40, 12, 72 }, { -62, 22, 34 } } },
      decor = { { "original.camp_tent", 0, -46, 200, 1.1 }, { "crowns.ridgetent", 100, 6, 300, 0.95 }, { "original.campfire", 44, 34, 0, 1 }, { "original3.fallen_log", 76, 52, 40, 0.8 }, { "original2.stone_bench", 26, 66, 170, 0.8 }, { "outskirt.wagon_wheel", -30, -38, 20, 1 }, { "original3.workbench", -58, 14, 80, 0.9 },
        { "original3.lantern_post", 76, -36, 200, 1 }, { "crowns.crate", -34, 4, 10, 1 }, { "crowns.crate", -44, -8, 50, 0.85 }, { "original2.rope_coil", -20, 14, 0, 0.8, solid = false }, { "offroad1.dead_tree", -120, 70, 20, 1.15 }, { "pg15.dry_well", 130, 80, 0, 0.8 } },
      groves = { { -110, -60, 70, 8, { "desert.boulder_f", "desert.rock_shards", "original3.dry_grass" }, { 0.5, 1.0 } }, { 130, -70, 60, 6, { "original.desert_shrub", "original3.dry_grass" }, { 0.9, 1.3 }, solid = false } },
      finds = { { id = "rk_r1_camp_f1", dx = -70, dz = 34, item = 22, n = 2 } },
      obstacles = { { id = "rk_r1_diary", kind = "sign", dx = 10, dz = 20, piece = "original2.produce_crates", scale = 0.4, look = "roadkit.r1_diary", uxHint = { icon = "clue" } } } },
    { id = "rk_r1_giant", title = "THE OLD GIANT", x = 3050, z = 6900, r = 240,
      ground = { base = 0.7, r = 230, cover = 1.2, ways = { { w = 26, { -230, 20 }, { -110, 30 }, { -30, 44 }, { 30, 96 } } }, soil = { { 0, 0, 60 }, { 60, 64, 54 } }, wet = { { 70, 20, 24 } }, grass = { { 84, 10, 34 } } },
      decor = { { "original3.bones", -20, -10, 110, 3.4 }, { "fossil1.fossil_ribs", 74, 70, 200, 2.3 }, { "original3.bones", -44, 74, 60, 1.3, solid = false }, { "original3.bones", 96, -30, 150, 0.9, solid = false }, { "roadkit.talus_sand_a", -120, 30, 60, 1.1 }, { "roadkit.talus_red_b", 130, 100, 240, 1.2 },
        { "desert.hoodoo_b", -80, -110, 30, 0.8 }, { "original3.signpost_old", -150, 50, 270, 1 }, { "original3.lantern_post", -134, 6, 90, 0.9 } },
      groves = { { 90, 0, 60, 9, { "original3.dry_grass", "original.desert_shrub" }, { 0.8, 1.3 }, solid = false, gap = 18 }, { -70, -80, 70, 8, { "desert.rock_shards", "original3.dry_grass", "original3.cactus_barrel" }, { 0.5, 1.1 } } },
      finds = { { id = "rk_r1_giant_f1", dx = 24, dz = 88, item = 103, n = 1, hidden = true } } },
    { id = "rk_r1_oasis", title = "THIN PALMS", x = 2900, z = 19000, r = 200,
      ground = { r = 200, cover = 1.9, wet = { { 4, 30, 40 } }, grass = { { 0, 14, 96 }, { 70, -40, 40 } }, ways = { { w = 26, { -190, -40 }, { -90, -34 }, { 0, -30 }, { 66, -12 } } }, soil = { { 78, -58, 26 } } },
      decor = { { "phenac.palm", -46, 6, 0, 1.25 }, { "phenac.palm", 38, 58, 120, 1.05 }, { "original.palm_short", 30, -56, 0, 1.3 }, { "original.palm_short", 60, 34, 70, 1.1 }, { "original.palm_short", -66, 46, 170, 1.0 }, { "original.reeds", 14, 40, 0, 0.8, solid = false }, { "original.reeds", -14, 34, 80, 0.7, solid = false },
        { "pg15.dry_well", 82, -62, 200, 0.8 }, { "original3.fallen_log", -30, -64, 70, 0.8 }, { "original3.lantern_post", 46, -34, 180, 0.9 }, { "crowns.dometent", -96, -84, 60, 0.85 } },
      groves = { { 2, 20, 90, 18, { "original3.dry_grass", "original3.dry_grass", "mt_battle.leaf_plant", "original.desert_shrub", "mt_battle.sprout" }, { 0.7, 1.2 }, solid = false, ring = 36, gap = 16 }, { -100, 70, 50, 6, { "desert.boulder_g", "desert.rock_shards", "original.desert_shrub" }, { 0.6, 1.0 } } },
      npcs = { { id = "rk_r1_ilse", char = 93, dx = 0, dz = -20, f = 180, trainer = "roadkit.r1_ilse", sight = 50, name = "roadkit.r1_ilse_name", optional = true } },
      finds = { { id = "rk_r1_oasis_f1", dx = 60, dz = 0, item = 205, n = 1 } } }, -- MIRACLE SEED
  },
  rooms = {
    -- behind the Verge Falls: wet rock, a stolen load, JORUN's lost friend
    ["plus:rk_r1_verge"] = {
      title = "VERGE HOLLOW", gate = "rk_r1_verge_in", donor = "plus:r5_grotto", look = "wet", damp = true, seed = 71,
      shape = { chambers = { { 0, 128, 66 }, { -40, -40, 80 }, { 70, -130, 54 } }, paths = { { pts = { { 0, 130 }, { -30, 20 }, { -40, -40 } }, w = 54 }, { pts = { { -20, -60 }, { 40, -100 }, { 70, -130 } }, w = 44 } },
        nooks = { { 56, 150, 24 }, { -110, -70, 26 } } },
      obstacles = { { id = "rk_r1_verge_pool", kind = "water", x = 10, y = 0, z = -14, r = 24, chan = { 15, 18 } }, { id = "rk_r1_verge_note", kind = "sign", x = -84, y = 0, z = -66, piece = "original2.produce_crates", scale = 0.45, look = "roadkit.verge_note", uxHint = { icon = "clue" } } },
      finds = { { id = "rk_r1_verge_f1", x = -96, z = -40, item = TM(41), n = 1 }, { id = "rk_r1_verge_f2", x = 50, z = 150, item = 107, hidden = true } }, -- TM41 TORMENT
      triggers = { { id = "rk_r1_hopp", x = 74, y = 0, z = -112, w = 50, d = 26, h = 40, script = "rk1.friend", when = { all = { { flag = "rk1.asked" }, { flag = "rk1.home", is = false } } }, uxHint = "clue" } },
      legendShow = { species = 187, x = 76, y = 0, z = -142, f = 0, h = 14, bob = 2, when = { all = { { flag = "rk1.home", is = false } } } }, -- HOPPIP
      zones = { { id = "rk_r1_verge_wild", x = -40, z = -40, w = 110, d = 90, table = "roadkit.r1_verge", rate = 0.1 } },
      landmarks = { { "original2.produce_crates", -104, -96, 20, 0.7 }, { "original2.rope_coil", -76, -104, 0, 0.8 }, { "relic_forest.rock_moss_a", 24, -60, 0, 0.5 }, { "relic_forest.rock_moss_b", 104, -150, 40, 0.5 }, { "mt_battle.fern_cluster_a", 96, -112, 0, 0.8, solid = false }, { "mt_battle.fern_cluster_b", -70, 20, 60, 0.8, solid = false }, { "original.reeds", 40, 100, 0, 0.7, solid = false } },
    },
  },
}
