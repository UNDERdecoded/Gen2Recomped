-- COLOSSEUM+ KYOGRE round 2 room "plus:lq05_airlock": THE PRESSURE DOME - THE AIRLOCK (LQ05 "The Tide Cave"; COLOSSEUM_PLUS.md
-- 27.9). CAPTAIN ONDRA's dome sits on the floor of the deep under the Blackwater Trench; the TIDE KEY opens its pressure hatch.
-- A built plan on the user's rule (no box rooms): a U - the OUTER LOCK (south), two curved ARMS round a pump core, the INNER
-- HALL on a raised deck (12) with stairs up from both arms.
--   * THE AIRLOCK (a beat, not a lock-in): the arms stay sealed until the lock is CYCLED at its console (the sea drains out,
--     the pressure equalises: ocean.locks + lq05.airlock); the way back out is always open;
--   * TECH ORRIN (sight) in the inner hall; the north door on to the ballast hall.
-- The Cipher lab's own floor and panels (D1_labo_B1) by reference; the lab pieces from the disc / the library by reference.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local PANEL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local CYCLED = { flag = "lq05.airlock" }
return {
  kind = "room",
  id = "plus:lq05_airlock",
  base = "M1_houseA_1F",
  title = "PRESSURE DOME",
  -- 1 = in from the trench's hatch (the outer lock); 2 = back from the ballast hall (the inner hall's north door)
  entries = { { 0, 0, 176, 180 }, { 0, 12, -186, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -180, z0 = -240, x1 = 180, z1 = 240,
    wallH = -2,
    dress = { floor = FLOOR, wall = PANEL, trim = PANEL, plate = LPLATE },
    clear = { 0.03, 0.05, 0.07 },
    light = { amb = { 0.34, 0.38, 0.42 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.46, 0.5 } },
      pts = { { 0, 40, 150, 0.5, 0.75, 0.9, k = { 1, 0.004, 0.0001 } }, { -120, 40, 20, 0.9, 0.3, 0.3, k = { 1, 0.004, 0.0001 } },
        { 120, 40, 20, 0.9, 0.3, 0.3, k = { 1, 0.004, 0.0001 } }, { 0, 50, -160, 0.6, 0.6, 0.7, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        { "disc", 0, 160, 54, h = 0 },                                                          -- THE OUTER LOCK
        { "path", h = 0, w = 36, pts = { { -34, 140 }, { -112, 96 }, { -126, 0 }, { -100, -88 }, { -58, -120 } } }, -- the west arm
        { "path", h = 0, w = 36, pts = { { 34, 140 }, { 112, 96 }, { 126, 0 }, { 100, -88 }, { 58, -120 } } },      -- the east arm
        { "disc", -126, 10, 24, h = 0 }, { "disc", 126, 10, 24, h = 0 },                         -- gauge bays off the arms
        { "poly", h = 12, pts = { { -96, -128 }, { 96, -128 }, { 116, -176 }, { 64, -214 }, { -64, -214 }, { -116, -176 } } }, -- THE INNER HALL
        { "path", h = 0, w = 24, pts = { { 0, 210 }, { 0, 190 } } },                             -- the hatch's mouth
        { "path", h = 12, w = 28, pts = { { 0, -200 }, { 0, -228 } } },                          -- the north door
      },
      ramps = {
        { -84, -150, -44, -110, 12, 0, axis = "z" },   -- the west stair up into the hall
        { 44, -150, 84, -110, 12, 0, axis = "z" },     -- the east stair
      },
      face = { h = 110, noLip = true, over = 14, open = false, back = 26, amp = 5, scale = 30, low = 24, lowCrown = 60, tile = 34, tex = PANEL, crownTex = LPLATE,
        tint = { 196, 204, 210 }, topDark = 0.5, seed = 41 },
      ledge = { amp = 1.5, tex = LPLATE, tint = { 200, 206, 212 } },
    },
    -- the arms stay sealed until the lock is cycled
    locks = {
      { id = "arm_w", x0 = -84, z0 = 104, x1 = -48, z1 = 150, open = CYCLED, line = "airlock_shut" },
      { id = "arm_e", x0 = 48, z0 = 104, x1 = 84, z1 = 150, open = CYCLED, line = "airlock_shut" },
    },
    glows = {
      { 0, 30, 118, 8, c = { 1.0, 0.25, 0.15 }, pulse = 3, when = { flag = "lq05.airlock", is = false } },
      { 0, 30, 118, 8, c = { 0.3, 1.0, 0.5 }, pulse = 1, when = CYCLED },
      { -130, 24, 14, 6, c = { 0.4, 0.8, 1.0 } }, { 130, 24, 14, 6, c = { 0.4, 0.8, 1.0 } },
    },
    boulders = {},
  },
  look = { cam = { dist = 230, pitch = 0.8 } },
  obstacles = {
    { id = "lq05_lock_console", kind = "sign", x = 30, y = 0, z = 122, f = 0, look = "lq05.lock_look", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "lq05_orrin", char = 27, x = 0, y = 12, z = -170, f = 0, trainer = "lq05.orrin", sight = 70, name = "lq05.orrin_name" },
  },
  triggers = {
    { id = "lq05_dome_in", x = 0, y = 0, z = 176, w = 60, d = 14, h = 30, script = "lq05.arrive_dome", when = { flag = "lq05.seen_dome", is = false } },
    { id = "lq05_aid3", x = 80, y = 12, z = -170, w = 18, d = 12, h = 30, script = "lq05.first_aid" },  -- the crew's med locker (a rest)
    { id = "lq05_cycle", x = 0, y = 0, z = 128, w = 30, d = 12, h = 30, script = "lq05.cycle_lock" },
  },
  props = {
    { id = "a_core", piece = "cipher_lab.generator", x = 0, y = 0, z = 20, f = 0, scale = 1.4 },
    { id = "a_cyl1", piece = "cipher_lab.steel_cylinders", x = -150, y = 0, z = 60, f = 90 },
    { id = "a_cyl2", piece = "cipher_lab.steel_cylinders", x = 150, y = 0, z = 60, f = 270 },
    { id = "a_pipe1", piece = "cipher_lab.pipe_post_a", x = -110, y = 0, z = -40, f = 0 },
    { id = "a_pipe2", piece = "cipher_lab.pipe_post_b", x = 110, y = 0, z = -40, f = 0 },
    { id = "a_vent1", piece = "cipher_lab.floor_vent", x = -20, y = 0, z = 160, f = 0, solid = false },
    { id = "a_vent2", piece = "cipher_lab.floor_vent", x = 20, y = 0, z = 160, f = 0, solid = false },
    { id = "a_tube1", piece = "lights.tube_light", x = -40, y = 0, z = 190, f = 0, solid = false },
    { id = "a_tube2", piece = "lights.tube_light", x = 40, y = 0, z = 190, f = 0, solid = false },
    { id = "a_crates", piece = "cipher_lab.metal_crates", x = -140, y = 0, z = -10, f = 90 },
    { id = "a_lock", piece = "interiors.locker", x = 144, y = 0, z = -4, f = 270 },
    { id = "h_machine", piece = "cipher_lab.machine_pipes", x = -80, y = 12, z = -196, f = 20 },
    { id = "h_term", piece = "signage.screen_green", x = 70, y = 12, z = -200, f = 340 },
    { id = "h_red1", piece = "lights.red_light_bar", x = -40, y = 12, z = -210, f = 0, solid = false },
    { id = "h_red2", piece = "lights.red_light_bar", x = 40, y = 12, z = -210, f = 0, solid = false },
  },
  doors = {
    { id = "to_trench", x = 0, y = 0, z = 214, r = 12, to = { room = "plus:lq05_trench", entry = 3 } },
    { id = "to_ballast", x = 0, y = 12, z = -226, r = 12, to = { room = "plus:lq05_ballast", entry = 1 } },
  },
}
