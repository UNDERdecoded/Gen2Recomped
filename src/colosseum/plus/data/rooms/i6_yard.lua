-- COLOSSEUM+ LEGENDS round 10 room "plus:i6_yard": THE WATCHTOWER RELAY STATION's YARD (COLOSSEUM_PLUS.md 9 #9, chapter I6
-- "Signal at the Mesa"). In from the station's SERVICE ROAD off R3 The Dust Road (quests/i6.lua roadMark). A walled yard
-- under WATCHTOWER MESA's sandstone cliffs, ASSEMBLED BY REFERENCE: Phenac's desert sand for the floor, Pyrite's cliff rock
-- for the low walls, packed dirt for the service track; the station itself is the Under's building kit (bk_under shell,
-- its door panel) with the disc's girder tower as the MAST behind it; Cipher lab trucks / pipe posts / crates, the Stand's
-- drums and fences. Original: the layout and the cliff segments (legends.mesa_wall / mesa_spur, make_library_models_l10.py)
-- standing along the walls so they read as the mesa's foot.
-- The way: the service track north -> SIGNALS TECH HOLT (Shadow MAREEP, sh64) in front of the station -> the station door
-- (plus:i6_hall). East, behind a rusted catwalk, the LOADING LEDGE where HIKER DUNN is stuck (SQ35: TYPE PUZZLE STEEL);
-- west, the spare-parts bin with the first RELAY FUSE (SQ37).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }          -- Phenac's desert sand
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }       -- Pyrite's cliff rock (tinted)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }       -- packed dirt (the service track)
local ASKED = { flag = "i6.asked" }
return {
  kind = "room",
  id = "plus:i6_yard",
  base = "M1_houseA_1F",
  title = "RELAY STATION YARD",
  -- 1 = in from the service road (south); 2 = out of the station's door
  entries = { { 0, 0, 200, 180 }, { 0, 0, -116, 0 }, { -146, 0, 100, 90 } }, -- legends14: 3 = down the SWITCHBACK from the MESA OBSERVATORY (E8)
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -300, x1 = 200, z1 = 300,
    camCut = { h = 12 }, -- (the loading ledge's walls south of a walk: drawn as low shelves; collision unchanged)
    blocks = { { -200, 230, 200, 300 }, { -200, -300, 200, -232 } },   -- (behind the camera, not walked; and the strip behind the station - the
                                                                     -- POLISH r8 audit: the building hid Wes back there)
    walls = {
      -- the LOADING LEDGE (east): its yard-side wall with the rusted catwalk's gap at z -84..-56, its south / north sides
      { 110, -140, 122, -84, 34 }, { 110, -56, 122, -10, 34 }, { 110, -10, 200, 0, 34 }, { 110, -150, 200, -140, 34 },
    },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 4, tint = { 178, 142, 112 } }, scree = { n = 3, r = 7, h = 5 }, -- (legends r12: the shaped sandstone a shade darker than the sand, so the berms read)
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 236 }, { -8, 160 }, { 6, 80 }, { 0, 0 }, { 0, -110 }, { 0, -156 } }, w = 30, lift = 1.0, tint = { 196, 170, 136 } },
        { pts = { { 4, 60 }, { 60, 40 }, { 96, -40 } }, w = 12, lift = 1.0, tint = { 206, 182, 148 } },
      },
      relief = { seed = 61, noise = { amp = 1.4, scale = 46 }, trails = 0.8,
        mounds = { --[[l11]]{ -161, -70, 31, 39, 9, 9 }, { 172, 172, 33, 39, 11, 2 }, --[[/l11]]{ -150, 170, 40, 22, 10, 20 }, { 150, 180, 36, 20, 8, -15 }, { -160, -60, 30, 40, 8, 0 }, { 160, 100, 26, 20, 6, 0 } },
        flat = { { 0, 200, 26 }, { 50, 186, 12 }, { 0, 40, 30 }, { 0, -110, 40 }, { -140, 60, 20 }, { 160, -70, 30 }, { 96, -70, 18 }, { 30, 196, 14 } },
        shade = { k = 0.3 } } },
    clear = { 0.78, 0.66, 0.5 },
    light = { amb = { 0.62, 0.56, 0.48 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.9, 0.76 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, dirt = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.96, 0.84, 0.66, 0.05 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -105, 17, 22, 18, 101, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { -141, -138, 13, 12, 90, kind = "blot", c = { 120, 86, 52 }, a = 0.53 },
      { -27, 240, 10, 7, 144, kind = "pebbles", c = { 120, 86, 52 }, a = 0.68 },
      { 90, -123, 29, 22, 344, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { 46, -231, 24, 15, 26, kind = "cracks", c = { 120, 86, 52 }, a = 0.20 },
      { 168, -94, 22, 20, 51, kind = "blot", c = { 120, 86, 52 }, a = 0.49 },
      { -143, 67, 15, 10, 86, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { 156, -18, 8, 7, 129, kind = "pebbles", c = { 120, 86, 52 }, a = 0.58 },
      { 105, 111, 28, 26, 228, kind = "blot", c = { 120, 86, 52 }, a = 0.63 },
      { 0, -222, 16, 13, 132, kind = "pebbles", c = { 120, 86, 52 }, a = 0.51 },
      { 169, -125, 22, 14, 38, kind = "cracks", c = { 120, 86, 52 }, a = 0.23 },
      { -147, 246, 22, 19, 215, kind = "blot", c = { 120, 86, 52 }, a = 0.52 },
      { 10, -126, 10, 8, 20, kind = "pebbles", c = { 120, 86, 52 }, a = 0.48 },
      { 147, 181, 15, 9, 212, kind = "pebbles", c = { 120, 86, 52 }, a = 0.62 },
      { -37, -128, 28, 27, 271, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { -50, 165, 10, 8, 278, kind = "pebbles", c = { 120, 86, 52 }, a = 0.58 },
      { 179, -146, 23, 20, 306, kind = "cracks", c = { 120, 86, 52 }, a = 0.20 },
      { 43, -269, 8, 7, 252, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { -166, -107, 13, 11, 344, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { -121, 128, 21, 15, 329, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { 177, 104, 27, 26, 117, kind = "cracks", c = { 120, 86, 52 }, a = 0.24 },
      { -145, -127, 30, 23, 78, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { 44, -140, 14, 10, 183, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { -102, 31, 25, 17, 240, kind = "blot", c = { 120, 86, 52 }, a = 0.52 },
      { 101, -136, 9, 6, 300, kind = "pebbles", c = { 120, 86, 52 }, a = 0.54 },
      { 22, -14, 28, 19, 356, kind = "blot", c = { 120, 86, 52 }, a = 0.47 },
      { 17, 135, 20, 14, 336, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { 58, 151, 15, 10, 275, kind = "blot", c = { 120, 86, 52 }, a = 0.49 },
      { 16, 193, 13, 11, 31, kind = "pebbles", c = { 120, 86, 52 }, a = 0.55 },
      { 125, 21, 8, 8, 147, kind = "pebbles", c = { 120, 86, 52 }, a = 0.48 },
      { -173, 120, 12, 9, 352, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -90, -229, 29, 21, 217, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { 29, 265, 12, 11, 225, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -24, -207, 12, 9, 334, kind = "pebbles", c = { 120, 86, 52 }, a = 0.57 },
      { 29, 174, 15, 12, 118, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { -42, -81, 14, 10, 131, kind = "pebbles", c = { 120, 86, 52 }, a = 0.52 },
      { -142, -95, 15, 10, 97, kind = "pebbles", c = { 120, 86, 52 }, a = 0.52 },
      { -144, 200, 19, 16, 117, kind = "cracks", c = { 120, 86, 52 }, a = 0.29 },
      { -114, 64, 23, 19, 316, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { 174, 105, 11, 7, 64, kind = "blot", c = { 120, 86, 52 }, a = 0.64 },
      { -3, -33, 13, 10, 3, kind = "pebbles", c = { 120, 86, 52 }, a = 0.59 },
      { -47, 238, 18, 15, 210, kind = "blot", c = { 120, 86, 52 }, a = 0.47 },
      { 114, -82, 24, 19, 122, kind = "cracks", c = { 120, 86, 52 }, a = 0.23 },
      { 35, 224, 24, 23, 137, kind = "blot", c = { 120, 86, 52 }, a = 0.63 },
      { -102, -237, 20, 15, 153, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { 93, 112, 12, 9, 308, kind = "pebbles", c = { 120, 86, 52 }, a = 0.47 },
      { -153, -251, 9, 8, 349, kind = "pebbles", c = { 120, 86, 52 }, a = 0.69 },
      { 140, -6, 11, 7, 186, kind = "blot", c = { 120, 86, 52 }, a = 0.63 },
      { 17, 76, 14, 9, 189, kind = "blot", c = { 120, 86, 52 }, a = 0.52 },
      { -24, -62, 19, 17, 349, kind = "blot", c = { 120, 86, 52 }, a = 0.61 },
      { -11, -121, 23, 17, 222, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { -2, -174, 11, 8, 39, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { -118, -222, 16, 12, 169, kind = "pebbles", c = { 120, 86, 52 }, a = 0.69 },
      { 86, 40, 25, 16, 15, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { -142, 232, 12, 11, 117, kind = "pebbles", c = { 120, 86, 52 }, a = 0.45 },
      { 132, -126, 24, 24, 109, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { -22, 100, 26, 16, 137, kind = "blot", c = { 120, 86, 52 }, a = 0.55 },
      { -4, 198, 14, 38, 174, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -1, 120, 14, 41, -170, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 3, 40, 14, 40, 176, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -55, 14, 55, -180, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -133, 14, 23, -180, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { -40, 124, 40, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { 40, -36, 40, c = { 1.0, 0.8, 0.5 }, a = 0.16 } }, -- l11gen: lamp light on the ground
    birds = { { -94, -120, 130, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { -26, 60, 160, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -300, x1 = 200, z1 = 300, h = 34, c = { 1.0, 0.9, 0.72 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    flags = { { 90, 150, -262, w = 22, h = 9, f = 90, c = { 60, 60, 70 }, c2 = { 190, 40, 40 }, wind = 1.4 }, { 66, 40, -160, w = 14, h = 7, f = 90, c = { 200, 160, 40 }, wind = 1.0 } }, -- l11gen: cloth in the wind
    mist = { { 0, 120, 70, c = { 0.92, 0.8, 0.62 }, a = 0.1 } },
    grade = { 1.0, 0.88, 0.7, 0.05, vignette = 0.22 },
    glows = { { 90, 150, -262, 10, c = { 1.0, 0.25, 0.2 }, a = 0.6, pulse = 2, when = { flag = "i6.cut", is = false } } }, -- the mast's warning lamp
  },
  buildings = {
    -- THE RELAY STATION: the Under's building kit (bk_under shell_hall) - its door faces the camera
    { id = "i6_station", style = "under", kit = "shell_hall", x = 0, z = -196, f = 0, w = 150, d = 64,
      door = { at = 0, to = { room = "plus:i6_hall", entry = 1 }, back = 2 },
      parts = {
        { piece = "lights.wall_lamp_round", x = -24, y = 30, z = 33, f = 0 }, { piece = "lights.wall_lamp_round", x = 24, y = 30, z = 33, f = 0 },
        { piece = "cipher_lab.pipe_post_a", x = -66, z = 36, f = 0 }, { piece = "cipher_lab.pipe_post_b", x = 66, z = 36, f = 0 },
      } },
  },
  obstacles = {
    -- SQ35: the rusted CATWALK to the loading ledge (TYPE PUZZLE: STEEL - a plate braced across; the loan POKeMON otherwise)
    { id = "sq35_plate", kind = "type", thing = "metal_plate", x = 116, y = 0, z = -70, f = 90, w = 28, d = 14, flag = "sq35.plate",
      look = "i6.plate_look", hint = "i6.plate_hint", solvedLine = "i6.plate_solved", doneLook = "i6.plate_done" },
    { id = "station_sign", kind = "sign", x = -44, y = 0, z = -120, f = 0, look = "i6.station_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i6_holt", char = 30, x = 0, y = 0, z = 20, f = 0, trainer = "i6.holt", sight = 60, name = "i6.holt_name" },
    { id = "sq35_dunn", char = 12, x = 164, y = 0, z = -70, f = 270, talk = "sq35.talk_dunn", name = "sq35.dunn_name", when = { flag = "sq35.done", is = false } },
  },
  triggers = {
    { id = "i6_yard_in", x = 0, y = 0, z = 186, w = 40, d = 14, script = "i6.yard" },
    { id = "i6_aid_yard", x = 48, y = 0, z = 186, w = 10, d = 8, script = "i6.first_aid" },
    { id = "sq35_call", x = 92, y = 0, z = -70, w = 14, d = 40, script = "sq35.call", when = { all = { ASKED, { flag = "sq35.asked", is = false } } } },
    { id = "sq37_bin", x = -140, y = 0, z = 60, w = 16, d = 14, script = "sq37.f1", when = ASKED },
    { id = "e8_switch_shut", x = -170, y = 0, z = 80, w = 10, d = 30, script = "e8.switch_shut", when = { flag = "e8.asked", is = false } }, -- legends14 (E8)
  },
  zones = { { id = "i6_yard_wild", x = -150, y = 0, z = 150, w = 40, d = 60, h = 30, table = "dex_roads.r3_sand", rate = 0.03 } },
  props = {
    { id = "l11_1", piece = "original3.dry_grass", x = -29, y = 0, z = 177, f = 265, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_2", piece = "original.desert_shrub", x = 17, y = 0, z = 157, f = 355, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_3", piece = "desert.stone_c", x = -28, y = 0, z = 149, f = 10, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_4", piece = "original3.dry_grass", x = 17, y = 0, z = 131, f = 337, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_5", piece = "original3.dry_grass", x = -27, y = 0, z = 123, f = 265, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_6", piece = "original3.dry_grass", x = 22, y = 0, z = 112, f = 171, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "original3.dry_grass", x = -18, y = 0, z = 83, f = 312, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_8", piece = "desert.stone_c", x = 29, y = 0, z = 67, f = 59, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_9", piece = "desert.stone_c", x = 21, y = 0, z = 23, f = 68, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_10", piece = "original3.dry_grass", x = 18, y = 0, z = -28, f = 109, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_11", piece = "desert.stone_b", x = -26, y = 0, z = -28, f = 92, scale = 0.99, solid = false }, -- l11gen
    { id = "l11_12", piece = "original3.dry_grass", x = -23, y = 0, z = -54, f = 334, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_13", piece = "original3.dry_grass", x = -20, y = 0, z = -76, f = 206, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_14", piece = "desert.stone_c", x = 38, y = 0, z = 64, f = 118, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_15", piece = "desert.stone_b", x = 48, y = 0, z = 33, f = 163, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_16", piece = "original3.dry_grass", x = 76, y = 0, z = 36, f = 166, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_17", piece = "original3.dry_grass", x = 49, y = 0, z = 24, f = 117, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_18", piece = "original3.dry_grass", x = 81, y = 0, z = 17, f = 151, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_19", piece = "original3.dry_grass", x = 63, y = 0, z = 9, f = 310, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_20", piece = "original3.dry_grass", x = 95, y = 0, z = -7, f = 209, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_21", piece = "desert.stone_c", x = 83, y = 0, z = -40, f = 155, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_22", piece = "outskirt.drums_green_trio", x = -151, y = 0, z = -205, f = 288, scale = 0.84 }, -- l11gen
    { id = "l11_23", piece = "pyrite.barrel_lying", x = -132, y = 0, z = -202, f = 178, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_24", piece = "outskirt.drum_green", x = -88, y = 0, z = -95, f = 206, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_25", piece = "desert.stone_a", x = -91, y = 0, z = -86, f = 274, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_26", piece = "desert.stone_b", x = -65, y = 0, z = 23, f = 282, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_27", piece = "original3.dry_grass", x = -57, y = 0, z = 18, f = 12, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_28", piece = "original2.rope_coil", x = -94, y = 0, z = 89, f = 351, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_29", piece = "original3.dry_grass", x = -87, y = 0, z = 82, f = 323, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_30", piece = "original3.prickly_pear", x = 131, y = 0, z = 66, f = 189, scale = 0.83 }, -- l11gen
    { id = "l11_31", piece = "original3.cactus_barrel", x = 140, y = 0, z = 61, f = 50, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_32", piece = "pyrite.crates_low", x = 134, y = 0, z = 138, f = 91, scale = 0.73 }, -- l11gen
    { id = "l11_33", piece = "pyrite.crates_low", x = 135, y = 0, z = 174, f = 44, scale = 0.80 }, -- l11gen
    { id = "l11_34", piece = "original2.scrap_pile", x = 126, y = 0, z = -131, f = 237, scale = 0.46, solid = false }, -- l11gen
    { id = "l11_35", piece = "original2.scrap_pile", x = 106, y = 0, z = -131, f = 107, scale = 0.59, solid = false }, -- l11gen
    { id = "l11_36", piece = "original2.scrap_pile", x = 126, y = 0, z = -28, f = 256, scale = 0.51, solid = false }, -- l11gen
    { id = "l11_37", piece = "pyrite.crates_red_teal", x = 149, y = 0, z = 7, f = 283, scale = 0.64 }, -- l11gen
    { id = "l11_38", piece = "pyrite.crates_red_teal", x = 149, y = 0, z = -17, f = 331, scale = 0.57 }, -- l11gen
    { id = "l11_39", piece = "pyrite.crate_stack_a", x = 169, y = 0, z = 6, f = 150, scale = 0.63 }, -- l11gen
    { id = "l11_40", piece = "pyrite.barrel_group", x = 169, y = 0, z = -16, f = 267, scale = 0.57 }, -- l11gen
    { id = "l11_41", piece = "original2.scrap_pile", x = 122, y = 0, z = -155, f = 296, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_42", piece = "pyrite.barrel_group", x = 146, y = 0, z = -134, f = 191, scale = 0.56 }, -- l11gen
    { id = "l11_43", piece = "desert.rock_cluster", x = 146, y = 0, z = -159, f = 59, scale = 0.57 }, -- l11gen
    { id = "l11_44", piece = "pyrite.crates_red_teal", x = 167, y = 0, z = -133, f = 217, scale = 0.67 }, -- l11gen
    { id = "l11_45", piece = "pyrite.barrel_group", x = 167, y = 0, z = -156, f = 84, scale = 0.50 }, -- l11gen
    { id = "l11_46", piece = "outskirt.crate_weathered_b", x = -177, y = 0, z = -145, f = 341, scale = 0.60 }, -- l11gen
    { id = "l11_47", piece = "original3.dry_grass", x = -160, y = 0, z = -170, f = 204, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_48", piece = "desert.stone_a", x = -149, y = 0, z = -146, f = 98, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_49", piece = "outskirt.drums_green_trio", x = -173, y = 0, z = -100, f = 208, scale = 0.60 }, -- l11gen
    { id = "l11_50", piece = "pyrite.barrel_lying", x = -185, y = 0, z = -104, f = 177, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_51", piece = "original2.rope_coil", x = -185, y = 0, z = -92, f = 283, scale = 0.97 }, -- l11gen
    { id = "l11_52", piece = "pyrite.crates_red_teal", x = -156, y = 0, z = -47, f = 308, scale = 0.60 }, -- l11gen
    { id = "l11_53", piece = "desert.rock_cluster", x = -177, y = 0, z = 8, f = 202, scale = 1.00 }, -- l11gen
    { id = "l11_54", piece = "desert.stone_b", x = -149, y = 0, z = 14, f = 300, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_55", piece = "desert.boulder_b", x = 156, y = 0, z = -37, f = 126, scale = 0.82 }, -- l11gen
    { id = "l11_56", piece = "desert.stone_c", x = 142, y = 0, z = -31, f = 37, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_57", piece = "desert.rock_pair_low", x = 166, y = 0, z = 59, f = 349, scale = 0.60 }, -- l11gen
    { id = "l11_58", piece = "original3.dry_grass", x = 176, y = 0, z = 61, f = 257, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_59", piece = "desert.stone_c", x = 174, y = 0, z = 65, f = 270, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_60", piece = "pyrite.crate_stack_a", x = 161, y = 0, z = 107, f = 235, scale = 0.81 }, -- l11gen
    { id = "l11_61", piece = "outskirt.drum_green", x = 165, y = 0, z = 91, f = 64, scale = 0.80 }, -- l11gen
    -- legends r10: CLIFF SEGMENTS + BUTTRESSES (original models, data/models/library_l10.lua) along the walls: the mesa's foot
    { id = "yw_w0", piece = "legends.mesa_wall", x = -194, y = 0, z = -247, f = 89, scale = 1.06, solid = false },
    { id = "yw_w1", piece = "legends.mesa_wall", x = -194, y = 0, z = -141, f = 90, scale = 1.06, solid = false },
    { id = "yw_w2", piece = "legends.mesa_wall", x = -194, y = 0, z = -35, f = 89, scale = 1.06, solid = false },
    { id = "yw_w3", piece = "legends.mesa_wall", x = -194, y = 0, z = 71, f = 92, scale = 1.06, solid = false },
    { id = "yw_w4", piece = "legends.mesa_wall", x = -194, y = 0, z = 177, f = 90, scale = 1.06, solid = false },
    { id = "yw_s5", piece = "legends.mesa_spur", x = -196, y = 0, z = -196, f = 106, scale = 0.96, solid = false },
    { id = "yw_s6", piece = "legends.mesa_spur", x = -196, y = 0, z = 22, f = 97, scale = 0.83, solid = false },
    { id = "ye_w0", piece = "legends.mesa_wall", x = 194, y = 0, z = -247, f = 269, scale = 1.06, solid = false },
    { id = "ye_w1", piece = "legends.mesa_wall", x = 194, y = 0, z = -141, f = 268, scale = 1.06, solid = false },
    { id = "ye_w2", piece = "legends.mesa_wall", x = 194, y = 0, z = -35, f = 272, scale = 1.06, solid = false },
    { id = "ye_w3", piece = "legends.mesa_wall", x = 194, y = 0, z = 71, f = 267, scale = 1.06, solid = false },
    { id = "ye_w4", piece = "legends.mesa_wall", x = 194, y = 0, z = 177, f = 272, scale = 1.06, solid = false },
    { id = "ye_s5", piece = "legends.mesa_spur", x = 196, y = 0, z = -198, f = 262, scale = 0.93, solid = false },
    { id = "ye_s6", piece = "legends.mesa_spur", x = 196, y = 0, z = 20, f = 270, scale = 0.91, solid = false },
    { id = "yn_w0", piece = "legends.mesa_wall", x = -150, y = 0, z = -294, f = 1, scale = 1.00, solid = false },
    { id = "yn_w1", piece = "legends.mesa_wall", x = -50, y = 0, z = -294, f = 1, scale = 1.00, solid = false },
    { id = "yn_w2", piece = "legends.mesa_wall", x = 50, y = 0, z = -294, f = -2, scale = 1.00, solid = false },
    { id = "yn_w3", piece = "legends.mesa_wall", x = 150, y = 0, z = -294, f = -1, scale = 1.00, solid = false },
    { id = "y_aid", piece = "legends.trail_box", x = 64, y = 0, z = 186, f = 0 },
    -- THE MAST behind the station (the Under's girder tower by reference), a dish on the station's roof
    { id = "y_mast", piece = "under.girder_tower", x = 90, y = 0, z = -262, f = 0, scale = 1.4, solid = false },
    { id = "y_dish1", piece = "legends.relay_dish", x = -110, y = 0, z = -250, f = 20, scale = 1.6, solid = false },
    { id = "y_dish2", piece = "legends.relay_dish", x = 150, y = 0, z = -200, f = 340, scale = 1.2 },
    -- the yard: Cipher's truck, cable drums, crates, the parts bin (SQ37), fences, lamps
    { id = "y_truck", piece = "cipher_lab.cipher_truck", x = -120, y = 0, z = -60, f = 80, scale = 0.7 },
    { id = "y_crates", piece = "cipher_lab.metal_crates", x = -150, y = 0, z = -120, f = 0, scale = 0.8 },
    { id = "y_cyl", piece = "cipher_lab.steel_cylinders", x = 70, y = 0, z = -130, f = 0 },
    { id = "y_bin", piece = "pyrite.crates_barrel", x = -150, y = 0, z = 48, f = 90, scale = 0.7 },
    { id = "y_drums", piece = "outskirt.drums_green_trio", x = -160, y = 0, z = 100, f = 0 },
    { id = "y_spool", piece = "outskirt.wagon_wheel", x = 70, y = 0, z = 100, f = 40, scale = 0.7, solid = false },
    { id = "y_gen", piece = "outskirt.generator_slab", x = -70, y = 0, z = -130, f = 0, scale = 0.8 },
    { id = "y_lamp1", piece = "lights.street_lamp", x = -40, y = 0, z = 120, f = 0 },
    { id = "y_lamp2", piece = "lights.street_lamp", x = 40, y = 0, z = -40, f = 0 },
    { id = "y_fence1", piece = "outskirt.fence_run_b", x = -100, y = 0, z = 220, f = 0, scale = 0.5 },
    { id = "y_fence2", piece = "outskirt.fence_run_b", x = 100, y = 0, z = 220, f = 0, scale = 0.5 },
    { id = "y_rack", piece = "legends.relay_rack", x = 130, y = 0, z = -100, f = 270 },
    { id = "y_cact", piece = "original3.cactus_saguaro", x = 170, y = 0, z = 150, f = 0 },
    { id = "y_rock1", piece = "desert.rock_cluster", x = -176, y = 0, z = 190, f = 20 },
    { id = "y_rock2", piece = "desert.boulder_j", x = 176, y = 0, z = 40, f = 300 },
    { id = "y_bones", piece = "original3.bones", x = -60, y = 0, z = 150, f = 70, scale = 0.7, solid = false },
    { id = "y_e8_post1", piece = "original.road_gate_post", x = -182, y = 0, z = 56, f = 90 }, { id = "y_e8_post2", piece = "original.road_gate_post", x = -182, y = 0, z = 104, f = 90 }, -- legends14: the SWITCHBACK's foot (E8)
    { id = "y_e8_sign", piece = "original3.signpost_old", x = -160, y = 0, z = 116, f = 20, scale = 1.0 }, -- legends14
  },
  doors = {
    { id = "yard_out", x = 0, y = 0, z = 230, r = 12, to = { room = "plus:road_r3", entry = 1 } }, -- (LegendRoad points it at the appended R3 entry)
    { id = "to_e8", x = -184, y = 0, z = 80, r = 12, to = { room = "plus:e8_grounds", entry = 1 }, when = { flag = "e8.asked" } }, -- legends14: the SWITCHBACK up to the MESA OBSERVATORY (E8)
  },
  finds = {
    { id = "i6_find_ledge", x = 180, z = -110, item = 21, n = 1 },                 -- HYPER POTION on the ledge
    { id = "i6_find_truck", x = -96, z = -40, item = 22, n = 2, hidden = true },    -- SUPER POTION x2 under the truck (hidden)
  },
}
