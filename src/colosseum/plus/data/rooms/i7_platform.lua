-- COLOSSEUM+ LEGENDS round 11 room "plus:i7_platform": THE IRONHOLLOW FREIGHT PLATFORM (COLOSSEUM_PLUS.md 9 #10 "Ironhollow
-- Rail Depot (4 rooms)", chapter I7 "Freight Line"). The old ore line's loading platform in a cut of Pyrite's red rock, at
-- DUSK: the freight train stands behind the platform until VESK boards it; the ENGINE SHED (west) and the SIGNAL BOX (east)
-- close the platform's ends; HENNICK's lamp hut and the loaders' yard lie between the road gate and the platform.
-- ASSEMBLED BY REFERENCE: Pyrite's worn concrete / red rock / riveted iron (M2_out), Mt. Battle's grey dust for the ballast
-- (D2_out), the Stand's freight cars and locomotive, the Under subway's sleepers and steel awning, Pyrite's crates and drums,
-- the building kit's Pyrite / Outskirt shells; original: the layout, the rails (legends/LegendLook), the room life
-- (legends/LegendLife: wear, lamp pools, birds, dust, a pennant) - built to the round-11 density bar from the start.
-- The way: in from R4's turn-off (south) -> the loaders' yard -> the loader DREW (Shadow SWALOT) at the platform steps -> on
-- the platform VESK swings aboard and the train pulls out (i7.departed) -> the SIGNAL BOX door (east) / the ENGINE SHED
-- door (west). SQ38's MERRIT by the hut, SQ39's first manifest page in the yard's crates, SQ40's coupling pin on the
-- platform; SQ40's restored SHUNTER waits on the track once it runs (the freight line's fast travel).
local CONCRETE = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }      -- Pyrite's worn concrete
local REDROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }      -- the cut's red rock
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }         -- riveted iron (rails, curbs)
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 40 }         -- grey dust (the ballast)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }        -- packed dirt (the yard)
local ASKED = { flag = "i7.asked" }
local TRAIN = { flag = "i7.departed", is = false }
local SHUNTER = { flag = "sq40.done" }
return {
  kind = "room",
  id = "plus:i7_platform",
  base = "M1_houseA_1F",
  title = "IRONHOLLOW FREIGHT PLATFORM",
  -- 1 = in from R4's turn-off (south); 2 = out of the ENGINE SHED; 3 = out of the SIGNAL BOX; 4 = back up the line on the
  -- handcar (beside the shed)
  entries = { { 0, 0, 214, 180 }, { -150, 0, 16, 0 }, { 150, 0, 14, 0 }, { -110, 0, 22, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -260, x1 = 200, z1 = 250,
    camCut = { h = 12 },
    blocks = { { -200, 236, 200, 250 }, { -200, -260, 200, -104 } },   -- (behind the camera; the track bed and the cut behind the platform)
    walls = {
      { -110, -106, 110, -100, 9 },                                    -- the platform's edge (its iron curb; the track below)
    },
    dress = { floor = CONCRETE, wall = REDROCK, trim = REDROCK, plate = IRON },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 16, clear = { 0 }, apron = { s = "floor", tint = { 180, 140, 120 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 6, tint = { 186, 128, 104 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { yard = DIRT, ballast = DUST },
      trails = {
        { pts = { { 0, 236 }, { 6, 170 }, { -6, 110 }, { 0, 50 }, { 0, -40 } }, w = 26, lift = 1.0, s = "yard", tint = { 196, 176, 158 } },
        { pts = { { 0, 60 }, { -70, 40 }, { -130, 26 } }, w = 14, lift = 1.0, s = "yard", tint = { 200, 182, 164 } },
        { pts = { { 0, 60 }, { 80, 40 }, { 140, 30 } }, w = 14, lift = 1.0, s = "yard", tint = { 200, 182, 164 } },
        { pts = { { -200, -128 }, { 200, -128 } }, w = 34, lift = 0.6, s = "ballast", tint = { 120, 106, 98 } },
      },
      patches = { { x = 0, z = -70, r = 60, s = "floor", tint = { 196, 176, 160 } } },
      relief = { seed = 71, noise = { amp = 1.2, scale = 44 }, trails = 0.8,
        mounds = { { -160, 170, 40, 26, 10, 20 }, { 160, 180, 36, 24, 9, -15 }, { -176, 100, 24, 40, 8, 0 }, { 176, 96, 24, 40, 8, 0 } },
        flat = { { 0, 214, 28 }, { 0, -60, 110 }, { -150, 10, 40 }, { 150, 10, 40 }, { 0, 40, 30 }, { -110, 140, 24 }, { 60, 196, 14 } },
        shade = { k = 0.3 } } },
    clear = { 0.62, 0.42, 0.36 },
    -- DUSK: a low orange sun from the west, the platform lamps lit
    light = { amb = { 0.5, 0.44, 0.44 }, inf = { { -0.55, 0.6, 0.45, 1.0, 0.66, 0.44 } },
      pts = { { -60, 40, -70, 1.0, 0.8, 0.5 }, { 60, 40, -70, 1.0, 0.8, 0.5 }, { -110, 36, 150, 1.0, 0.78, 0.48 } } },
    terrain = { surfaces = { rock = REDROCK, yard = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.9, 0.62, 0.5, 0.06 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -9, -53, 12, 11, 77, kind = "pebbles", c = { 96, 60, 44 }, a = 0.47 },
      { 27, 198, 28, 26, 128, kind = "cracks", c = { 96, 60, 44 }, a = 0.27 },
      { -78, 195, 24, 16, 121, kind = "blot", c = { 96, 60, 44 }, a = 0.58 },
      { 83, -232, 11, 8, 160, kind = "blot", c = { 96, 60, 44 }, a = 0.50 },
      { 104, -59, 25, 21, 162, kind = "cracks", c = { 96, 60, 44 }, a = 0.27 },
      { 79, -190, 16, 13, 326, kind = "blot", c = { 96, 60, 44 }, a = 0.63 },
      { -49, -127, 13, 8, 24, kind = "cracks", c = { 96, 60, 44 }, a = 0.27 },
      { -147, -235, 12, 9, 107, kind = "cracks", c = { 96, 60, 44 }, a = 0.25 },
      { -108, -179, 29, 29, 193, kind = "blot", c = { 96, 60, 44 }, a = 0.65 },
      { -67, 120, 27, 23, 47, kind = "cracks", c = { 96, 60, 44 }, a = 0.29 },
      { -31, 107, 26, 17, 45, kind = "blot", c = { 96, 60, 44 }, a = 0.68 },
      { 109, -4, 27, 21, 329, kind = "blot", c = { 96, 60, 44 }, a = 0.68 },
      { 132, 136, 25, 23, 35, kind = "blot", c = { 96, 60, 44 }, a = 0.67 },
      { -70, 145, 14, 13, 348, kind = "pebbles", c = { 96, 60, 44 }, a = 0.57 },
      { -56, 23, 22, 21, 333, kind = "cracks", c = { 96, 60, 44 }, a = 0.24 },
      { -69, -206, 22, 20, 147, kind = "blot", c = { 96, 60, 44 }, a = 0.59 },
      { 86, 221, 23, 20, 156, kind = "blot", c = { 96, 60, 44 }, a = 0.68 },
      { 39, 178, 23, 14, 160, kind = "cracks", c = { 96, 60, 44 }, a = 0.27 },
      { 87, 149, 16, 14, 2, kind = "pebbles", c = { 96, 60, 44 }, a = 0.58 },
      { 145, -145, 21, 20, 132, kind = "blot", c = { 96, 60, 44 }, a = 0.65 },
      { 48, -236, 9, 8, 224, kind = "pebbles", c = { 96, 60, 44 }, a = 0.64 },
      { -153, -41, 26, 22, 259, kind = "blot", c = { 96, 60, 44 }, a = 0.65 },
      { -14, 43, 13, 11, 352, kind = "blot", c = { 96, 60, 44 }, a = 0.56 },
      { 168, -76, 21, 19, 73, kind = "blot", c = { 96, 60, 44 }, a = 0.57 },
      { 27, 75, 13, 10, 302, kind = "blot", c = { 96, 60, 44 }, a = 0.70 },
      { -127, 224, 20, 13, 21, kind = "blot", c = { 96, 60, 44 }, a = 0.49 },
      { 0, -166, 14, 13, 240, kind = "blot", c = { 96, 60, 44 }, a = 0.68 },
      { -2, 214, 9, 8, 110, kind = "pebbles", c = { 96, 60, 44 }, a = 0.65 },
      { -120, -80, 13, 12, 160, kind = "pebbles", c = { 96, 60, 44 }, a = 0.46 },
      { -157, -8, 10, 7, 122, kind = "blot", c = { 96, 60, 44 }, a = 0.67 },
      { 21, -141, 16, 14, 194, kind = "blot", c = { 96, 60, 44 }, a = 0.53 },
      { -23, 9, 14, 14, 97, kind = "pebbles", c = { 96, 60, 44 }, a = 0.58 },
      { -58, -175, 10, 6, 290, kind = "pebbles", c = { 96, 60, 44 }, a = 0.52 },
      { -102, -129, 19, 17, 218, kind = "blot", c = { 96, 60, 44 }, a = 0.55 },
      { -59, -236, 27, 26, 227, kind = "cracks", c = { 96, 60, 44 }, a = 0.25 },
      { -6, 191, 27, 22, 330, kind = "blot", c = { 96, 60, 44 }, a = 0.46 },
      { 151, 26, 9, 8, 223, kind = "pebbles", c = { 96, 60, 44 }, a = 0.62 },
      { -163, 128, 12, 10, 230, kind = "cracks", c = { 96, 60, 44 }, a = 0.22 },
      { 177, 78, 25, 15, 178, kind = "cracks", c = { 96, 60, 44 }, a = 0.29 },
      { 77, 217, 14, 11, 113, kind = "blot", c = { 96, 60, 44 }, a = 0.48 },
      { 170, -106, 28, 20, 199, kind = "blot", c = { 96, 60, 44 }, a = 0.47 },
      { -121, -192, 11, 9, 342, kind = "pebbles", c = { 96, 60, 44 }, a = 0.62 },
      { 44, 113, 13, 12, 180, kind = "cracks", c = { 96, 60, 44 }, a = 0.29 },
      { 150, 185, 19, 13, 82, kind = "blot", c = { 96, 60, 44 }, a = 0.65 },
      { 172, 90, 27, 19, 337, kind = "blot", c = { 96, 60, 44 }, a = 0.59 },
      { -1, 1, 28, 24, 289, kind = "cracks", c = { 96, 60, 44 }, a = 0.24 },
      { 50, -87, 14, 13, 85, kind = "blot", c = { 96, 60, 44 }, a = 0.50 },
      { 163, 159, 19, 17, 110, kind = "blot", c = { 96, 60, 44 }, a = 0.48 },
      { 3, 203, 12, 33, -175, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, 140, 12, 31, 169, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -3, 80, 12, 30, -174, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, 5, 12, 45, -180, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -128, 15, 200, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { -60, -62, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 60, -62, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -110, 154, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -60, -70, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { 60, -70, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { -110, 150, 34, c = { 1.00, 0.78, 0.48 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    birds = { { 36, -104, 130, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { -51, 50, 160, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -260, x1 = 200, z1 = 250, h = 34, c = { 1.0, 0.82, 0.62 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    rails = { { -200, -128, 200, -128 } },
    railTex = IRON,
    glows = {
      { -60, 40, -70, 9, c = { 1.0, 0.82, 0.5 }, a = 0.5 }, { 60, 40, -70, 9, c = { 1.0, 0.82, 0.5 }, a = 0.5 },
      { -110, 36, 150, 8, c = { 1.0, 0.8, 0.5 }, a = 0.45 },
      { 150, 62, -40, 7, c = { 0.3, 1.0, 0.4 }, a = 0.6, pulse = 2, when = { flag = "i7.points" } },   -- the box's signal: clear
      { 150, 62, -40, 7, c = { 1.0, 0.2, 0.15 }, a = 0.6, pulse = 2, when = { flag = "i7.points", is = false } }, -- at danger
      { 40, 22, -128, 14, c = { 1.0, 0.55, 0.2 }, a = 0.35, pulse = 4, when = TRAIN },  -- the engine's firebox
    },
    mist = {
      { 40, -128, 18, y = 30, c = { 0.82, 0.82, 0.86 }, a = 0.26, rise = 8, top = 40, when = TRAIN },  -- steam over the engine
      { 0, 120, 90, c = { 0.95, 0.72, 0.56 }, a = 0.08 },                                                -- dusk haze in the yard
    },
    flags = { { -150, 48, -20, w = 14, h = 6, f = 90, c = { 170, 46, 40 }, c2 = { 230, 210, 170 }, wind = 1.1 } }, -- the shed's pennant
    grade = { 1.0, 0.8, 0.66, 0.06, vignette = 0.24 },
  },
  buildings = {
    -- THE ENGINE SHED (west): Pyrite's building kit, its door faces the camera
    { id = "i7_shed_bld", style = "pyrite", kit = "shell_hall", x = -150, z = -40, f = 0, w = 90, d = 70,
      door = { at = 0, to = { room = "plus:i7_shed", entry = 1 }, back = 2 },
      parts = { { piece = "lights.wall_lamp_round", x = -22, y = 30, z = 36, f = 0 }, { piece = "lights.wall_lamp_round", x = 22, y = 30, z = 36, f = 0 } } },
    -- THE SIGNAL BOX (east): a tower shell, its door faces the camera
    { id = "i7_box_bld", style = "pyrite", kit = "shell_tower", x = 150, z = -40, f = 0, w = 54, d = 54,
      door = { at = 0, to = { room = "plus:i7_box", entry = 1 }, back = 3 },
      parts = { { piece = "lights.wall_lamp_round", x = 0, y = 32, z = 28, f = 0 } } },
    -- HENNICK's lamp hut (west yard; no door)
    { id = "i7_hut", style = "outskirt", kit = "shell_hut", x = -150, z = 140, f = 90, w = 50, d = 40, door = false },
  },
  obstacles = {
    { id = "i7_sign", kind = "sign", x = 44, y = 0, z = 200, f = 0, look = "i7.platform_sign", piece = "original3.village_sign" },
    { id = "i7_board", kind = "sign", x = 30, y = 0, z = -40, f = 0, look = "i7.timetable", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "i7_drew", char = 30, x = 0, y = 0, z = -20, f = 0, trainer = "i7.drew", sight = 60, name = "i7.drew_name" },
    { id = "i7_vesk_p", char = 113, x = 40, y = 0, z = -94, f = 0, talk = "i7.depart", name = "i7.vesk_name", when = { all = { ASKED, TRAIN } } },
    { id = "sq38_merrit", char = 55, x = -100, y = 0, z = 150, f = 90, talk = "sq38.talk_merrit", name = "sq38.merrit_name", when = ASKED },
  },
  triggers = {
    { id = "i7_platform_in", x = 0, y = 0, z = 190, w = 40, d = 14, script = "i7.platform" },
    { id = "i7_aid", x = 60, y = 0, z = 200, w = 10, d = 8, script = "i7.first_aid" },
    { id = "i7_depart", x = 0, y = 0, z = -62, w = 200, d = 10, script = "i7.depart", when = { all = { ASKED, TRAIN, { flag = "i7.beat_drew" } } } },
    { id = "sq39_p1", x = 120, y = 0, z = 120, w = 16, d = 14, script = "sq39.p1", when = ASKED },
    { id = "sq40_pin", x = -70, y = 0, z = -88, w = 14, d = 10, script = "sq40.part1", when = ASKED },
    { id = "sq40_ride", x = 0, y = 0, z = -80, w = 40, d = 14, script = "sq40.ride", when = SHUNTER },
  },
  zones = { { id = "i7_yard_wild", x = 130, y = 0, z = 150, w = 50, d = 60, h = 30, table = "dex_areas.ironhollow_yard", rate = 0.03 } },
  props = {
    { id = "l11_1", piece = "desert.stone_c", x = 21, y = 0, z = 206, f = 100, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_2", piece = "desert.stone_c", x = -20, y = 0, z = 202, f = 145, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_3", piece = "desert.stone_c", x = 23, y = 0, z = 176, f = 192, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_4", piece = "desert.stone_c", x = -20, y = 0, z = 162, f = 226, scale = 0.99, solid = false }, -- l11gen
    { id = "l11_5", piece = "desert.stone_c", x = -20, y = 0, z = 140, f = 339, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_6", piece = "desert.stone_b", x = 14, y = 0, z = 103, f = 64, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_7", piece = "desert.stone_a", x = -19, y = 0, z = 80, f = 48, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_8", piece = "desert.stone_a", x = 20, y = 0, z = 43, f = 251, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_9", piece = "original3.dry_grass", x = 18, y = 0, z = 15, f = 307, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_10", piece = "original.desert_shrub", x = -17, y = 0, z = 15, f = 244, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_11", piece = "original.desert_shrub", x = -22, y = 0, z = -5, f = 200, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_12", piece = "original3.dry_grass", x = -27, y = 0, z = 36, f = 295, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_13", piece = "original3.dry_grass", x = -35, y = 0, z = 66, f = 287, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_14", piece = "desert.stone_b", x = -48, y = 0, z = 32, f = 254, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_15", piece = "original3.dry_grass", x = -75, y = 0, z = 26, f = 199, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_16", piece = "desert.stone_c", x = -99, y = 0, z = 46, f = 155, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_17", piece = "original3.dry_grass", x = -127, y = 0, z = 38, f = 258, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_18", piece = "original.desert_shrub", x = 40, y = 0, z = 61, f = 208, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_19", piece = "desert.stone_a", x = 34, y = 0, z = 39, f = 331, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_20", piece = "desert.stone_a", x = 64, y = 0, z = 57, f = 273, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_21", piece = "desert.stone_c", x = 58, y = 0, z = 33, f = 107, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_22", piece = "desert.stone_b", x = 91, y = 0, z = 52, f = 205, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_23", piece = "original3.dry_grass", x = 115, y = 0, z = 52, f = 204, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_24", piece = "original3.dry_grass", x = -125, y = 0, z = -101, f = 136, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_25", piece = "original3.dry_grass", x = -147, y = 0, z = 69, f = 141, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_26", piece = "original2.scrap_pile", x = -171, y = 0, z = 60, f = 19, scale = 0.97 }, -- l11gen
    { id = "l11_27", piece = "pyrite.barrel_lying", x = -177, y = 0, z = 49, f = 327, scale = 1.04 }, -- l11gen
    { id = "l11_28", piece = "pyrite.crate_stack_a", x = -171, y = 0, z = 101, f = 93, scale = 0.87 }, -- l11gen
    { id = "l11_29", piece = "pyrite.barrel_lying", x = -170, y = 0, z = 84, f = 18, scale = 0.93 }, -- l11gen
    { id = "l11_30", piece = "outskirt.rust_block", x = 176, y = 0, z = 61, f = 356, scale = 1.05, solid = false }, -- l11gen
    { id = "l11_31", piece = "outskirt.drum_green", x = 165, y = 0, z = 54, f = 236, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_32", piece = "desert.rock_pair_low", x = 175, y = 0, z = 113, f = 267, scale = 0.93 }, -- l11gen
    { id = "l11_33", piece = "desert.stone_a", x = 186, y = 0, z = 118, f = 116, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_34", piece = "under.metal_box", x = -45, y = 0, z = 223, f = 347, scale = 1.08 }, -- l11gen
    -- the track behind the platform: sleepers, the freight (until it leaves), the shunter (once SQ40 runs it)
    { id = "p_ties1", piece = "legends.track_ties", x = -120, y = 0, z = -128, f = 0, solid = false },
    { id = "p_ties2", piece = "legends.track_ties", x = 40, y = 0, z = -128, f = 0, solid = false },
    { id = "p_ties3", piece = "legends.track_ties", x = 200, y = 0, z = -128, f = 0, solid = false },
    { id = "p_loco", piece = "outskirt.locomotive", x = 40, y = 0, z = -128, f = 0, when = TRAIN },
    { id = "p_car1", piece = "legends.boxcar_a", x = -20, y = 2.6, z = -128, f = 0, when = TRAIN },
    { id = "p_car2", piece = "legends.boxcar_b", x = -64, y = 2.6, z = -128, f = 0, when = TRAIN },
    { id = "p_car3", piece = "legends.boxcar_a", x = -110, y = 2.6, z = -128, f = 0, when = TRAIN },
    { id = "p_shunter", piece = "outskirt.locomotive", x = 0, y = 0, z = -128, f = 0, scale = 0.8, when = SHUNTER },
    -- the platform: the steel awning, lamps, benches, mail sacks and crates
    -- polishB: the Under's steel awning drew as a 135 u black slab over the platform from the field camera (its top unlit):
    -- two platform canopies on posts over the benches instead
    { id = "p_awning", piece = "bk_outskirt.awning", x = -60, y = 0, z = -84, f = 0, solid = false },
    { id = "p_awning2", piece = "bk_outskirt.awning", x = 60, y = 0, z = -84, f = 0, solid = false },
    { id = "p_lamp1", piece = "lights.street_lamp", x = -60, y = 0, z = -66, f = 0 },
    { id = "p_lamp2", piece = "lights.street_lamp", x = 60, y = 0, z = -66, f = 0 },
    { id = "p_bench1", piece = "original2.stone_bench", x = -96, y = 0, z = -80, f = 0 },
    { id = "p_bench2", piece = "original2.stone_bench", x = 96, y = 0, z = -80, f = 0 },
    { id = "p_cr1", piece = "pyrite.crate_stack_a", x = -30, y = 0, z = -90, f = 10, scale = 0.7 },
    { id = "p_cr2", piece = "pyrite.crates_low", x = 80, y = 0, z = -92, f = 0, scale = 0.8 },
    { id = "p_drums", piece = "outskirt.drums_green_pair", x = -88, y = 0, z = -56, f = 0, scale = 0.8 },
    -- the loaders' yard
    { id = "y_crates1", piece = "pyrite.crate_stack_b", x = 130, y = 0, z = 130, f = 0 },
    { id = "y_crates2", piece = "pyrite.crates_red_teal", x = 150, y = 0, z = 100, f = 30 },
    { id = "y_barrels", piece = "pyrite.barrel_group", x = 110, y = 0, z = 80, f = 0 },
    { id = "y_wheel", piece = "outskirt.crate_wheel", x = 160, y = 0, z = 160, f = 60 },
    { id = "y_cart", piece = "cipher_lab.cipher_truck", x = 110, y = 0, z = 30, f = 260, scale = 0.6 },
    { id = "y_lamp", piece = "lights.street_lamp", x = -110, y = 0, z = 150, f = 0 },
    { id = "y_aid", piece = "legends.trail_box", x = 64, y = 0, z = 210, f = 0 },
    { id = "y_tank", piece = "pyrite.water_tank", x = 180, y = 0, z = 196, f = 0, scale = 0.8 }, -- (r11 audit: at -176,60 it hid the shed door)
    { id = "y_fence1", piece = "outskirt.fence_run_b", x = -110, y = 0, z = 230, f = 0, scale = 0.5 },
    { id = "y_fence2", piece = "outskirt.fence_run_b", x = 110, y = 0, z = 230, f = 0, scale = 0.5 },
    { id = "y_rock1", piece = "desert.rock_cluster", x = -180, y = 0, z = 210, f = 30 },
    { id = "y_rock2", piece = "desert.boulder_b", x = 184, y = 0, z = 30, f = 300 },
    -- the loaders' working floor either side of the walk: pallets of crates, a hand cart, drums, a scale
    { id = "y_pal1", piece = "pyrite.crate_stack_a", x = -60, y = 0, z = 96, f = 15, scale = 0.8 },
    { id = "y_pal2", piece = "pyrite.crates_low", x = -44, y = 0, z = 120, f = 0, scale = 0.8 },
    { id = "y_pal3", piece = "pyrite.crate_pair", x = 52, y = 0, z = 150, f = 70, scale = 0.8 },
    { id = "y_pal4", piece = "outskirt.drums_green_trio", x = 60, y = 0, z = 100, f = 20, scale = 0.8 },
    { id = "y_cart2", piece = "outskirt.crate_wheel", x = -54, y = 0, z = 170, f = 110, scale = 0.8 },
    { id = "y_barrel2", piece = "pyrite.barrel_lying", x = 42, y = 0, z = 70, f = 30, scale = 0.8 },
    { id = "y_scrap", piece = "original2.scrap_pile", x = -150, y = 0, z = 200, f = 0, scale = 0.8 },
    { id = "y_rope", piece = "original2.rope_coil", x = -36, y = 0, z = 70, f = 0, solid = false },
    -- the cut beyond the track (the north wall's foot)
    { id = "c_rock1", piece = "desert.rock_trio", x = -160, y = 0, z = -220, f = 0, solid = false },
    { id = "c_rock2", piece = "desert.rock_cluster", x = 90, y = 0, z = -226, f = 40, solid = false },
    { id = "c_mast", piece = "under.lamp_platform_small", x = 186, y = 0, z = -170, f = 270, solid = false },
  },
  doors = {
    { id = "platform_out", x = 0, y = 0, z = 232, r = 12, to = { room = "plus:road_r4", entry = 1 } }, -- (LegendRoad points it at the appended R4 entry)
  },
  finds = {
    { id = "i7_find_yard", x = 142, z = 158, item = 22, n = 2 },                   -- SUPER POTION x2 by the crates (cpmap5: was 176,200, inside the bank: nobody could reach it)
    { id = "i7_find_platform", x = -96, z = -96, item = 24, n = 1, hidden = true }, -- REVIVE under the bench (hidden)
  },
}
