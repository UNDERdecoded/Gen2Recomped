-- COLOSSEUM+ LEGENDS round 14 room "plus:e8_grounds": THE MESA OBSERVATORY's grounds on top of WATCHTOWER MESA (COLOSSEUM_PLUS.md
-- 9 #9, chapter E8 "Star Watch" and LQ13 "The Wishing Night"). Up the SWITCHBACK from the relay station's yard (plus:i6_yard,
-- I6 - next door at the mesa's foot). A NEW outdoor layout (hm/HmGround `canyon`, shaped by legends/LegendShape: the mesa's
-- top between sandstone outcrops, a raised SKY TERRACE with its steps, the camp's hollow) ASSEMBLED BY REFERENCE: Phenac's
-- desert sand, Pyrite's rock tinted to sandstone, packed dirt for the paths; Cipher lab trucks / crates, the Stand's drums,
-- the disc's desert rocks / hoodoos, lamps. ORIGINAL (library_l14): the OBSERVATORY (sandstone drum, white dome, the open
-- slit), field telescopes, the I6 relay dishes / racks / cliff segments.
-- The way: the switchback's head (south-west) -> the astronomers' CAMP (IDA, OREN - SQ66) -> SIGNALS HAND KADE (Shadow
-- STARMIE) on the path -> the OBSERVATORY's door (shut and barred by VESK's men until the WISHING NIGHT - LQ13 - and the
-- STAR CHART: legends/LegendKeys) -> north-east, the STAR TRAIL's head down the mesa's back (plus:e8_trail). The
-- CARETAKER'S CHEST by the dome opens with SQ37's OBSERVATORY KEY.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }          -- Phenac's desert sand
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }       -- Pyrite's cliff rock (tinted)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }       -- packed dirt (the paths)
local ASKED = { flag = "e8.asked" }
local NIGHT = { flag = "lq13.asked" }
return {
  kind = "room",
  id = "plus:e8_grounds",
  base = "M1_houseA_1F",
  title = "MESA OBSERVATORY",
  -- 1 = up the switchback from the relay yard (south-west); 2 = back up the STAR TRAIL (north-east); 3 = out of the dome's door
  entries = { { -150, 0, 214, 180 }, { 150, 0, -236, 0 }, { 0, 0, -78, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -220, z0 = -300, x1 = 220, z1 = 270,
    camCut = { h = 12 },
    blocks = { { -220, 244, 220, 270 } },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 4, tint = { 178, 142, 112 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { -150, 236 }, { -130, 160 }, { -70, 100 }, { -20, 40 }, { 0, -40 }, { 0, -80 } }, w = 26, lift = 1.0, tint = { 196, 170, 136 } },
        { pts = { { -20, 40 }, { 60, -40 }, { 120, -150 }, { 150, -236 } }, w = 20, lift = 1.0, tint = { 200, 176, 142 } },
        { pts = { { -70, 100 }, { -120, 40 }, { -130, -10 } }, w = 14, lift = 1.0, tint = { 206, 182, 148 } },
      },
      relief = { seed = 141, noise = { amp = 1.4, scale = 46 }, trails = 0.8,
        mounds = { { -180, 120, 34, 30, 9, 10 }, { 180, 140, 36, 28, 10, -20 }, { 190, 0, 30, 36, 8, 0 }, { -190, -150, 34, 40, 9, 0 } },
        flat = { { -150, 214, 26 }, { 150, -236, 24 }, { 0, -78, 30 }, { -110, -10, 34 }, { 40, 20, 24 }, { 90, -90, 20 } },
        shade = { k = 0.3 } } },
    clear = { 0.74, 0.66, 0.56 },
    light = { amb = { 0.62, 0.56, 0.5 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.9, 0.78 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, dirt = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.92, 0.82, 0.7, 0.05 } },
  look = {
    pools = { { -110, -10, 40, c = { 1.0, 0.75, 0.45 }, a = 0.18 }, { 0, -70, 44, c = { 1.0, 0.85, 0.6 }, a = 0.16 }, { 120, -150, 30, c = { 1.0, 0.8, 0.5 }, a = 0.14 } },
    birds = { { -40, -40, 180, 160, n = 3, speed = 0.26, c = { 52, 40, 36 } } },
    dust = { rate = 10, x0 = -220, z0 = -300, x1 = 220, z1 = 270, h = 30, c = { 1.0, 0.9, 0.74 }, a = 0.42, wind = 6 },
    flags = { { -150, 30, -40, w = 16, h = 7, f = 90, c = { 60, 80, 140 }, c2 = { 230, 220, 120 }, wind = 1.2 } },
    mist = { { 0, -150, 90, c = { 0.92, 0.82, 0.66 }, a = 0.08 } },
    grade = { 1.0, 0.9, 0.74, 0.05, vignette = 0.22 },
    glows = { { 0, 116, -150, 8, c = { 1.0, 0.25, 0.2 }, a = 0.6, pulse = 2 },          -- the dome's aviation lamp
      { 0, 70, -120, 22, c = { 0.55, 0.7, 1.0 }, a = 0.35, pulse = 3, when = NIGHT } },  -- the slit's glow on the WISHING NIGHT
  },
  obstacles = {
    { id = "obs_sign", kind = "sign", x = -100, y = 0, z = 190, f = 0, look = "e8.obs_sign", piece = "original3.village_sign" },
    { id = "trail_sign", kind = "sign", x = 120, y = 0, z = -200, f = 0, look = "e8.trail_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e8_ida", char = 31, x = -96, y = 0, z = -24, f = 90, talk = "e8.talk_ida", name = "e8.ida_name", when = { all = { ASKED, { flag = "e8.done", is = false } } } },
    { id = "lq13_ida", char = 31, x = -96, y = 0, z = -24, f = 90, talk = "lq13.talk_ida", name = "e8.ida_name", when = { all = { { flag = "e8.done" }, { flag = "lq13.asked", is = false } } } },
    { id = "sq66_oren", char = 23, x = -150, y = 0, z = 0, f = 90, talk = "sq66.talk_oren", name = "sq66.oren_name", when = ASKED },
    { id = "e8_kade", char = 30, x = 30, y = 0, z = 30, f = 180, trainer = "e8.kade", sight = 60, name = "e8.kade_name", when = ASKED },
  },
  triggers = {
    { id = "e8_grounds_in", x = -150, y = 0, z = 196, w = 40, d = 14, script = "e8.grounds_in", when = ASKED },
    { id = "e8_aid_camp", x = -150, y = 0, z = -40, w = 12, d = 10, script = "e8.first_aid" },
    { id = "e8_dome_shut", x = 0, y = 0, z = -92, w = 30, d = 10, script = "e8.dome_shut", when = { flag = "lq13.asked", is = false } },
    { id = "e8_chest", x = 56, y = 0, z = -106, w = 12, d = 10, script = "e8.chest", uxHint = { icon = "item", spent = { flag = "e8.chest" } } },
    { id = "sq66_lens1", x = 150, y = 0, z = 130, w = 14, d = 12, script = "sq66.l1", when = { flag = "sq66.asked" }, uxHint = { icon = "item", spent = { flag = "sq66.l1" } } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = -154, y = -0.7, z = 160, f = 75, scale = 0.94, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -82, y = 0.9, z = 212, f = 225, scale = 0.95, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = -216, y = -0.8, z = 198, f = 240, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = -78, y = 0.8, z = 175, f = 180, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = -216, y = -1.2, z = 126, f = 255, scale = 0.79, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = -110, y = 0, z = 97, f = 255, scale = 1.01, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -172, y = 0, z = 232, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = -128, y = 0, z = 232, f = 0, solid = false }, -- polishD way-out marker
    -- THE OBSERVATORY (original: library_l14) and its forecourt
    { id = "obs_dome", piece = "legends.obs_dome", x = 0, y = 0, z = -150, f = 0, scale = 1.0 },
    { id = "obs_chest", piece = "legends.trail_box", x = 56, y = 0, z = -118, f = 0, scale = 0.9 },
    { id = "obs_lamp1", piece = "lights.street_lamp", x = -34, y = 0, z = -96, f = 0 },
    { id = "obs_lamp2", piece = "lights.street_lamp", x = 34, y = 0, z = -96, f = 0 },
    { id = "obs_drums", piece = "outskirt.drums_green_trio", x = -60, y = 0, z = -170, f = 20, scale = 0.8 },
    { id = "obs_gen", piece = "outskirt.generator_slab", x = 70, y = 0, z = -170, f = 0, scale = 0.7 },
    { id = "obs_dish1", piece = "legends.relay_dish", x = -150, y = 0, z = -210, f = 30, scale = 1.4 },
    { id = "obs_dish2", piece = "legends.relay_dish", x = 160, y = 0, z = -60, f = 330, scale = 1.1 },
    { id = "obs_rack", piece = "legends.relay_rack", x = 96, y = 0, z = -150, f = 270, scale = 0.9 },
    -- VESK's signals team: their truck and crates by the dome (they hold it)
    { id = "obs_truck", piece = "cipher_lab.cipher_truck", x = 110, y = 0, z = -40, f = 250, scale = 0.7 },
    { id = "obs_crates", piece = "cipher_lab.metal_crates", x = 140, y = 0, z = -100, f = 0, scale = 0.8 },
    { id = "obs_cyl", piece = "cipher_lab.steel_cylinders", x = 90, y = 0, z = -200, f = 0 },
    -- THE ASTRONOMERS' CAMP (west): tents, the fire, field telescopes, a chart table, the rangers' box
    { id = "camp_tent1", piece = "original.camp_tent", x = -170, y = 0, z = -70, f = 80, scale = 1.0 },
    { id = "camp_tent2", piece = "original.camp_tent", x = -180, y = 0, z = 20, f = 100, scale = 0.9 },
    { id = "camp_fire", piece = "original.campfire", x = -120, y = 0, z = -16, f = 0, solid = false },
    { id = "camp_scope1", piece = "legends.scope_small", x = -80, y = 0, z = -60, f = 0 },
    { id = "camp_scope2", piece = "legends.scope_small", x = -60, y = 0, z = 20, f = 330 },
    { id = "camp_table", piece = "original3.workbench", x = -130, y = 0, z = -60, f = 0, scale = 0.8 },
    { id = "camp_aid", piece = "legends.trail_box", x = -150, y = 0, z = -52, f = 0 },
    { id = "camp_crates", piece = "pyrite.crates_low", x = -190, y = 0, z = -30, f = 90, scale = 0.8 },
    { id = "camp_lamp", piece = "original3.lantern_post", x = -100, y = 0, z = 40, f = 0 },
    -- the mesa's top: sandstone, hoodoos, desert rocks, scrub (the rim and the outcrops)
    { id = "gw_w0", piece = "legends.mesa_wall", x = -214, y = 0, z = -240, f = 90, scale = 1.0, solid = false },
    { id = "gw_w1", piece = "legends.mesa_wall", x = -214, y = 0, z = -130, f = 90, scale = 1.0, solid = false },
    { id = "ge_w0", piece = "legends.mesa_wall", x = 214, y = 0, z = 40, f = 270, scale = 1.0, solid = false },
    { id = "ge_w1", piece = "legends.mesa_wall", x = 214, y = 0, z = 150, f = 270, scale = 1.0, solid = false },
    { id = "gn_w0", piece = "legends.mesa_wall", x = -100, y = 0, z = -294, f = 0, scale = 1.0, solid = false },
    { id = "gn_w1", piece = "legends.mesa_wall", x = 0, y = 0, z = -294, f = 0, scale = 1.0, solid = false },
    { id = "g_hoodoo1", piece = "desert.hoodoo_a", x = 190, y = 0, z = 100, f = 0, scale = 1.1 },
    { id = "g_hoodoo2", piece = "desert.hoodoo_pair", x = -196, y = 0, z = 140, f = 0, scale = 0.9 },
    { id = "g_mush", piece = "desert.mushroom_rock", x = 80, y = 0, z = 140, f = 30, scale = 0.8 },
    { id = "g_rock1", piece = "desert.rock_cluster", x = 30, y = 0, z = 200, f = 0 },
    { id = "g_rock2", piece = "desert.rock_blocks", x = 120, y = 0, z = 40, f = 20, scale = 0.7 },
    { id = "g_rock3", piece = "desert.rock_trio", x = -40, y = 0, z = 120, f = 0 },
    { id = "g_rock4", piece = "desert.rock_split", x = 160, y = 0, z = -150, f = 0 },
    { id = "g_shrub1", piece = "original.desert_shrub", x = -60, y = 0, z = 170, f = 0, solid = false },
    { id = "g_shrub2", piece = "original.desert_shrub", x = 60, y = 0, z = 90, f = 0, solid = false },
    { id = "g_cact1", piece = "original3.cactus_saguaro", x = 100, y = 0, z = 200, f = 0 },
    { id = "g_cact2", piece = "original3.prickly_pear", x = -20, y = 0, z = 70, f = 0, solid = false },
    { id = "g_grass1", piece = "original3.dry_grass", x = -100, y = 0, z = 140, f = 0, solid = false },
    { id = "g_grass2", piece = "original3.dry_grass", x = 20, y = 0, z = -20, f = 90, solid = false },
    { id = "g_bones", piece = "original3.bones", x = 140, y = 0, z = 120, f = 70, scale = 0.7, solid = false },
    { id = "g_post", piece = "original.road_gate_post", x = 136, y = 0, z = -246, f = 0 },
  },
  doors = {
    { id = "grounds_out", x = -150, y = 0, z = 238, r = 12, to = { room = "plus:i6_yard", entry = 3 } },
    { id = "to_dome", _bld = "polishD", stepIn = true, look = { room = "D1_out", set = 2, x = 0, y = 0, z = -110.5, f = 0 }, x = 0, y = 0, z = -100, r = 12, to = { room = "plus:lq13_dome", entry = 1 }, when = NIGHT }, -- polishD
    { id = "to_trail", x = 150, y = 0, z = -270, r = 12, to = { room = "plus:e8_trail", entry = 1 } },
  },
  finds = {
    { id = "e8_find_camp", x = -170, y = 0, z = -40, item = 108, n = 2 },               -- STARDUST x2 by the tents -- polishD
    { id = "e8_find_rocks", x = -96, y = 0, z = 150, item = 22, n = 2, hidden = true },     -- SUPER POTION x2 in the rocks (hidden)
  },
  zones = { { id = "e8_grounds_wild", x = 150, y = 0, z = 150, w = 50, d = 60, h = 30, table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.03 } },
}
