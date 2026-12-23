-- COLOSSEUM+ DEOXYS round 2 room "plus:lq14_lander": THE HALO PLATFORM - LANDER BAY (LQ14 The Fallen Star, COLOSSEUM_PLUS.md
-- 24). The spine's end. A hexagonal HANGAR (PolishShape: the bay's chamfered plan, a west SERVICE DECK raised on its own
-- stair, the narrow entry neck) under a long window on the moon. MARRICK's crew took their own lander down; the
-- platform's old SURVEY LANDER still stands on its pad (plus/space/SpaceLook `landers`: gold-foil descent stage, legs,
-- the ascent cabin - original, built in code). ADJUTANT CORVEN (a double: + Shadow CLAYDOL / WALREIN) guards it; then
-- the DESCENT (quests/lq14.lua `descend`).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local BEAT = { flag = "lq14.beat_corven" }
return {
  kind = "room",
  id = "plus:lq14_lander",
  base = "M1_houseA_1F",
  title = "LANDER BAY",
  -- 1 = in from the spine (south); 2 = back up from the moon (beside the lander)
  entries = { { 0, 0, 160, 180 }, { -60, 0, -90, 0 } },
  ground = {
    kind = "hall", camCut = { h = 12 },
    x0 = -180, z0 = -260, x1 = 180, z1 = 180,
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 24 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- the shape (plus/polish/PolishShape via the kit's gen/d2/gen.lua; 32 walls)
    walls = {
      { -180, -56, -176, -52, 84, shape11 = true }, { -180, -52, -172, -48, 84, shape11 = true }, 
      { -180, -48, -168, -40, 84, shape11 = true }, { -180, -40, -164, -36, 84, shape11 = true }, 
      { -180, -36, -160, -32, 84, shape11 = true }, { -180, -32, -156, -24, 84, shape11 = true }, 
      { -180, -24, -152, -20, 84, shape11 = true }, { -180, -20, -148, -16, 84, shape11 = true }, 
      { -180, -16, -144, -8, 84, shape11 = true }, { -180, -8, -140, -4, 84, shape11 = true }, 
      { -180, -4, -136, 0, 84, shape11 = true }, { -180, 0, -132, 8, 84, shape11 = true }, 
      { -180, 8, -128, 12, 84, shape11 = true }, { -180, 12, -124, 16, 84, shape11 = true }, 
      { -180, 16, -120, 20, 84, shape11 = true }, { -180, 20, -60, 180, 84, shape11 = true }, 
      { 60, 20, 180, 180, 84, shape11 = true }, { 120, 16, 180, 20, 84, shape11 = true }, 
      { 124, 12, 180, 16, 84, shape11 = true }, { 128, 8, 180, 12, 84, shape11 = true }, { 132, 0, 180, 8, 84, shape11 = true }, 
      { 136, -4, 180, 0, 84, shape11 = true }, { 140, -8, 180, -4, 84, shape11 = true }, 
      { 144, -16, 180, -8, 84, shape11 = true }, { 148, -20, 180, -16, 84, shape11 = true }, 
      { 152, -24, 180, -20, 84, shape11 = true }, { 156, -32, 180, -24, 84, shape11 = true }, 
      { 160, -36, 180, -32, 84, shape11 = true }, { 164, -40, 180, -36, 84, shape11 = true }, 
      { 168, -48, 180, -40, 84, shape11 = true }, { 172, -52, 180, -48, 84, shape11 = true }, 
      { 176, -56, 180, -52, 84, shape11 = true }, 
    },
    levels = {
      { -180, -260, -108, -120, 20, shape11 = true }, 
    },
    ramps = {
      { -110, -150, -90, -126, 20, 0, axis = "x", shape11 = true }, 
    },
    blocks = { { -44, -196, 44, -104 } }, -- the lander on its pad (SpaceLook draws it; its legs splay to the pad's corners)
    plates = { { -56, -206, 56, -94, 0.8 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.24, 0.25, 0.3 }, inf = { { -0.3, 0.8, -0.5, 0.55, 0.6, 0.72 } },
      pts = { { 0, 60, -150, 0.9, 0.85, 0.7 }, { -140, 40, -200, 0.5, 0.6, 0.9 }, { 140, 40, -180, 0.5, 0.6, 0.9 }, { 0, 46, 120, 0.8, 0.6, 0.4 },
        { 0, 30, -60, 0.95, 0.4, 0.3 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 52, w = 9, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 58, h = 3, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -60, -210, 60, -90, s = "plate", tint = { 170, 160, 120 }, frame = { w = 3, h = 0.8, s = "band" } } },
          grates = { { -24, 0, 24, 176, s = "band", tint = { 96, 96, 110 } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    sky = { stars = 1400, seed = 61, sun = { dir = { 0.9, 0.5, -0.6 }, size = 2.5 } },
    windows = { { x0 = -150, x1 = -60, z = -258, y0 = 22, y1 = 76, earth = 0.5 }, { x0 = -50, x1 = 50, z = -258, y0 = 22, y1 = 76, earth = 0.5 },
      { x0 = 60, x1 = 150, z = -258, y0 = 22, y1 = 76, earth = 0.5 } },
    stage = 4.35, -- the moon, close, in every pane
    landers = { { x = 0, z = -150, s = 1.4 } },
    rails = { { x = -120, z = -110, w = 40 }, { x = 120, z = -110, w = 40 } },
    consoles = { { 100, -250, 160, -236, h = 12, screens = 3 }, { -170, -250, -120, -236, h = 12, y = 20, screens = 2 } },
    grade = { 0.55, 0.7, 1.0, 0.05 },
  },
  look = {
    glows = { { -16, 34, -112, 4, c = { 1.0, 0.85, 0.5 }, a = 0.8 }, { 16, 34, -112, 4, c = { 1.0, 0.85, 0.5 }, a = 0.8 },
      { -60, 4, -96, 18, c = { 1.0, 0.8, 0.3 }, a = 0.25 }, { 60, 4, -96, 18, c = { 1.0, 0.8, 0.3 }, a = 0.25 } },
    pools = { { 0, -150, 80, c = { 1.0, 0.9, 0.7 }, a = 0.16 }, { 0, 110, 40, c = { 1.0, 0.75, 0.5 }, a = 0.12 } },
  },
  npcs = {
    { id = "lq14_corven", char = 108, x = -46, y = 0, z = -72, f = 0, talk = "lq14.talk_corven", name = "lq14.corven_name" },
  },
  triggers = {
    { id = "lq14_lander_in", x = 0, y = 0, z = 140, w = 44, d = 14, script = "lq14.lander_in" },
    -- the bay crew's FIRST-AID locker (the range's own script: a rest before CORVEN)
    { id = "lq14_lander_aid", x = 36, y = 0, z = 150, w = 12, d = 14, script = "lq14k.first_aid" },
    { id = "lq14_lander_board", x = 0, y = 0, z = -96, w = 30, d = 8, script = "lq14.descend", when = BEAT },
  },
  props = {
    { id = "pe2_d1_1", piece = "cipher_lab.generator", x = 32, y = 0, z = -70, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "cipher_lab.steel_cylinders", x = 48, y = 0, z = -64, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "signage.screen_green", x = 18, y = 0, z = -66, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "cipher_lab.generator", x = -17, y = 0, z = -35, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "cipher_lab.steel_cylinders", x = -1, y = 0, z = -29, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "signage.screen_green", x = -31, y = 0, z = -31, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    -- the service deck (west, raised): racks, crates, the fuel cart
    { id = "lb_rack1", piece = "interiors.locker", x = -172, y = 20, z = -200, f = 90 },
    { id = "lb_rack2", piece = "interiors.locker", x = -172, y = 20, z = -180, f = 90 },
    { id = "lb_crates", piece = "cipher_lab.metal_crates", x = -140, y = 20, z = -160, f = 0, scale = 0.7 },
    { id = "lb_post", piece = "cipher_lab.pipe_post_a", x = -110, y = 20, z = -130, f = 0 },
    -- the hangar floor: fuel cylinders, the hose cart, crates and barrels at the walls, clamps by the pad
    { id = "lb_cyl1", piece = "cipher_lab.steel_cylinders", x = 160, y = 0, z = -120, f = 270 },
    { id = "lb_cyl2", piece = "cipher_lab.steel_cylinder", x = 150, y = 0, z = -60, f = 0 },
    { id = "lb_gen", piece = "cipher_lab.generator", x = 150, y = 0, z = -200, f = 270, scale = 0.7 },
    { id = "lb_barrels", piece = "under.barrels_pair", x = -120, y = 0, z = -40, f = 0 },
    { id = "lb_box", piece = "under.metal_box", x = 110, y = 0, z = -30, f = 0, scale = 0.7 },
    { id = "lb_cr", piece = "interiors.crate_stack_small", x = -140, y = 0, z = -70, f = 0 },
    { id = "lb_clamp1", piece = "cipher_lab.floor_clamp", x = -50, y = 0, z = -100, f = 0, solid = false },
    { id = "lb_clamp2", piece = "cipher_lab.floor_clamp", x = 50, y = 0, z = -100, f = 0, solid = false },
    { id = "lb_vent", piece = "cipher_lab.floor_vent", x = 80, y = 0, z = -150, f = 0, solid = false },
    { id = "lb_vent2", piece = "cipher_lab.floor_vent", x = -80, y = 0, z = -60, f = 0, solid = false },
    -- on the neck's shelves (the cut masses either side): machinery and cargo, so they read as the bay's equipment decks
    { id = "lb_sh1", piece = "cipher_lab.machine_pipes", x = -120, y = 12, z = 110, f = 90, scale = 0.8, solid = false },
    { id = "lb_sh2", piece = "cipher_lab.metal_crates", x = -100, y = 12, z = 150, f = 0, scale = 0.6, solid = false },
    { id = "lb_sh3", piece = "cipher_lab.generator", x = 110, y = 12, z = 100, f = 270, scale = 0.6, solid = false },
    { id = "lb_sh4", piece = "cipher_lab.steel_cylinders", x = 130, y = 12, z = 150, f = 270, solid = false },
    -- the neck: lockers, lamps
    { id = "lb_lock", piece = "interiors.locker", x = -50, y = 0, z = 120, f = 90 },
    { id = "lb_kit", piece = "legends.trail_box", x = 48, y = 0, z = 150, f = 270, scale = 0.7 },
    { id = "lb_red", piece = "lights.red_light_bar", x = 0, y = 56, z = -256, f = 0, solid = false },
    { id = "lb_tube1", piece = "lights.tube_light_b", x = -178, y = 50, z = -120, f = 90, solid = false },
    { id = "lb_tube2", piece = "lights.tube_light_b", x = 178, y = 50, z = -150, f = 270, solid = false },
  },
  doors = {
    { id = "to_spine", x = 0, y = 0, z = 198, r = 10, to = { room = "plus:lq14_spine", entry = 2 } },
  },
}
