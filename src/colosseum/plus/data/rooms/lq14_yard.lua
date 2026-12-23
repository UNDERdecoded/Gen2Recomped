-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_yard": THE STARFALL RANGE's YARD (COLOSSEUM_PLUS.md 9 #18b, LQ14's key quest
-- "Retake the Range"). In from the range's SERVICE ROAD off R3 The Dust Road (quests/lq14k.lua roadMark), across the road
-- from Watchtower Mesa. A walled launch yard under the mesa country's sandstone, ASSEMBLED BY REFERENCE: Phenac's desert
-- sand for the floor, Pyrite's cliff rock for the low walls, packed dirt for the service track; the OPERATIONS BUILDING is
-- the Under's building kit (bk_under shell, its door panel); Cipher lab trucks / cylinders / crates / pipe posts, the
-- Stand's drums. ORIGINAL: the layout, the mesa cliff segments (legends.mesa_wall / mesa_spur, LEGENDS r10) and - built in
-- code by plus/space/SpaceLook - THE SKYLARK II on its pad (white body, black roll bands, red fins, the crew cabin's
-- windows, the escape tower) in its red lattice GANTRY with swing arms, and the LIFTOFF (fire, smoke billows, the climb).
-- The way: the service track north -> CREWMAN TALLIS (Shadow CLEFABLE, sh81) on the track -> the operations door (the
-- SECURITY LOBBY); once the range is retaken and the LAUNCH KEY is Wes's, the GANTRY LIFT (east) boards the rocket.
-- Generated in part by the kit's gen/yard.py (decals, clutter clustered at the walls and the buildings, never on the
-- tracks); everything named "yg_*" is that generator's.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }          -- Phenac's desert sand
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }       -- Pyrite's cliff rock (tinted)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }       -- packed dirt (the service track)
local ASKED = { flag = "lq14k.asked" }
local TAKEN = { flag = "lq14k.takeover" }
return {
  kind = "room",
  id = "plus:lq14_yard",
  base = "M1_houseA_1F",
  title = "STARFALL RANGE",
  -- 1 = in from the service road (south); 2 = out of the operations door; 3 = the liftoff's watch spot (the flight script)
  entries = { { 0, 0, 200, 180 }, { -90, 0, -136, 0 }, { 100, 0, 40, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -300, x1 = 200, z1 = 300,
    camCut = { h = 12 },
    blocks = { { -200, 230, 200, 300 }, { -200, -300, -20, -232 } },   -- (behind the camera, not walked; the strip behind the building)
    walls = {
      -- the PAD: the deck, the flame trench's lip and the gantry's foot (the rocket and the tower are SpaceLook's, drawn only)
      { 40, -206, 136, -142, 6 },
      -- deoxys2 (coordinator: "a flat sand field"): concrete BLAST WALLS east of the pad and along the service track's
      -- bend, the PROPELLANT FARM's low bund (east) - each a mid-ground structure the walk runs beside
      { 150, -196, 196, -186, 22 }, { 150, -186, 160, -120, 22 },
      { 120, 70, 196, 82, 10 }, { 184, 82, 196, 160, 10 },
      { -196, 150, -150, 162, 14 },
    },
    -- deoxys2: the pad's RAISED APRON west of the deck (a terrace with steps up from the track) and a loading ramp
    levels = { { 20, -230, 40, -130, 6 } },
    ramps = { { 6, -170, 20, -150, 0, 6, axis = "x" } },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 4, tint = { 214, 184, 150 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 236 }, { -6, 160 }, { -30, 60 }, { -70, -60 }, { -90, -150 } }, w = 30, lift = 1.0, tint = { 196, 170, 136 } },
        { pts = { { -30, 60 }, { 20, -40 }, { 58, -128 } }, w = 18, lift = 1.0, tint = { 200, 176, 142 } },
        { pts = { { 0, 236 }, { 40, 120 }, { 100, 60 } }, w = 12, lift = 1.0, tint = { 206, 182, 148 } },
      },
      relief = { seed = 1414, noise = { amp = 2.2, scale = 40 }, trails = 1.6,
        ridges = { { pts = { { -186, 230 }, { -186, 40 }, { -176, -120 } }, w = 26, h = 9 }, { pts = { { 186, 230 }, { 186, 100 } }, w = 22, h = 7 },
          { pts = { { -170, -120 }, { -110, -110 }, { -60, -100 } }, w = 16, h = 4 } }, -- deoxys2: sand berms at the walls, a drift line
        mounds = { { -160, 160, 34, 22, 9, 15 }, { 160, 150, 30, 24, 8, -10 }, { -170, -40, 30, 40, 8, 0 }, { 170, -20, 26, 34, 7, 0 }, { 150, -260, 40, 20, 6, 0 } },
        flat = { { 0, 200, 26 }, { -90, -150, 34 }, { 88, -174, 60 }, { 58, -134, 18 }, { 100, 40, 20 }, { -30, 60, 24 }, { 20, -40, 16 } },
        shade = { k = 0.3 } } },
    clear = { 0.78, 0.66, 0.5 },
    light = { amb = { 0.62, 0.56, 0.48 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.9, 0.76 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, dirt = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.96, 0.84, 0.66, 0.05 } },
  -- the rocket, the gantry and the liftoff (plus/space/SpaceLook; original, built in code)
  space = {
    rocket = { x = 100, z = -174, h = 150, r = 12, gantry = true, lift = { var = "lq14.liftoff", eq = 1 }, hide = { flag = "lq14.launched" } },
    hidePlayer = "lq14.hide",
    -- deoxys2: the yard's working kit - fuel lines from the farm to the pad, LOX boil-off venting until the launch
    cables = {
      { pts = { { 170, 2, 40 }, { 150, 2, -40 }, { 136, 3, -150 } }, pipe = true, r = 2.2 },
      { pts = { { 176, 2, 46 }, { 158, 2, -40 }, { 140, 3, -160 } }, pipe = true, r = 1.6 },
      { pts = { { 38, 4, -140 }, { -20, 4, -150 }, { -40, 6, -170 } }, sag = 0 },
    },
    steam = { { 112, 100, -178, rate = 3, dx = 4, vy = 4, life = 2.6, when = { flag = "lq14.launched", is = false } },
      { 86, 60, -170, rate = 2, dx = -3, vy = 3, life = 2.2, when = { flag = "lq14.launched", is = false } },
      { 140, 6, -150, rate = 1.5, vy = 8, life = 1.6 } },
    capsule = { var = "lq14.splash", x = -10, z = -60, mode = "down", from = 700, secs = 9, stay = { flag = "lq14.home" } }, -- deoxys2: the return capsule under its parachute
  },
  look = {
    decals = {
      { 127, 95, 22, 17, 178, kind = "blot", c = { 120, 86, 52 }, a = 0.57 },
      { -8, 139, 8, 17, 317, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { 121, 149, 12, 24, 196, kind = "pebbles", c = { 120, 86, 52 }, a = 0.45 },
      { 129, -169, 27, 7, 11, kind = "blot", c = { 120, 86, 52 }, a = 0.70 },
      { 75, 83, 13, 7, 79, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { -53, -278, 14, 12, 60, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { 41, -229, 28, 21, 28, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { -13, -125, 9, 6, 250, kind = "pebbles", c = { 120, 86, 52 }, a = 0.66 },
      { -24, 56, 27, 13, 54, kind = "blot", c = { 120, 86, 52 }, a = 0.57 },
      { -118, 62, 21, 20, 43, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { -68, -203, 30, 18, 301, kind = "pebbles", c = { 120, 86, 52 }, a = 0.59 },
      { 6, -18, 20, 12, 143, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { -43, -114, 9, 26, 309, kind = "pebbles", c = { 120, 86, 52 }, a = 0.50 },
      { -85, 211, 14, 24, 206, kind = "blot", c = { 120, 86, 52 }, a = 0.70 },
      { 47, 101, 15, 24, 246, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { 12, 225, 14, 20, 316, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { 106, -33, 8, 24, 255, kind = "pebbles", c = { 120, 86, 52 }, a = 0.64 },
      { 170, 227, 27, 19, 139, kind = "pebbles", c = { 120, 86, 52 }, a = 0.53 },
      { -14, -20, 20, 17, 338, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { -163, -91, 13, 22, 198, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { -173, -152, 11, 21, 142, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { -72, 202, 12, 7, 22, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { -16, 184, 15, 20, 297, kind = "pebbles", c = { 120, 86, 52 }, a = 0.47 },
      { 19, -83, 17, 6, 181, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { -132, 99, 25, 18, 277, kind = "pebbles", c = { 120, 86, 52 }, a = 0.45 },
      { -163, -130, 30, 25, 58, kind = "blot", c = { 120, 86, 52 }, a = 0.45 },
      { 88, 79, 10, 14, 40, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { -83, -109, 24, 24, 189, kind = "blot", c = { 120, 86, 52 }, a = 0.49 },
      { -157, 147, 12, 12, 64, kind = "cracks", c = { 120, 86, 52 }, a = 0.21 },
      { -105, 6, 24, 14, 102, kind = "pebbles", c = { 120, 86, 52 }, a = 0.46 },
      { 6, 86, 23, 18, 76, kind = "pebbles", c = { 120, 86, 52 }, a = 0.69 },
      { -121, -227, 12, 24, 148, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { -107, 257, 20, 18, 117, kind = "pebbles", c = { 120, 86, 52 }, a = 0.56 },
      { -74, -228, 15, 9, 105, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { 176, -72, 24, 8, 186, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { -163, -103, 18, 24, 159, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -7, 234, 18, 20, 94, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { -100, 64, 27, 15, 28, kind = "blot", c = { 120, 86, 52 }, a = 0.55 },
      { -115, -154, 25, 19, 220, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { -79, -258, 25, 11, 79, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { -168, -187, 12, 20, 344, kind = "blot", c = { 120, 86, 52 }, a = 0.47 },
      { 136, 1, 27, 20, 110, kind = "blot", c = { 120, 86, 52 }, a = 0.58 },
      { 91, -210, 25, 25, 18, kind = "pebbles", c = { 120, 86, 52 }, a = 0.54 },
      { -56, -279, 28, 22, 334, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { -171, -144, 17, 9, 83, kind = "pebbles", c = { 120, 86, 52 }, a = 0.64 },
      { 46, 38, 12, 16, 170, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { 117, 34, 25, 18, 351, kind = "pebbles", c = { 120, 86, 52 }, a = 0.55 },
      { -71, 101, 21, 22, 94, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { 143, 185, 27, 12, 293, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { 184, 17, 23, 11, 6, kind = "blot", c = { 120, 86, 52 }, a = 0.61 },
      { 48, -257, 20, 12, 296, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { -133, 263, 8, 10, 228, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { -27, -177, 26, 16, 289, kind = "blot", c = { 120, 86, 52 }, a = 0.63 },
      { -71, -26, 26, 26, 156, kind = "blot", c = { 120, 86, 52 }, a = 0.56 },
      { -3, -179, 19, 7, 208, kind = "pebbles", c = { 120, 86, 52 }, a = 0.62 },
      { 13, 75, 13, 22, 269, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { -109, -257, 12, 20, 341, kind = "cracks", c = { 120, 86, 52 }, a = 0.26 },
      { 93, 209, 10, 18, 326, kind = "blot", c = { 120, 86, 52 }, a = 0.67 },
      { -151, -141, 25, 19, 0, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { 184, 198, 27, 26, 285, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { -183, 108, 10, 23, 269, kind = "blot", c = { 120, 86, 52 }, a = 0.67 },
      { -143, -14, 22, 19, 195, kind = "blot", c = { 120, 86, 52 }, a = 0.53 },
      { -157, -85, 19, 7, 120, kind = "blot", c = { 120, 86, 52 }, a = 0.70 },
      { -37, -133, 21, 18, 101, kind = "pebbles", c = { 120, 86, 52 }, a = 0.55 },
      { -166, -191, 8, 20, 231, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { 55, -137, 20, 24, 330, kind = "cracks", c = { 120, 86, 52 }, a = 0.23 },
      { -172, -250, 25, 16, 55, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { 106, 247, 27, 23, 55, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { 20, 147, 17, 18, 301, kind = "pebbles", c = { 120, 86, 52 }, a = 0.63 },
      { 153, -15, 8, 25, 40, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { 100, -128, 30, 24, 84, kind = "blot", c = { 40, 34, 30 }, a = 0.55 },
      { 80, -120, 20, 14, 196, kind = "blot", c = { 40, 34, 30 }, a = 0.55 },
      { 124, -120, 22, 16, 67, kind = "blot", c = { 40, 34, 30 }, a = 0.55 },
      { -3, 198, 14, 38, -175, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -18, 110, 14, 51, -166, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -50, 0, 14, 63, -161, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -80, -105, 14, 46, -167, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
    },
    pools = { { -60, -110, 40, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { 70, -110, 46, c = { 1.0, 0.85, 0.6 }, a = 0.18 }, { 0, 120, 36, c = { 1.0, 0.8, 0.5 }, a = 0.14 } },
    birds = { { -94, -120, 130, 110, n = 3, speed = 0.3, c = { 52, 40, 36 } } },
    dust = { rate = 14, x0 = -200, z0 = -300, x1 = 200, z1 = 300, h = 34, c = { 1.0, 0.9, 0.72 }, a = 0.50, wind = 7 },
    flags = { { 74, 158, -190, w = 22, h = 9, f = 90, c = { 230, 230, 236 }, c2 = { 220, 100, 30 }, wind = 1.4 } }, -- the range's pennant on the gantry
    mist = { { 100, -150, 60, c = { 0.95, 0.95, 0.98 }, a = 0.12 } }, -- frost venting off the rocket's tanks
    grade = { 1.0, 0.88, 0.7, 0.05, vignette = 0.22 },
    glows = {
      { 58, 172, -174, 8, c = { 1.0, 0.25, 0.2 }, a = 0.7, pulse = 2 },                                   -- the gantry's top lamp
      { 100, 60, -150, 30, c = { 0.6, 0.3, 0.9 }, a = 0.35, pulse = 0.6, when = { flag = "lq14k.takeover", is = false } }, -- the crew's darkness in the feed
      { 100, 60, -150, 30, c = { 1.0, 0.85, 0.45 }, a = 0.3, when = TAKEN },
    },
  },
  buildings = {
    -- THE OPERATIONS BUILDING: the Under's building kit (bk_under shell_hall) - its door faces the camera
    { id = "lq14_ops", style = "under", kit = "shell_hall", x = -90, z = -200, f = 0, w = 120, d = 60,
      door = { at = 0, to = { room = "plus:lq14_lobby", entry = 1 }, back = 2 },
      sign = { w = 40, h = 8, y = 34 },
      parts = {
        { piece = "lights.wall_lamp_round", x = -20, y = 30, z = 31, f = 0 }, { piece = "lights.wall_lamp_round", x = 20, y = 30, z = 31, f = 0 },
        { piece = "cipher_lab.pipe_post_a", x = -54, z = 34, f = 0 }, { piece = "cipher_lab.pipe_post_b", x = 54, z = 34, f = 0 },
      } },
  },
  obstacles = {
    { id = "lq14_range_sign", kind = "sign", x = -20, y = 0, z = -120, f = 0, look = "lq14k.rocket", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "lq14k_tallis", char = 30, x = -40, y = 0, z = 20, f = 0, trainer = "lq14k.tallis", sight = 70, name = "lq14k.tallis_name" },
    { id = "lq14_oda_yard", char = 31, x = 46, y = 0, z = -66, f = 270, talk = "lq14.talk_oda_yard", name = "lq14.oda_name2", when = { flag = "lq14.home" } }, -- deoxys2: home
  },
  triggers = {
    { id = "lq14_yard_in", x = 0, y = 0, z = 186, w = 40, d = 14, script = "lq14k.yard" },
    -- the GANTRY LIFT (boarding; locked behind the LAUNCH KEY by legends/LegendKeys) and the rocket's look before that
    { id = "lq14_gantry", x = 58, y = 0, z = -134, w = 22, d = 10, script = "lq14.board", when = TAKEN },
    { id = "lq14_gantry_shut", x = 58, y = 0, z = -134, w = 22, d = 10, script = "lq14k.rocket", when = { flag = "lq14k.takeover", is = false } },
  },
  props = {
    { id = "pe2_wall_1", piece = "desert.rock_stack", x = -182, y = 0, z = -200, f = 90, scale = 1.2 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    { id = "pe2_wall_2", piece = "desert.rock_stack", x = -184, y = 0, z = 120, f = 90, scale = 1.1 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    { id = "pe2_wall_3", piece = "desert.rock_stack", x = 182, y = 0, z = 100, f = 270, scale = 1.2 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    { id = "pe2_wall_4", piece = "desert.rock_stack", x = 182, y = 0, z = -200, f = 270, scale = 1.1 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    { id = "pe2_wall_5", piece = "desert.rock_ledge", x = -30, y = 0, z = -284, f = 0, scale = 1.2 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    { id = "pe2_wall_6", piece = "desert.rock_ledge", x = 120, y = 0, z = -284, f = 0, scale = 1.0 }, -- polishE2 (shape standard 23): outcrops breaking the range's straight mesa walls
    -- the mesa's foot: CLIFF SEGMENTS + BUTTRESSES along the walls (LEGENDS r10's original models)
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
    { id = "yn_w0", piece = "legends.mesa_wall", x = -150, y = 0, z = -294, f = 1, scale = 1.00, solid = false },
    { id = "yn_w1", piece = "legends.mesa_wall", x = -50, y = 0, z = -294, f = 1, scale = 1.00, solid = false },
    { id = "yn_w2", piece = "legends.mesa_wall", x = 50, y = 0, z = -294, f = -2, scale = 1.00, solid = false },
    { id = "yn_w3", piece = "legends.mesa_wall", x = 150, y = 0, z = -294, f = -1, scale = 1.00, solid = false },
    -- the range's tracking: a dish on the building's roof line and one on the east ledge, the relay rack
    { id = "y_dish1", piece = "legends.relay_dish", x = -150, y = 0, z = -258, f = 20, scale = 1.7, solid = false },
    { id = "y_dish2", piece = "legends.relay_dish", x = 166, y = 0, z = -110, f = 300, scale = 1.2 },
    { id = "y_rack", piece = "legends.relay_rack", x = -14, y = 0, z = -176, f = 0, scale = 0.8 },
    -- the pad's service: propellant tanks and clamps east of the pad, the hose drums, floodlights
    { id = "y_cyl1", piece = "cipher_lab.steel_cylinders", x = 156, y = 0, z = -190, f = 270 },
    { id = "y_cyl2", piece = "cipher_lab.steel_cylinders", x = 156, y = 0, z = -150, f = 270 },
    { id = "y_clamp1", piece = "cipher_lab.floor_clamp", x = 136, y = 0, z = -128, f = 0, solid = false },
    { id = "y_pipe1", piece = "cipher_lab.pipe_post_a", x = 30, y = 0, z = -150, f = 0 },
    { id = "y_pipe2", piece = "cipher_lab.pipe_post_b", x = 146, y = 0, z = -214, f = 0 },
    { id = "y_flood1", piece = "lights.street_lamp", x = 30, y = 0, z = -110, f = 0 },
    { id = "y_flood2", piece = "lights.street_lamp", x = 160, y = 0, z = -120, f = 0 },
    { id = "y_flood3", piece = "lights.street_lamp", x = -40, y = 0, z = 120, f = 0 },
    { id = "y_flood4", piece = "lights.street_lamp", x = 60, y = 0, z = 150, f = 0 },
    { id = "y_red", piece = "lights.red_light_bar", x = 58, y = 0, z = -150, f = 0, scale = 0.8, solid = false },
    -- the crew's camp in the yard: their truck, crates, the generator
    { id = "y_truck", piece = "cipher_lab.cipher_truck", x = -130, y = 0, z = 100, f = 80, scale = 0.7 },
    { id = "y_gen", piece = "cipher_lab.generator", x = -130, y = 0, z = -130, f = 90, scale = 0.6 },
    { id = "y_crates", piece = "cipher_lab.metal_crates", x = 120, y = 0, z = 110, f = 0, scale = 0.8 },
    { id = "y_fence1", piece = "outskirt.fence_run_b", x = -100, y = 0, z = 220, f = 0, scale = 0.5 },
    { id = "y_fence2", piece = "outskirt.fence_run_b", x = 100, y = 0, z = 220, f = 0, scale = 0.5 },
    { id = "yg_1", piece = "outskirt.drums_green_trio", x = -180, y = 0, z = -89, f = 330, scale = 0.60 }, -- deoxys1 gen
    { id = "yg_2", piece = "pyrite.barrel_lying", x = -162, y = 0, z = -100, f = 273, scale = 0.88, solid = false }, -- deoxys1 gen
    { id = "yg_3", piece = "under.barrels_pair", x = -166, y = 0, z = -87, f = 288, scale = 0.83 }, -- deoxys1 gen
    { id = "yg_4", piece = "under.metal_box", x = -168, y = 4, z = -73, f = 173, scale = 0.77 }, -- deoxys1 gen
    { id = "yg_5", piece = "under.barrels_pair", x = -136, y = 0, z = -74, f = 68, scale = 0.79 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_6", piece = "pyrite.crates_red_teal", x = -149, y = 0, z = -90, f = 156, scale = 0.53 }, -- deoxys1 gen
    { id = "yg_7", piece = "pyrite.crates_red_teal", x = -186, y = 0, z = -100, f = 119, scale = 0.66 }, -- deoxys1 gen
    { id = "yg_8", piece = "pyrite.crates_red_teal", x = -172, y = 0, z = 84, f = 14, scale = 0.64 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_9", piece = "cipher_lab.metal_crates", x = -147, y = 0, z = 64, f = 60, scale = 0.76 }, -- deoxys1 gen
    { id = "yg_10", piece = "under.metal_box", x = -152, y = 0, z = 44, f = 236, scale = 0.72 }, -- deoxys1 gen
    { id = "yg_11", piece = "original2.rope_coil", x = -177, y = 0, z = 22, f = 250, scale = 0.82, solid = false }, -- deoxys1 gen
    { id = "yg_12", piece = "pyrite.barrel_lying", x = -166, y = 0, z = 41, f = 263, scale = 0.84, solid = false }, -- deoxys1 gen
    { id = "yg_13", piece = "original3.prickly_pear", x = -164, y = 0, z = 152, f = 140, scale = 0.85 }, -- deoxys1 gen
    { id = "yg_14", piece = "desert.stone_b", x = -156, y = 0, z = 152, f = 154, scale = 0.87, solid = false }, -- deoxys1 gen
    { id = "yg_15", piece = "desert.rock_cluster", x = -150, y = 0, z = 155, f = 310, scale = 0.61 }, -- deoxys1 gen
    { id = "yg_16", piece = "desert.stone_c", x = -174, y = 0, z = 171, f = 356, scale = 0.89, solid = false }, -- deoxys1 gen
    { id = "yg_17", piece = "original3.prickly_pear", x = -164, y = 0, z = 165, f = 98, scale = 0.71 }, -- deoxys1 gen
    { id = "yg_18", piece = "desert.stone_b", x = -172, y = 0, z = 139, f = 304, scale = 0.70, solid = false }, -- deoxys1 gen
    { id = "yg_19", piece = "desert.stone_b", x = -154, y = 0, z = 179, f = 85, scale = 0.75, solid = false }, -- deoxys1 gen
    { id = "yg_20", piece = "original3.dry_grass", x = -180, y = 0, z = 159, f = 272, scale = 0.87, solid = false }, -- deoxys1 gen
    { id = "yg_21", piece = "under.metal_box", x = 164, y = 0, z = -51, f = 22, scale = 0.71 }, -- deoxys1 gen
    { id = "yg_22", piece = "cipher_lab.steel_cylinders", x = 181, y = 0, z = -30, f = 80, scale = 0.89 }, -- deoxys1 gen
    { id = "yg_23", piece = "cipher_lab.steel_cylinders", x = 146, y = 0, z = -30, f = 259, scale = 1.06 }, -- deoxys1 gen
    { id = "yg_24", piece = "cipher_lab.steel_cylinders", x = 177, y = 0, z = -71, f = 98, scale = 0.96 }, -- deoxys1 gen
    { id = "yg_25", piece = "under.barrel", x = 172, y = 0, z = -86, f = 171, scale = 0.77 }, -- deoxys1 gen
    { id = "yg_26", piece = "under.metal_box", x = 169, y = 0, z = -43, f = 212, scale = 0.84 }, -- deoxys1 gen
    { id = "yg_27", piece = "cipher_lab.steel_cylinders", x = 178, y = 0, z = -34, f = 329, scale = 0.89 }, -- deoxys1 gen
    { id = "yg_28", piece = "cipher_lab.metal_crates", x = 173, y = 0, z = 31, f = 214, scale = 0.71 }, -- deoxys1 gen
    { id = "yg_29", piece = "outskirt.drums_green_trio", x = 182, y = 0, z = 68, f = 44, scale = 0.61 }, -- deoxys1 gen
    { id = "yg_30", piece = "under.barrels_pair", x = 165, y = 0, z = 57, f = 238, scale = 0.80 }, -- deoxys1 gen
    { id = "yg_31", piece = "cipher_lab.metal_crates", x = 188, y = 0, z = 58, f = 351, scale = 0.67 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_32", piece = "pyrite.barrel_lying", x = 153, y = 0, z = 73, f = 306, scale = 0.84, solid = false }, -- deoxys1 gen
    { id = "yg_33", piece = "original2.rope_coil", x = 143, y = 0, z = 85, f = 159, scale = 0.84, solid = false }, -- deoxys1 gen
    { id = "yg_34", piece = "original3.prickly_pear", x = 174, y = 0, z = 172, f = 108, scale = 0.68 }, -- deoxys1 gen
    { id = "yg_35", piece = "desert.rock_cluster", x = 141, y = 0, z = 180, f = 277, scale = 0.68 }, -- deoxys1 gen
    { id = "yg_36", piece = "desert.stone_c", x = 176, y = 0, z = 176, f = 260, scale = 0.89, solid = false }, -- deoxys1 gen
    { id = "yg_37", piece = "desert.stone_c", x = 153, y = 0, z = 178, f = 71, scale = 0.93, solid = false }, -- deoxys1 gen
    { id = "yg_38", piece = "desert.stone_b", x = 171, y = 0, z = 146, f = 268, scale = 0.84, solid = false }, -- deoxys1 gen
    { id = "yg_39", piece = "pyrite.crates_red_teal", x = -40, y = 0, z = -103, f = 65, scale = 0.61 }, -- deoxys1 gen
    { id = "yg_40", piece = "original2.rope_coil", x = -32, y = 0, z = -135, f = 203, scale = 0.78, solid = false }, -- deoxys1 gen
    { id = "yg_41", piece = "pyrite.crates_red_teal", x = -62, y = 0, z = -124, f = 40, scale = 0.54 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_42", piece = "cipher_lab.steel_cylinder", x = 132, y = 0, z = -225, f = 140, scale = 0.97 }, -- deoxys1 gen
    { id = "yg_43", piece = "cipher_lab.floor_clamp", x = 124, y = 0, z = -226, f = 274, scale = 1.06, solid = false }, -- deoxys1 gen
    { id = "yg_44", piece = "under.barrel", x = 152, y = 0, z = -238, f = 60, scale = 0.77 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_45", piece = "cipher_lab.steel_cylinders", x = 118, y = 0, z = -266, f = 193, scale = 1.06 }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_46", piece = "under.metal_box", x = 137, y = 4, z = -254, f = 353, scale = 0.85 }, -- deoxys1 gen
    { id = "yg_47", piece = "under.metal_box", x = 148, y = 0, z = -230, f = 332, scale = 0.73 }, -- deoxys1 gen
    { id = "yg_48", piece = "under.barrel", x = 136, y = 0, z = -273, f = 235, scale = 0.94 }, -- deoxys1 gen
    { id = "yg_49", piece = "under.barrel", x = 156, y = 0, z = -244, f = 120, scale = 0.85 }, -- deoxys1 gen
    { id = "yg_52", piece = "desert.rock_cluster", x = -186, y = 0, z = -240, f = 268, scale = 0.67 }, -- deoxys1 gen
    { id = "yg_53", piece = "original3.dry_grass", x = -178, y = 0, z = -236, f = 76, scale = 0.80, solid = false }, -- deoxys1 gen
    { id = "yg_56", piece = "original.desert_shrub", x = 55, y = 0, z = 185, f = 132, scale = 0.74, solid = false }, -- deoxys1 gen
    { id = "yg_57", piece = "original3.dry_grass", x = -70, y = 0, z = 163, f = 99, scale = 0.80, solid = false }, -- deoxys1 gen
    { id = "yg_58", piece = "original3.dry_grass", x = -82, y = 0, z = 203, f = 250, scale = 0.55, solid = false }, -- deoxys1 gen
    { id = "yg_59", piece = "original.desert_shrub", x = 85, y = 0, z = -79, f = 81, scale = 0.46, solid = false }, -- deoxys1 gen
    { id = "yg_60", piece = "desert.stone_c", x = -50, y = 0, z = -94, f = 161, scale = 0.81, solid = false }, -- deoxys1 gen
    { id = "yg_61", piece = "original3.dry_grass", x = 9, y = 0, z = 52, f = 97, scale = 0.51, solid = false }, -- deoxys1 gen
    { id = "yg_62", piece = "original3.dry_grass", x = -82, y = 0, z = 48, f = 13, scale = 0.72, solid = false }, -- deoxys1 gen
    { id = "yg_63", piece = "original3.dry_grass", x = -142, y = 0, z = -54, f = 120, scale = 0.69, solid = false }, -- deoxys1 gen
    { id = "yg_64", piece = "desert.stone_c", x = -57, y = 0, z = 135, f = 276, scale = 0.88, solid = false }, -- deoxys1 gen
    { id = "yg_65", piece = "desert.stone_c", x = -176, y = 0, z = 1, f = 171, scale = 0.67, solid = false }, -- deoxys1 gen
    { id = "yg_66", piece = "desert.stone_c", x = -68, y = 0, z = 107, f = 227, scale = 0.72, solid = false }, -- deoxys1 gen
    { id = "yg_67", piece = "desert.stone_b", x = -178, y = 0, z = -19, f = 40, scale = 0.71, solid = false }, -- deoxys1 gen
    { id = "yg_68", piece = "original.desert_shrub", x = -58, y = 0, z = -90, f = 189, scale = 0.46, solid = false }, -- deoxys1 gen -- polishE2: moved out of a neighbour / the sign
    { id = "yg_69", piece = "original3.dry_grass", x = -118, y = 0, z = 67, f = 329, scale = 0.56, solid = false }, -- deoxys1 gen
    { id = "yg_70", piece = "desert.stone_c", x = -139, y = 0, z = 185, f = 88, scale = 0.64, solid = false }, -- deoxys1 gen
    { id = "yg_71", piece = "desert.stone_c", x = 178, y = 0, z = 200, f = 298, scale = 0.55, solid = false }, -- deoxys1 gen
    { id = "yg_72", piece = "original3.dry_grass", x = 170, y = 0, z = -77, f = 344, scale = 0.71, solid = false }, -- deoxys1 gen
    { id = "yg_73", piece = "desert.stone_c", x = -122, y = 0, z = 152, f = 128, scale = 0.84, solid = false }, -- deoxys1 gen
    { id = "yg_74", piece = "desert.stone_c", x = 169, y = 0, z = 149, f = 325, scale = 0.57, solid = false }, -- deoxys1 gen
  },
  doors = {
    { id = "yard_out", x = 0, y = 0, z = 230, r = 12, to = { room = "plus:road_r3", entry = 1 } }, -- (LegendRoad points it at the appended R3 entry)
  },
  finds = {
    { id = "lq14_find_truck", x = -110, z = 130, item = 22, n = 2, hidden = true },    -- SUPER POTION x2 by the crew's truck (hidden)
  },
}
