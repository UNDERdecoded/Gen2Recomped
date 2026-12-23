-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_lobby": THE STARFALL RANGE - SECURITY LOBBY (LQ14's key quest "Retake the
-- Range", COLOSSEUM_PLUS.md 22). In through the OPERATIONS BUILDING's door in the range yard. A NEW layout (hm/HmGround
-- "hall") ASSEMBLED BY REFERENCE in the Cipher lab's own white panels and circuit walls (D1_labo_B1), the disc's office
-- furniture (the reception desk, lockers, desks, chairs, planters), terminals with live screens (D1_garage_1F set 3 via
-- plus/dischunt/DiscSets), tube lights. ORIGINAL (plus/umbral/UmbralLook, built in code): the crew's UMBRAL FILM across
-- the ops wing's corridor (concentrate from the Umbral Works) and the DARKNESS LINES they ran along the ceiling - violet
-- pulses until the range is taken back (lq14k.takeover), then gold.
--   * the way in (south) and the sign-in desk; CREWWOMAN BRISA (west) and CREWMAN OTTO (east) - sight;
--   * the staff FIRST-AID cabinet (south-east): the last free rest before the launch;
--   * P1 THE UMBRAL FILM across the north corridor (a LIGHT POKeMON at the frame's lens) -> the PROPELLANT HALL.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local TAKEN = { flag = "lq14k.takeover" }
return {
  kind = "room",
  id = "plus:lq14_lobby",
  base = "M1_houseA_1F",
  title = "SECURITY LOBBY",
  -- 1 = in from the yard (south); 2 = back from the propellant hall (the north corridor)
  entries = { { 0, 0, 164, 180 }, { 0, 0, -176, 0 } },
  ground = {
    kind = "hall", camCut = { h = 12 }, -- deoxys1: the POLISH audit's c SOUTH rows - walls south of a walk drawn as low shelves (collision unchanged)
    x0 = -150, z0 = -230, x1 = 150, z1 = 196,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -150, -196, -112, -170, 64 }, -- polishE3: corner mass (NW; shape standard 23 - no square corners)
      { 112, 150, 150, 196, 40 }, -- polishE3: corner mass (SE; shape standard 23 - no square corners)
      -- the north wall's two masses either side of the sealed corridor
      { -150, -230, -32, -196, 64 }, { 32, -230, 150, -196, 64 },
      { 96, -196, 150, -40, 64 }, -- deoxys1: the security offices' block (north-east)
      -- polishwrap1 (POLISH E's leftover: the hall read as one rectangle from the default / zoomed camera): wall bays and
      -- column pairs break the long side walls into steps and alcoves (shape standard 23); every prop / person / trigger kept clear
      { 128, -24, 150, 20, 64, pw1 = true }, { -150, 56, -126, 92, 64, pw1 = true }, { -64, 56, -50, 70, 70, pw1 = true }, { 50, 56, 64, 70, 70, pw1 = true },
    },
    -- deoxys1 (no square boxes): the security offices fill the north-east (an L plan)
    levels = { { -150, -150, -70, 40, 14 } },                    -- the WAITING MEZZANINE (west), 14 u up
    ramps = { { -70, -20, -44, 10, 14, 0, axis = "x" } },        -- its ramp down to the floor
    -- collision only: the sign-in desk (west of the way in)
    blocks = { { -96, 80, -40, 114 }, { 40, -40, 96, -26 }, { -146, -146, -100, -132 } }, -- deoxys2: + the security consoles (SpaceLook)
    plates = { { -40, 120, 40, 190, 0.6 } },
    clear = { 0.05, 0.05, 0.07 },
    -- an office's cool light; the crew's violet lines and the red work lamps over it
    light = { amb = { 0.34, 0.33, 0.38 }, inf = { { 0.3, 0.85, 0.4, 0.48, 0.47, 0.52 } },
      pts = { { 0, 50, -190, 0.7, 0.32, 1.0 }, { -80, 54, 110, 0.9, 0.86, 0.78 }, { 110, 50, 130, 0.9, 0.84, 0.74 },
        { -110, 46, -100, 0.55, 0.28, 0.8 }, { 100, 46, -110, 0.55, 0.28, 0.8 }, { 0, 46, 20, 0.6, 0.58, 0.62 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 56, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -36, 124, 36, 186, s = "plate", tint = { 176, 178, 190 } } --[[ polishwrap1: no raised band frame (it boxed the way in: the hall read as a rectangle from the default camera) ]],
            { -20, -190, 20, 110, s = "plate", tint = { 150, 152, 170 } } },
          ao = { w = 16, a = 0.5 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 126, 122, 140 } },
        apron = { depth = 140, s = "floor", tint = { 136, 134, 150 } },
      },
    },
  },
  -- deoxys2 (coordinator: the arrival corridor reads as a plain box): the security consoles, cable trays along the
  -- walls, the air plant's vent, light pools; the sign-in desk's screens (SpaceLook, original)
  space = {
    consoles = { { -96, 80, -40, 94, h = 12, screens = 2 }, { 40, -40, 96, -26, h = 12, screens = 2 }, { -146, -146, -100, -132, h = 12, y = 14, screens = 2 } },
    screenLit = TAKEN,
    cables = {
      { pts = { { -146, 82, 180 }, { -146, 82, -190 }, { -40, 82, -194 } }, pipe = true, r = 1.8 },
      { pts = { { 146, 80, 180 }, { 146, 80, -30 }, { 96, 80, -36 } }, sag = 3 },
      { pts = { { -40, 3, -194 }, { -40, 3, -100 }, { -96, 3, 80 } } },
    },
    steam = { { 140, 70, 60, rate = 1.5, dx = -4, vy = 2, life = 2.4, c = { 0.8, 0.85, 0.95 } } },
  },
  look = {
    pools = { { -68, 100, 34, c = { 1.0, 0.9, 0.7 }, a = 0.18 }, { 68, -30, 30, c = { 0.6, 0.8, 1.0 }, a = 0.16 }, { 0, -190, 40, c = { 0.7, 0.35, 1.0 }, a = 0.18 },
      { -110, -60, 36, c = { 1.0, 0.85, 0.6 }, a = 0.14 }, { 0, 150, 40, c = { 1.0, 0.95, 0.85 }, a = 0.12 } },
  },
  umbral = {
    section = TAKEN,
    tubes = {
      -- the crew's darkness lines: out of the film's frame, along the ceiling to both walls and down into the floor ducts
      { id = "line_w", pts = { { -30, 62, -198 }, { -144, 62, -198 }, { -144, 62, 60 }, { -144, 8, 60 } }, r = 2.2 },
      { id = "line_e", pts = { { 30, 62, -198 }, { 144, 62, -198 }, { 144, 62, 40 }, { 144, 8, 40 } }, r = 2.2 },
      { id = "line_desk", pts = { { -144, 70, 20 }, { -60, 70, 20 }, { -60, 70, 104 }, { -60, 30, 104 } }, r = 1.8 },
    },
    films = { { id = "lobby_film", x0 = -28, x1 = 28, z = -196, h = 46, open = { flag = "lq14k.film" } } },
    glows = { { 0, 26, -190, 30, a = 0.4 }, { -144, 30, 60, 20, a = 0.3 }, { 144, 30, 40, 20, a = 0.3 } },
    stripes = { { -46, -192, 46, -187 }, { -42, 126, 42, 130 } },
    lamps = { { -146, 50, -150 }, { 146, 50, -150 }, { -146, 50, 120 }, { 146, 50, 140 } },
    grade = { a = 0.04, vignette = 0.45 },
  },
  discSets = {
    { id = "lq14_term_lobby", room = "D1_garage_1F", set = 3, x = 90, y = 0, z = -60, f = 270, mode = "loop", clip = 1 },
    { id = "lq14_term_desk", room = "D1_garage_1F", set = 3, x = -128, y = 0, z = 150, f = 90, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq14_film_plaque", kind = "sign", x = -48, y = 0, z = -190, f = 0, look = "lq14k.film_plaque", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "lq14k_brisa", char = 30, x = -30, y = 0, z = -70, f = 90, trainer = "lq14k.brisa", sight = 70, name = "lq14k.brisa_name" },
    { id = "lq14k_otto", char = 30, x = 70, y = 0, z = -140, f = 270, trainer = "lq14k.otto", sight = 76, name = "lq14k.otto_name" },
  },
  triggers = {
    { id = "lq14_lobby_in", x = 0, y = 0, z = 150, w = 44, d = 14, script = "lq14k.lobby" },
    { id = "lq14_aid", x = 120, y = 0, z = 120, w = 16, d = 12, script = "lq14k.first_aid" },
    -- P1: stepping up to the film (the frame's lens beside it)
    { id = "lq14_film_at", x = 0, y = 0, z = -182, w = 52, d = 10, script = "lq14k.film" },
  },
  props = {
    { id = "pe2_d1_1", piece = "interiors.locker", x = -6, y = 0, z = 8, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "interiors.locker", x = 4, y = 0, z = 8, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "under.metal_box", x = -18, y = 0, z = 14, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "interiors.locker", x = 54, y = 0, z = 14, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "interiors.locker", x = 64, y = 0, z = 14, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "under.metal_box", x = 42, y = 0, z = 20, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    -- the sign-in desk and its chairs, the waiting benches, planters
    { id = "desk", piece = "interiors.reception_desk", x = -68, y = 0, z = 104, f = 0 },
    { id = "chair_d1", piece = "interiors.office_chair", x = -80, y = 0, z = 84, f = 180, solid = false },
    { id = "planter_1", piece = "realgam.planter_box", x = -136, y = 0, z = 180, f = 0 },
    { id = "planter_2", piece = "realgam.planter_box", x = 104, y = 0, z = 180, f = 0 }, -- polishE3: moved off the new corner mass
    { id = "table_w", piece = "interiors.table_stools", x = -110, y = 14, z = 10, f = 0 },
    { id = "table_w2", piece = "interiors.table_stools", x = -110, y = 14, z = -90, f = 0 },
    { id = "mezz_plant", piece = "realgam.planter_box", x = -140, y = 14, z = -40, f = 90 },
    { id = "mezz_post1", piece = "cipher_lab.pipe_post_a", x = -72, y = 14, z = -130, f = 0 },
    { id = "mezz_post2", piece = "cipher_lab.pipe_post_a", x = -72, y = 14, z = 30, f = 0 },
    { id = "screen_w", piece = "signage.screen_green", x = -146, y = 30, z = -40, f = 90, solid = false },
    -- the locker bay (east) and the first-aid cabinet
    { id = "lock_1", piece = "interiors.locker", x = 140, y = 0, z = 90, f = 270 },
    { id = "lock_2", piece = "interiors.locker", x = 140, y = 0, z = 110, f = 270 },
    { id = "lock_3", piece = "interiors.locker", x = 140, y = 0, z = 142, f = 270 }, -- polishE3: moved off the new corner mass
    { id = "aid_box", piece = "legends.trail_box", x = 140, y = 0, z = 128, f = 270, scale = 0.8 },
    { id = "heater", piece = "interiors.water_heater", x = 140, y = 0, z = 30, f = 270 },
    -- the crew's mess: crates of their gear, a drum of concentrate by the film, their cable runs
    { id = "crates_ne", piece = "cipher_lab.metal_crates", x = 80, y = 0, z = -30, f = 270, scale = 0.7 },
    { id = "drum_film", piece = "under.barrels_shadow", x = -118, y = 0, z = -162, f = 0, solid = false }, -- polishE3: moved off the new corner mass
    { id = "box_1", piece = "under.metal_box", x = -132, y = 14, z = -126, f = 10, scale = 0.8 },
    { id = "box_2", piece = "interiors.crate_stack_small", x = 84, y = 0, z = -100, f = 0 },
    { id = "vent_a", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = -100, f = 0, solid = false },
    { id = "vent_b", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 0, f = 0, solid = false },
    -- the film's frame post with its lens
    { id = "film_post", piece = "cipher_lab.pipe_post_b", x = 42, y = 0, z = -190, f = 0 },
    -- lights
    { id = "tube_1", piece = "lights.tube_light", x = -90, y = 56, z = -198, f = 0, solid = false },
    { id = "tube_2", piece = "lights.tube_light", x = 90, y = 56, z = -198, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -148, y = 56, z = 100, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 94, y = 56, z = -120, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 60, z = -200, f = 0, solid = false },
  },
  doors = {
    { id = "to_yard", x = 0, y = 0, z = 214, r = 10, to = { room = "plus:lq14_yard", entry = 2, building = "lq14_ops" } },
    { id = "to_fuel", x = 0, y = 0, z = -218, r = 10, to = { room = "plus:lq14_fuel", entry = 1 }, when = { flag = "lq14k.film" } },
  },
}
