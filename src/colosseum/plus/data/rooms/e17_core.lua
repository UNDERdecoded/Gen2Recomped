-- COLOSSEUM+ UMBRAL round 3 room "plus:e17_core": THE UMBRAL WORKS, floor B3, room 7 of 8 - THE CONTAINMENT CORE (chapter
-- E17, COLOSSEUM_PLUS.md 21.3 / 21.4 P6). Down the B3 stair from the control room (the UMBRAL LENS reads the stair's
-- darkness seal). The Cipher lab's panels by reference (D1_labo_B1), the disc's lab machinery and terminals (DiscSets).
-- ORIGINAL (plus/umbral/UmbralLook): THE MASTER TANK (the Works' heart: every line on every floor starts here), its feeds,
-- the two SIDE LENS tanks, three captive PODS on the dosing ring, the PRESSURE VENTS.
--   * CORE TECH VALE (west, sight) and CORE TECH CORVIN (east, sight) - Shadows on the core's own stock;
--   * the PRESSURE VENTS: a continuous line across the core between the landing and the lenses, puffing on a staggered
--     beat (each puff costs the party 8 % of max HP, never a faint; wait for the gap or pay) - off once the override holds;
--   * P6 THE FINAL OVERRIDE: the master tank's CROWN LENS (south face, on the dais) and two SIDE LENSES behind SHUTTERS
--     (a wheel each, on the dais's west / east steps). With both shutters open, the crown asks for THE RITUAL RULE as a lock:
--     a RADIANT POKeMON at the crown AND two more LIGHT ones at the side lenses, together (LightSeam.override). The
--     override cuts the master tank's pressure: the vents stop, the DIRECTOR'S BLAST DOOR (north-east) unlocks;
--   * SQ61's second torn page on the tech desk (west).
-- The B3 SECTION (`e17.takeover3`) is the FINAL TAKEOVER, thrown from the director's chamber: the master tank and every
-- line turn gold, the pods open.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover3" }
local OVERRIDE = { flag = "e17.override" }
local LENS_W = { var = "e17.lensW", eq = 1, default = 0 }
local LENS_E = { var = "e17.lensE", eq = 1, default = 0 }
return {
  kind = "room",
  id = "plus:e17_core",
  base = "M1_houseA_1F",
  title = "CONTAINMENT CORE",
  -- 1 = down the stair from B2 (south); 2 = back out of the director's chamber (the blast door, north-east)
  entries = { { 0, 0, 196, 180 }, { 150, 0, -262, 0 } },
  ground = {
    kind = "hall", x0 = -200, z0 = -320, x1 = 200, z1 = 230,
    wallH = 130,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the master tank's DAIS (a low stepped platform against the north wall: nothing tall between the camera and the floor)
      { -70, -320, 70, -296, 14 },
      -- the blast door's casing (north-east, against the north wall)
      { 124, -320, 132, -290, 60 }, { 168, -320, 176, -290, 60 },
    },
    plates = { { -60, 140, 60, 222, 0.6 }, { -76, -296, 76, -214, 0.9 } },
    clear = { 0.02, 0.01, 0.03 },
    light = { amb = { 0.18, 0.16, 0.23 }, inf = { { 0.3, 0.85, 0.4, 0.34, 0.32, 0.42 } },
      pts = { { 0, 90, -262, 0.9, 0.32, 1.2 }, { -110, 60, -232, 0.7, 0.28, 1.0 }, { 110, 60, -232, 0.7, 0.28, 1.0 }, { -160, 50, 40, 0.65, 0.26, 0.95 },
        { 160, 50, 40, 0.65, 0.26, 0.95 }, { 0, 56, 170, 0.75, 0.68, 0.6 }, { 150, 50, -280, 0.6, 0.2, 0.2 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 12, d = 6, s = "band", base = { h = 7, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 66, h = 4, d = 5, s = "band" } },
        cornice = { h = 9, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { { -190, -146, 190, -134, s = "band", tint = { 100, 92, 116 } } },
          inlays = { { -40, -214, 40, -184, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  umbral = {
    section = SECTION,
    tanks = {
      -- THE MASTER TANK (the dais's middle): the Works' heart; the override starts its light, the takeover finishes it
      { id = "master", x = 0, y = 14, z = -262, r = 36, h = 104, level = 0.95, lit = SECTION },
      -- the side lenses' tanks (their light rises once a shutter is open and the override holds)
      { id = "side_w", x = -110, z = -250, r = 15, h = 64, level = 0.8, lit = { all = { OVERRIDE, LENS_W } } },
      { id = "side_e", x = 110, z = -250, r = 15, h = 64, level = 0.8, lit = { all = { OVERRIDE, LENS_E } } },
    },
    tubes = {
      -- the master tank's crown feeds out along the north wall, up and away to the floors above (every line starts here)
      { id = "crown_up", pts = { { 0, 124, -262 }, { 0, 128, -306 }, { 0, 126, -316 } }, r = 4.2 },
      { id = "feed_w", pts = { { -30, 100, -262 }, { -30, 112, -308 }, { -196, 112, -308 }, { -196, 112, 120 } }, r = 3.4 },
      { id = "feed_e", pts = { { 30, 100, -262 }, { 30, 108, -310 }, { 196, 108, -310 }, { 196, 108, 120 } }, r = 3.4 },
      { id = "lens_w", pts = { { -110, 70, -250 }, { -110, 84, -250 }, { -40, 84, -250 } }, r = 2.6 },
      { id = "lens_e", pts = { { 110, 70, -250 }, { 110, 84, -250 }, { 40, 84, -250 } }, r = 2.6 },
      -- the DOSING RING down to the captive pods (west wall x2, east wall x1)
      { id = "pod_1", pts = { { -196, 112, -40 }, { -184, 112, -40 }, { -184, 40, -40 } }, r = 2.0, speed = 26 },
      { id = "pod_2", pts = { { -196, 112, 40 }, { -184, 112, 40 }, { -184, 40, 40 } }, r = 2.0, speed = 26 },
      { id = "pod_3", pts = { { 196, 108, -40 }, { 184, 108, -40 }, { 184, 40, -40 } }, r = 2.0, speed = 26 },
    },
    pods = {
      { id = "pod_1", x = -184, z = -40, r = 11, h = 28, species = 37, f = 90, free = SECTION, lit = OVERRIDE },   -- VULPIX
      { id = "pod_2", x = -184, z = 40, r = 11, h = 28, species = 183, f = 90, free = SECTION, lit = OVERRIDE },   -- MARILL
      { id = "pod_3", x = 184, z = -40, r = 11, h = 28, species = 209, f = 270, free = SECTION, lit = OVERRIDE },  -- SNUBBULL
    },
    vents = {
      -- the PRESSURE VENTS: wall to wall across the core (z -140), the beat staggered so a gap walks along the line
      { id = "p1", x = -176, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 0.0, hurt = 0.08, off = OVERRIDE },
      { id = "p2", x = -132, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 2.6, hurt = 0.08, off = OVERRIDE },
      { id = "p3", x = -88, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 2.2, hurt = 0.08, off = OVERRIDE },
      { id = "p4", x = -44, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 1.8, hurt = 0.08, off = OVERRIDE },
      { id = "p5", x = 0, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 1.4, hurt = 0.08, off = OVERRIDE },
      { id = "p6", x = 44, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 1.0, hurt = 0.08, off = OVERRIDE },
      { id = "p7", x = 88, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 0.6, hurt = 0.08, off = OVERRIDE },
      { id = "p8", x = 132, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 0.2, hurt = 0.08, off = OVERRIDE },
      { id = "p9", x = 176, z = -140, r = 22, period = 3.0, dur = 1.3, phase = 2.8, hurt = 0.08, off = OVERRIDE },
    },
    -- the two side lenses' wheels (a quarter turn = the shutter open; the white arrow shows it)
    wheels = {
      { id = "lw", x = -110, y = 24, z = -207, var = "e17.lensW", default = 0 },
      { id = "le", x = 110, y = 24, z = -207, var = "e17.lensE", default = 0 },
    },
    glows = {
      { 0, 30, -226, 46, a = 0.42, lit = OVERRIDE }, { -110, 20, -236, 20, a = 0.35, lit = LENS_W }, { 110, 20, -236, 20, a = 0.35, lit = LENS_E },
      { -184, 20, -40, 16, a = 0.35 }, { -184, 20, 40, 16, a = 0.35 }, { 184, 20, -40, 16, a = 0.35 }, { 0, 30, -60, 70, a = 0.2 },
    },
    stripes = { { -200, -124, 200, -120 }, { -200, -160, 200, -156 }, { -76, -216, 76, -212 }, { 124, -290, 176, -286 }, { -60, 136, 60, 140 } },
    lamps = { { -196, 50, -120 }, { 196, 50, -120 }, { -196, 50, 150 }, { 196, 50, 150 }, { -72, 54, -317 }, { 72, 54, -317 }, { 150, 70, -291 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_core_w", room = "D1_garage_1F", set = 3, x = -150, y = 0, z = 150, f = 90, mode = "loop", clip = 1 },
    { id = "e17_term_core_e", room = "D1_garage_1F", set = 3, x = 192, y = 0, z = 80, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    -- the side lenses' shutters (sign pieces: the look) and the director's BLAST DOOR (a gate: down once the override holds)
    { id = "e17_lens_w", kind = "sign", x = -110, y = 0, z = -228, f = 0, look = "e17.lens_side_look", piece = "cipher_lab.fan_frame" },
    { id = "e17_lens_e", kind = "sign", x = 110, y = 0, z = -228, f = 0, look = "e17.lens_side_look", piece = "cipher_lab.fan_frame" },
    { id = "e17_blast_door", kind = "gate", x = 150, y = 0, z = -300, w = 36, d = 8, when = OVERRIDE, look = "e17.blast_look" },
    { id = "e17_core_board", kind = "sign", x = 100, y = 0, z = 200, f = 0, look = "e17.core_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "e17_vale", char = 29, x = -90, y = 0, z = 60, f = 90, trainer = "e17.vale", sight = 100, name = "e17.vale_name" },
    { id = "e17_corvin", char = 30, x = 90, y = 0, z = -60, f = 270, trainer = "e17.corvin", sight = 100, name = "e17.corvin_name" },
  },
  triggers = {
    { id = "e17_core_in", x = 0, y = 0, z = 176, w = 40, d = 12, script = "e17.core" },
    -- the side lenses' wheels (step up to a wheel from the south) and the crown lens (the dais's south step)
    { id = "e17_lw_at", x = -110, y = 0, z = -196, w = 18, d = 10, script = "e17.lens_w" },
    { id = "e17_le_at", x = 110, y = 0, z = -196, w = 18, d = 10, script = "e17.lens_e" },
    { id = "e17_crown_at", x = 0, y = 0, z = -198, w = 30, d = 10, script = "e17.override" },
    -- SQ61's second page (the tech desk, west)
    { id = "e17_page2_at", x = -150, y = 0, z = 126, w = 16, d = 10, script = "sq61.page2", when = { flag = "sq61.page2", is = false } },
  },
  props = {
    { id = "dais_rail_w", piece = "under.lamp_platform_small", x = -60, y = 0, z = -292, f = 0, solid = false, scale = 0.5 },
    { id = "dais_rail_e", piece = "under.lamp_platform_small", x = 60, y = 0, z = -292, f = 0, solid = false, scale = 0.5 },
    { id = "post_lw", piece = "cipher_lab.pipe_post_a", x = -110, y = 0, z = -210, f = 0 },
    { id = "post_le", piece = "cipher_lab.pipe_post_a", x = 110, y = 0, z = -210, f = 0 },
    { id = "desk", piece = "original3.workbench", x = -150, y = 0, z = 140, f = 90 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = 170, y = 0, z = 180, f = 270 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = -170, y = 0, z = 190, f = 90 },
    { id = "gen", piece = "cipher_lab.generator", x = 176, y = 0, z = 120, f = 270 },
    { id = "mach", piece = "cipher_lab.machine_pipes", x = -176, y = 0, z = -220, f = 90 },
    { id = "grille_1", piece = "cipher_lab.floor_vent", x = -176, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_2", piece = "cipher_lab.floor_vent", x = -132, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_3", piece = "cipher_lab.floor_vent", x = -88, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_4", piece = "cipher_lab.floor_vent", x = -44, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_5", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_6", piece = "cipher_lab.floor_vent", x = 44, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_7", piece = "cipher_lab.floor_vent", x = 88, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_8", piece = "cipher_lab.floor_vent", x = 132, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "grille_9", piece = "cipher_lab.floor_vent", x = 176, y = 0, z = -140, f = 0, solid = false, scale = 0.7 },
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 60, z = 226, f = 180, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -198, y = 60, z = 100, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 198, y = 60, z = 100, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 150, y = 74, z = -318, f = 0, solid = false },
  },
  doors = {
    { id = "to_control", x = 0, y = 0, z = 252, r = 10, to = { room = "plus:e17_control", entry = 2 } },
    { id = "to_chamber", x = 150, y = 0, z = -306, r = 10, to = { room = "plus:e17_chamber", entry = 1 }, when = OVERRIDE },
  },
}
