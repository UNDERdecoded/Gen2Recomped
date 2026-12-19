-- COLOSSEUM+ round 9 room "plus:gym3_hall": GYM 3 of the ORRE GYM CIRCUIT, the UNDER LAMP HALL (GHOST; leader ODILE
-- MARSH, a lamplighter; COLOSSEUM_PLUS.md 16.2), the Under's closed subway terminus. A NEW room (hm/HmGround), ASSEMBLED
-- in the ORRE LOOK from the Under subway's own textures BY REFERENCE (hm/HmDress); original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the hidden pressure plates are gone - the
-- hall's core is now LIGHT BEAMS and MIRRORS IN THE DARK (puzzle/GymMech14):
--   1) the old SIGNAL LAMP in the lobby throws a beam north into the black platform hall; four MIRRORS on pivots turn
--      it ("/" or "\" - A turns one); the beam lights its own path through the darkness;
--   2) three CRYSTAL RECEIVERS wait in the dark (west, middle, east): a crystal the beam reaches blazes for good (a flag
--      latches it) and lets the light pass on - the middle one is only reached THROUGH the lit west one;
--   3) the gallery stair's grille rises when all three crystals burn; the old track pit in front of it is crossed only
--      once a GHOST-type POKeMON draws the hidden path out of the dark (the TYPE PUZZLE kit; a loan GASTLY otherwise);
--   4) on the gallery (20), the leader's barrier drops when the three trainers are beaten; ODILE's dais under the
--      circuit's emblem. FLASH (this badge's field move) lights the whole hall on a revisit.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local ALL3 = { all = { { flag = "gym3.cr_w" }, { flag = "gym3.cr_c" }, { flag = "gym3.cr_e" } } }
local BEAT3 = { all = { { flag = "gym3.beat_hand1" }, { flag = "gym3.beat_hand2" }, { flag = "gym3.beat_hand3" } } }
local CONCRETE3 = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 } -- polish3: the Under's concrete (columns)
local GRIME3 = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }       -- polish3: rust grime (floor patches)
return {
  kind = "room",
  id = "plus:gym3_hall",
  base = "M1_houseA_1F",
  title = "UNDER LAMP HALL",
  entries = { { 0, 0, 226, 180 } },
  dark = {
    radius = 24, flash = 340,
    pools = {
      { id = "pool_lobby", x = 0, z = 200, r = 50 },
      { id = "pool_cw", x = -110, z = -40, r = 38, when = { flag = "gym3.cr_w" } },
      { id = "pool_cc", x = 0, z = -70, r = 38, when = { flag = "gym3.cr_c" } },
      { id = "pool_ce", x = 110, z = -40, r = 38, when = { flag = "gym3.cr_e" } },
      { id = "pool_stair", x = -135, z = -100, r = 34, when = ALL3 },
      { id = "pool_dais", x = 0, z = -205, r = 56, when = BEAT3 },
    },
  },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -240, x1 = 150, z1 = 240,
    wallH = 110, -- plus14: the terminus' walls past anything the camera sees
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = FLOOR, wall = WALL, band = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }, trim = BAND, plate = PLATE },
    walls = {
      -- the lobby's back wall (z 150) with one mouth into the dark platform hall; the ticket booths in its corners
      { -150, 145, -22, 155, 60 }, { 22, 145, 150, 155, 60 }, { -150, 206, -118, 240, 36 }, { 120, 212, 150, 240, 36 },
      -- the stair pocket's east wall (the old track pit is the way to the grille)
      { -120, -90, -114, -14, 40 },
      -- platform columns along the hall (they never cross a beam's line)
      { -64, 20, -56, 28, 80 }, { 56, 20, 64, 28, 80 }, { -64, -110, -56, -102, 80 }, { 56, -110, 64, -102, 80 },
    },
    levels = { { -150, -238, 150, -130, 20 } }, -- the GALLERY across the north end
    ramps = { { -150, -130, -120, -90, 20, 0 } }, -- its stair in the west corner (high end north)
    plates = { { -40, -238, 40, -180, 20.8 } },  -- the dais
    clear = { 0.02, 0.018, 0.03 },
    -- polish3: the dark terminus to the disc's look (polish/PolishHall; collision unchanged): concrete columns with banded
    -- caps and bases along the walls, a pipe-run ledge, mouldings, rust-grimed floor patches, the dais' framed backdrop,
    -- the tunnel's ceiling slab past the wall tops and the platform running on past the doorway
    polish = {
      faces = false,
      surfaces = { grime = GRIME3 },
      patches = {
        { x = -80, z = 170, r = 24, s = "grime", tint = { 150, 140, 130 } }, { x = 90, z = 110, r = 22, s = "grime", tint = { 150, 140, 130 } },
        { x = -40, z = -40, r = 20, s = "grime", tint = { 140, 130, 120 } }, { x = 60, z = -80, r = 18, s = "grime", tint = { 150, 140, 130 } },
      },
      hall = {
        surfaces = { concrete = CONCRETE3 },
        pilasters = { every = 50, w = 12, d = 6, s = "concrete", base = { h = 7, d = 2, s = "trim" }, cap = { h = 6, d = 3, s = "trim" } },
        ledges = { { y = 62, h = 4, d = 7, s = "wall" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 5, d = 1.5, s = "trim" },
        backdrop = { x = 0, z = -240, y = 20.8, w = 76, h = 48, s = "wall", frame = "concrete", tint = { 170, 210, 200 } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- drain grates in the lobby, a pale concrete nosing on the gallery's edge (the platform edge), the dais' ring
        -- under ODILE, contact shade along the walls and the gallery's foot
        floor = {
          grates = { { -100, 166, -62, 182, s = "trim", tint = { 140, 140, 136 } }, { 62, 166, 100, 182, s = "trim", tint = { 140, 140, 136 } }, { -30, 218, 30, 230, s = "trim", axis = "x", tint = { 140, 140, 136 } } },
          medallions = { { 0, -214, 12, y = 20.8, s = "band", tint = { 150, 200, 190 }, ring = { w = 2.5, h = 0.8, s = "concrete" } } },
          nosing = { s = "concrete", h = 2.2, d = 3, tint = { 200, 196, 170 }, skip = { { -150, -240, 150, -236 } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 90, s = "concrete", face = "wall", tint = { 140, 140, 140 } },
        apron = { depth = 160, s = "floor", tint = { 160, 160, 160 } },
      },
    },
  },
  -- polish3: cold signal lamps along the walls and ghost-light over the dais; low mist drifting over the tracks
  look = {
    glows = {
      { -145, 66, 60, 10, c = { 0.45, 1.0, 0.8 }, pulse = 2, a = 0.4 }, { 145, 66, 60, 10, c = { 0.45, 1.0, 0.8 }, pulse = 2.4, a = 0.4 },
      { -145, 66, -60, 10, c = { 0.45, 1.0, 0.8 }, pulse = 1.8, a = 0.4 }, { 145, 66, -60, 10, c = { 0.45, 1.0, 0.8 }, pulse = 2.2, a = 0.4 },
      { 0, 60, -236, 26, c = { 0.6, 0.5, 1.0 }, pulse = 1.2, a = 0.35 },
    },
    mist = { { -60, 120, 40, y = 2 }, { 70, 30, 36, y = 2 }, { -20, -60, 44, y = 2 } },
  },
  obstacles = {
    -- 1) the signal lamp and its mirrors (A on a mirror turns it)
    { id = "lamp", kind = "beam", x = 0, y = 0, z = 136, f = 180, look = "gym3.signal_look" },
    { id = "m1", kind = "mirror", x = 0, y = 0, z = 80, state = 0, look = "gym3.mirror_look" },
    { id = "m2", kind = "mirror", x = -110, y = 0, z = 80, state = 0, look = "gym3.mirror_look" },
    { id = "m3", kind = "mirror", x = 110, y = 0, z = 80, state = 1, look = "gym3.mirror_look" },
    { id = "m4", kind = "mirror", x = -110, y = 0, z = -70, state = 1, look = "gym3.mirror_look" },
    -- 2) the crystals (each latches its flag)
    { id = "cr_w", kind = "receiver", x = -110, y = 0, z = -40, flag = "gym3.cr_w", look = "gym3.crystal_look", toast = "The west crystal blazes!" },
    { id = "cr_c", kind = "receiver", x = 0, y = 0, z = -70, flag = "gym3.cr_c", look = "gym3.crystal_look", toast = "The middle crystal blazes!" },
    { id = "cr_e", kind = "receiver", x = 110, y = 0, z = -40, flag = "gym3.cr_e", look = "gym3.crystal_look", toast = "The east crystal blazes!" },
    -- 3) the grille (all three crystals) and the old track pit (TYPE PUZZLE: GHOST)
    { id = "stair_grille", kind = "gate", x = -135, y = 0, z = -86, w = 32, d = 8, look = "gym3.grille_look", when = ALL3 },
    { id = "track_pit", kind = "type", thing = "ghost_path", x = -135, y = 0, z = -44, f = 0, w = 30, d = 40, flag = "gym3.ghost_path" },
    -- 4) on the gallery: the leader's barrier
    { id = "gate_leader", kind = "gate", x = 0, y = 20, z = -165, w = 300, d = 8, look = "gym3.leader_gate", when = BEAT3 },
    { id = "lamp_dais", kind = "lantern", x = 30, y = 20, z = -200, look = "gym3.dais_lamp", lit = BEAT3 },
    { id = "hall_sign", kind = "sign", x = -40, y = 0, z = 214, f = 0, look = "gym3.hall_sign", color = { 120, 96, 168 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 42, x = -136, y = 0, z = 10, f = 90, trainer = "gym3.hand1", sight = 50, name = "gym3.hand1_name" },
    { id = "hand2", char = 20, x = 136, y = 0, z = 10, f = 270, trainer = "gym3.hand2", sight = 50, name = "gym3.hand2_name" },
    { id = "hand3", char = 93, x = -100, y = 20, z = -150, f = 90, trainer = "gym3.hand3", sight = 70, name = "gym3.hand3_name" },
    { id = "odile", char = 10, x = 0, y = 20.8, z = -215, f = 0, talk = "gym3.talk_odile", name = "gym3.odile_name" },
  },
  props = {
    -- the dais backdrop: the circuit's emblem, the terminus' old platform lamps
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 20, z = -237, f = 0, solid = false },
    { id = "lamp_dais_w", piece = "under.lamp_platform_small", x = -46, y = 20, z = -226, f = 0, solid = false },
    { id = "lamp_dais_e", piece = "under.lamp_platform_small", x = 46, y = 20, z = -226, f = 0, solid = false },
    -- the Under's own clutter, from the asset library (COLOSSEUM_PLUS.md 17)
    { id = "crates_lobby", piece = "under.crates_barrels", x = 124, y = 0, z = 186, f = 270 },
    { id = "barrels_w", piece = "under.barrels_pair", x = -136, y = 0, z = 120, f = 0 },
    { id = "crate_e", piece = "under.crate_stack", x = 138, y = 0, z = -100, f = 90 },
    { id = "pipe_gal", piece = "under.vent_pipe", x = -130, y = 20, z = -225, f = 0, solid = false },
    { id = "duct_gal", piece = "under.duct_corrugated", x = 130, y = 20, z = -225, f = 0, solid = false },
    { id = "barrel_c", piece = "under.barrel_lying", x = 60, y = 0, z = -60, f = 0, solid = false },
    { id = "box_w", piece = "under.metal_box", x = -60, y = 0, z = 120, f = 0 },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 262, r = 10, to = { room = "M4_out", entry = 5, building = "gym3", at = { 22, -78, 0 } } }, -- out of the terminus building (assets r2; street level, entry 5, assets r3; polish6: the hall moved into the plaza's north-east niche)
  },
}
